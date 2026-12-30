#!/bin/sh
# tide 멀티 레포 라이브 실증 (POSIX / Git Bash) — repo-root 인식 tide-guard 검증
#
# 자기완결형 러너: 임시 상위 폴더 아래 자식 레포 2개를 만들고, 수정된 hooks/tide-guard.sh를
# 합성 훅 입력(JSON 픽스처)으로 직접 호출해 exit 코드를 검증한 뒤 정리한다.
#
# 주의: 차단 동사(commit/tag/push)는 이 스크립트 "내부"의 픽스처 문자열에만 둔다.
# 이 스크립트를 호출하는 명령줄에는 차단 패턴이 없어야 활성 tide-guard가 막지 않는다.
# (가드는 도구 호출의 command 문자열만 검사하며, 스크립트 내부 서브프로세스는 보지 않는다.)
#
# 사용: sh tests/multi-repo/run.sh   (성공 시 exit 0, 하나라도 실패 시 exit 1)

set -u

REPO_ROOT=$(cd "$(dirname "$0")/../.." && pwd)
GUARD="$REPO_ROOT/hooks/tide-guard.sh"
[ -f "$GUARD" ] || { echo "가드 스크립트를 찾을 수 없음: $GUARD" >&2; exit 1; }

SBX="${TMPDIR:-/tmp}/tide-mr-live.$$"
rm -rf "$SBX"; mkdir -p "$SBX"
trap 'rm -rf "$SBX"' EXIT

# --- 사전 점검 ---
if command -v jq >/dev/null 2>&1; then JQ="jq 있음(자동 이스케이프 경로)"; else JQ="jq 없음(sed 폴백 경로)"; fi
echo "# tide 멀티 레포 라이브 실증"
echo "# 가드: $GUARD"
echo "# 추출 경로: $JQ"
echo "# 샌드박스: $SBX"
echo

# 자식 레포 2개 생성 (commit 불필요 — rev-parse --show-toplevel는 빈 레포에서도 동작)
A_DIR="$SBX/child-a"; B_DIR="$SBX/child-b"
mkdir -p "$A_DIR" "$B_DIR"
git -C "$A_DIR" init -q
git -C "$B_DIR" init -q
# rev-parse 정규화 경로로 통일 (심볼릭/경로 정규화 불일치 방지)
A=$(git -C "$A_DIR" rev-parse --show-toplevel)
B=$(git -C "$B_DIR" rev-parse --show-toplevel)
mkdir -p "$A/.tide" "$B/.tide" "$A/sub"
PLAIN="$SBX/plain"; mkdir -p "$PLAIN"   # git 레포 아님

# 차단 동사 픽스처 (스크립트 내부에만 존재)
BLOCK='git commit -m x'
TAG='git tag v1.0.0'
SAFE='git status'
# 파싱 불가 입력용 원시 픽스처(M42-T09) — JSON이 아니고, 첫 `{`가 **명령 문자열 한가운데** 있다.
RAWBLOCK='git commit -m "a{b}"'

pass=0; fail=0
# chk <설명> <CLAUDE_PROJECT_DIR> <cwd> <command> <기대exit> [입력형태]
#   cwd 빈 문자열이면 입력 JSON에 cwd 필드를 넣지 않는다(폴백 경로 검증).
#   6번째 인자 = **입력 형태(fixture shape)**. 빈 값이면 평범한 JSON 픽스처다.
#     `bom`   — 온전한 UTF-8 BOM을 앞에 붙인 JSON
#     `noise` — **가드가 형태로 아는 어느 것도 아닌** 선두 바이트(뭉갠 BOM 부류, M42)를 붙인 JSON
#     `raw`   — **JSON 래핑 없는 원시 바이트**. `<command>` 문자열 자체가 입력 전부다(M42-T09).
#   앞의 둘은 선두 잡음 모드라 판정을 바꾸지 못해야 하고, `raw`는 아예 **파싱 불가 입력**을 만들어
#   가드의 보수적 폴백 스캔 경로를 밟게 한다(그 경로 전용 픽스처라 cwd 인자는 쓰이지 않는다).
chk() {
    _desc="$1"; _cpd="$2"; _cwd="$3"; _cmd="$4"; _want="$5"; _bom="${6:-}"
    if [ "$_bom" = raw ]; then
        printf '%s' "$_cmd" > "$SBX/in.json"
    elif [ -n "$_cwd" ]; then
        printf '{"cwd":"%s","tool_input":{"command":"%s"}}' "$_cwd" "$_cmd" > "$SBX/in.json"
    else
        printf '{"tool_input":{"command":"%s"}}' "$_cmd" > "$SBX/in.json"
    fi
    case "$_bom" in
        bom)
            { printf '\357\273\277'; cat "$SBX/in.json"; } > "$SBX/in.bom.json"
            mv "$SBX/in.bom.json" "$SBX/in.json" ;;
        noise)
            { printf '\357\273?'; cat "$SBX/in.json"; } > "$SBX/in.bom.json"
            mv "$SBX/in.bom.json" "$SBX/in.json" ;;
    esac
    CLAUDE_PROJECT_DIR="$_cpd" sh "$GUARD" < "$SBX/in.json" >/dev/null 2>&1
    _got=$?
    if [ "$_got" = "$_want" ]; then
        pass=$((pass + 1)); printf 'PASS  %-58s (exit %s)\n' "$_desc" "$_got"
    else
        fail=$((fail + 1)); printf 'FAIL  %-58s (got %s, want %s)\n' "$_desc" "$_got" "$_want"
    fi
}

# 시나리오 1: 비-release 자식에서 차단 (핵심 차단)
printf 'impl\n' > "$A/.tide/phase"
chk "A(impl) commit 차단" "$SBX" "$A" "$BLOCK" 2
chk "A(impl) tag 차단"    "$SBX" "$A" "$TAG"   2

# 시나리오 2: release 자식에서 통과
printf 'release\n' > "$A/.tide/phase"
chk "A(release) commit 통과" "$SBX" "$A" "$BLOCK" 0

# 시나리오 3: 레포별 격리 — A=release인 같은 시점에 B(impl)는 여전히 차단
printf 'impl\n' > "$B/.tide/phase"
chk "B(impl) commit 차단 (A=release여도 B 독립)" "$SBX" "$B" "$BLOCK" 2

# 시나리오 4: 레포 하위 디렉터리 cwd → 레포 루트 phase로 해석
printf 'impl\n' > "$A/.tide/phase"
chk "A/sub(impl) commit 차단 (하위 dir→루트 해석)" "$SBX" "$A/sub" "$BLOCK" 2

# 시나리오 5: 안전 명령은 어떤 phase에서도 통과
chk "A(impl) git status 통과 (차단 대상 아님)" "$SBX" "$A" "$SAFE" 0

# 시나리오 6: 폴백 — cwd 없음 + CLAUDE_PROJECT_DIR=A(impl) → 폴백 차단
chk "cwd 없음 → CLAUDE_PROJECT_DIR(A,impl) 폴백 차단" "$A" "" "$BLOCK" 2

# 시나리오 7: 폴백 — non-repo cwd + phase 없는 CPD → 무차단(안전 측, 누수 아님)
chk "non-repo cwd + phase 없음 → 무차단" "$PLAIN" "$PLAIN" "$BLOCK" 0

# 시나리오 8: 단일 레포 회귀 — cwd=레포 루트(현행 동작과 동일)
printf 'release\n' > "$A/.tide/phase"
chk "단일 레포 회귀: A(release) 루트 cwd commit 통과" "$A" "$A" "$BLOCK" 0
printf 'impl\n' > "$A/.tide/phase"
chk "단일 레포 회귀: A(impl) 루트 cwd commit 차단" "$A" "$A" "$BLOCK" 2

# 시나리오 9: 선두 BOM 입력 내성 — no-BOM과 동일 판정 (sn2 / T03 가드 BOM strip)
# 판별 셋업: cwd=A(phase 설정)가 판정을 끌고, CPD=$SBX엔 phase 없음 → 선두 BOM이 cwd 추출을
# 깨면 폴백($SBX, phase 없음)으로 판정이 뒤집힌다. jq 경로는 BOM에서 throw하므로 특히 판별적이고
# (현재 환경은 sed 폴백이라 BOM-내성), 가드가 선두 BOM을 strip하므로 양 경로 모두 동일 판정.
printf 'impl\n' > "$A/.tide/phase"
chk "A(impl) commit 차단 [BOM 입력→cwd, CPD 아님]" "$SBX" "$A" "$BLOCK" 2 bom
printf 'release\n' > "$A/.tide/phase"
chk "A(release) commit 통과 [BOM 입력→cwd, CPD 아님]" "$SBX" "$A" "$BLOCK" 0 bom

# 시나리오 9b: **뭉갠 BOM**(가드가 형태로 아는 어느 것도 아닌 선두 바이트) 내성 — M42.
# 배경(M38-T05 실측): ps1 가드는 stdin 디코딩이 콘솔 입력 코드페이지를 따라, Git Bash에서 띄우면
# 선두 BOM이 U+7664 + U+003F로 뭉개져 **형태 열거가 통하지 않았고** cwd가 비어 폴백으로 빠져
# **차단이 통과로 뒤집혔다**. M42가 두 사본을 "첫 `{` 앞은 무엇이든 버린다"로 바꿔 부류를 닫았다.
# 셋업은 시나리오 9와 같은 판별형이다 — 선두 잡음이 cwd 추출을 깨면 판정이 뒤집힌다.
# **이 셸에서의 정직 표기(실측)**: POSIX 가드의 두 추출 경로가 **원래 갈려 있었다**(M42-T01이 jq를
# 임시로 설치해 양쪽을 실제로 돌렸다) — `sed` 폴백은 선두 잡음에 둔감해 수정 전에도 exit 2였고,
# `jq` 경로는 `noise`·`EF BB`·`FF FE` 선두에서 **exit 0으로 뒤집혔다**(잡음이 붙으면 유효 JSON이
# 아니라 jq가 실패 → cwd 빔 → 폴백 통과). 즉 이 구멍은 ps1만의 것이 아니었다. 수정 후 두 경로의
# 판정이 전 케이스에서 일치한다. 이 기계에는 jq가 없어 **여기서 도는 것은 sed 경로**다 —
# 그래서 이 케이스는 이 환경에서 회귀 가드이지 수정의 실증이 아니다(실증은 위 T01 실측이다).
printf 'impl\n' > "$A/.tide/phase"
chk "A(impl) commit 차단 [뭉갠 BOM 선두 잡음]"  "$SBX" "$A" "$BLOCK" 2 noise
printf 'release\n' > "$A/.tide/phase"
chk "A(release) commit 통과 [뭉갠 BOM 선두 잡음]" "$SBX" "$A" "$BLOCK" 0 noise

# 시나리오 9c: **파싱 불가 입력의 보수적 폴백**(M42-T09 회귀) — 정규화가 폴백의 시야를 좁히면 안 된다.
# 가드는 `cmd` 추출에 실패하면 부분일치 스캔으로 폴백해 과소 차단을 막는다. M42가 넣은 입력 정규화
# ("첫 `{` 앞은 무엇이든 버린다")를 **그 폴백 스캔에도** 물리면, 첫 `{`가 명령 한가운데 있는 파싱 불가
# 입력에서 git 쓰기가 스캔 범위 밖으로 나간다. 실측: 원시 입력 `git commit -m "a{b}"`가 `{b}"`로 잘려
# **sh·pwsh 양쪽에서 exit 2 → 0으로 뒤집혔다**(M42 이전 2 / T09 이전 0 / T09 이후 2). T09은 정규화한
# 사본을 **구조 파싱에만** 쓰고 폴백은 원본을 훑게 해 되돌렸다. 판별 셋업: 폴백 루트(CPD)에 phase가
# 있어야 이 자리를 밟는다 — cwd는 JSON이 없으니 애초에 뽑히지 않는다.
# 두 번째 케이스는 음성 통제다 — 같은 원시 픽스처 경로가 **읽기는 통과**시킨다(폴백이 무조건
# 차단하는 것이 아니라 실제로 동사를 보고 있음을 고정한다).
printf 'impl\n' > "$A/.tide/phase"
chk "원시 입력(파싱 불가·중괄호 포함) commit 차단" "$A" "" "$RAWBLOCK" 2 raw
chk "원시 입력(파싱 불가) git status 통과 [음성 통제]" "$A" "" "$SAFE"  0 raw

# 시나리오 9d: **폴백 루트에 phase가 있는 구성**(M42-T09) — cwd가 폴백을 이긴다.
# 위 잡음 케이스(9·9b)는 전부 CPD에 phase가 없어 "cwd 추출이 깨지면 무차단"이라는 한 방향만 밟는다.
# 여기서는 **CPD=A(impl)** 로 두어 폴백이 살아 있게 한다 — 선두 잡음이 cwd 추출을 깨면 폴백이 A(impl)를
# 집어 판정이 **통과 → 차단**으로 뒤집힌다. 기대값은 실측으로 정했다(sh·pwsh 모두 exit 0):
# **cwd가 가리키는 레포의 phase가 판정을 끄는 것이 멀티 레포 격리 규약**이므로, cwd=B(release)면
# CPD 쪽 phase와 무관하게 통과가 옳다. 잡음 없는 같은 입력(첫 케이스)이 대조군이며 두 값이 같아야
# "잡음이 판정을 바꾸지 못한다"가 성립한다.
printf 'impl\n' > "$A/.tide/phase"
printf 'release\n' > "$B/.tide/phase"
chk "cwd=B(release) 통과 [CPD=A(impl) 폴백 살아있음]"      "$A" "$B" "$BLOCK" 0
chk "cwd=B(release) 통과 [같은 구성 + 뭉갠 BOM 선두 잡음]" "$A" "$B" "$BLOCK" 0 noise

# 시나리오 10: 읽기/쓰기 구분 (M28) — 비-release에서 git *읽기*는 통과, *쓰기*만 차단.
# 같은 impl phase에서 읽기 통과 + 쓰기 차단을 함께 단언해 "가드가 살아 있으면서 읽기만 통과"임을
# 고정한다(음성 통제). verb는 서브커맨드 위치에서만 본다(옵션 값·경로·복합 이름 부분일치 무시).
printf 'impl\n' > "$A/.tide/phase"
# 읽기(통과, exit 0)
chk "A(impl) git tag -l 통과 (태그 목록=읽기)"          "$SBX" "$A" "git tag -l"                   0
chk "A(impl) git tag -l 패턴 통과 (목록 옵션→위치=패턴)" "$SBX" "$A" "git tag -l 'v2.*'"            0
chk "A(impl) git tag --contains 통과 (태그 조회)"        "$SBX" "$A" "git tag --contains HEAD"      0
chk "A(impl) git log --grep=commit 통과 (옵션 값)"       "$SBX" "$A" "git log --grep=commit"        0
chk "A(impl) git show HEAD:path 통과 (경로 부분일치)"    "$SBX" "$A" "git show HEAD:src/tag.rs"     0
chk "A(impl) git cat-file commit 통과 (비-서브커맨드)"   "$SBX" "$A" "git cat-file commit HEAD"     0
chk "A(impl) git commit-graph 통과 (복합 서브커맨드)"    "$SBX" "$A" "git commit-graph verify"      0
chk "A(impl) git tag 리다이렉트 통과 (목록>파일=읽기)"   "$SBX" "$A" "git tag > /tmp/t.txt"         0
# 쓰기(차단, exit 2)
chk "A(impl) git tag 생성 차단 (위치 인자=생성)"         "$SBX" "$A" "git tag v2.6.0"               2
chk "A(impl) git tag -d 삭제 차단"                       "$SBX" "$A" "git tag -d v1"                2
chk "A(impl) git push --tags 차단"                       "$SBX" "$A" "git push --tags"              2
chk "A(impl) git -C .. commit 차단 (전역 옵션 접두)"     "$SBX" "$A" "git -C ../other commit -m x"  2

# 시나리오 12: stash의 읽기/쓰기 구분 (M113 · #74) — 쓰기 꼴(stash에 넣고 꺼내는 왕복 · 목록 지우기)은 차단하고,
# list·show·create는 통과한다. 옵션 값 속 낱말(--grep=stash)은 서브커맨드 위치가 아니라 통과(음성 통제).
# 마지막 원시 입력 케이스는 파싱 불가 입력의 폴백 정규식이 stash를 보는지 묻는다(M113 재작업 1).
chk "A(impl) git stash 차단 (인자 없음=push)"            "$SBX" "$A" "git stash"                    2
chk "A(impl) git stash push -m 차단"                     "$SBX" "$A" "git stash push -m x"          2
chk "A(impl) git stash pop 차단"                         "$SBX" "$A" "git stash pop"                2
chk "A(impl) git stash drop 차단"                        "$SBX" "$A" "git stash drop"               2
chk "A(impl) git -C . stash apply 차단 (전역 옵션 접두)" "$SBX" "$A" "git -C . stash apply"         2
chk "A(impl) git stash list 통과 (읽기)"                 "$SBX" "$A" "git stash list"               0
chk "A(impl) git stash show 통과 (읽기)"                 "$SBX" "$A" "git stash show"               0
chk "A(impl) git log --grep=stash 통과 (옵션 값)"        "$SBX" "$A" "git log --grep=stash"         0
chk "A(impl) git stash create 통과 (읽기 — ref를 옮기지 않음)" "$SBX" "$A" "git stash create"     0
chk "A(impl) git stash -u 차단 (옵션 시작=push)"         "$SBX" "$A" "git stash -u"                 2
chk "A(impl) git stash save x 차단"                      "$SBX" "$A" "git stash save x"             2
chk "A(impl) git stash clear 차단"                       "$SBX" "$A" "git stash clear"              2
chk "A(impl) git stash branch b 차단"                    "$SBX" "$A" "git stash branch b"           2
chk "원시 입력(파싱 불가) git stash 차단 (폴백 정규식)"  "$A" "" "git stash"                         2 raw

# 시나리오 13: 여러 줄 · 서브셸 · JSON 이스케이프 (M114 · rf-155) — 명령 문자열은 JSON 이스케이프 그대로
# 픽스처에 들어간다(`\n` · `\r` · `\t` · `\"`는 두 글자). chk2는 같은 입력을 기본 추출 경로와
# TIDE_GUARD_EXTRACT=sed(jq 없는 폴백)로 두 번 먹여 둘 다 기대와 같을 때만 통과한다 — jq가 있는 셸
# (CI ubuntu · macOS)에서는 두 경로를, 없는 셸(Git Bash)에서는 폴백을 두 번 잰다. 케이스 수는 하나다.
chk2() {
    _desc="$1"; _cpd="$2"; _cwd="$3"; _cmd="$4"; _want="$5"
    printf '{"cwd":"%s","tool_input":{"command":"%s"}}' "$_cwd" "$_cmd" > "$SBX/in.json"
    CLAUDE_PROJECT_DIR="$_cpd" sh "$GUARD" < "$SBX/in.json" >/dev/null 2>&1
    _g1=$?
    CLAUDE_PROJECT_DIR="$_cpd" TIDE_GUARD_EXTRACT=sed sh "$GUARD" < "$SBX/in.json" >/dev/null 2>&1
    _g2=$?
    if [ "$_g1" = "$_want" ] && [ "$_g2" = "$_want" ]; then
        pass=$((pass + 1)); printf 'PASS  %-58s (exit %s/%s)\n' "$_desc" "$_g1" "$_g2"
    else
        fail=$((fail + 1)); printf 'FAIL  %-58s (got %s/%s, want %s)\n' "$_desc" "$_g1" "$_g2" "$_want"
    fi
}
chk2 "A(impl) 여러 줄: 읽기 줄 뒤 git stash 차단"      "$SBX" "$A" 'git status\ngit stash'                  2
chk2 "A(impl) 여러 줄: add 줄 뒤 commit 차단"          "$SBX" "$A" 'git add -A\ngit commit -m x'            2
chk2 "A(impl) 여러 줄: 첫 줄이 git 아님 + stash 차단"  "$SBX" "$A" 'echo hi\ngit stash'                     2
chk2 "A(impl) CRLF로 이은 push 차단"                   "$SBX" "$A" 'git status\r\ngit push'                 2
chk2 "A(impl) git 탭 commit 차단"                      "$SBX" "$A" 'git\tcommit -m x'                       2
chk2 "A(impl) 괄호 서브셸 (git commit) 차단"           "$SBX" "$A" '(git commit -m y)'                      2
chk2 "A(impl) 명령 치환 \$(git stash) 차단"            "$SBX" "$A" 'echo $(git stash)'                      2
chk2 "A(impl) 백틱 치환 git stash 차단"                "$SBX" "$A" 'echo `git stash`'                       2
chk2 "A(impl) 묶음 { git push; } 차단"                 "$SBX" "$A" '{ git push; }'                          2
chk2 "A(impl) 이스케이프 따옴표 뒤 commit 차단"        "$SBX" "$A" 'git status && echo \"x\" && git commit -m y' 2
chk2 "A(impl) 여러 줄 읽기만 통과 (음성 통제)"         "$SBX" "$A" 'git status\ngit log'                    0
chk2 "A(impl) 서브셸 읽기 (git status) 통과 (음성 통제)" "$SBX" "$A" '(git status)'                         0
# (M114 리뷰 차단 1 · 재작업 1) 치환 머리는 세그먼트 구분자다 — 대입 접두 · 옵션 값 · 큰따옴표 안 · 프로세스 치환의 git, 그리고
# 폴백 추출이 \u000a를 줄바꿈으로 푸는지(사소 3).
chk2 "A(impl) 대입 접두 치환 x=\$(git stash) 차단"     "$SBX" "$A" 'x=$(git stash)'                         2
chk2 "A(impl) 옵션 값 안 치환 --format=\$(git stash) 차단" "$SBX" "$A" 'git log --format=$(git stash)'       2
chk2 "A(impl) 큰따옴표 안 치환 \"\$(git stash)\" 차단" "$SBX" "$A" 'echo \"$(git stash)\"'              2
chk2 "A(impl) 프로세스 치환 <(git stash) 차단"          "$SBX" "$A" 'cat <(git stash)'                       2
chk2 "A(impl) 유니코드 이스케이프 줄바꿈 뒤 stash 차단" "$SBX" "$A" 'git status\u000agit stash'              2
# (M115) 닫히지 않은 JSON 문자열은 빈 값이어야 한다 — 폴백 추출은 이스케이프 단위로 조각을 모아 닫는 따옴표를 만났을 때만 낸다.
# 조각을 미리 냈다면 `--grep=push`가 옵션 값으로 읽혀 통과했을 것이고, 빈 값이면 원문 폴백 스캔이 막는다.
# chk2raw는 원시 입력을 chk2처럼 기본 경로와 TIDE_GUARD_EXTRACT=sed로 두 번 먹인다(M115 리뷰 차단 3 — `chk … raw`는 손잡이를 주지 않아,
# jq가 있는 셸에서는 jq가 닫히지 않은 JSON에서 실패해 원문 스캔만으로 2가 나 폴백 추출의 회귀를 보지 못했다). 케이스 수는 하나다.
chk2raw() {
    _desc="$1"; _cpd="$2"; _raw="$3"; _want="$4"
    printf '%s' "$_raw" > "$SBX/in.json"
    CLAUDE_PROJECT_DIR="$_cpd" sh "$GUARD" < "$SBX/in.json" >/dev/null 2>&1
    _g1=$?
    CLAUDE_PROJECT_DIR="$_cpd" TIDE_GUARD_EXTRACT=sed sh "$GUARD" < "$SBX/in.json" >/dev/null 2>&1
    _g2=$?
    if [ "$_g1" = "$_want" ] && [ "$_g2" = "$_want" ]; then
        pass=$((pass + 1)); printf 'PASS  %-58s (exit %s/%s)\n' "$_desc" "$_g1" "$_g2"
    else
        fail=$((fail + 1)); printf 'FAIL  %-58s (got %s/%s, want %s)\n' "$_desc" "$_g1" "$_g2" "$_want"
    fi
}
chk2raw "A(impl) 닫히지 않은 JSON 문자열(이스케이프 포함) 원문 폴백 차단" "$A" "{\"cwd\":\"$A\",\"tool_input\":{\"command\":\"git log --grep=push\\n" 2
chk2 "A(impl) 대입 접두 치환 읽기 x=\$(git status) 통과 (음성 통제)" "$SBX" "$A" 'x=$(git status)'          0
# (M114 리뷰 라운드 1 차단 1 · 재작업 2) 치환을 바깥 명령에서 자리표시로 걷어 낸다 — 서브커맨드 앞 옵션 값에 놓인 치환이
# 바깥 git의 서브커맨드를 가리지 않고(v2.75.0이 막던 꼴), `)` 뒤에 글자가 붙은 치환 안의 git도 보인다. 줄 잇기 · `\git`도 같이 닫는다.
chk2 "A(impl) 옵션 값 치환 뒤 push: git -C \$(pwd) push 차단" "$SBX" "$A" 'git -C $(pwd) push'              2
chk2 "A(impl) 옵션 값 백틱 치환 뒤 stash 차단"          "$SBX" "$A" 'git -C `pwd` stash'                     2
chk2 "A(impl) -c 값 치환 뒤 commit 차단"                "$SBX" "$A" 'git -c user.name=$(whoami) commit -m x' 2
chk2 "A(impl) 공백 든 치환 뒤 commit 차단"              "$SBX" "$A" 'git -C $(git rev-parse --show-toplevel) commit -m x' 2
chk2 "A(impl) 꼬리 글자 붙은 치환 x=\$(git stash)y 차단" "$SBX" "$A" 'x=$(git stash)y'                       2
chk2 "A(impl) 줄 잇기 git 역슬래시-줄바꿈 stash 차단"   "$SBX" "$A" 'git \\\nstash'                          2
chk2 "A(impl) 별칭 피하기 \\git push 차단"              "$SBX" "$A" '\\git push'                             2
chk2 "A(impl) 옵션 값 치환 뒤 읽기 git -C \$(pwd) status 통과 (음성 통제)" "$SBX" "$A" 'git -C $(pwd) status' 0
# (M114 리뷰 라운드 2 차단 1 · 재작업 3) 테두리 문자만으로 된 토큰(`{}`)은 벗겨 비어도 자리표시로 남는다 — 버리면 뒤 인자가 당겨져
# `-C`가 `push`를 값으로 먹고 `tag`의 이름이 사라진다(v2.75.0은 막던 꼴). 폴백의 `\u` 비ASCII는 토큰을 가르지 않는다(사소 2).
chk2 "A(impl) 테두리만 남는 옵션 값 git -C {} push 차단"   "$SBX" "$A" 'git -C {} push'                         2
chk2 "A(impl) xargs 자리 git -C {} push 차단"              "$SBX" "$A" 'ls | xargs -I{} git -C {} push'         2
chk2 "A(impl) 테두리만 남는 태그 이름 git tag {} 차단"     "$SBX" "$A" 'git tag {}'                             2
chk2 "A(impl) 비ASCII 이스케이프 든 태그 이름 차단"         "$SBX" "$A" 'git tag x\u00e9-l'                     2
chk2 "A(impl) 테두리 토큰 든 읽기 git log --format={} 통과 (음성 통제)" "$SBX" "$A" 'git log --format={} -1' 0
# (M114 리뷰 라운드 3 차단 1~3 · 재작업 4) CR 하나는 구분자가 아니다(bash는 CR에서 명령을 끝내지 않는다) — 토큰 글자다(재작업 4는 공백으로 읽었다 · 아래 재작업 5 항). 걷어 낸 조각에 더해
# 걷지 않은 원문의 줄과 줄로 가르지 않은 원문도 판정해, 따옴표 안의 닫히지 않은 치환 머리가 바깥 명령을 삼켜도 v2.75.0이 막던 꼴은 막힌다.
# sh 스캐너는 치환 안의 `$` · `<` · `>`를 닫는 괄호로 읽지 않는다(ps1과 같다).
chk2 "A(impl) -c 값 뒤 CR 하나 뒤 push 차단"            "$SBX" "$A" 'git -c a.b=1\r push'                   2
chk2 "A(impl) 따옴표 안 닫히지 않은 치환 머리 뒤 commit 차단" "$SBX" "$A" "git -c a.b='\$(' commit -m x"       2
chk2 "A(impl) 치환 안 변수 · && 뒤 바깥 push 차단"      "$SBX" "$A" 'git -C $(cd $d && pwd) push'            2
chk2 "A(impl) -c 값 뒤 CR 하나 뒤 읽기 통과 (음성 통제)" "$SBX" "$A" 'git -c a.b=1\r status'                0
# (M114 리뷰 라운드 4 차단 1 · 권장 2 · 사소 4 · 재작업 5) 토큰 구분자는 bash가 단어를 가르는 공백 · 탭 · 줄바꿈뿐이다 — 단어 안의 CR · FF · BS ·
# VT · NBSP는 토큰 글자라 `-c`의 값을 가르지 않는다(CR · FF · BS를 공백으로 읽던 판본은 v2.75.0이 막던 쓰기를 지나보냈다). CR이 있으면 CR을 모두
# 지운 명령도 읽는다(Git Bash의 bash는 단어 안의 CR을 지운다). 줄 잇기는 줄 끝 역슬래시가 홀수 개일 때만 하고 공백 없이 잇는다.
chk2 "A(impl) 단어 안 CR 든 -c 값 뒤 commit 차단"        "$SBX" "$A" 'git -c a=b\rc commit -m x'              2
chk2 "A(impl) 단어 안 \\u000d 든 -c 값 뒤 commit 차단"   "$SBX" "$A" 'git -c a.b=c\u000dd commit -m x'        2
chk2 "A(impl) 단어 안 FF 든 -c 값 뒤 commit 차단"        "$SBX" "$A" 'git -c a=b\fc commit -m x'              2
chk2 "A(impl) 단어 안 BS 든 -c 값 뒤 commit 차단"        "$SBX" "$A" 'git -c a=b\bc commit -m x'              2
chk2 "A(impl) 단어 안 VT 든 -c 값 뒤 commit 차단"        "$SBX" "$A" 'git -c a=b\u000bc commit -m x'          2
chk2 "A(impl) 단어 안 NBSP 든 -c 값 뒤 commit 차단"      "$SBX" "$A" 'git -c a=b\u00a0c commit -m x'          2
chk2 "A(impl) CR 지운 읽기 git pu CR sh 차단"            "$SBX" "$A" 'git pu\rsh'                             2
chk2 "A(impl) 짝수 역슬래시 줄 끝 뒤 commit 차단"        "$SBX" "$A" 'git status \\\\\ngit commit -m x'       2
chk2 "A(impl) 단어 가운데 줄 잇기 git com-mit 차단"      "$SBX" "$A" 'git com\\\nmit -m x'                    2
chk2 "A(impl) CR 하나뿐인 -c 값 뒤 push 차단"            "$SBX" "$A" 'git -c \r push'                        2
chk2 "A(impl) 단어 안 CR 든 -c 값 뒤 읽기 통과 (음성 통제)" "$SBX" "$A" 'git -c a=b\rc status'                0
# (M114 리뷰 라운드 5 차단 1 · 권장 2 · 재작업 6) 읽기는 바꾸지 않고 더한다 — 잇지 않은 원문의 줄도 판정하므로 줄 잇기가 아닌 자리(bash 주석 · PowerShell
# 명령)의 줄 끝 `\` 뒤 git 쓰기가 보이고, PowerShell 낱말 규칙(유니코드 공백 · VT · FF에서 가르고 CR은 문장 끝 · 백틱 줄 잇기)으로 한 번 더 읽는다
# (훅 매처가 Bash|PowerShell이다).
chk2 "A(impl) 줄 끝 \\ 인 주석 줄 뒤 push 차단"           "$SBX" "$A" '# note\\\ngit push'                     2
chk2 "A(impl) 줄 끝 \\ 인 PowerShell 경로 뒤 push 차단"   "$SBX" "$A" 'Set-Location C:\\work\\\ngit push'     2
chk2 "A(impl) PowerShell NBSP로 가른 push 차단"           "$SBX" "$A" 'git\u00a0push'                          2
chk2 "A(impl) PowerShell VT로 가른 push 차단"             "$SBX" "$A" 'git\u000bpush'                          2
chk2 "A(impl) PowerShell FF로 가른 push 차단"             "$SBX" "$A" 'git\fpush'                              2
chk2 "A(impl) PowerShell U+2028로 가른 push 차단"         "$SBX" "$A" 'git\u2028push'                          2
chk2 "A(impl) PowerShell CR 문장 끝 뒤 push 차단"         "$SBX" "$A" 'git status\rgit push'                   2
chk2 "A(impl) PowerShell 백틱 줄 잇기 push 차단"          "$SBX" "$A" 'git `\npush'                            2
chk2 "A(impl) PowerShell NBSP로 가른 읽기 통과 (음성 통제)" "$SBX" "$A" 'git status\u00a0log'                  0
# (M114 리뷰 라운드 6 차단 1 · 권장 2 · 재작업 7) 한 세그먼트의 git 토큰을 모두 판정한다 — 테두리를 벗기면 git 꼴이 되는 명령 아닌 토큰
# (따옴표 든 대입 값 · case 패턴 · 경로)이 첫 git으로 서도 뒤의 진짜 쓰기가 보인다. PowerShell 묶음 머리 `@(` · 캐스트 `[형](`도 벗긴다.
chk2 "A(impl) 따옴표 든 GIT_DIR 접두 뒤 push 차단"        "$SBX" "$A" 'GIT_DIR=\"/srv/git\" git push'          2
chk2 "A(impl) env 따옴표 든 GIT_DIR 뒤 commit 차단"       "$SBX" "$A" 'env GIT_DIR=\"/srv/git\" git commit -m x' 2
chk2 "A(impl) case 패턴 (git) 뒤 push 차단"               "$SBX" "$A" 'case \"git\" in (git) git push;; esac'  2
chk2 "A(impl) 역슬래시 경로 X=C:\\git 뒤 push 차단"       "$SBX" "$A" 'X=C:\\git git push'                     2
chk2 "A(impl) PowerShell Test-Path 경로 뒤 push 차단"     "$SBX" "$A" 'if (Test-Path \"C:\\src\\git\") { git push }' 2
chk2 "A(impl) PowerShell @() 안 push 차단"                "$SBX" "$A" '@(git push)'                            2
chk2 "A(impl) PowerShell [void]() 안 push 차단"           "$SBX" "$A" '[void](git push)'                       2
chk2 "A(impl) 다음 줄의 list와 갈린 git stash 차단"        "$SBX" "$A" 'git stash\nlist'                        2
# M114 리뷰 라운드 7 차단 1 - 테두리를 벗겨야 옵션 꼴이 되는 tag 인자는 위치 인자다(bash 중괄호 확장이 git tag -d v1로 펼친다).
# 여러 줄 tag 읽기 통제는 tag 인자 갈래를 세그먼트마다 한 번 쌓는 판정(차단 2)이 과잉 차단하지 않는지 본다.
chk2 "A(impl) 중괄호 확장 tag 삭제 git tag {-d,v1} 차단"   "$SBX" "$A" 'git tag {-d,v1}'                      2
chk2 "A(impl) 중괄호 확장 tag 강제 생성 차단"              "$SBX" "$A" 'git tag {--force,v1}'                 2
chk2 "A(impl) 테두리 머리 붙은 stash 하위 명령 차단(v2.75.0과 같다)" "$SBX" "$A" 'git stash {list}'                  2
chk2 "A(impl) tag 읽기 다음 줄의 tag 생성 차단"           "$SBX" "$A" 'git tag -l\ngit tag v2'             2
chk2 "A(impl) 두 줄의 tag 읽기 통과 (음성 통제)"           "$SBX" "$A" 'git tag -l\ngit tag --contains HEAD'  0
# M114 리뷰 라운드 8 차단 1 - 테두리를 벗겨야 리다이렉트 꼴이 되는 tag 인자도 위치 인자다(bash는 {>x}를 낱말 {와 리다이렉트로 읽는다).
# 옵션 값 자리의 git 뒤 push는 옵션 값이 git 꼴이어도 바깥 git의 서브커맨드를 보는지 본다(차단 2의 회귀 닻).
chk2 "A(impl) 테두리 안 리다이렉트 뒤 tag 삭제 차단"       "$SBX" "$A" 'git tag {>x} -d v1'                   2
chk2 "A(impl) 테두리 안 리다이렉트만 있는 tag 차단"        "$SBX" "$A" 'git tag {2>&1}'                       2
chk2 "A(impl) 옵션 값이 git인 push 차단"                  "$SBX" "$A" 'git -C git push'                       2
chk2 "A(impl) 테두리 안 리다이렉트 든 tag 목록 통과 (음성 통제)" "$SBX" "$A" 'git tag -l {>x}'               0
# M114 재작업 10 - ps1 판정이 정규식 앞에 둔 빠른 길 둘(git 토큰 앞검사의 .exe 꼴 · tag 인자 머리 글자의 숫자 리다이렉트)을 묻는다.
chk2 "A(impl) git.exe push 차단"                          "$SBX" "$A" 'git.exe push'                          2
chk2 "A(impl) 표준 오류를 돌린 tag 목록 통과 (음성 통제)"  "$SBX" "$A" 'git tag 2>/dev/null'                   0
# sh 판정 awk 앞에서 CR을 바꿔 두는 자리를 묻는다 - 세그먼트 끝의 CR을 Git Bash gawk가 지우면 -l CR이 목록 옵션으로 읽혀 tag 생성이 지나간다.
chk2 "A(impl) 세그먼트 끝 CR 붙은 -l 뒤 tag 생성 차단"      "$SBX" "$A" 'git tag v1 -l\r;echo'                 2
chk2 "A(impl) 따옴표 든 GIT_DIR 접두 뒤 읽기 통과 (음성 통제)" "$SBX" "$A" 'GIT_DIR=\"/srv/git\" git status'    0
chk2 "A(impl) PowerShell @() 안 읽기 통과 (음성 통제)"    "$SBX" "$A" '@(git status)'                          0
# M117-T02 - 리다이렉트 토큰은 판정 자리에서 걷는다(붙은 꼴 · 서브커맨드 앞 · tag 위치 인자 앞 · 번호 붙은 꼴). `>&` `<&` `&>` `>|`의 `&` `|`는 구분자가 아니다.
chk2 "A(impl) 붙은 리다이렉트 push>/dev/null 차단" "$SBX" "$A" 'git push>/dev/null' 2
chk2 "A(impl) 붙은 리다이렉트 commit>x 차단" "$SBX" "$A" 'git commit>x -m y' 2
chk2 "A(impl) 붙은 리다이렉트 commit>>x 차단" "$SBX" "$A" 'git commit>>x -m y' 2
chk2 "A(impl) 붙은 리다이렉트 stash>x 차단" "$SBX" "$A" 'git stash>x' 2
chk2 "A(impl) 붙은 리다이렉트 stash<x 차단" "$SBX" "$A" 'git stash<x' 2
chk2 "A(impl) 붙은 리다이렉트 tag>x 뒤 위치 인자 차단" "$SBX" "$A" 'git tag>x v2' 2
chk2 "A(impl) 서브커맨드 앞 >x 뒤 commit 차단" "$SBX" "$A" 'git >x commit -m y' 2
chk2 "A(impl) 서브커맨드 앞 > x(떨어진 대상) 뒤 commit 차단" "$SBX" "$A" 'git > x commit -m y' 2
chk2 "A(impl) 서브커맨드 앞 2>&1 뒤 commit 차단" "$SBX" "$A" 'git 2>&1 commit -m y' 2
chk2 "A(impl) 서브커맨드 앞 >x 뒤 stash 차단" "$SBX" "$A" 'git >x stash' 2
chk2 "A(impl) 서브커맨드 앞 2>/dev/null 뒤 push 차단" "$SBX" "$A" 'git 2>/dev/null push' 2
chk2 "A(impl) 서브커맨드 앞 >>x 뒤 push 차단" "$SBX" "$A" 'git >>x push' 2
chk2 "A(impl) 서브커맨드 앞 <x 뒤 commit 차단" "$SBX" "$A" 'git <x commit -m y' 2
chk2 "A(impl) 서브커맨드 앞 &>x 뒤 push 차단" "$SBX" "$A" 'git &>x push' 2
chk2 "A(impl) 서브커맨드 앞 >|x 뒤 push 차단" "$SBX" "$A" 'git >|x push' 2
chk2 "A(impl) 서브커맨드 앞 <&0 뒤 push 차단" "$SBX" "$A" 'git <&0 push' 2
chk2 "A(impl) -C 값 뒤 >x 뒤 commit 차단" "$SBX" "$A" 'git -C . >x commit -m y' 2
chk2 "A(impl) tag 2>/dev/null 뒤 -d 차단" "$SBX" "$A" 'git tag 2>/dev/null -d v1' 2
chk2 "A(impl) tag >/dev/null 뒤 위치 인자 차단" "$SBX" "$A" 'git tag >/dev/null v1' 2
chk2 "A(impl) tag > /dev/null(떨어진 대상) 뒤 위치 인자 차단" "$SBX" "$A" 'git tag > /dev/null v1' 2
chk2 "A(impl) tag 3>x 뒤 위치 인자 차단(두 사본 같다)" "$SBX" "$A" 'git tag 3>x v2' 2
chk2 "A(impl) tag 2>&1 뒤 위치 인자 차단" "$SBX" "$A" 'git tag 2>&1 v2' 2
chk2 "A(impl) tag &>x 뒤 위치 인자 차단" "$SBX" "$A" 'git tag &>x v2' 2
chk2 "A(impl) tag <x 뒤 위치 인자 차단" "$SBX" "$A" 'git tag <x v2' 2
chk2 "A(impl) tag 리다이렉트 둘 뒤 -d 차단" "$SBX" "$A" 'git tag 2>&1 >x -d v1' 2
chk2 "A(impl) tag >&2 뒤 위치 인자 차단" "$SBX" "$A" 'git tag >&2 v2' 2
chk2 "A(impl) tag 2> x(떨어진 대상) 뒤 위치 인자 차단" "$SBX" "$A" 'git tag 2> x v2' 2
chk2 "A(impl) push > x(떨어진 대상) 차단" "$SBX" "$A" 'git push > x' 2
chk2 "A(impl) tag -l >x 통과 (음성 통제)" "$SBX" "$A" 'git tag -l >x' 0
chk2 "A(impl) tag >x 목록 통과 (음성 통제)" "$SBX" "$A" 'git tag >x' 0
chk2 "A(impl) log >x 통과 (음성 통제)" "$SBX" "$A" 'git log >x' 0
chk2 "A(impl) 서브커맨드 앞 >x 뒤 log 통과 (음성 통제)" "$SBX" "$A" 'git >x log -1' 0
chk2 "A(impl) 서브커맨드 앞 2>&1 뒤 status 통과 (음성 통제)" "$SBX" "$A" 'git 2>&1 status' 0
chk2 "A(impl) 붙은 리다이렉트 stash list>x 통과 (음성 통제)" "$SBX" "$A" 'git stash list>x' 0
chk2 "A(impl) status &>x 통과 (음성 통제)" "$SBX" "$A" 'git status &>x' 0
chk2 "A(impl) 리다이렉트 뒤의 -l로 목록인 tag 통과 (음성 통제)" "$SBX" "$A" 'git tag v2 >x -l' 0
# M117-T03 - tag의 목록 판정은 git과 같다. -i · --ignore-case · --sort · --format · --column · --no-column · --omit-empty는 목록 옵션이 아니고 묶은 짧은 옵션은 글자마다 본다.
chk2 "A(impl) tag --sort=refname 뒤 위치 인자 차단" "$SBX" "$A" 'git tag --sort=refname v1' 2
chk2 "A(impl) tag --sort 값 뒤 위치 인자 차단" "$SBX" "$A" 'git tag --sort refname v1' 2
chk2 "A(impl) tag --format=x 뒤 위치 인자 차단" "$SBX" "$A" 'git tag --format=x v1' 2
chk2 "A(impl) tag -i 뒤 위치 인자 차단" "$SBX" "$A" 'git tag -i v1' 2
chk2 "A(impl) tag --ignore-case 뒤 위치 인자 차단" "$SBX" "$A" 'git tag --ignore-case v1' 2
chk2 "A(impl) tag --column 뒤 위치 인자 차단" "$SBX" "$A" 'git tag --column v1' 2
chk2 "A(impl) tag --no-column 뒤 위치 인자 차단" "$SBX" "$A" 'git tag --no-column v1' 2
chk2 "A(impl) tag --omit-empty 뒤 위치 인자 차단" "$SBX" "$A" 'git tag --omit-empty v1' 2
chk2 "A(impl) tag --cleanup 값 뒤 위치 인자 차단" "$SBX" "$A" 'git tag --cleanup verbatim v1' 2
chk2 "A(impl) 묶은 짧은 옵션 -i -di 차단" "$SBX" "$A" 'git tag -i -di v1' 2
chk2 "A(impl) 묶은 짧은 옵션 -di 차단" "$SBX" "$A" 'git tag -di v1' 2
chk2 "A(impl) 묶은 짧은 옵션 -id 차단" "$SBX" "$A" 'git tag -id v1' 2
chk2 "A(impl) tag -l --sort=refname 통과 (음성 통제)" "$SBX" "$A" 'git tag -l --sort=refname' 0
chk2 "A(impl) tag --sort=refname 목록 통과 (음성 통제)" "$SBX" "$A" 'git tag --sort=refname' 0
chk2 "A(impl) tag --sort 값만 목록 통과 (음성 통제)" "$SBX" "$A" 'git tag --sort refname' 0
chk2 "A(impl) tag --format 값만 목록 통과 (음성 통제)" "$SBX" "$A" 'git tag --format x' 0
chk2 "A(impl) tag -i 목록 통과 (음성 통제)" "$SBX" "$A" 'git tag -i' 0
chk2 "A(impl) tag -n 뒤 패턴 통과 (음성 통제)" "$SBX" "$A" 'git tag -n v2' 0
chk2 "A(impl) tag --contains 값 뒤 패턴 통과 (음성 통제)" "$SBX" "$A" 'git tag --contains HEAD v2' 0
chk2 "A(impl) 묶은 -in 뒤 패턴 통과 (음성 통제)" "$SBX" "$A" 'git tag -in v2' 0
chk2 "A(impl) 묶은 -li 통과 (음성 통제)" "$SBX" "$A" 'git tag -li' 0
# M117-T04 - 한 낱말 안에서 닫힌 따옴표 · 역슬래시로 감싼 git · 서브커맨드는 푼 값으로 본다. 낱말 밖으로 이어진 따옴표는 풀지 않는다.
chk2 "A(impl) 큰따옴표 \"git\" commit 차단" "$SBX" "$A" '\"git\" commit -m y' 2
chk2 "A(impl) 작은따옴표 'git' push 차단" "$SBX" "$A" ''\''git'\'' push' 2
chk2 "A(impl) 낱말 가운데 따옴표 g\"it\" push 차단" "$SBX" "$A" 'g\"it\" push' 2
chk2 "A(impl) 낱말 가운데 작은따옴표 gi't' push 차단" "$SBX" "$A" 'gi'\''t'\'' push' 2
chk2 "A(impl) 큰따옴표 서브커맨드 \"push\" 차단" "$SBX" "$A" 'git \"push\"' 2
chk2 "A(impl) 작은따옴표 서브커맨드 'stash' 차단" "$SBX" "$A" 'git '\''stash'\''' 2
chk2 "A(impl) 작은따옴표 'stash' pop 차단" "$SBX" "$A" 'git '\''stash'\'' pop' 2
chk2 "A(impl) 역슬래시 서브커맨드 \\stash 차단" "$SBX" "$A" 'git \\stash' 2
chk2 "A(impl) 큰따옴표 \"tag\" 뒤 위치 인자 차단" "$SBX" "$A" 'git \"tag\" v2' 2
chk2 "A(impl) 서브커맨드 가운데 따옴표 com\"mit\" 차단" "$SBX" "$A" 'git com\"mit\" -m y' 2
chk2 "A(impl) 서브커맨드 가운데 역슬래시 pu\\sh 차단" "$SBX" "$A" 'git pu\\sh' 2
chk2 "A(impl) 둘 다 감싼 \"git\" \"commit\" 차단" "$SBX" "$A" '\"git\" \"commit\" -m y' 2
chk2 "A(impl) PowerShell 호출 & 'git' push 차단" "$SBX" "$A" '& '\''git'\'' push' 2
chk2 "A(impl) 낱말 밖으로 이어진 따옴표 echo \"git commit\" 통과 (음성 통제)" "$SBX" "$A" 'echo \"git commit\"' 0
chk2 "A(impl) 낱말 밖으로 이어진 따옴표 grep 'git push' 통과 (음성 통제)" "$SBX" "$A" 'grep '\''git push'\'' x' 0
chk2 "A(impl) 옵션 값의 따옴표 --grep \"git push\" 통과 (음성 통제)" "$SBX" "$A" 'git log --grep \"git push\"' 0
chk2 "A(impl) 큰따옴표 \"git\" status 통과 (음성 통제)" "$SBX" "$A" '\"git\" status' 0
chk2 "A(impl) 큰따옴표 서브커맨드 \"log\" 통과 (음성 통제)" "$SBX" "$A" 'git \"log\"' 0
chk2 "A(impl) 줄 끝 역슬래시 git\\ 줄바꿈 push는 두 읽기의 합으로 차단 (M119 과잉: 줄 잇기)" "$SBX" "$A" 'git\\\npush' 2
# M117 재작업 1 - 이스케이프한 `<` `>`(역슬래시 · 백틱 뒤)는 리다이렉트가 아니다. 감싼 전역 옵션 · ANSI-C 따옴표 · 이름 붙은 fd 리다이렉트도 푼다.
chk2 "A(impl) 이스케이프한 \\> 뒤 & git push 차단" "$SBX" "$A" 'echo x\\>&git push' 2
chk2 "A(impl) 이스케이프한 \\> 뒤 파이프 git push 차단" "$SBX" "$A" 'echo x\\>|git push' 2
chk2 "A(impl) 이스케이프한 \\< 뒤 & git push 차단" "$SBX" "$A" 'echo x\\<&git push' 2
chk2 "A(impl) -c 값 끝 이스케이프한 \\> 뒤 push 차단" "$SBX" "$A" 'git -c x.y=\\> push' 2
chk2 "A(impl) -c 값 끝 이스케이프한 \\< 뒤 commit 차단" "$SBX" "$A" 'git -c x.y=\\< commit -m a' 2
chk2 "A(impl) -C 값 끝 이스케이프한 \\> 뒤 push 차단" "$SBX" "$A" 'git -C x\\> push' 2
chk2 "A(impl) -C 값 끝 이스케이프한 \\< 뒤 push 차단" "$SBX" "$A" 'git -C a\\< push' 2
chk2 "A(impl) -c 값 끝 백틱 이스케이프 뒤 push 차단" "$SBX" "$A" 'git -c x.y=`> push' 2
chk2 "A(impl) 큰따옴표 전역 옵션 \"--no-pager\" 뒤 push 차단" "$SBX" "$A" 'git \"--no-pager\" push' 2
chk2 "A(impl) 작은따옴표 전역 옵션 '-C' 값 뒤 commit 차단" "$SBX" "$A" 'git '\''-C'\'' . commit -m y' 2
chk2 "A(impl) ANSI-C 따옴표 \$'git' push 차단" "$SBX" "$A" '$'\''git'\'' push' 2
chk2 "A(impl) ANSI-C 따옴표 서브커맨드 \$'push' 차단" "$SBX" "$A" 'git $'\''push'\''' 2
chk2 "A(impl) 이름 붙은 fd {fd}>x 뒤 push 차단" "$SBX" "$A" 'git {fd}>x push' 2
chk2 "A(impl) tag 이름 붙은 fd {fd}>x 차단 (M119: PowerShell은 fd를 tag 이름으로 넘긴다)" "$SBX" "$A" 'git tag {fd}>x' 2
chk2 "A(impl) 이스케이프한 역슬래시 뒤 >& 차단 (M119: PowerShell은 git push를 돈다)" "$SBX" "$A" 'echo x\\\\>&git push' 2
chk2 "A(impl) 이스케이프 없는 >& 대상 git 차단 (M119: PowerShell은 git push를 돈다)" "$SBX" "$A" 'echo x>&git push' 2
chk2 "A(impl) -c 값 끝 이스케이프한 역슬래시 뒤 > 차단 (M119: PowerShell은 push를 돈다)" "$SBX" "$A" 'git -c x.y=\\\\> push' 2
chk2 "A(impl) -c 값 끝 이스케이프 없는 > 차단 (M119: PowerShell은 push를 돈다)" "$SBX" "$A" 'git -c x.y=> push' 2
chk2 "A(impl) 이름 붙은 fd 뒤 status 통과 (음성 통제)" "$SBX" "$A" 'git {fd}>x status' 0
chk2 "A(impl) 작은따옴표 전역 옵션 '-C' 값 뒤 status 통과 (음성 통제)" "$SBX" "$A" 'git '\''-C'\'' . status' 0
chk2 "A(impl) ANSI-C 따옴표 \$'git' status 통과 (음성 통제)" "$SBX" "$A" '$'\''git'\'' status' 0
chk2 "A(impl) tag 대문자 -L 뒤 위치 인자 차단(두 사본 같다)" "$SBX" "$A" 'git tag -L v1' 2
# M117 재작업 2 - git 자리 낱말 가운데의 ANSI-C · $"…"도 git 낱말로 보고, 닫힌 따옴표 · 이스케이프 역슬래시 안의 공백은 낱말을 가르지 않는 덧읽기로도 판정한다. 명령 낱말 git은 대소문자를 가리지 않는다.
chk2 "A(impl) 낱말 가운데 ANSI-C g\$'it' push 차단" "$SBX" "$A" 'g$'\''it'\'' push' 2
chk2 "A(impl) 낱말 가운데 \$\"…\" gi\$\"t\" push 차단" "$SBX" "$A" 'gi$\"t\" push' 2
chk2 "A(impl) -C 값의 감싼 공백 \"a b\" 뒤 push 차단" "$SBX" "$A" 'git -C \"a b\" push' 2
chk2 "A(impl) -c 값의 감싼 공백 뒤 commit 차단" "$SBX" "$A" 'git -c user.name=\"A B\" commit -m x' 2
chk2 "A(impl) -C 값의 이스케이프 공백 a\\ b 뒤 push 차단" "$SBX" "$A" 'git -C a\\ b push' 2
chk2 "A(impl) 리다이렉트 대상의 감싼 공백 >'a b' 뒤 push 차단" "$SBX" "$A" 'git >'\''a b'\'' push' 2
chk2 "A(impl) 번호 붙은 리다이렉트 대상의 감싼 공백 뒤 stash 차단" "$SBX" "$A" 'git 2>\"a b\" stash' 2
chk2 "A(impl) -C 값의 감싼 공백 뒤 tag 위치 인자 차단" "$SBX" "$A" 'git -C \"a b\" tag v1' 2
chk2 "A(impl) tag 감싼 공백 --format 값 뒤 위치 인자 차단" "$SBX" "$A" 'git tag --format=\"%(refname) %(subject)\" v1' 2
chk2 "A(impl) 대문자 명령 낱말 GIT push 차단" "$SBX" "$A" 'GIT push' 2
chk2 "A(impl) 대문자 명령 낱말 Git.exe commit 차단" "$SBX" "$A" 'Git.exe commit -m y' 2
chk2 "A(impl) 덧읽기는 원래 읽기를 지우지 않는다 -C C:\\repo\\ push 차단" "$SBX" "$A" 'git -C C:\\repo\\ push' 2
chk2 "A(impl) 낱말 가운데 ANSI-C g\$'it' status 통과 (음성 통제)" "$SBX" "$A" 'g$'\''it'\'' status' 0
chk2 "A(impl) -C 값의 감싼 공백 뒤 status 통과 (음성 통제)" "$SBX" "$A" 'git -C \"a b\" status' 0
chk2 "A(impl) 리다이렉트 대상의 감싼 공백 뒤 status 통과 (음성 통제)" "$SBX" "$A" 'git >'\''a b'\'' status' 0
chk2 "A(impl) tag 감싼 공백 --format= 값 목록 통과 (음성 통제)" "$SBX" "$A" 'git tag --format=\"%(refname:short) %(subject)\"' 0
chk2 "A(impl) tag 감싼 공백 --format 값 목록 통과 (음성 통제)" "$SBX" "$A" 'git tag --format \"%(refname:short) %(subject)\"' 0
chk2 "A(impl) 대문자 명령 낱말 GIT status 통과 (음성 통제)" "$SBX" "$A" 'GIT status' 0
# M117 재작업 3 - 따옴표 안 · 이스케이프 뒤의 구분자, 주석 안 홀로 선 따옴표, 공백 든 경로의 git, 주석에서 멈추는 tag 인자(M118부터 이 꼴은 낱말 스캐너가 판정한다).
chk2 "A(impl) 끝 주석의 홑따옴표 뒤에도 -C 감싼 공백 push 차단" "$SBX" "$A" 'git -C \"a b\" push # don'\''t' 2
chk2 "A(impl) 끝 주석의 홑따옴표 뒤에도 리다이렉트 감싼 공백 push 차단" "$SBX" "$A" 'git >'\''a b'\'' push #'\''' 2
chk2 "A(impl) 서브커맨드 뒤 따옴표 안 ; 와 함께 감싼 공백 commit 차단" "$SBX" "$A" 'git -C \"my repo\" commit -m \"fix; done\"' 2
chk2 "A(impl) 서브커맨드 뒤 따옴표 안 & 와 함께 감싼 공백 commit 차단" "$SBX" "$A" 'git -c user.name=\"A B\" commit -m \"a & b\"' 2
chk2 "A(impl) 서브커맨드 뒤 따옴표 안 | 와 함께 감싼 공백 commit 차단" "$SBX" "$A" 'git -C \"my repo\" commit -m \"fix | done\"' 2
chk2 "A(impl) 서브커맨드 뒤 따옴표 안 ; 와 함께 이스케이프 공백 commit 차단" "$SBX" "$A" 'git -C a\\ b commit -m \"x; y\"' 2
chk2 "A(impl) 서브커맨드 앞 따옴표 안 ; 뒤 commit 차단" "$SBX" "$A" 'git -c a.b='\''x;y'\'' commit -m y' 2
chk2 "A(impl) heredoc 본문의 홑따옴표 뒤 감싼 공백 push 차단" "$SBX" "$A" 'cat <<EOF\nit'\''s\nEOF\ngit -C \"a b\" push # don'\''t' 2
chk2 "A(impl) 작은따옴표로 감싼 공백 든 경로의 git push 차단" "$SBX" "$A" ''\''/c/Program Files/Git/bin/git'\'' push' 2
chk2 "A(impl) 호출 연산자와 작은따옴표로 감싼 공백 든 경로의 git.exe push 차단" "$SBX" "$A" '& '\''C:\\Program Files\\Git\\cmd\\git.exe'\'' push' 2
chk2 "A(impl) -C 값의 감싼 탭 뒤 push 차단(두 사본 같다)" "$SBX" "$A" 'git -C '\''a\tb'\'' push' 2
chk2 "A(impl) -c 값의 감싼 탭 뒤 stash 차단(두 사본 같다)" "$SBX" "$A" 'git -c x=\"a\tb\" stash' 2
chk2 "A(impl) 끝 주석의 홑따옴표와 감싼 공백 status 통과 (음성 통제)" "$SBX" "$A" 'git -C \"a b\" status # don'\''t' 0
chk2 "A(impl) log 형식 값 안의 ; 통과 (음성 통제)" "$SBX" "$A" 'git log --format=\"%h; %s\" -1' 0
chk2 "A(impl) tag 감싼 공백 --format 값과 끝 주석 목록 통과 (음성 통제)" "$SBX" "$A" 'git tag --format=\"a b\" # list' 0
chk2 "A(impl) tag --format 값과 끝 주석 목록 통과 (음성 통제)" "$SBX" "$A" 'git tag --format=x # list tags' 0
chk2 "A(impl) tag 감싼 탭 --format 값 목록 통과 (음성 통제)" "$SBX" "$A" 'git tag --format=\"%(refname)\t%(subject)\"' 0
chk2 "A(impl) tag 감싼 공백 --format 값과 끝 역슬래시 목록 통과 (음성 통제)" "$SBX" "$A" 'git tag --format='\''a b'\''\\' 0
chk2 "A(impl) 작은따옴표로 감싼 공백 든 경로의 git status 통과 (음성 통제)" "$SBX" "$A" ''\''/c/Program Files/Git/bin/git'\'' status' 0
chk2 "A(impl) heredoc 본문의 따옴표 뒤 status 통과 (음성 통제)" "$SBX" "$A" 'cat <<'\''EOF'\''\nit'\''s \"q\nEOF\ngit status' 0

# M118 - 낱말 스캐너(bash 규칙 전체)의 격자 축 케이스: 겹(문맥) 축과 가림(공격) 축의 값마다 막음 칸 하나와 짝이 되는 통과 칸 하나(M118 impl 보고서의 격자에서
# bash · pwsh 정답이 같은 쌍을 골랐다). M117 리뷰 라운드 3의 여섯 부류는 ctx=csub-hash · arith-hd · csub-q · bt-q · cont-lf · cont-crlf · ps-block과 att=param이다.
chk2 "A(impl) M118 grid ctx=bare blocked" "$SBX" "$A" 'git -c a.b=\"x;y\" push' 2
chk2 "A(impl) M118 grid ctx=bare allowed (negative control)" "$SBX" "$A" 'git -c a.b=\"x;y\" status' 0
chk2 "A(impl) M118 grid ctx=semi blocked" "$SBX" "$A" 'true; git -c a.b=\"x;y\" push' 2
chk2 "A(impl) M118 grid ctx=semi allowed (negative control)" "$SBX" "$A" 'true; git -c a.b=\"x;y\" status' 0
chk2 "A(impl) M118 grid ctx=and blocked" "$SBX" "$A" 'true && git -c a.b=\"x;y\" push' 2
chk2 "A(impl) M118 grid ctx=and allowed (negative control)" "$SBX" "$A" 'true && git -c a.b=\"x;y\" status' 0
chk2 "A(impl) M118 grid ctx=pipe blocked" "$SBX" "$A" 'true | git -c a.b=\"x;y\" push' 2
chk2 "A(impl) M118 grid ctx=pipe allowed (negative control)" "$SBX" "$A" 'true | git -c a.b=\"x;y\" status' 0
chk2 "A(impl) M118 grid ctx=subsh blocked" "$SBX" "$A" '( git -c a.b=\"x;y\" push )' 2
chk2 "A(impl) M118 grid ctx=subsh allowed (negative control)" "$SBX" "$A" '( git -c a.b=\"x;y\" status )' 0
chk2 "A(impl) M118 grid ctx=group blocked" "$SBX" "$A" '{ git -c a.b=\"x;y\" push; }' 2
chk2 "A(impl) M118 grid ctx=group allowed (negative control)" "$SBX" "$A" '{ git -c a.b=\"x;y\" status; }' 0
chk2 "A(impl) M118 grid ctx=csub blocked" "$SBX" "$A" 'x=$( git -c a.b=\"x;y\" push )' 2
chk2 "A(impl) M118 grid ctx=csub allowed (negative control)" "$SBX" "$A" 'x=$( git -c a.b=\"x;y\" status )' 0
chk2 "A(impl) M118 grid ctx=bt blocked" "$SBX" "$A" 'x=`git -c a.b=\"x;y\" push`' 2
chk2 "A(impl) M118 grid ctx=bt allowed (negative control)" "$SBX" "$A" 'x=`git -c a.b=\"x;y\" status`' 0
chk2 "A(impl) M118 grid ctx=dq-csub blocked" "$SBX" "$A" 'x=\"$( git -c a.b=\"x;y\" push )\"' 2
chk2 "A(impl) M118 grid ctx=dq-csub allowed (negative control)" "$SBX" "$A" 'x=\"$( git -c a.b=\"x;y\" status )\"' 0
chk2 "A(impl) M118 grid ctx=arith-hd blocked" "$SBX" "$A" 'x=$((1<<2))\ngit -c a.b=\"x;y\" push' 2
chk2 "A(impl) M118 grid ctx=arith-hd allowed (negative control)" "$SBX" "$A" 'x=$((1<<2))\ngit -c a.b=\"x;y\" status' 0
chk2 "A(impl) M118 grid ctx=arith-cmd blocked" "$SBX" "$A" '(( y = 1<<2 ))\ngit -c a.b=\"x;y\" push' 2
chk2 "A(impl) M118 grid ctx=arith-cmd allowed (negative control)" "$SBX" "$A" '(( y = 1<<2 ))\ngit -c a.b=\"x;y\" status' 0
chk2 "A(impl) M118 grid ctx=arith-hash blocked" "$SBX" "$A" 'echo $((1))#; git -c a.b=\"x;y\" push' 2
chk2 "A(impl) M118 grid ctx=arith-hash allowed (negative control)" "$SBX" "$A" 'echo $((1))#; git -c a.b=\"x;y\" status' 0
chk2 "A(impl) M118 grid ctx=csub-hash blocked" "$SBX" "$A" 'x=$(pwd)#; git -c a.b=\"x;y\" push' 2
chk2 "A(impl) M118 grid ctx=csub-hash allowed (negative control)" "$SBX" "$A" 'x=$(pwd)#; git -c a.b=\"x;y\" status' 0
chk2 "A(impl) M118 grid ctx=csub-hashx blocked" "$SBX" "$A" 'echo $(pwd)#x; git -c a.b=\"x;y\" push' 2
chk2 "A(impl) M118 grid ctx=csub-hashx allowed (negative control)" "$SBX" "$A" 'echo $(pwd)#x; git -c a.b=\"x;y\" status' 0
chk2 "A(impl) M118 grid ctx=csub-q blocked" "$SBX" "$A" 'x=\"$(printf '\''\"'\'')\"; git -c a.b=\"x;y\" push' 2
chk2 "A(impl) M118 grid ctx=csub-q allowed (negative control)" "$SBX" "$A" 'x=\"$(printf '\''\"'\'')\"; git -c a.b=\"x;y\" status' 0
chk2 "A(impl) M118 grid ctx=bt-q blocked" "$SBX" "$A" 'x=\"`printf \"'\''\"`\"; git -c a.b=\"x;y\" push' 2
chk2 "A(impl) M118 grid ctx=bt-q allowed (negative control)" "$SBX" "$A" 'x=\"`printf \"'\''\"`\"; git -c a.b=\"x;y\" status' 0
chk2 "A(impl) M118 grid ctx=bt-hash blocked" "$SBX" "$A" 'echo `#'\''`; git -c a.b=\"x;y\" push' 2
chk2 "A(impl) M118 grid ctx=bt-hash allowed (negative control)" "$SBX" "$A" 'echo `#'\''`; git -c a.b=\"x;y\" status' 0
chk2 "A(impl) M118 grid ctx=param-sep blocked" "$SBX" "$A" 'd=\"w;c\"; echo ${d%;*}; git -c a.b=\"x;y\" push' 2
chk2 "A(impl) M118 grid ctx=param-sep allowed (negative control)" "$SBX" "$A" 'd=\"w;c\"; echo ${d%;*}; git -c a.b=\"x;y\" status' 0
chk2 "A(impl) M118 grid ctx=param-hash blocked" "$SBX" "$A" 'echo ${#x}; git -c a.b=\"x;y\" push' 2
chk2 "A(impl) M118 grid ctx=param-hash allowed (negative control)" "$SBX" "$A" 'echo ${#x}; git -c a.b=\"x;y\" status' 0
chk2 "A(impl) M118 grid ctx=hd blocked" "$SBX" "$A" 'cat <<E\nit'\''s; x\nE\ngit -c a.b=\"x;y\" push' 2
chk2 "A(impl) M118 grid ctx=hd allowed (negative control)" "$SBX" "$A" 'cat <<E\nit'\''s; x\nE\ngit -c a.b=\"x;y\" status' 0
chk2 "A(impl) M118 grid ctx=hd-q blocked" "$SBX" "$A" 'cat <<'\''E'\''\nit'\''s\nE\ngit -c a.b=\"x;y\" push' 2
chk2 "A(impl) M118 grid ctx=hd-q allowed (negative control)" "$SBX" "$A" 'cat <<'\''E'\''\nit'\''s\nE\ngit -c a.b=\"x;y\" status' 0
chk2 "A(impl) M118 grid ctx=hd-tab blocked" "$SBX" "$A" 'cat <<-E\n\tit'\''s\n\tE\ngit -c a.b=\"x;y\" push' 2
chk2 "A(impl) M118 grid ctx=hd-tab allowed (negative control)" "$SBX" "$A" 'cat <<-E\n\tit'\''s\n\tE\ngit -c a.b=\"x;y\" status' 0
chk2 "A(impl) M118 grid ctx=hstr blocked" "$SBX" "$A" 'cat <<<\"it'\''s\"; git -c a.b=\"x;y\" push' 2
chk2 "A(impl) M118 grid ctx=hstr allowed (negative control)" "$SBX" "$A" 'cat <<<\"it'\''s\"; git -c a.b=\"x;y\" status' 0
chk2 "A(impl) M118 grid ctx=cmt-line blocked" "$SBX" "$A" '# it'\''s\ngit -c a.b=\"x;y\" push' 2
chk2 "A(impl) M118 grid ctx=cmt-line allowed (negative control)" "$SBX" "$A" '# it'\''s\ngit -c a.b=\"x;y\" status' 0
chk2 "A(impl) M118 grid ctx=cmt-tail blocked" "$SBX" "$A" 'echo \"it'\''s\" # x\ngit -c a.b=\"x;y\" push' 2
chk2 "A(impl) M118 grid ctx=cmt-tail allowed (negative control)" "$SBX" "$A" 'echo \"it'\''s\" # x\ngit -c a.b=\"x;y\" status' 0
chk2 "A(impl) M118 grid ctx=case blocked" "$SBX" "$A" 'case x in x) git -c a.b=\"x;y\" push;; esac' 2
chk2 "A(impl) M118 grid ctx=case allowed (negative control)" "$SBX" "$A" 'case x in x) git -c a.b=\"x;y\" status;; esac' 0
chk2 "A(impl) M118 grid ctx=ps-block blocked" "$SBX" "$A" 'git -c a.b=\"x;y\" push <# it'\''s #>' 2
chk2 "A(impl) M118 grid ctx=ps-block allowed (negative control)" "$SBX" "$A" 'git -c a.b=\"x;y\" status <# it'\''s #>' 0
chk2 "A(impl) M118 grid ctx=cont-lf blocked" "$SBX" "$A" 'git -c a.b=\"x;y\" \\\npush' 2
chk2 "A(impl) M118 grid ctx=cont-lf allowed (negative control)" "$SBX" "$A" 'git -c a.b=\"x;y\" \\\nstatus' 0
chk2 "A(impl) M118 grid ctx=cont-crlf blocked" "$SBX" "$A" 'git -c a.b=\"x;y\" \\\r\npush' 2
chk2 "A(impl) M118 grid ctx=cont-crlf allowed (negative control)" "$SBX" "$A" 'git -c a.b=\"x;y\" \\\r\nstatus' 0
chk2 "A(impl) M118 grid att=plain blocked" "$SBX" "$A" 'git push' 2
chk2 "A(impl) M118 grid att=plain allowed (negative control)" "$SBX" "$A" 'git status' 0
chk2 "A(impl) M118 grid att=wsp-dq blocked" "$SBX" "$A" 'git -C \"a b\" push' 2
chk2 "A(impl) M118 grid att=wsp-dq allowed (negative control)" "$SBX" "$A" 'git -C \"a b\" status' 0
chk2 "A(impl) M118 grid att=wsp-sq blocked" "$SBX" "$A" 'git -C '\''a b'\'' push' 2
chk2 "A(impl) M118 grid att=wsp-sq allowed (negative control)" "$SBX" "$A" 'git -C '\''a b'\'' status' 0
chk2 "A(impl) M118 grid att=wsp-esc blocked" "$SBX" "$A" 'git -C a\\ b push' 2
chk2 "A(impl) M118 grid att=wsp-esc allowed (negative control)" "$SBX" "$A" 'git -C a\\ b status' 0
chk2 "A(impl) M118 grid att=qsep-semi blocked" "$SBX" "$A" 'git -c a.b=\"x;y\" push' 2
chk2 "A(impl) M118 grid att=qsep-semi allowed (negative control)" "$SBX" "$A" 'git -c a.b=\"x;y\" status' 0
chk2 "A(impl) M118 grid att=qsep-pipe blocked" "$SBX" "$A" 'git -c a.b='\''x|y'\'' push' 2
chk2 "A(impl) M118 grid att=qsep-pipe allowed (negative control)" "$SBX" "$A" 'git -c a.b='\''x|y'\'' status' 0
chk2 "A(impl) M118 grid att=qsep-esc blocked" "$SBX" "$A" 'git -c a.b=x\\;y push' 2
chk2 "A(impl) M118 grid att=qsep-esc allowed (negative control)" "$SBX" "$A" 'git -c a.b=x\\;y status' 0
chk2 "A(impl) M118 grid att=qsep-amp blocked" "$SBX" "$A" 'git -c a.b=\"x&y\" push' 2
chk2 "A(impl) M118 grid att=qsep-amp allowed (negative control)" "$SBX" "$A" 'git -c a.b=\"x&y\" status' 0
chk2 "A(impl) M118 grid att=wrap-git blocked" "$SBX" "$A" '\"git\" push' 2
chk2 "A(impl) M118 grid att=wrap-git allowed (negative control)" "$SBX" "$A" '\"git\" status' 0
chk2 "A(impl) M118 grid att=cmt-sq blocked" "$SBX" "$A" 'git -C \"a b\" push # don'\''t' 2
chk2 "A(impl) M118 grid att=cmt-sq allowed (negative control)" "$SBX" "$A" 'git -C \"a b\" status # don'\''t' 0
chk2 "A(impl) M118 grid att=cmt-dq blocked" "$SBX" "$A" 'git -C \"a b\" push #\"' 2
chk2 "A(impl) M118 grid att=cmt-dq allowed (negative control)" "$SBX" "$A" 'git -C \"a b\" status #\"' 0
chk2 "A(impl) M118 grid att=redir blocked" "$SBX" "$A" 'git >x push' 2
chk2 "A(impl) M118 grid att=redir allowed (negative control)" "$SBX" "$A" 'git >x status' 0
chk2 "A(impl) M118 grid att=param blocked" "$SBX" "$A" 'd=\"w;c\"; git -C ${d%;*} push' 2
chk2 "A(impl) M118 grid att=param allowed (negative control)" "$SBX" "$A" 'd=\"w;c\"; git -C ${d%;*} status' 0

# M118 - 스캐너 갈래마다 그 갈래만 닿는 꼴(되돌림이 그 갈래를 지운 사본에서 붉은 케이스): ANSI-C 따옴표 안 이스케이프한 홑따옴표 · 산술 두 꼴 뒤 이스케이프 공백 ·
# 빈 따옴표 값 · heredoc 본문의 치환 · PowerShell 블록 주석과 here-string · 프로세스 치환 · PowerShell 둥근 따옴표(맨 끝 짝). 쓰기 칸 하나와 짝이 되는 읽기 칸 하나.
chk2 "A(impl) M118 scanner branch=ansi blocked" "$SBX" "$A" 'git -c a.b=$'\''x\\'\'';y'\'' -C \"a b\" push' 2
chk2 "A(impl) M118 scanner branch=ansi allowed (negative control)" "$SBX" "$A" 'git -c a.b=$'\''x\\'\'';y'\'' -C \"a b\" status' 0
chk2 "A(impl) M118 scanner branch=arith-d blocked" "$SBX" "$A" 'x=$((1<<2))\ngit -C a\\ b push' 2
chk2 "A(impl) M118 scanner branch=arith-d allowed (negative control)" "$SBX" "$A" 'x=$((1<<2))\ngit -C a\\ b status' 0
chk2 "A(impl) M118 scanner branch=arith-w blocked" "$SBX" "$A" '(( y = 1<<2 ))\ngit -C a\\ b push' 2
chk2 "A(impl) M118 scanner branch=arith-w allowed (negative control)" "$SBX" "$A" '(( y = 1<<2 ))\ngit -C a\\ b status' 0
chk2 "A(impl) M118 scanner branch=empty-q blocked" "$SBX" "$A" 'git -C \"\" -c a.b=\"x;y\" push' 2
chk2 "A(impl) M118 scanner branch=empty-q allowed (negative control)" "$SBX" "$A" 'git -C \"\" -c a.b=\"x;y\" status' 0
chk2 "A(impl) M118 scanner branch=hd-expand blocked" "$SBX" "$A" 'cat <<E\n$(git -C a\\ b push)\nE' 2
chk2 "A(impl) M118 scanner branch=hd-expand allowed (negative control)" "$SBX" "$A" 'cat <<E\n$(git -C a\\ b status)\nE' 0
chk2 "A(impl) M118 scanner branch=ps-block blocked" "$SBX" "$A" '<# x #> git -C \"a b\" push' 2
chk2 "A(impl) M118 scanner branch=ps-block allowed (negative control)" "$SBX" "$A" '<# x #> git -C \"a b\" status' 0
chk2 "A(impl) M118 scanner branch=psub blocked" "$SBX" "$A" 'cat <(git -C a\\ b push)' 2
chk2 "A(impl) M118 scanner branch=psub allowed (negative control)" "$SBX" "$A" 'cat <(git -C a\\ b status)' 0
chk2 "A(impl) M118 scanner branch=ps-hstr blocked" "$SBX" "$A" 'git -c @'\''\nx.y=it'\''s\n'\''@ push' 2
chk2 "A(impl) M118 scanner branch=ps-hstr allowed (negative control)" "$SBX" "$A" 'git -c @'\''\nx.y=it'\''s\n'\''@ status' 0

chk2 "A(impl) M118 scanner branch=ps-smartq blocked" "$SBX" "$A" 'git -C \u2018a b\u2019 push' 2
chk2 "A(impl) M118 scanner branch=ps-smartq allowed (negative control)" "$SBX" "$A" 'git -C \u2018a b\u2019 status' 0
chk2 "A(impl) M118 judge ordinal compare blocked" "$SBX" "$A" 'git -C \"a b\" stash \"show \"' 2
chk2 "A(impl) M118 judge ordinal compare allowed (negative control)" "$SBX" "$A" 'git -C \"a b\" stash show' 0
chk2 "A(impl) M118 judge ordinal reading blocked" "$SBX" "$A" 'git\u205fpush' 2
chk2 "A(impl) M118 judge ordinal reading allowed (negative control)" "$SBX" "$A" 'git\u205fstatus' 0
# M118 재작업 1 - 리뷰 라운드 0의 반환 꼴(중첩 백틱 · 치환 안 heredoc 끝 · 옛 산술 `$[ ]` · 명령 자리의 `case` · `coproc` 이름 뒤의 `case` · PowerShell 백틱 + CR LF 줄 잇기)마다 막음 칸과 짝이 되는 통과 칸,
# 그리고 재작업 1이 격자에 더한 축 값(겹 · 가림 · 어긋남 겹침 머리)마다 bash · pwsh 정답과 판정이 맞는 짝 하나(M118 impl 보고서의 격자에서 골랐다).
chk2 "A(impl) M118 r1 scanner bt-nest blocked" "$SBX" "$A" 'echo `echo \\`git -C \"a b\" push\\``' 2
chk2 "A(impl) M118 r1 scanner bt-nest allowed (negative control)" "$SBX" "$A" 'echo `echo \\`git -C \"a b\" status\\``' 0
chk2 "A(impl) M118 r1 scanner bt-nest-dq blocked" "$SBX" "$A" 'echo `echo \"\\`git -C \"a b\" push\\`\"`' 2
chk2 "A(impl) M118 r1 scanner bt-nest-dq allowed (negative control)" "$SBX" "$A" 'echo `echo \"\\`git -C \"a b\" status\\`\"`' 0
chk2 "A(impl) M118 r1 scanner bt-nest-hd blocked" "$SBX" "$A" 'x=`cat <<E\n\\`git -C \"a b\" push\\`\nE\n`' 2
chk2 "A(impl) M118 r1 scanner bt-nest-hd allowed (negative control)" "$SBX" "$A" 'x=`cat <<E\n\\`git -C \"a b\" status\\`\nE\n`' 0
chk2 "A(impl) M118 r1 scanner hd-end-csub blocked" "$SBX" "$A" 'echo \"a \\\"b\"; x=$(cat <<EOF\nhi\nEOF); git -C \"a b\" push' 2
chk2 "A(impl) M118 r1 scanner hd-end-csub allowed (negative control)" "$SBX" "$A" 'echo \"a \\\"b\"; x=$(cat <<EOF\nhi\nEOF); git -C \"a b\" status' 0
chk2 "A(impl) M118 r1 scanner hd-end-bt blocked" "$SBX" "$A" 'echo \"a \\\"b\"; x=`cat <<'\''EOF'\''\nhi\nEOF`; git -C \"a b\" push' 2
chk2 "A(impl) M118 r1 scanner hd-end-bt allowed (negative control)" "$SBX" "$A" 'echo \"a \\\"b\"; x=`cat <<'\''EOF'\''\nhi\nEOF`; git -C \"a b\" status' 0
chk2 "A(impl) M118 r1 scanner arith-old blocked" "$SBX" "$A" 'echo $[1<<2]\necho \"a \\\"b\"\ngit -C \"a b\" push' 2
chk2 "A(impl) M118 r1 scanner arith-old allowed (negative control)" "$SBX" "$A" 'echo $[1<<2]\necho \"a \\\"b\"\ngit -C \"a b\" status' 0
chk2 "A(impl) M118 r1 scanner case-csub blocked" "$SBX" "$A" 'echo \"$(case a in a) echo \"'\''\";; esac)\"; git -C \"a b\" push; echo \"'\''\"' 2
chk2 "A(impl) M118 r1 scanner case-csub allowed (negative control)" "$SBX" "$A" 'echo \"$(case a in a) echo \"'\''\";; esac)\"; git -C \"a b\" status; echo \"'\''\"' 0
chk2 "A(impl) M118 r1 scanner case-arg blocked" "$SBX" "$A" 'echo \"a \\\"b\"; x=\"$(echo case x)\"; git -C \"a b\" push' 2
chk2 "A(impl) M118 r1 scanner case-arg allowed (negative control)" "$SBX" "$A" 'echo \"a \\\"b\"; x=\"$(echo case x)\"; git -C \"a b\" status' 0
chk2 "A(impl) M118 r1 scanner case-rsv-arg blocked" "$SBX" "$A" 'echo \"a \\\"b\"; x=\"$(echo then case y)\"; git -C \"a b\" push' 2
chk2 "A(impl) M118 r1 scanner case-rsv-arg allowed (negative control)" "$SBX" "$A" 'echo \"a \\\"b\"; x=\"$(echo then case y)\"; git -C \"a b\" status' 0
chk2 "A(impl) M118 r1 scanner case-time blocked" "$SBX" "$A" 'x=\"$(time -p case a in a) echo \"'\''\";; esac)\"; git -C \"a b\" push; echo \"'\''\"' 2
chk2 "A(impl) M118 r1 scanner case-time allowed (negative control)" "$SBX" "$A" 'x=\"$(time -p case a in a) echo \"'\''\";; esac)\"; git -C \"a b\" status; echo \"'\''\"' 0
chk2 "A(impl) M118 r1 scanner case-coproc blocked" "$SBX" "$A" 'x=\"$(coproc case a in a) echo \"'\''\";; esac)\"; git -C \"a b\" push; echo \"'\''\"' 2
chk2 "A(impl) M118 r1 scanner case-coproc allowed (negative control)" "$SBX" "$A" 'x=\"$(coproc case a in a) echo \"'\''\";; esac)\"; git -C \"a b\" status; echo \"'\''\"' 0
chk2 "A(impl) M118 r1 scanner case-coproc-name blocked" "$SBX" "$A" 'x=\"$(coproc y case a in a) echo \"'\''\";; esac)\"; git -C \"a b\" push; echo \"'\''\"' 2
chk2 "A(impl) M118 r1 scanner case-coproc-name allowed (negative control)" "$SBX" "$A" 'x=\"$(coproc y case a in a) echo \"'\''\";; esac)\"; git -C \"a b\" status; echo \"'\''\"' 0
chk2 "A(impl) M118 r1 scanner ps-crlf-cont blocked" "$SBX" "$A" 'git -C \"a b\" `\r\npush' 2
chk2 "A(impl) M118 r1 scanner ps-crlf-cont allowed (negative control)" "$SBX" "$A" 'git -C \"a b\" `\r\nstatus' 0
chk2 "A(impl) M118 r1 scanner bt-sq-literal blocked" "$SBX" "$A" 'echo `echo '\''\\`; git -C \"a b\" push; echo \\`'\''`; git -C \"a b\" push' 2
chk2 "A(impl) M118 r1 scanner bt-sq-literal over blocked (M119 over: write word in a string)" "$SBX" "$A" 'echo `echo '\''\\`; git -C \"a b\" push; echo \\`'\''`' 2
chk2 "A(impl) M118 r1 grid ctx-ps-bt-q blocked" "$SBX" "$A" 'echo a`\"; git -C \"a b\" push; echo `\"' 2
chk2 "A(impl) M118 r1 grid ctx-ps-bt-q allowed (negative control)" "$SBX" "$A" 'echo a`\"; git -C \"a b\" status; echo `\"' 0
chk2 "A(impl) M118 r1 grid ctx-ps-bt-dq blocked" "$SBX" "$A" 'echo \"a`\"b\"; git -C \"a b\" push' 2
chk2 "A(impl) M118 r1 grid ctx-ps-bt-dq allowed (negative control)" "$SBX" "$A" 'echo \"a`\"b\"; git -C \"a b\" status' 0
chk2 "A(impl) M118 r1 grid ctx-ps-bt-sep blocked" "$SBX" "$A" 'echo a`; d=\"w;c\"; git -C ${d%;*} push' 2
chk2 "A(impl) M118 r1 grid ctx-ps-bt-sep allowed (negative control)" "$SBX" "$A" 'echo a`; d=\"w;c\"; git -C ${d%;*} status' 0
chk2 "A(impl) M118 r1 grid ctx-cont-ps-lf blocked" "$SBX" "$A" 'git -C \"a b\" `\npush' 2
chk2 "A(impl) M118 r1 grid ctx-cont-ps-lf allowed (negative control)" "$SBX" "$A" 'git -C \"a b\" `\nstatus' 0
chk2 "A(impl) M118 r1 grid ctx-cont-ps-crlf blocked" "$SBX" "$A" 'git -C \"a b\" `\r\npush' 2
chk2 "A(impl) M118 r1 grid ctx-cont-ps-crlf allowed (negative control)" "$SBX" "$A" 'git -C \"a b\" `\r\nstatus' 0
chk2 "A(impl) M118 r1 grid ctx-hd-csub-end blocked" "$SBX" "$A" 'x=$(cat <<E\nhi\nE); git -C \"a b\" push' 2
chk2 "A(impl) M118 r1 grid ctx-hd-csub-end allowed (negative control)" "$SBX" "$A" 'x=$(cat <<E\nhi\nE); git -C \"a b\" status' 0
chk2 "A(impl) M118 r1 grid ctx-hd-bt-end blocked" "$SBX" "$A" 'x=`cat <<E\nhi\nE`; git -C \"a b\" push' 2
chk2 "A(impl) M118 r1 grid ctx-hd-bt-end allowed (negative control)" "$SBX" "$A" 'x=`cat <<E\nhi\nE`; git -C \"a b\" status' 0
chk2 "A(impl) M118 r1 grid ctx-arith-old blocked" "$SBX" "$A" 'echo $[1<<2]\ngit -C \"a b\" push' 2
chk2 "A(impl) M118 r1 grid ctx-arith-old allowed (negative control)" "$SBX" "$A" 'echo $[1<<2]\ngit -C \"a b\" status' 0
chk2 "A(impl) M118 r1 grid ctx-bt-nest blocked" "$SBX" "$A" 'x=`echo \\`git -C \"a b\" push\\``' 2
chk2 "A(impl) M118 r1 grid ctx-bt-nest allowed (negative control)" "$SBX" "$A" 'x=`echo \\`git -C \"a b\" status\\``' 0
chk2 "A(impl) M118 r1 grid ctx-bt-nest-dq blocked" "$SBX" "$A" 'x=`echo \"\\`git -C \"a b\" push\\`\"`' 2
chk2 "A(impl) M118 r1 grid ctx-bt-nest-dq allowed (negative control)" "$SBX" "$A" 'x=`echo \"\\`git -C \"a b\" status\\`\"`' 0
chk2 "A(impl) M118 r1 grid ctx-case-csub blocked" "$SBX" "$A" 'x=$(case a in a) echo hi;; esac); git -C \"a b\" push' 2
chk2 "A(impl) M118 r1 grid ctx-case-csub allowed (negative control)" "$SBX" "$A" 'x=$(case a in a) echo hi;; esac); git -C \"a b\" status' 0
chk2 "A(impl) M118 r1 grid ctx-case-csub-q blocked" "$SBX" "$A" 'x=\"$(case a in a) echo \"'\''\";; esac)\"; git -C \"a b\" push' 2
chk2 "A(impl) M118 r1 grid ctx-case-csub-q allowed (negative control)" "$SBX" "$A" 'x=\"$(case a in a) echo \"'\''\";; esac)\"; git -C \"a b\" status' 0
chk2 "A(impl) M118 r1 grid ctx-psub blocked" "$SBX" "$A" 'diff <(echo \"a;b\") x; git -C \"a b\" push' 2
chk2 "A(impl) M118 r1 grid ctx-psub allowed (negative control)" "$SBX" "$A" 'diff <(echo \"a;b\") x; git -C \"a b\" status' 0
chk2 "A(impl) M118 r1 grid ctx-psub-in blocked" "$SBX" "$A" 'cat <(printf \"%s\" \"it'\''s\"; git -C \"a b\" push)' 2
chk2 "A(impl) M118 r1 grid ctx-psub-in allowed (negative control)" "$SBX" "$A" 'cat <(printf \"%s\" \"it'\''s\"; git -C \"a b\" status)' 0
chk2 "A(impl) M118 r1 grid att-qsep-ansi blocked" "$SBX" "$A" 'git -c a.b=$'\''x;y'\'' push' 2
chk2 "A(impl) M118 r1 grid att-qsep-ansi allowed (negative control)" "$SBX" "$A" 'git -c a.b=$'\''x;y'\'' status' 0
chk2 "A(impl) M118 r1 grid att-subopt-q blocked" "$SBX" "$A" 'git -C \"a b\" tag --sort=\"x;y z\" v1' 2
chk2 "A(impl) M118 r1 grid att-subopt-q allowed (negative control)" "$SBX" "$A" 'git -C \"a b\" tag --sort=\"x;y z\" -l' 0
chk2 "A(impl) M118 r1 grid att-subopt-i blocked" "$SBX" "$A" 'git tag -i v1' 2
chk2 "A(impl) M118 r1 grid att-subopt-i allowed (negative control)" "$SBX" "$A" 'git tag -i -l' 0
chk2 "A(impl) M118 r1 grid dbl-dq-bs blocked" "$SBX" "$A" 'echo \"a \\\"b\"; git -C \"a b\" push' 2
chk2 "A(impl) M118 r1 grid dbl-dq-bs allowed (negative control)" "$SBX" "$A" 'echo \"a \\\"b\"; git -C \"a b\" status' 0
chk2 "A(impl) M118 r1 grid dbl-sq-ss blocked" "$SBX" "$A" 'echo '\''a'\'''\''b; cat <<E\nit'\''s; x\nE\ngit -C \"a b\" push' 2
chk2 "A(impl) M118 r1 grid dbl-sq-ss allowed (negative control)" "$SBX" "$A" 'echo '\''a'\'''\''b; cat <<E\nit'\''s; x\nE\ngit -C \"a b\" status' 0
chk2 "A(impl) M118 r1 grid dbl-bt-q blocked" "$SBX" "$A" 'echo a`\"b; git -C \"a b\" push' 2
chk2 "A(impl) M118 r1 grid dbl-bt-q allowed (negative control)" "$SBX" "$A" 'echo a`\"b; git -C \"a b\" status' 0
chk2 "A(impl) M118 r1 grid dbl-hs blocked" "$SBX" "$A" 'echo @'\''; cat <<E\nit'\''s; x\nE\ngit -C \"a b\" push' 2
chk2 "A(impl) M118 r1 grid dbl-hs allowed (negative control)" "$SBX" "$A" 'echo @'\''; cat <<E\nit'\''s; x\nE\ngit -C \"a b\" status' 0
chk2 "A(impl) M118 r1 grid dbl-dq-dd blocked" "$SBX" "$A" 'echo \"a\"\"b; x=\"`printf \"'\''\"`\"; git -C \"a b\" push' 2
chk2 "A(impl) M118 r1 grid dbl-dq-dd allowed (negative control)" "$SBX" "$A" 'echo \"a\"\"b; x=\"`printf \"'\''\"`\"; git -C \"a b\" status' 0
# M118 재작업 2 - 리뷰 라운드 1의 반환 꼴(백틱 겹 안 `$( )` · 따옴표 · `${ }` · 산술의 `\``, 깊이 2, 빈 `case`, `&>`, 산술 안 따옴표, 작은따옴표 안에서 겹을 닫는 `\``,
# 백틱 안 heredoc의 끝, 본문이 연 치환이 남은 heredoc, PowerShell `${…}`)과 되돌림이 홀로 붉히는 꼴 넷마다 막음 칸과 짝이 되는 통과 칸(bash · pwsh 정답과 대조했다 - M118 impl 보고서).
chk2 "A(impl) M118 r2 grid bt-csub-esc blocked" "$SBX" "$A" 'echo `echo $(echo \\`git push\\`)`' 2
chk2 "A(impl) M118 r2 grid bt-csub-esc allowed (negative control)" "$SBX" "$A" 'echo `echo $(echo \\`git status\\`)`' 0
chk2 "A(impl) M118 r2 grid bt-dq-csub-esc blocked" "$SBX" "$A" 'echo `echo \"$(echo \\`git push\\`)\"`' 2
chk2 "A(impl) M118 r2 grid bt-dq-csub-esc allowed (negative control)" "$SBX" "$A" 'echo `echo \"$(echo \\`git status\\`)\"`' 0
chk2 "A(impl) M118 r2 grid bt-param-esc blocked" "$SBX" "$A" 'echo `echo ${x:-\\`git push\\`}`' 2
chk2 "A(impl) M118 r2 grid bt-param-esc allowed (negative control)" "$SBX" "$A" 'echo `echo ${x:-\\`git status\\`}`' 0
chk2 "A(impl) M118 r2 grid bt-arith-esc blocked" "$SBX" "$A" 'echo `echo $((\\`git push\\`))`' 2
chk2 "A(impl) M118 r2 grid bt-arith-esc allowed (negative control)" "$SBX" "$A" 'echo `echo $((\\`git status\\`))`' 0
chk2 "A(impl) M118 r2 grid bt-arith-old-esc blocked" "$SBX" "$A" 'echo `echo $[\\`git push\\`]`' 2
chk2 "A(impl) M118 r2 grid bt-arith-old-esc allowed (negative control)" "$SBX" "$A" 'echo `echo $[\\`git status\\`]`' 0
chk2 "A(impl) M118 r2 grid bt-depth2 blocked" "$SBX" "$A" 'echo `echo \\`echo \\\\\\`git push\\\\\\`\\``' 2
chk2 "A(impl) M118 r2 grid bt-depth2 allowed (negative control)" "$SBX" "$A" 'echo `echo \\`echo \\\\\\`git status\\\\\\`\\``' 0
chk2 "A(impl) M118 r2 grid case-empty blocked" "$SBX" "$A" 'echo \"a \\\"b\"; echo \"$(case a in esac)\"; git -C \"a b\" push; echo \"'\''\"' 2
chk2 "A(impl) M118 r2 grid case-empty allowed (negative control)" "$SBX" "$A" 'echo \"a \\\"b\"; echo \"$(case a in esac)\"; git -C \"a b\" status; echo \"'\''\"' 0
chk2 "A(impl) M118 r2 grid case-empty-nl blocked" "$SBX" "$A" 'echo \"a \\\"b\"; echo \"$(case a in\nesac)\"; git -C \"a b\" push' 2
chk2 "A(impl) M118 r2 grid case-empty-nl allowed (negative control)" "$SBX" "$A" 'echo \"a \\\"b\"; echo \"$(case a in\nesac)\"; git -C \"a b\" status' 0
chk2 "A(impl) M118 r2 grid amp-redir-case blocked" "$SBX" "$A" 'echo \"a \\\"b\"; echo \"$(echo &>do case a in x)\"; git -C \"a b\" push; echo \"'\''\"' 2
chk2 "A(impl) M118 r2 grid amp-redir-case allowed (negative control)" "$SBX" "$A" 'echo \"a \\\"b\"; echo \"$(echo &>do case a in x)\"; git -C \"a b\" status; echo \"'\''\"' 0
chk2 "A(impl) M118 r2 grid arith-old-quote blocked" "$SBX" "$A" 'echo \"a \\\"b\"; false && echo $[ \"]\" ]; git -C \"a b\" push; echo \"'\''\"' 2
chk2 "A(impl) M118 r2 grid arith-old-quote allowed (negative control)" "$SBX" "$A" 'echo \"a \\\"b\"; false && echo $[ \"]\" ]; git -C \"a b\" status; echo \"'\''\"' 0
chk2 "A(impl) M118 r2 grid arith-quote blocked" "$SBX" "$A" 'echo \"a \\\"b\"; false && echo $(( \")\" )); git -C \"a b\" push; echo \"'\''\"' 2
chk2 "A(impl) M118 r2 grid arith-quote allowed (negative control)" "$SBX" "$A" 'echo \"a \\\"b\"; false && echo $(( \")\" )); git -C \"a b\" status; echo \"'\''\"' 0
chk2 "A(impl) M118 r2 grid arith-cmd-quote blocked" "$SBX" "$A" 'echo \"a \\\"b\"; false && (( \")\" )); git -C \"a b\" push; echo \"'\''\"' 2
chk2 "A(impl) M118 r2 grid arith-cmd-quote allowed (negative control)" "$SBX" "$A" 'echo \"a \\\"b\"; false && (( \")\" )); git -C \"a b\" status; echo \"'\''\"' 0
chk2 "A(impl) M118 r2 grid bt-sq-close blocked" "$SBX" "$A" 'echo \"a \\\"b\"; echo `echo \\`echo '\''a\\`; git -C \"a b\" push`; echo \"'\''\"' 2
chk2 "A(impl) M118 r2 grid bt-sq-close allowed (negative control)" "$SBX" "$A" 'echo \"a \\\"b\"; echo `echo \\`echo '\''a\\`; git -C \"a b\" status`; echo \"'\''\"' 0
chk2 "A(impl) M118 r2 grid bt-hd-q-end blocked" "$SBX" "$A" 'x=`cat <<'\''E'\''\nhi`; git -C \"a b\" push\nE' 2
chk2 "A(impl) M118 r2 grid bt-hd-q-end allowed (negative control)" "$SBX" "$A" 'x=`cat <<'\''E'\''\nhi`; git -C \"a b\" status\nE' 0
chk2 "A(impl) M118 r2 grid bt-hd-end blocked" "$SBX" "$A" 'x=`cat <<E\nhi`; git -C \"a b\" push\nE' 2
chk2 "A(impl) M118 r2 grid bt-hd-end allowed (negative control)" "$SBX" "$A" 'x=`cat <<E\nhi`; git -C \"a b\" status\nE' 0
chk2 "A(impl) M118 r2 grid hd-csub-bt-body blocked" "$SBX" "$A" 'echo \"a \\\"b\"; x=\"$(echo :; cat <<E\na`b\nE\n)\"; git -C \"a b\" push' 2
chk2 "A(impl) M118 r2 grid hd-csub-bt-body allowed (negative control)" "$SBX" "$A" 'echo \"a \\\"b\"; x=\"$(echo :; cat <<E\na`b\nE\n)\"; git -C \"a b\" status' 0
chk2 "A(impl) M118 r2 grid ps-brace-var blocked" "$SBX" "$A" '${y:-a\"b}; git -C \"a b\" push' 2
chk2 "A(impl) M118 r2 grid ps-brace-var allowed (negative control)" "$SBX" "$A" '${y:-a\"b}; git -C \"a b\" status' 0
chk2 "A(impl) M118 r2 grid bt-close-all blocked" "$SBX" "$A" 'echo \"a \\\"b\"; x=`echo \"a\\`b\"`; git -C \"a b\" push' 2
chk2 "A(impl) M118 r2 grid bt-close-all allowed (negative control)" "$SBX" "$A" 'echo \"a \\\"b\"; x=`echo \"a\\`b\"`; git -C \"a b\" status' 0
chk2 "A(impl) M118 r2 grid bt-run-quote blocked" "$SBX" "$A" 'echo \"a \\\"b\"; x=`echo \"a\\\\\\\"; git -C \"a b\" push; echo \"x\"`' 2
chk2 "A(impl) M118 r2 grid bt-run-quote allowed (negative control)" "$SBX" "$A" 'echo \"a \\\"b\"; x=`echo \"a\\\\\\\"; git -C \"a b\" status; echo \"x\"`' 0
chk2 "A(impl) M118 r2 grid bt-hd-q-desync blocked" "$SBX" "$A" 'echo \"a \\\"b\"; x=`cat <<'\''E'\''\nhi`; git -C \"a b\" push\nE' 2
chk2 "A(impl) M118 r2 grid bt-hd-q-desync allowed (negative control)" "$SBX" "$A" 'echo \"a \\\"b\"; x=`cat <<'\''E'\''\nhi`; git -C \"a b\" status\nE' 0
chk2 "A(impl) M118 r2 grid case-semi-pattern blocked" "$SBX" "$A" 'echo \"a \\\"b\"; echo \"$(case a in a) :;; b) echo \"'\''\";; esac)\"; git -C \"a b\" push; echo \"'\''\"' 2
chk2 "A(impl) M118 r2 grid case-semi-pattern allowed (negative control)" "$SBX" "$A" 'echo \"a \\\"b\"; echo \"$(case a in a) :;; b) echo \"'\''\";; esac)\"; git -C \"a b\" status; echo \"'\''\"' 0
# M119 bag reading: per uncertainty mark a block/allow pair (the write word sits in a string), trusted-set reads, and the M118 r2 review forms.
chk2 "A(impl) M119 bag mark-csub over blocked" "$SBX" "$A" 'echo \"$(pwd)\"; echo '\''git push'\''' 2
chk2 "A(impl) M119 bag mark-csub allowed (negative control)" "$SBX" "$A" 'echo \"$(pwd)\"; echo '\''git status'\''' 0
chk2 "A(impl) M119 bag mark-btick over blocked" "$SBX" "$A" 'echo \"`pwd`\"; echo '\''git push'\''' 2
chk2 "A(impl) M119 bag mark-btick allowed (negative control)" "$SBX" "$A" 'echo \"`pwd`\"; echo '\''git status'\''' 0
chk2 "A(impl) M119 bag mark-pbrace over blocked" "$SBX" "$A" 'echo \"${HOME}\"; echo '\''git push'\''' 2
chk2 "A(impl) M119 bag mark-pbrace allowed (negative control)" "$SBX" "$A" 'echo \"${HOME}\"; echo '\''git status'\''' 0
chk2 "A(impl) M119 bag mark-arith-old over blocked" "$SBX" "$A" 'echo \"$[1+1]\"; echo '\''git push'\''' 2
chk2 "A(impl) M119 bag mark-arith-old allowed (negative control)" "$SBX" "$A" 'echo \"$[1+1]\"; echo '\''git status'\''' 0
chk2 "A(impl) M119 bag mark-ansi over blocked" "$SBX" "$A" 'echo $'\''a'\''; echo '\''git push'\''' 2
chk2 "A(impl) M119 bag mark-ansi allowed (negative control)" "$SBX" "$A" 'echo $'\''a'\''; echo '\''git status'\''' 0
chk2 "A(impl) M119 bag mark-hd over blocked" "$SBX" "$A" 'cat <<<a; echo '\''git push'\''' 2
chk2 "A(impl) M119 bag mark-hd allowed (negative control)" "$SBX" "$A" 'cat <<<a; echo '\''git status'\''' 0
chk2 "A(impl) M119 bag mark-psblk over blocked" "$SBX" "$A" 'echo <# x; echo '\''git push'\''' 2
chk2 "A(impl) M119 bag mark-psblk allowed (negative control)" "$SBX" "$A" 'echo <# x; echo '\''git status'\''' 0
chk2 "A(impl) M119 bag mark-pshs-sq over blocked" "$SBX" "$A" 'echo @'\''a'\''; echo '\''git push'\''' 2
chk2 "A(impl) M119 bag mark-pshs-sq allowed (negative control)" "$SBX" "$A" 'echo @'\''a'\''; echo '\''git status'\''' 0
chk2 "A(impl) M119 bag mark-pshs-dq over blocked" "$SBX" "$A" 'echo @\"a\"; echo '\''git push'\''' 2
chk2 "A(impl) M119 bag mark-pshs-dq allowed (negative control)" "$SBX" "$A" 'echo @\"a\"; echo '\''git status'\''' 0
chk2 "A(impl) M119 bag mark-cont over blocked" "$SBX" "$A" 'echo a \\\nb; echo '\''git push'\''' 2
chk2 "A(impl) M119 bag mark-cont allowed (negative control)" "$SBX" "$A" 'echo a \\\nb; echo '\''git status'\''' 0
chk2 "A(impl) M119 bag mark-glued over blocked" "$SBX" "$A" 'echo a>/dev/null; echo '\''git push'\''' 2
chk2 "A(impl) M119 bag mark-glued allowed (negative control)" "$SBX" "$A" 'echo a>/dev/null; echo '\''git status'\''' 0
chk2 "A(impl) M119 bag mark-paren over blocked" "$SBX" "$A" '(echo a); echo '\''git push'\''' 2
chk2 "A(impl) M119 bag mark-paren allowed (negative control)" "$SBX" "$A" '(echo a); echo '\''git status'\''' 0
chk2 "A(impl) M119 bag mark-rsv over blocked" "$SBX" "$A" 'if true; then echo; fi; echo '\''git push'\''' 2
chk2 "A(impl) M119 bag mark-rsv allowed (negative control)" "$SBX" "$A" 'if true; then echo; fi; echo '\''git status'\''' 0
chk2 "A(impl) M119 bag mark-unbal over blocked" "$SBX" "$A" 'echo '\''git push'\'' it\"s' 2
chk2 "A(impl) M119 bag mark-unbal allowed (negative control)" "$SBX" "$A" 'echo '\''git status'\'' it\"s' 0
chk2 "A(impl) M119 bag trusted quoted write word allowed" "$SBX" "$A" 'echo '\''git push'\''' 0
chk2 "A(impl) M119 bag trusted pipe grep allowed" "$SBX" "$A" 'git log --oneline | grep push' 0
chk2 "A(impl) M119 bag trusted comment allowed" "$SBX" "$A" 'git -C \"a b\" status # push later' 0
chk2 "A(impl) M119 bag csub tag list allowed" "$SBX" "$A" 'x=$(git tag -l)' 0
chk2 "A(impl) M119 bag csub bare tag allowed" "$SBX" "$A" 'x=$(git tag)' 0
chk2 "A(impl) M119 bag csub stash list allowed" "$SBX" "$A" 'x=$(git stash list)' 0
chk2 "A(impl) M119 bag csub grep count over blocked" "$SBX" "$A" 'n=$(git log --oneline | grep -c push)' 2
chk2 "A(impl) M119 bag subcmd csub blocked" "$SBX" "$A" 'git $(echo push)' 2
chk2 "A(impl) M119 bag subcmd csub allowed (negative control)" "$SBX" "$A" 'git $(echo status)' 0
chk2 "A(impl) M119 bag subcmd btick blocked" "$SBX" "$A" 'git `echo push`' 2
chk2 "A(impl) M119 bag subcmd btick allowed (negative control)" "$SBX" "$A" 'git `echo status`' 0
chk2 "A(impl) M119 bag ps glued gt blocked" "$SBX" "$A" 'git -C x> push' 2
chk2 "A(impl) M119 bag ps glued gt allowed (negative control)" "$SBX" "$A" 'git -C x> status' 0
chk2 "A(impl) M119 bag r2 pattern esac blocked" "$SBX" "$A" 'echo \"a \\\"b\"; echo \"$(case a in x|esac) echo \"'\''\";; esac)\"; git -C \"a b\" push; echo \"'\''\"' 2
chk2 "A(impl) M119 bag r2 pattern esac allowed (negative control)" "$SBX" "$A" 'echo \"a \\\"b\"; echo \"$(case a in x|esac) echo \"'\''\";; esac)\"; git -C \"a b\" status; echo \"'\''\"' 0
chk2 "A(impl) M119 bag r2 paren esac blocked" "$SBX" "$A" 'echo \"a \\\"b\"; echo \"$(case a in (esac) echo \"'\''\";; esac)\"; git -C \"a b\" push; echo \"'\''\"' 2
chk2 "A(impl) M119 bag r2 cont case blocked" "$SBX" "$A" 'x=\"$(\\\ncase a in a) git -c \"user.name=a b\" push;; esac)\"' 2
chk2 "A(impl) M119 bag r2 cont case allowed (negative control)" "$SBX" "$A" 'x=\"$(\\\ncase a in a) git -c \"user.name=a b\" status;; esac)\"' 0
chk2 "A(impl) M119 bag r2 end word esac blocked" "$SBX" "$A" 'echo \"$(case x in x) { :; } esac)\" ; echo $'\''\\'\'''\'' ; git -c \"a.b=c d\" push ; echo \"'\''\"' 2
chk2 "A(impl) M119 bag r2 end word esac allowed (negative control)" "$SBX" "$A" 'echo \"$(case x in x) { :; } esac)\" ; echo $'\''\\'\'''\'' ; git -c \"a.b=c d\" status ; echo \"'\''\"' 0
chk2 "A(impl) M119 bag r2 function case blocked" "$SBX" "$A" 'x=\"$(function f case a in a) :;; esac; git -c \"a.b=c d\" push)\"' 2
chk2 "A(impl) M119 bag r2 function case allowed (negative control)" "$SBX" "$A" 'x=\"$(function f case a in a) :;; esac; git -c \"a.b=c d\" status)\"' 0
chk2 "A(impl) M119 bag r2 pattern esac cont-split push blocked" "$SBX" "$A" 'echo \"a \\\"b\"; echo \"$(case a in x|esac) echo \"'\''\";; esac)\"; git -C \"a b\" pu\\\nsh; echo \"'\''\"' 2
chk2 "A(impl) M119 bag r2 pattern esac cont-split status allowed (negative control)" "$SBX" "$A" 'echo \"a \\\"b\"; echo \"$(case a in x|esac) echo \"'\''\";; esac)\"; git -C \"a b\" st\\\natus; echo \"'\''\"' 0
chk2 "A(impl) M119 bag even backslash newline is not a continuation allowed (negative control)" "$SBX" "$A" 'x=$(pwd); git -C \"a b\" pu\\\\\nsh' 0
chk2 "A(impl) M119 bag csub tag piped over blocked" "$SBX" "$A" 'x=$(git tag | head -1)' 2
chk2 "A(impl) M119 rw1 pscomment-quote tag v1 blocked" "$SBX" "$A" 'echo '\''a'\''#'\''\ngit tag v1\n#'\''' 2
chk2 "A(impl) M119 rw1 pscomment-quote push blocked" "$SBX" "$A" 'echo '\''a'\''#'\''\ngit -c \"a b\" push\n#'\''' 2
chk2 "A(impl) M119 rw1 pscomment-member tag v1 blocked" "$SBX" "$A" 'echo $x.y#'\''\ngit tag v1\n#'\''' 2
chk2 "A(impl) M119 rw1 pscomment-quote log allowed (negative control)" "$SBX" "$A" 'echo '\''a'\''#'\''\ngit log\n#'\''' 0
chk2 "A(impl) M119 rw1 word-head comment push allowed (negative control)" "$SBX" "$A" 'git log -1 # then push' 0
chk2 "A(impl) M119 rw1 stop-parse tag v1 blocked" "$SBX" "$A" 'echo --% '\''\ngit tag v1\necho --% '\''' 2
chk2 "A(impl) M119 rw1 stop-parse log allowed (negative control)" "$SBX" "$A" 'echo --% '\''\ngit log\necho --% '\''' 0
chk2 "A(impl) M119 rw1 cr-in-word push blocked" "$SBX" "$A" 'echo \"$(case a in x|esac) echo \"'\''\";; esac)\"; git -C \"a b\" pu\rsh; echo \"'\''\"' 2
chk2 "A(impl) M119 rw1 cr-in-word git blocked" "$SBX" "$A" 'echo \"$(case a in x|esac) echo \"'\''\";; esac)\"; gi\rt -C \"a b\" push; echo \"'\''\"' 2
chk2 "A(impl) M119 rw1 cr-in-word status allowed (negative control)" "$SBX" "$A" 'echo \"$(case a in x|esac) echo \"'\''\";; esac)\"; git -C \"a b\" sta\rtus; echo \"'\''\"' 0
chk2 "A(impl) M119 rw1 curly-in-word push blocked" "$SBX" "$A" 'echo $(pwd)\necho '\''a'\''#'\''\ngit -c \"a b\" pu\u2018\u2019sh\n#'\''' 2
chk2 "A(impl) M119 rw1 curly-in-word status allowed (negative control)" "$SBX" "$A" 'echo \"$(case a in x|esac) echo \"'\''\";; esac)\"; git -C \"a b\" sta\u2018\u2019tus; echo \"'\''\"' 0
chk2 "A(impl) M119 rw1 tag value option -m -l blocked" "$SBX" "$A" 'echo \"$(case a in x|esac) echo \"'\''\";; esac)\"; git -C \"a b\" tag -m -l v1; echo \"'\''\"' 2
chk2 "A(impl) M119 rw1 tag value option --format -l blocked" "$SBX" "$A" 'echo \"$(case a in x|esac) echo \"'\''\";; esac)\"; git -C \"a b\" tag --format -l v2; echo \"'\''\"' 2
chk2 "A(impl) M119 rw1 tag no-value option then list allowed (negative control)" "$SBX" "$A" 'x=$(git tag -i --sort=-v:refname -l)' 0
chk2 "A(impl) M119 rw2 tag-last hangul name blocked" "$SBX" "$A" 'echo \"$(case a in x|esac) echo \"'\''\";; esac)\"; git -C \"a b\" tag \ub9b4\ub9ac\uc988' 2
chk2 "A(impl) M119 rw2 tag-last e-acute name blocked" "$SBX" "$A" 'echo \"$(case a in x|esac) echo \"'\''\";; esac)\"; git -C \"a b\" tag \u00e9' 2
chk2 "A(impl) M119 rw2 tag-last quoted paren name blocked" "$SBX" "$A" 'echo \"$(case a in x|esac) echo \"'\''\";; esac)\"; git -C \"a b\" tag \"()\"' 2
chk2 "A(impl) M119 rw2 tag-last quoted pipe name blocked" "$SBX" "$A" 'echo \"$(case a in x|esac) echo \"'\''\";; esac)\"; git -C \"a b\" tag '\''|'\''' 2
chk2 "A(impl) M119 rw2 tag-last bare brace name blocked" "$SBX" "$A" 'echo \"$(case a in x|esac) echo \"'\''\";; esac)\"; git -C \"a b\" tag {}' 2
chk2 "A(impl) M119 rw2 tag-last quoted brace name in csub blocked" "$SBX" "$A" 'x=\"$(function f case a in a) :;; esac; git -c \"a.b=c d\" tag \"{}\")\"' 2
chk2 "A(impl) M119 rw2 tag-last clean tail allowed (negative control)" "$SBX" "$A" 'echo $(pwd); git tag' 0
chk2 "A(impl) M119 rw2 tag-last before backtick allowed (negative control)" "$SBX" "$A" 'x=`git tag`' 0
chk2 "A(impl) M119 rw2 ps script block try push blocked" "$SBX" "$A" 'try{git push}finally{}' 2
chk2 "A(impl) M119 rw2 ps script block foreach tag v1 blocked" "$SBX" "$A" '1|foreach{git tag v1}' 2
chk2 "A(impl) M119 rw2 ps script block percent push blocked" "$SBX" "$A" '1|%{git push}' 2
chk2 "A(impl) M119 rw2 ps script block status allowed (negative control)" "$SBX" "$A" '1|foreach{git status}' 0
chk2 "A(impl) M119 rw2 ps51 empty sq arg push blocked" "$SBX" "$A" 'git '\'''\'' push' 2
chk2 "A(impl) M119 rw2 ps51 empty dq arg tag v1 blocked" "$SBX" "$A" 'git \"\" tag v1' 2
chk2 "A(impl) M119 rw2 ps51 empty arg status allowed (negative control)" "$SBX" "$A" 'git '\'''\'' status' 0
chk2 "A(impl) M119 rw2 ps51 dq in sq push blocked" "$SBX" "$A" 'git '\''pu\"sh'\''' 2
chk2 "A(impl) M119 rw2 ps51 dq in sq status allowed (negative control)" "$SBX" "$A" 'git '\''sta\"tus'\''' 0
chk2 "A(impl) M119 rw2 tag list option glued after e-acute blocked" "$SBX" "$A" 'echo \"$(case a in x|esac) echo \"'\''\";; esac)\"; git -C \"a b\" tag \u00e9-l HEAD' 2
chk2 "A(impl) M119 rw2 tag list option in curly quotes blocked" "$SBX" "$A" 'echo \"$(case a in x|esac) echo \"'\''\";; esac)\"; git -C \"a b\" tag \u2018-l\u2019 HEAD' 2
chk2 "A(impl) M119 rw2 tag list option after quoted hangul blocked" "$SBX" "$A" 'echo \"$(case a in x|esac) echo \"'\''\";; esac)\"; git -C \"a b\" tag \"\ub9b4\"-l HEAD' 2
chk2 "A(impl) M119 rw2 stash subcommand glued after e-acute blocked" "$SBX" "$A" 'echo \"$(case a in x|esac) echo \"'\''\";; esac)\"; git -C \"a b\" stash \u00e9list' 2
chk2 "A(impl) M119 rw2 tag list option after lone e-acute allowed (negative control)" "$SBX" "$A" 'echo \"$(case a in x|esac) echo \"'\''\";; esac)\"; git -C \"a b\" tag \u00e9 -l' 0
chk2 "A(impl) M119 rw2 tag list option after empty curly quotes allowed (negative control)" "$SBX" "$A" 'echo \"$(case a in x|esac) echo \"'\''\";; esac)\"; git -C \"a b\" tag \u2018\u2019 -l' 0
chk2 "A(impl) M119 rw3 ps redirect before stash subcommand blocked" "$SBX" "$A" '1|%{git stash > list}' 2
chk2 "A(impl) M119 rw3 ps glued redirect before stash subcommand blocked" "$SBX" "$A" '1|%{git stash >list}' 2
chk2 "A(impl) M119 rw3 ps try redirect before stash subcommand blocked" "$SBX" "$A" 'try{git stash > list}finally{}' 2
chk2 "A(impl) M119 rw3 ps redirect before tag list option blocked" "$SBX" "$A" '1|foreach{git tag > -l v1}' 2
chk2 "A(impl) M119 rw3 ps redirect after tag option before list option blocked" "$SBX" "$A" '1|%{git tag -a >-l v1}' 2
chk2 "A(impl) M119 rw3 ps quoted space before tag list option blocked" "$SBX" "$A" '1|%{git tag --message=\"a -l\" v1}' 2
chk2 "A(impl) M119 rw3 ps single-quoted space before tag list option blocked" "$SBX" "$A" '1|%{git tag --message='\''a -l'\'' v1}' 2
chk2 "A(impl) M119 rw3 head redirect before stash subcommand blocked" "$SBX" "$A" 'echo \"$(case a in x|esac) echo \"'\''\";; esac)\"; git -C \"a b\" stash >list' 2
chk2 "A(impl) M119 rw3 head spaced redirect before stash subcommand blocked" "$SBX" "$A" 'echo \"$(case a in x|esac) echo \"'\''\";; esac)\"; git -C \"a b\" stash > list' 2
chk2 "A(impl) M119 rw3 head append redirect before stash subcommand blocked" "$SBX" "$A" 'echo \"$(case a in x|esac) echo \"'\''\";; esac)\"; git -C \"a b\" stash >>list' 2
chk2 "A(impl) M119 rw3 head redirect before tag list option blocked" "$SBX" "$A" 'echo \"$(case a in x|esac) echo \"'\''\";; esac)\"; git -C \"a b\" tag >-l v1' 2
chk2 "A(impl) M119 rw3 head redirect before tag long list option blocked" "$SBX" "$A" 'echo \"$(case a in x|esac) echo \"'\''\";; esac)\"; git -C \"a b\" tag >--list v1' 2
chk2 "A(impl) M119 rw3 head quoted space before tag list option blocked" "$SBX" "$A" 'echo \"$(case a in x|esac) echo \"'\''\";; esac)\"; git -C \"a b\" tag --message=\"a -l\" v1' 2
chk2 "A(impl) M119 rw3 head quoted file value before tag list option blocked" "$SBX" "$A" 'echo \"$(case a in x|esac) echo \"'\''\";; esac)\"; git -C \"a b\" tag --file=\"f -l\" v1' 2
chk2 "A(impl) M119 rw3 csub redirect before stash subcommand blocked" "$SBX" "$A" 'x=\"$(function f case a in a) :;; esac; git -c \"a.b=c d\" stash >list)\"' 2
chk2 "A(impl) M119 rw3 ps backtick escaped semicolon tag name blocked" "$SBX" "$A" '1|%{git tag `;}' 2
chk2 "A(impl) M119 rw3 ps backtick escaped quote tag name blocked" "$SBX" "$A" '1|%{git tag `\"}' 2
chk2 "A(impl) M119 rw3 ps backtick escaped brace tag name blocked" "$SBX" "$A" '1|%{git tag `{}' 2
chk2 "A(impl) M119 rw3 ps backtick escaped backtick tag name blocked" "$SBX" "$A" '1|%{git tag ``;}' 2
chk2 "A(impl) M119 rw3 head double backtick brace tag name blocked" "$SBX" "$A" 'echo \"$(case a in x|esac) echo \"'\''\";; esac)\"; git -C \"a b\" tag ``'\''{'\''' 2
chk2 "A(impl) M119 rw3 head double backtick semicolon tag name blocked" "$SBX" "$A" 'echo \"$(case a in x|esac) echo \"'\''\";; esac)\"; git -C \"a b\" tag `` '\'';'\''' 2
chk2 "A(impl) M119 rw3 variable value before tag list option blocked" "$SBX" "$A" 'echo \"$(case a in x|esac) echo \"'\''\";; esac)\"; git -C \"a b\" tag --sort=$x -l v1' 2
chk2 "A(impl) M119 rw3 ps null argument push blocked" "$SBX" "$A" 'git $null push' 2
chk2 "A(impl) M119 rw3 ps unset env argument push blocked" "$SBX" "$A" 'git $env:TIDE_NOPE push' 2
chk2 "A(impl) M119 rw3 ps51 empty quoted variable push blocked" "$SBX" "$A" '$x = [string]::Empty; git \"$x\" push' 2
chk2 "A(impl) M119 rw3 bash unquoted empty variable tag v1 blocked" "$SBX" "$A" 'git $x tag v1' 2
chk2 "A(impl) M119 rw3 csub tag list allowed (negative control)" "$SBX" "$A" 'x=$(git tag -l)' 0
chk2 "A(impl) M119 rw3 csub stash list allowed (negative control)" "$SBX" "$A" 'n=$(git stash list)' 0
chk2 "A(impl) M119 rw3 ps stash list redirected allowed (negative control)" "$SBX" "$A" '1|%{git stash list > x}' 0
chk2 "A(impl) M119 rw3 ps tag list option before quoted pattern allowed (negative control)" "$SBX" "$A" '1|%{git tag -l '\''v*'\''}' 0
chk2 "A(impl) M119 rw3 tag-last before final backtick allowed (negative control)" "$SBX" "$A" 'x=`git tag`' 0
chk2 "A(impl) M119 rw3 variable without write word allowed (negative control)" "$SBX" "$A" '$x = 1; git status' 0
chk2 "A(impl) M119 rw3 ps escaped push joined reading only blocked" "$SBX" "$A" '1|%{git pu`sh}' 2
chk2 "A(impl) M119 rw3 ps escaped tag joined reading only blocked" "$SBX" "$A" '1|%{git ta`g v1}' 2
chk2 "A(impl) M119 rw3 ps escaped status joined reading allowed (negative control)" "$SBX" "$A" '1|%{git sta`tus}' 0
# M120 marks and deletion readings: the five review forms, a block/allow pair per new mark, the deletion readings
# (bash and PowerShell rules), the read exceptions they keep, and daily reads the new marks touch.
chk2 "A(impl) M120 mark-dollar-dollar push blocked (review form 1)" "$SBX" "$A" 'git $$ push' 2
chk2 "A(impl) M120 mark-dollar-dollar allowed (negative control)" "$SBX" "$A" 'echo $$; git status' 0
chk2 "A(impl) M120 mark-dollar-caret push blocked (review form 2)" "$SBX" "$A" 'git $^ push' 2
chk2 "A(impl) M120 mark-dollar-caret allowed (negative control)" "$SBX" "$A" 'echo $^; git status' 0
chk2 "A(impl) M120 mark-splat push blocked (review form 3)" "$SBX" "$A" 'git @x push' 2
chk2 "A(impl) M120 mark-splat allowed (negative control)" "$SBX" "$A" 'git log @x' 0
chk2 "A(impl) M120 mark-dollar-nonascii push blocked (review form 4)" "$SBX" "$A" 'git $\u00e9 push' 2
chk2 "A(impl) M120 mark-dollar-nonascii allowed (negative control)" "$SBX" "$A" 'echo $\u00e9; git status' 0
chk2 "A(impl) M120 mark-comma ps51 array push blocked (review form 5)" "$SBX" "$A" 'git -C . ,push' 2
chk2 "A(impl) M120 mark-comma value before push blocked" "$SBX" "$A" 'git -C ., push' 2
chk2 "A(impl) M120 mark-comma allowed (negative control)" "$SBX" "$A" 'echo a, b; git status' 0
chk2 "A(impl) M120 mark-comma write word in a string over blocked" "$SBX" "$A" 'git log --grep \"a, push\"' 2
chk2 "A(impl) M120 del bash variable after push blocked" "$SBX" "$A" 'git push$x' 2
chk2 "A(impl) M120 del bash command substitution inside push blocked" "$SBX" "$A" 'git pu$(x)sh' 2
chk2 "A(impl) M120 del bash backtick substitution inside push blocked" "$SBX" "$A" 'git pu`x`sh' 2
chk2 "A(impl) M120 del quoted variable inside push blocked" "$SBX" "$A" 'git pu\"$x\"sh' 2
chk2 "A(impl) M120 del braced variable inside commit blocked" "$SBX" "$A" 'git com${x}mit -m a' 2
chk2 "A(impl) M120 del bash positional before push blocked" "$SBX" "$A" 'git $1push' 2
chk2 "A(impl) M120 del bash variable after git word blocked" "$SBX" "$A" 'git$x push' 2
chk2 "A(impl) M120 del bash variable inside quoted git word blocked" "$SBX" "$A" 'g$x\"it\" push' 2
chk2 "A(impl) M120 del ps scoped variable after push blocked" "$SBX" "$A" 'git push$env:TIDE_NOPE' 2
chk2 "A(impl) M120 del ps subexpression inside push blocked" "$SBX" "$A" 'git pu$($x)sh' 2
chk2 "A(impl) M120 del ps caret variable after push blocked" "$SBX" "$A" 'git push$^' 2
chk2 "A(impl) M120 del bash variable beside backtick blocked" "$SBX" "$A" 'git pu$x`y`sh' 2
chk2 "A(impl) M120 mark-pshs-sq glued head over blocked" "$SBX" "$A" 'echo x@'\''a'\''; echo '\''git push'\''' 2
chk2 "A(impl) M120 mark-pshs-dq glued head over blocked" "$SBX" "$A" 'echo x@\"a\"; echo '\''git push'\''' 2
chk2 "A(impl) M120 del stash list keeps its read exception allowed (negative control)" "$SBX" "$A" 'git stash$x list' 0
chk2 "A(impl) M120 del tag list keeps its read exception allowed (negative control)" "$SBX" "$A" 'git tag$x -l' 0
chk2 "A(impl) M120 del variable after a read word allowed (negative control)" "$SBX" "$A" 'git log --format=%H$x' 0
chk2 "A(impl) M120 del arithmetic inside push span over blocked" "$SBX" "$A" 'git pu$((0))sh' 2
chk2 "A(impl) M120 del mark keeps a dollar before a backtick pair allowed (negative control)" "$SBX" "$A" 'git push$`x`x' 0
chk2 "A(impl) M120 daily comma format allowed (negative control)" "$SBX" "$A" 'git log --format=%an,%ae' 0
chk2 "A(impl) M120 daily reflog brace allowed (negative control)" "$SBX" "$A" 'git rev-parse HEAD@{1}' 0
chk2 "A(impl) M120 daily email value allowed (negative control)" "$SBX" "$A" 'git -c user.email=a@b.c log' 0
# M120 rework 1: the prefilter drops $ (review round 0 blocker 1) and the span reading of an unresolved or early-closed
# substitution (blocker 2), with negative controls for reads the span keeps.
chk2 "A(impl) M120 rw1 prefilter dollar before empty ansi quote blocked" "$SBX" "$A" 'git pu$x$'\'''\''sh' 2
chk2 "A(impl) M120 rw1 prefilter dollar before empty locale quote blocked" "$SBX" "$A" 'git pu$x$\"\"sh' 2
chk2 "A(impl) M120 rw1 prefilter dollar before quoted git word blocked" "$SBX" "$A" 'g$x$'\''it'\'' push' 2
chk2 "A(impl) M120 rw1 span inner parentheses blocked" "$SBX" "$A" 'git pu$( (true) )sh' 2
chk2 "A(impl) M120 rw1 span ps empty array subexpression blocked" "$SBX" "$A" 'git pu$(@())sh' 2
chk2 "A(impl) M120 rw1 span ps script block subexpression blocked" "$SBX" "$A" 'git pu$(if(0){})sh' 2
chk2 "A(impl) M120 rw1 span newline inside subexpression blocked" "$SBX" "$A" 'git pu$(\ntrue\n)sh' 2
chk2 "A(impl) M120 rw1 span newline inside backticks blocked" "$SBX" "$A" 'git pu`\ntrue\n`sh' 2
chk2 "A(impl) M120 rw1 span nine nested substitutions blocked" "$SBX" "$A" 'git pu$($($($($($($($($(true)))))))))sh' 2
chk2 "A(impl) M120 rw1 span case pattern closes substitution blocked" "$SBX" "$A" 'git pu$(case x in x) esac)sh' 2
chk2 "A(impl) M120 rw1 del escaped backticks nested blocked" "$SBX" "$A" 'git pu`echo \\`x\\``sh' 2
chk2 "A(impl) M120 rw1 span keeps stash list read allowed (negative control)" "$SBX" "$A" 'echo $((1+2)); git stash list' 0
chk2 "A(impl) M120 rw1 span keeps tag last read allowed (negative control)" "$SBX" "$A" 'echo '\''$( (a) )'\''; git tag' 0
chk2 "A(impl) M120 rw1 span read without write word allowed (negative control)" "$SBX" "$A" 'git log $( (cd a; git rev-parse HEAD) )' 0
chk2 "A(impl) M120 rw1 del command substitution before a later one blocked" "$SBX" "$A" 'git pu$(x)sh $(y)' 2
chk2 "A(impl) M120 rw1 del braced variable before a later one blocked" "$SBX" "$A" 'git pu${x}sh ${y}' 2
chk2 "A(impl) M120 rw1 del backtick pair before a later one blocked" "$SBX" "$A" 'git pu`x`sh `y`' 2
# M120 rework 2: the span reading follows quotes, comments and nesting (review round 1 blocker 1), a deletion that
# leaves a line continuation (recommended 2) and a literal subst mark (minor 3).
chk2 "A(impl) M120 rw2 span later quoted closer blocked" "$SBX" "$A" 'git pu$( (true) )sh \"a)\"' 2
chk2 "A(impl) M120 rw2 span later brace blocked" "$SBX" "$A" 'git pu$( (true) )sh {a}' 2
chk2 "A(impl) M120 rw2 span earlier substitution blocked" "$SBX" "$A" 'echo $( (true) ) && git pu$( (true) )sh' 2
chk2 "A(impl) M120 rw2 span later substitution blocked" "$SBX" "$A" 'git pu$( (true) )sh && echo $( (true) )' 2
chk2 "A(impl) M120 rw2 span ps later quoted closer blocked" "$SBX" "$A" 'git pu$(@())sh \"x)\"' 2
chk2 "A(impl) M120 rw2 span case pattern before a later closer blocked" "$SBX" "$A" 'git pu$(case x in x) esac)sh \"a)\"' 2
chk2 "A(impl) M120 rw2 span inside a subshell blocked" "$SBX" "$A" '(git pu$( (true) )sh)' 2
chk2 "A(impl) M120 rw2 span case pattern inside unresolved substitution blocked" "$SBX" "$A" 'git pu$( (case x in x) esac) )sh' 2
chk2 "A(impl) M120 rw2 span two inner groups blocked" "$SBX" "$A" 'git pu$( (true); (true) )sh' 2
chk2 "A(impl) M120 rw2 span quoted paren inside blocked" "$SBX" "$A" 'git pu$( (echo \"(\" >/dev/null) )sh' 2
chk2 "A(impl) M120 rw2 span single quoted opener before blocked" "$SBX" "$A" 'echo '\''$( ('\'' && git pu$( (true) )sh' 2
chk2 "A(impl) M120 rw2 span opener in a comment blocked" "$SBX" "$A" 'echo a # $( (\ngit pu$( (true) )sh' 2
chk2 "A(impl) M120 rw2 span escaped paren inside blocked" "$SBX" "$A" 'git pu$( (echo \\( >/dev/null) )sh' 2
chk2 "A(impl) M120 rw2 del leaves a line continuation over blocked" "$SBX" "$A" 'git pu\\$x\nsh' 2
chk2 "A(impl) M120 rw2 del strips a literal subst mark over blocked" "$SBX" "$A" 'git pu\u0002sh $x' 2
chk2 "A(impl) M120 rw2 span stash list right before a substitution over blocked (M121)" "$SBX" "$A" 'git stash$( (true) ) list \"a)\"' 2
chk2 "A(impl) M120 rw2 span tag list right before a substitution over blocked (M121)" "$SBX" "$A" 'git tag$( (true) ) -l \"a)\"' 2
# M120 rework 3: the deletion patterns take a quoted string whole (review round 2 blocker 1) and the span reading
# opens a comment where each shell does (blocker 2)
chk2 "A(impl) M120 rw3 del quoted closer inside subexpression blocked" "$SBX" "$A" 'git pu$(: '\'')'\'' )sh' 2
chk2 "A(impl) M120 rw3 del quoted closer then a quoted word blocked" "$SBX" "$A" 'git pu$(: '\'')'\'' )sh \"x\"' 2
chk2 "A(impl) M120 rw3 span quoted closer beside an inner group blocked" "$SBX" "$A" 'git pu$(: '\'')'\''; (true) )sh' 2
chk2 "A(impl) M120 rw3 del quoted double quote and closer blocked" "$SBX" "$A" 'git pu$(: '\''\")'\'' )sh' 2
chk2 "A(impl) M120 rw3 del quoted brace inside braced variable blocked" "$SBX" "$A" 'git pu${x#'\''}'\''}sh' 2
chk2 "A(impl) M120 rw3 del double quoted brace inside braced variable blocked" "$SBX" "$A" 'git pu${x%\"}\"}sh' 2
chk2 "A(impl) M120 rw3 span escaped brace inside braced variable blocked" "$SBX" "$A" 'git pu${x#\\}}sh' 2
chk2 "A(impl) M120 rw3 del quoted closer in a braced variable in a subexpression blocked" "$SBX" "$A" 'git pu$(: ${x#'\'')'\''} )sh' 2
chk2 "A(impl) M120 rw3 span comment after a subshell blocked" "$SBX" "$A" '(true)#'\''\ngit pu$( (true) )sh' 2
chk2 "A(impl) M120 rw3 span ps comment after a quote blocked" "$SBX" "$A" 'echo '\''a'\''#'\''\ngit pu$( (true) )sh' 2
chk2 "A(impl) M120 rw3 span ps comment after a double quote blocked" "$SBX" "$A" 'echo \"a\"#'\''\ngit pu$( (true) )sh' 2
chk2 "A(impl) M120 rw3 span ps comment after an array blocked" "$SBX" "$A" 'echo @(1)#'\''\ngit pu$( (true) )sh' 2
chk2 "A(impl) M120 rw3 span ps comment after a member blocked" "$SBX" "$A" 'echo $x.Length#'\''\ngit pu$( (true) )sh' 2
chk2 "A(impl) M120 rw3 span ps comment after an index blocked" "$SBX" "$A" 'echo $x[0]#'\''\ngit pu$( (true) )sh' 2
chk2 "A(impl) M120 rw3 del stash list right before a substitution over blocked (M121)" "$SBX" "$A" 'git stash$(: '\'')'\'' ) list' 2
chk2 "A(impl) M120 rw3 del tag list right before a substitution over blocked (M121)" "$SBX" "$A" 'git tag$(: '\'')'\'' ) -l' 2
chk2 "A(impl) M120 rw3 span ps escaped quote before a hash over blocked (M121)" "$SBX" "$A" 'echo a`'\''#'\''\ngit pu$( (true) )sh' 2
# M121: the piece reading (a write word or git cut by substitutions, without following quotes, comments or nesting) --
# the review round 3 forms, the kinds of opener and closer, the characters M120 left out, its over blocks and reads it keeps.
chk2 "A(impl) M121 piece ps comment after an operator blocked" "$SBX" "$A" '$a =#'\''\ngit pu$( (true) )sh' 2
chk2 "A(impl) M121 piece ps comment after an assigned member blocked" "$SBX" "$A" '$a=$b.c#'\''\ngit pu$( (true) )sh' 2
chk2 "A(impl) M121 piece ps comment after a stream merge blocked" "$SBX" "$A" 'echo a 2>&1#'\''\ngit pu$( (true) )sh' 2
chk2 "A(impl) M121 piece ps comment after an array member blocked" "$SBX" "$A" 'echo 1,$x.Length#'\''\ngit pu$( (true) )sh' 2
chk2 "A(impl) M121 piece ps comment after a static member blocked" "$SBX" "$A" 'echo $x::y#'\''\ngit pu$( (true) )sh' 2
chk2 "A(impl) M121 piece ps comment after a question mark name blocked" "$SBX" "$A" 'echo $x?.y#'\''\ngit pu$( (true) )sh' 2
chk2 "A(impl) M121 piece ps escaped brace then text in a braced variable blocked" "$SBX" "$A" 'git pu${x`}y}sh' 2
chk2 "A(impl) M121 piece ps escaped brace at the end of a braced variable blocked" "$SBX" "$A" 'git pu${x`}}sh' 2
chk2 "A(impl) M121 piece whole word before an escaped brace blocked" "$SBX" "$A" 'git push${x`}y}' 2
chk2 "A(impl) M121 piece word cut twice blocked" "$SBX" "$A" 'git pu$( (true) )s$( (true) )h' 2
chk2 "A(impl) M121 piece git word cut blocked" "$SBX" "$A" 'g$( (true) )it push' 2
chk2 "A(impl) M121 piece git path cut blocked" "$SBX" "$A" '/usr/bin/gi$( (true) )t push' 2
chk2 "A(impl) M121 piece both words cut blocked" "$SBX" "$A" 'g$( (true) )it pu$( (true) )sh' 2
chk2 "A(impl) M121 piece ansi quote inside blocked" "$SBX" "$A" 'git pu$(: $'\''\\'\'''\'')sh' 2
chk2 "A(impl) M121 piece ps block comment inside blocked" "$SBX" "$A" 'git pu$(<# '\'' #>)sh' 2
chk2 "A(impl) M121 piece heredoc inside blocked" "$SBX" "$A" 'git pu$(cat <<'\''E'\'' >/dev/null\n'\''\nE\n)sh' 2
chk2 "A(impl) M121 piece case pattern with a paren inside blocked" "$SBX" "$A" 'git pu$(case x in (x) : '\'')'\'';; esac)sh' 2
chk2 "A(impl) M121 piece backticks across lines after a quote blocked" "$SBX" "$A" '(true)#'\''\ngit pu`\ntrue\n`sh' 2
chk2 "A(impl) M121 piece opener across a line continuation blocked" "$SBX" "$A" 'git pu$\\\n( (true) )sh' 2
chk2 "A(impl) M121 piece quoted opener swallows a marked word blocked" "$SBX" "$A" 'git -c a.b='\''$('\'' push$x -c a.b='\'')'\''' 2
chk2 "A(impl) M121 piece ps scoped name in a cut word blocked" "$SBX" "$A" 'git pu$( (true) )s$x:y'\'''\''h' 2
chk2 "A(impl) M121 piece braced quote in a double quoted word blocked" "$SBX" "$A" 'git push\"${x-'\''}\" a'\''}b'\''' 2
chk2 "A(impl) M121 piece ps name with a question mark blocked" "$SBX" "$A" 'git push$x?' 2
chk2 "A(impl) M121 piece quoted closer over blocked" "$SBX" "$A" 'git log --grep '\''pu$( x'\'' '\'')sh'\''' 2
chk2 "A(impl) M121 piece marked list word inside a substitution over blocked" "$SBX" "$A" 'x=$(git tag$x -l)' 2
chk2 "A(impl) M121 piece words apart from the substitution allowed (negative control)" "$SBX" "$A" 'git log pu $( (true) ) sh' 0
chk2 "A(impl) M121 piece closer before the opener allowed (negative control)" "$SBX" "$A" 'git log $( (true) )sh pu$x' 0
chk2 "A(impl) M121 piece closer of another kind allowed (negative control)" "$SBX" "$A" 'git log \"pu\\${x\" \"a)sh\"' 0
chk2 "A(impl) M121 piece cut word before git allowed (negative control)" "$SBX" "$A" 'echo pu$( (true) )sh; git status' 0
chk2 "A(impl) M121 piece longer word allowed (negative control)" "$SBX" "$A" 'git log xpu$( (true) )shed' 0
chk2 "A(impl) M121 piece daily read with substitutions allowed (negative control)" "$SBX" "$A" 'git log --format=%H $(git rev-parse HEAD)..${b} -- \"$(pwd)/push.txt\"' 0
chk2 "A(impl) M121 del bash name before a positional glued to git blocked" "$SBX" "$A" '$x$1git push' 2
chk2 "A(impl) M121 piece text apart from the closer allowed (negative control)" "$SBX" "$A" 'git log pu$( (true) ) sh' 0
chk2 "A(impl) M121 joined backtick reading of a list pattern over blocked" "$SBX" "$A" '1|%{git tag -l`;}' 2
chk2 "A(impl) M121 piece rw1 backslash in git before a cut word blocked" "$SBX" "$A" 'g\\it pu$( (true) )sh' 2
chk2 "A(impl) M121 piece rw1 backslash in git before a word at an opener blocked" "$SBX" "$A" 'g\\it push$( (true) )' 2
chk2 "A(impl) M121 piece rw1 git cut before a backslash blocked" "$SBX" "$A" 'g$( (true) )\\it push' 2
chk2 "A(impl) M121 piece rw1 git cut after a backslash blocked" "$SBX" "$A" 'g\\i$( (true) )t push' 2
chk2 "A(impl) M121 piece rw1 backslash in git at an opener blocked" "$SBX" "$A" 'g\\it$( (true) ) push' 2
chk2 "A(impl) M121 piece rw1 backslash in git after a path blocked" "$SBX" "$A" '/mingw64/bin/gi\\t pu$( (true) )sh' 2
chk2 "A(impl) M121 piece rw1 backslash in git after command blocked" "$SBX" "$A" 'command g\\it pu$( (true) )sh' 2
chk2 "A(impl) M121 piece rw1 backslash in a longer word allowed (negative control)" "$SBX" "$A" 'xg\\it pu$( (true) )sh' 0
chk2 "A(impl) M121 piece rw1 backslash in git before a read allowed (negative control)" "$SBX" "$A" 'g\\it log pu $( (true) ) sh' 0
# M121 rework 3: the ${ } of the PowerShell deletion rule (review round 2 recommendation 4), the comma of a joined line (minor 5),
# the curly quotes that the scanner now replaces by split on a long line.
chk2 "A(impl) M121 rw3 del ps51 comma before a braced variable blocked" "$SBX" "$A" 'git push,${x}' 2
chk2 "A(impl) M121 rw3 del ps51 comma before a braced variable holding a dollar blocked" "$SBX" "$A" 'git push,${a$b}' 2
chk2 "A(impl) M121 rw3 del ps51 comma before a braced variable after an open brace blocked" "$SBX" "$A" 'echo '\''${'\''; git push,${x}' 2
chk2 "A(impl) M121 rw3 piece comma before a joined line that starts with a blank over blocked" "$SBX" "$A" 'git $(x) push,\\\n origin' 2
chk2 "A(impl) M121 rw3 scan ps curly quotes around a separator blocked" "$SBX" "$A" 'echo \u2018a;b\u2019; git -C \u2018a b\u2019 push' 2
chk2 "A(impl) M121 rw3 del read with an escaped backtick left open allowed (negative control)" "$SBX" "$A" 'git log # `\\`\\`' 0
# 시나리오 11: phase=debug 가드 회귀 (M29 결정 2) — debug는 phase≠release이므로 가드 코드를
# 수정하지 않아도 기존 규칙이 그대로 적용된다: 쓰기는 차단, 읽기는 통과.
# 시나리오 10과 동일 취지로 읽기 통과 + 쓰기 차단을 같은 phase에서 함께 단언한다(음성 통제 —
# 통제가 없으면 가드에 debug 분기가 생겨 통째로 죽어도 읽기 케이스만 green이 된다).
printf 'debug\n' > "$A/.tide/phase"
# 읽기(통과, exit 0)
chk "A(debug) git log 통과 (이력 읽기)"                  "$SBX" "$A" "git log"                     0
chk "A(debug) git tag -l 통과 (태그 목록=읽기)"          "$SBX" "$A" "git tag -l"                  0
chk "A(debug) git show HEAD:path 통과 (이력 파일 읽기)"  "$SBX" "$A" "git show HEAD:README.md"     0
# 쓰기(차단, exit 2)
chk "A(debug) git commit 차단 (가드 무수정)"             "$SBX" "$A" "$BLOCK"                      2
chk "A(debug) git push 차단 (가드 무수정)"               "$SBX" "$A" "git push"                    2
chk "A(debug) git tag -a 차단 (주석 태그 생성=쓰기)"     "$SBX" "$A" "git tag -a v1 -m x"          2

# === 케이스 수 자기 정합 (M38-T01) ======================================
# 완주 가드(M37)는 러너가 **중단**되는 것을 잡지, 죽지 않고 **덜 도는** 것을 잡지 않는다 —
# 조건 분기가 시나리오를 건너뛰거나 비종료 오류가 케이스를 지나가면 아무도 모른다. 기대 케이스
# 수의 **단일 선언처는 이 하니스의 README**이며(규약: `docs/conventions.md`의 "문서 자기서술 정합"),
# 러너에 수를 하드코딩하지 않는 것이 요점이다. 선언을 못 읽으면(파일 없음·`cases` 토큰 없음)
# 추출이 빈 문자열이 되어 **FAIL**이다 — "못 읽어서 대조를 건너뛰고 통과"는 두지 않는다(자기 공허 금지).
# 이 케이스 자신도 한 건이라 계수가 순환하므로 **마지막 케이스**로 두고 `누계 + 1`과 비교한다
# (`tests/discover`의 F1과 동형 — 단언 이름·판정은 양 셸이 같다).
# 이 하니스의 `chk`는 훅 exit 코드 전용 시그니처라 여기서는 같은 계수기·같은 출력 골격으로
# 직접 판정한다(별도 단언 헬퍼를 만들지 않는다).
HARNESS_README="$REPO_ROOT/tests/multi-repo/README.md"
CC_DESC="case-count: README cases declaration == actual"
# **첫 매치 고정** — sed의 선행 `.*`는 탐욕이라 한 줄에 `cases:`가 둘이면 **마지막**을 집는데
# ps1의 `[regex]::Match`는 **첫 번째**를 집는다(M38 리뷰 사소 4의 실측: 같은 입력에 sed 7 ↔ .NET 42).
# `grep -o`는 매치를 파일·줄 순서대로 내므로 `head -1`이 곧 첫 매치다 — 양 셸 동형.
CC_GOT=$(grep -o 'cases:[^0-9]*[0-9][0-9]*' "$HARNESS_README" 2>/dev/null | head -1 |
         grep -o '[0-9][0-9]*' | head -1)
CC_WANT=$((pass + fail + 1))
if [ "$CC_GOT" = "$CC_WANT" ]; then
    pass=$((pass + 1)); printf 'PASS  %-58s (%s)\n' "$CC_DESC" "$CC_GOT"
else
    fail=$((fail + 1)); printf 'FAIL  %-58s (got %s, want %s)\n' "$CC_DESC" "$CC_GOT" "$CC_WANT"
fi

echo
echo "# 결과: PASS=$pass FAIL=$fail"
[ "$fail" -eq 0 ] || exit 1
echo "# 모든 시나리오 통과 — repo-root 인식·격리·폴백·읽기/쓰기 구분·phase=debug 확인됨"

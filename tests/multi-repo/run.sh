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

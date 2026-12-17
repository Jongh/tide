#!/bin/sh
# tide-guard — PreToolUse hook
# .tide/phase가 release가 아닌 동안 git commit/tag/push와 stash 쓰기를 차단한다.
# 상태 파일이 없으면 아무것도 차단하지 않는다. 이 무차단은 두 경우를 함께 덮는다 —
#   (a) tide 미사용 프로젝트(영향 없음), (b) tide 레포인데 phase가 아직 없는 상태.
# (b)가 보호 창이다: .tide/phase는 gitignore 대상이라 fresh clone·신규 머신·플러그인 설치 직후에는
# git 쓰기 보호가 0이고, 창은 phase가 실제로 기록될 때 닫힌다 — 호출만으로는 닫히지 않는다
# (phase를 아예 쓰지 않는 커맨드가 있고, 쓰는 커맨드도 전제조건 검사에서 중단되면 기록 전에 끝난다).
# 어느 커맨드가 쓰는지·언제 쓰는지는 docs/conventions.md "상태 파일 (.tide/phase)" 절과 각 SKILL이
# 단일 원본이다 — 여기에 명단을 복제하지 않는다.
# 매처가 Bash|PowerShell이라 Edit/Write 도구 경로는 훅을 타지 않고, phase를 기록하는 주체가 LLM이라
# 기계적 가드의 전제조건 자체가 프롬프트 규율이다 — 보호는 조건부다. 창·우회 표면은 고지 후 수용이며,
# 단일 원본 = docs/conventions.md "tide-guard hook" 절, 3.0 후보 등재는 "2.0 안정성" 절.

raw_input=$(cat)

# 입력 견고화 — 선두 잡음 관용 파싱. 훅 입력은 항상 최상위 JSON *객체*이므로, 첫 '{' 앞에 붙어
# 도착한 바이트는 무엇이든 버린다. 형태를 열거하지 않고 부류 전체를 닫는 방식이라 선두 UTF-8
# BOM(EF BB BF)뿐 아니라 임의의 비-JSON 선두 바이트도 같은 한 자리가 덮는다. ps1 사본과 같은
# 의미다 — 다만 거기서는 이 정규화만으로 부족해 stdin을 바이트로 받아 UTF-8로 직접 디코드하는
# 단계가 앞에 붙는다([Console]::In의 디코딩이 콘솔 입력 코드페이지를 따라 여는 중괄호까지
# 삼키기 때문이다). POSIX 가드는 `cat`이 바이트를 그대로 넘겨 그 축이 애초에 없으므로 이 한
# 자리로 같은 의미가 선다. 잡음이 없으면 무동작이고, '{'가 아예 없으면 자르지 않고
# 기존 경로(추출 실패 -> 보수적 폴백)를 그대로 탄다.
# 판정 **규칙**은 불변이지만 **판정 자체가 불변인 것은 아니다** — 잡음 때문에 파싱에 실패하던 입력이
# 이제 성공하므로 그 입력의 답은 **잡음 없는 같은 입력의 답과 같아진다**(= cwd가 가리킨 레포의 phase가
# 판정을 끈다). 방향은 한쪽이 아니다(폴백이 우연히 더 엄격했던 구성에서는 차단 -> 통과로 움직인다).
# 앞선 판본이 여기 "판정은 불변"이라 적었다가 M42 리뷰의 반례로 무너졌다 — ps1 사본에 같은 주석이 있다.
#
# **두 사본을 나눠 든다**(M42-T09). `raw_input` = 도착한 그대로의 입력, `input` = 정규화된 사본.
#   * `input`은 **구조 파싱에만** 쓴다 — `cwd`·`command` 추출(jq 경로·폴백 — `cwd`는 sed, `command`는 awk · M114) 두 자리뿐이다.
#   * 아래 `cmd` 추출이 실패했을 때 도는 **보수적 폴백 스캔은 `raw_input`을 훑는다.**
# 정규화한 문자열을 폴백에까지 물리면 첫 '{' 앞의 바이트가 **스캔 범위에서도** 사라진다. 실측:
# JSON이 아닌 원시 입력 `git commit -m "a{b}"`가 `{b}"`로 잘려 폴백이 git 쓰기를 못 보고 통과했다
# (수정 전 exit 0 / M42 이전 exit 2 — sh·pwsh 양쪽). 폴백의 존재 이유가 **파싱 불가 입력에서
# 과소 차단을 막는 것**이므로, 파싱을 돕자고 만든 절단이 그 자리의 시야를 좁혀서는 안 된다.
input=$raw_input
case $input in
    '{'*) : ;;
    *'{'*) input="{${input#*\{}" ;;
    *) : ;;
esac

# 명령이 실제 실행되는 작업 디렉터리(cwd)의 git 레포 루트에서 .tide/phase를 읽는다.
# 1) 훅 입력 JSON의 cwd 필드 → 2) git -C "$cwd" rev-parse --show-toplevel →
# 3) 못 구하면 기존 동작으로 폴백(${CLAUDE_PROJECT_DIR:-.}). 폴백해도 phase 없으면 무차단.
# 추출 경로: jq가 있으면 jq, 없으면 폴백(아래). `TIDE_GUARD_EXTRACT=sed`는 jq가 있어도 폴백을 타게 한다 —
# 두 경로가 같은 판정을 내는지 한 셸에서 묻는 하니스용 손잡이다(M114 · tests/multi-repo). 두 경로는 NUL 말고는 같은 글자를 낸다 — 아래 추출 주석이 그 범위를 적는다.
use_jq=0
if [ "${TIDE_GUARD_EXTRACT:-}" != sed ] && command -v jq >/dev/null 2>&1; then use_jq=1; fi

cwd=""
if [ "$use_jq" = 1 ]; then
    cwd=$(printf '%s' "$input" | jq -r '.cwd // empty')
else
    # 키를 JSON 구조 경계({·,·공백)로 앵커링해 "..._cwd" 같은 부분일치 오인을 줄인다(판정 불변).
    cwd=$(printf '%s' "$input" | sed -n 's/.*[{,[:space:]]"cwd"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')
    # sed 폴백은 JSON 이스케이프를 직접 푼다 (jq는 자동 처리).
    if [ -n "$cwd" ]; then
        cwd=$(printf '%s' "$cwd" | sed -e 's/\\\\/\\/g' -e 's/\\\//\//g')
    fi
fi

root=""
if [ -n "$cwd" ]; then
    root=$(git -C "$cwd" rev-parse --show-toplevel 2>/dev/null)
fi

if [ -n "$root" ]; then
    phase_file="$root/.tide/phase"
else
    phase_file="${CLAUDE_PROJECT_DIR:-.}/.tide/phase"
fi
[ -f "$phase_file" ] || exit 0

phase=$(head -n 1 "$phase_file" | tr -d '[:space:]')
[ "$phase" = "release" ] && exit 0

# ── git 쓰기/읽기 판정 ───────────────────────────────────────────────
# release가 아닌 phase에서 git *쓰기* 서브커맨드만 차단한다(읽기는 통과 — 맥락 파악용).
# verb(commit·tag·push·stash)는 git **서브커맨드 위치**에서만 본다 — git 뒤 전역 옵션(인자 소비형은
# 그 인자까지)을 건너뛴 첫 비-옵션 토큰. 옵션 값(--grep=commit)·경로(HEAD:src/tag.rs)·복합
# 서브커맨드 이름(commit-graph·cat-file commit)의 부분일치는 무시한다. tag는 읽기 옵션만/인자
# 없음이면 목록(읽기), 쓰기 옵션이나 목록 옵션 없는 위치 인자(태그명)면 생성/삭제(쓰기).
# stash는 list·show·create만 읽기이고 나머지 꼴은 stash 왕복(넣기·꺼내기·정리)이라 쓰기다(M113).
# 세그먼트는 `&` `|` `;`, 줄바꿈으로 가르고(CR은 토큰 글자다 — 아래 세그먼트 반복 주석 · M114 리뷰 라운드 4 차단 1), 치환은 바깥 명령에서 자리표시로 걷어 그 안을 따로 보며, 토큰의 서브셸 · 묶음
# 테두리는 벗긴 뒤 본다(M114). 한 세그먼트의 git 토큰은 모두 차례로 판정한다(M114 리뷰 라운드 6 차단 1). 걷어 낸 조각에 더해 걷지 않은 원문의 줄과 줄로 가르지 않은 원문도 판정해 하나라도 쓰기면 막는다. 원래 명령에 더해
# 줄을 이은 명령 · PowerShell 낱말 규칙으로 바꾼 명령 · CR을 지운 명령도 같게 읽는다(M114 재작업 5 · 6 — 읽기는 바꾸지 않고 더한다)
# (리뷰 라운드 3 차단 2 — 따옴표 안의 닫히지 않은 치환 머리가 바깥 명령을 삼켰다). 단일 원본 규약 = docs/conventions.md "tide-guard hook" 절. 집행 = tests/multi-repo.
# 세그먼트 판정은 awk 한 번으로 한다(M114 재작업 10) — 아래 `judge_awk`가 세그먼트(한 줄)마다 토큰을 가르고 판정해, 하나라도 쓰기면 `W`를 내고 멈춘다.
# 셸 함수로 짜던 판본은 지연이 둘이었다(M114 리뷰 라운드 9 차단 1 · 2): 테두리를 한 글자씩 `${_t%?}`로 벗겨 같은 테두리 글자가 길게 이어진 토큰
# 하나가 길이의 제곱으로 들었고(`git tag -l` + `)`×64000 + `; git push`가 sh 폴백 112초), 토큰을 위치 파라미터 번호(`eval "_x=\${$_k}"`)로
# 읽어 번호가 클수록 한 번 읽는 값이 들어 토큰 수보다 빨리 늘었다(`git tag -l` + `x `×80000이 쓰기 없이 82초). 훅 시간 제한을 넘기면 판정을 피한다.
# awk 판본은 토큰마다 꼬리와 머리를 자리 번호로 한 번에 벗기고, 토큰을 배열 번호로 읽는다 — 판정 규칙은 셸 판본과 같다. ps1 사본(Strip-Wrap ·
# Test-GitWriteSegment)과 같은 규칙이다. 토큰 구분자는 공백 · 탭이다(세그먼트는 줄 하나라 줄바꿈이 없다 — bash가 단어를 가르는 글자).
# 지연(M115): 토큰은 `split($0, R, " ")`로 가른다 — 정규식 `/[ \t]+/`로 가르면 BusyBox awk에서 토큰 수의 제곱으로 들었다(1MB 한 줄이 10분을 넘겼다).
# " " 가르기는 C의 공백 글자(공백 · 탭 · 줄바꿈 · CR · VT · FF) 줄기에서 가르는데, 판정 앞 `tr`이 CR · VT · FF를 `\001` · `\002` · `\003`으로 바꿔 두고
# 줄바꿈은 줄 끝이라 남는 구분자는 공백 · 탭뿐이다 — 토큰은 `/[ \t]+/`와 같다. 세 바이트는 판정이 따로 보지 않는 토큰 글자라 바꿔도 판정이 같다.
# 같은 줄은 두 번 판정하지 않고(`seen`), 토큰의 테두리 벗기기는 판정이 그 토큰을 읽을 때만 한다(`strip` · `isgit` · `tagcls`의 첫 글자 빠른 길 —
# 첫 글자 · 끝 글자가 테두리 · 옵션 · 리다이렉트 꼴이 아니면 벗겨도 같은 토큰이다). tag 인자의 갈래 셋은 한 배열 TF(쓰기 4 · 목록 2 · 위치 1의 합)에 쌓는다.
#
# 테두리(M114): 꼬리의 `)` `}` 백틱 `"`를 먼저 모두 벗기고, 남은 것의 머리에서 `(` `{` · PowerShell 묶음 머리 `@(` · 캐스트 `[형](`(첫 `](`까지)를
# 되풀이해 벗긴다(M114 리뷰 라운드 6 권장 2 — `@(git push)` · `[void](git push)`). 명령 치환 · 프로세스 치환은 여기서가 아니라 아래 세그먼트 분리
# 앞의 awk가 걷어 낸다(M114 재작업 2). git 토큰은 `git` · 경로가 붙은 `…/git` · 별칭을 피하는 `\git`과 그 `.exe` 꼴이다(M114 재작업 2).
#
# 한 세그먼트의 판정: 토큰의 테두리는 판정이 그 토큰을 읽을 때 벗긴 값으로 보고, 옵션 값은 원문 토큰 하나로 건너뛴다 — 테두리 문자만으로 된 값
# (`git -C {} push`의 `{}`)이 사라져 뒤 인자가 당겨지지 않는다(M114 리뷰 라운드 2 차단 1). 세그먼트의 git 토큰을 **모두** 차례로 판정한다(리뷰
# 라운드 6 차단 1 — git 앞의 명령 아닌 토큰 `GIT_DIR="/srv/git"` · `(git)`이 벗기면 git 꼴이 되어 첫 git으로 서던 판본은 뒤의 진짜 `git push`를
# 보지 않았다). 한 git의 판정이 쓰기가 아니면 그 git의 서브커맨드 자리부터 다음 git을 찾는다 — 옵션 값으로 건너뛴 토큰(`-C git`의 `git`)은 다시
# git 후보로 보지 않는다(리뷰 라운드 8 차단 2). 테두리만 있는 토큰(`{`)은 벗기면 빈 서브커맨드라 빈 값이 아니라 표지(`f`)로 찾았는지 가른다.
# stash는 하위 서브커맨드로 가른다(M113 · #74) — list · show · create는 읽기, 인자 없음 · 옵션 시작 · 그 밖은 쓰기. 하위 서브커맨드의 원문 머리에
# 테두리(`(` · `{` · `@(` · `[`)가 붙어 있으면 읽기로 보지 않는다(M114 재작업 8 — v2.75.0처럼 원문 토큰으로 가른다).
# tag의 판정은 그 tag 뒤부터 리다이렉트(또는 세그먼트 끝)까지의 인자 전부로 한다 — 쓰기 옵션이 있거나, 위치 인자가 있고 목록 옵션이 없으면 쓰기.
# 그 범위의 갈래 셋(쓰기 옵션 · 목록 옵션 · 위치 인자)은 세그먼트마다 한 번, 오른쪽에서 왼쪽으로 쌓아 자리마다 둔다(M114 리뷰 라운드 7 차단 2 —
# tag마다 끝까지 다시 읽던 판본은 tag 수 × 토큰 수가 들었다). 테두리를 벗겨야 옵션 꼴이나 리다이렉트 꼴이 되는 tag 인자는 위치 인자다(리뷰 라운드
# 7 차단 1 — bash는 `git tag {-d,v1}`을 중괄호 확장으로 `git tag -d v1`로 실행한다 · 리뷰 라운드 8 차단 1 — bash는 `{>x}`를 낱말 `{`와
# 리다이렉트로 읽는다). tag 인자의 갈래는 r 리다이렉트(판정 끝) · w 쓰기 옵션 · l 목록 옵션 · o 그 밖의 옵션 · p 위치 인자다.
# `git` 낱말이 없는 세그먼트는 쓰기일 수 없다 — 토큰을 가르지 않는다(M114 리뷰 라운드 2 사소 4).
judge_awk='
function strip(t,    e, p, c, q, np, k, pos) {
    e = length(t)
    if (!index("({@[", substr(t, 1, 1)) && !index(")}`\"", substr(t, e, 1))) return t
    while (e > 0 && index(")}`\"", substr(t, e, 1))) e--
    p = 1; np = -1; k = 0
    while (p <= e) {
        c = substr(t, p, 1)
        if (c == "(" || c == "{") { p++; continue }
        if (c == "@" && p < e && substr(t, p + 1, 1) == "(") { p += 2; continue }
        if (c != "[") break
        if (np < 0) { np = 0; for (q = 1; q < e; q++) if (substr(t, q, 1) == "]" && substr(t, q + 1, 1) == "(") pos[++np] = q }
        while (k < np && pos[k + 1] <= p) k++
        if (k >= np) break
        k++; p = pos[k] + 2
    }
    return (p <= e) ? substr(t, p, e - p + 1) : ""
}
function isgit(t) { if (!index(t, "git")) return 0; return t == "git" || t == "git.exe" || t ~ /[\/\\]git$/ || t ~ /[\/\\]git\.exe$/ }
function redir(t) { return t ~ /^(>|<|1>|2>|&>)/ }
function tagcls(raw,    t) {
    if (!index("-><12&({@[", substr(raw, 1, 1))) return "p"
    t = strip(raw)
    if (t ~ /^-/ && raw !~ /^-/) return "p"
    if (redir(t) && !redir(raw)) return "p"
    if (redir(t)) return "r"
    if (index(" -a --annotate -s --sign -u --local-user -m --message -F --file -e --edit -f --force -d --delete --create-reflog ", " " t " ")) return "w"
    if (t ~ /^-[mFu]./) return "w"
    if (index(" -l --list --contains --no-contains --points-at --merged --no-merged --column --no-column -i --ignore-case -v --verify --omit-empty ", " " t " ")) return "l"
    if (t == "-n" || t ~ /^-n[0-9]/) return "l"
    if (t == "--sort" || t ~ /^--sort=/ || t == "--format" || t ~ /^--format=/) return "l"
    if (t ~ /^-/) return "o"
    return "p"
}
function segw(n,    k, i, sb, f, t, tf, a, b, p, j, c) {
    k = 0; tf = 0
    while (k < n) {
        k++
        if (!index(T[k], "git") || !isgit(strip(T[k]))) continue
        i = k; sb = ""; f = 0
        while (i < n) {
            i++; t = strip(T[i])
            if (index(" -C -c --git-dir --work-tree --namespace --super-prefix --exec-path ", " " t " ")) { i++; continue }
            if (t ~ /^-/) continue
            sb = t; f = 1; break
        }
        if (f) k = i - 1; else k = n
        if (sb == "commit" || sb == "push") return 1
        if (sb == "stash") {
            if (i >= n) return 1
            i++
            if (T[i] ~ /^(\(|\{|@\(|\[)/) return 1
            t = strip(T[i])
            if (t == "list" || t == "show" || t == "create") continue
            return 1
        }
        if (sb != "tag") continue
        if (!tf) {
            a = 0; b = 0; p = 0
            for (j = n; j > 0; j--) {
                c = tagcls(T[j])
                if (c == "p") p = 1
                else if (c == "r") { a = 0; b = 0; p = 0 }
                else if (c == "w") a = 1
                else if (c == "l") b = 1
                TF[j] = a * 4 + b * 2 + p
            }
            tf = 1
        }
        i++
        if (i > n) continue
        c = TF[i]
        if (c >= 4) return 1
        if (c == 1) return 1
    }
    return 0
}
{
    if (!index($0, "git") || seen[$0]++) next
    m = split($0, R, " "); n = 0
    for (j = 1; j <= m; j++) if (R[j] != "") T[++n] = R[j]
    if (segw(n)) { print "W"; exit }
}'

# 실제 셸 명령을 추출한다(서브커맨드 판정용) — 추출은 **정규화된 `input`** 위에서 한다.
# 추출 실패 시 보수적으로 기존 부분일치 규칙으로 폴백하며, 그 스캔은 **정규화되지 않은
# `raw_input`**을 훑는다(위 정규화 블록 주석 참조) — 파싱 불가 입력에서 과소 차단을 막는다.
# 폴백 경로는 awk로 JSON 문자열을 왼쪽부터 한 번 읽어 이스케이프를 푼다(M114). 앞선 sed 경로는 값을
# `[^"]*`로 잘라 이스케이프된 따옴표(`\"`)에서 명령이 끊겼고(뒤의 `&& git commit`이 보이지 않았다),
# `\n` · `\r` · `\t`를 풀지 않아 여러 줄 · 탭으로 이은 명령이 한 세그먼트로 남았다 — jq 경로와 판정이 갈렸다.
# 왼쪽부터 한 번 읽으므로 `\\n`(역슬래시 뒤의 n)은 개행이 아니라 `\n` 두 글자로 남는다. 이스케이프는 jq와 같은 글자로 푼다 —
# `\b` · `\f`는 BS · FF로, `\uXXXX`는 그 코드포인트의 UTF-8 바이트로(`\u0026` = `&`가 세그먼트 구분자다), 서로게이트 짝은 한 글자로,
# 짝 없는 서로게이트는 U+FFFD로 푼다. NUL만 `_`로 둔다(셸 문자열에 담을 수 없다). 아래 PowerShell 낱말 규칙의 덧읽기가 NBSP · U+2028 같은
# 글자를 알아봐야 하므로 ASCII 밖 글자를 `_`로 뭉개던 판본(M114 리뷰 라운드 2 사소 2)을 바꿨다(M114 리뷰 라운드 5 권장 2). `\b` · `\f` ·
# `\u00e9`를 공백으로 풀던 판본은 `git -c a=b\fc commit` · `git tag x\u00e9-l`을 잘못 읽었다(리뷰 라운드 4 차단 1 · 라운드 2 사소 2).
# 키가 없거나 문자열이 닫히지 않으면 빈 값 — 아래 보수적 폴백 스캔으로 간다.
# 지연(M115): 큰 문자열에 덧붙이지 않고, 큰 문자열을 글자마다 읽지 않는다 — `s = s …`는 mawk · BusyBox awk에서 매번 복사라 크기의 제곱이었고,
# BusyBox awk의 `substr`은 부를 때마다 문자열 길이를 처음부터 세어 글자마다 부르면 크기의 제곱이었다. 줄이 하나면 그 줄이 곧 입력이고,
# 여럿이면 줄을 반씩 나눠 잇는다(`jn` — 한 번에 잇는 길이가 매 층 입력 크기라 크기 × log 줄 수). 키는 같은 정규식의 가장 왼쪽 일치로 찾는다.
# 값은 역슬래시로 갈라(`split`) 조각마다 푼다 — 조각 하나는 「이스케이프 한 글자 + 다음 역슬래시까지의 글자」이고, 닫는 따옴표는 조각 안에서
# `index`로 찾는다. 글자 단위가 아니라 이스케이프 단위로 일하므로 이스케이프가 없는 긴 구간은 C 수준 연산 한 번이다. `\u`의 네 글자와
# 서로게이트 짝의 여섯 글자는 조각 경계(역슬래시)를 넘어 읽을 수 있어 커서(`CK` 조각 · `CJ` 자리)로 읽는다(`take` — 한 번에 여섯 글자 이하).
# 푼 조각은 배열 O에 모으고 닫는 따옴표를 만났을 때만 한꺼번에 낸다 — 닫히지 않으면 아무것도 내지 않아 빈 값이 그대로다.
if [ "$use_jq" = 1 ]; then
    cmd=$(printf '%s' "$input" | jq -r '.tool_input.command // empty')
else
    cmd=$(printf '%s' "$input" | LC_ALL=C awk '
        function hex4(p,    v, k) {
            v = 0; p = tolower(p)
            for (k = 1; k <= 4; k++) v = v * 16 + index("0123456789abcdef", substr(p, k, 1)) - 1
            return v
        }
        function utf8(v) {
            if (v == 0) return "_"
            if (v < 128) return sprintf("%c", v)
            if (v < 2048) return sprintf("%c%c", 192 + int(v / 64), 128 + v % 64)
            if (v < 65536) return sprintf("%c%c%c", 224 + int(v / 4096), 128 + int(v / 64) % 64, 128 + v % 64)
            return sprintf("%c%c%c%c", 240 + int(v / 262144), 128 + int(v / 4096) % 64, 128 + int(v / 64) % 64, 128 + v % 64)
        }
        function jn(lo, hi,    mid) {
            if (lo == hi) return L[lo]
            mid = int((lo + hi) / 2)
            return jn(lo, mid) "\n" jn(mid + 1, hi)
        }
        function take(cnt,    r, p, n, a) {
            r = ""
            while (cnt > 0) {
                p = P[CK]; n = length(p)
                if (CJ <= n) { a = n - CJ + 1; if (a > cnt) a = cnt; r = r substr(p, CJ, a); CJ += a; cnt -= a; continue }
                if (CK >= M) break
                r = r "\\"; CK++; CJ = 1; cnt--
            }
            return r
        }
        function rest(    t, q) {
            t = (CJ == 1) ? P[CK] : substr(P[CK], CJ)
            q = index(t, "\"")
            if (q) { O[++on] = substr(t, 1, q - 1); for (q = 1; q <= on; q++) printf "%s", O[q]; exit }
            O[++on] = t
        }
        BEGIN { E["n"] = "\n"; E["r"] = "\r"; E["t"] = "\t"; E["b"] = "\b"; E["f"] = "\f" }
        { L[NR] = $0 }
        END {
            if (NR == 0) exit
            s = (NR == 1) ? L[1] : jn(1, NR)
            if (!match(s, /"command"[ \t\r\n]*:[ \t\r\n]*"/)) exit
            M = split(substr(s, RSTART + RLENGTH), P, "\\"); s = ""
            on = 0; CK = 1; CJ = 1; rest()
            while (1) {
                if (CK >= M) exit
                if (CK + 1 == M && P[M] == "") exit
                CK++; p = P[CK]
                if (p == "") { O[++on] = "\\"; CK++; CJ = 1; rest(); continue }
                d = substr(p, 1, 1)
                if (d != "u") { O[++on] = (d in E) ? E[d] : d; CJ = 2; rest(); continue }
                CJ = 2; v = hex4(take(4))
                if (v >= 55296 && v < 56320) {
                    sk = CK; sj = CJ
                    if (take(2) == "\\u" && (w = hex4(take(4))) >= 56320 && w < 57344) v = 65536 + (v - 55296) * 1024 + (w - 56320)
                    else { CK = sk; CJ = sj; v = 65533 }
                } else if (v >= 55296 && v < 57344) v = 65533
                O[++on] = utf8(v); rest()
            }
        }')
fi

block_msg="tide-guard: '$phase' 단계에서는 git 쓰기(commit·태그 생성/삭제·push·stash 쓰기)가 차단됩니다 — 읽기는 허용됩니다. git 쓰기는 /tide:release 단계에서만 가능합니다."

if [ -n "$cmd" ]; then
    # 세그먼트 구분자는 `&` `|` `;`와 줄바꿈이다(여러 줄 명령의 둘째 줄부터를 따로 본다). 토큰 구분자는 공백 · 탭 · 줄바꿈뿐이다 — bash가 단어를 가르는 글자다.
    # CR은 줄 끝에 있어도 토큰 글자로 둔다 — Linux bash는 CR에서 단어를 가르지 않는다(M114 리뷰 라운드 4 차단 1 — CR을 공백으로 읽던 판본은
    # `git -c a=b` CR `c commit`을 지나보냈다). Git Bash의 bash는 단어 안의 CR을 지우고 실행하므로(`pu` CR `sh`가 `push`다) CR이 있으면 CR을 모두 지운 명령을
    # 한 번 더 읽는다 — 두 읽기 중 하나라도 쓰기면 막는다. 줄 끝 `\`의 줄 잇기는 덧읽기다 — 줄 끝 역슬래시가 홀수 개일 때만 잇고 사이에 공백을 넣지 않은
    # 명령을 원래 명령에 더해 읽는다(bash가 주석 밖에서 그렇게 잇는다 · 짝수 개는 이스케이프된 역슬래시다 — M114 리뷰 라운드 4 사소 4). 주석 안 ·
    # PowerShell 명령의 줄 끝 `\`는 줄 잇기가 아니므로 잇지 않은 원래 명령도 늘 읽는다(M114 리뷰 라운드 5 차단 1 — 이은 명령만 읽던 판본은
    # `# note\` 줄바꿈 `git push`를 지나보냈다). PowerShell 도구 명령도 이 훅을 타므로(매처 Bash|PowerShell) PowerShell 낱말 규칙으로 바꾼 명령 —
    # CR은 줄바꿈, 줄 끝 백틱은 줄 잇기, VT · FF · 유니코드 공백(UTF-8 바이트열)은 공백 — 도 읽는다(리뷰 라운드 5 권장 2).
    # 치환(`$(…)` · `<(…)` · `>(…)` · 백틱 쌍)은 awk가 걷어 낸다(M114 재작업 2): 바깥 명령에서는 치환 구간을 자리표시 `_S_`로 바꾸고,
    # 치환 안의 명령은 따로 한 줄로 낸다. 그래서 바깥 git의 서브커맨드도(`git -C $(pwd) push`), 치환 안의 git도(`x=$(git stash)y`)
    # 각자 자기 세그먼트에서 판정된다(M114 리뷰 라운드 1 차단 1: 치환 머리를 구분자로 쓰던 판본은 바깥 명령을 머리에서 잘랐다).
    # 괄호 짝은 치환 안에서만 세고, 치환 안의 `$` `<` `>`는 닫는 괄호가 아니다(리뷰 라운드 3 차단 3 — 닫기 갈래로 떨어져 치환을 일찍 닫았다).
    # 따옴표는 보지 않는다 — 그래서 끝에 원문(줄마다)과 줄로 가르지 않은 원문을 함께 낸다. ps1 사본의 Split-Subst와 같은 규칙이다.
    # 갈라 낸 세그먼트는 위 `judge_awk`가 한 번에 판정한다(M114 재작업 10). 그 앞에서 CR을 `\001`로 바꾼다 — 세그먼트 끝에 온 CR을 Git Bash의 gawk가
    # 텍스트 모드로 읽으며 지우면 CR이 토큰 글자라는 위 규칙이 깨진다. 판정은 CR을 따로 보지 않으므로 두 글자는 판정에서 같다. VT · FF도 같은 까닭으로
    # `\002` · `\003`으로 바꾼다(M115 — 판정 awk의 " " 가르기가 그 글자에서 가르지 않게).
    # 지연(M115): 명령을 한 문자열로 잇지 않는다 — 위 추출 awk와 같은 까닭이다(이어 붙이기는 mawk · BusyBox awk에서 매번 복사,
    # BusyBox awk의 `substr`은 부를 때마다 길이를 센다). 줄(레코드)은 배열 L에 두고, 빠른 길과 글자 길로 가른다.
    #   빠른 길 — 어느 줄에도 치환 · 괄호 글자(`$` `<` `>` 백틱 `(` `)`), CR · VT · FF, 유니코드 공백의 첫 바이트(`\302` `\341` `\342` `\343`)가 없고
    #   마지막이 아닌 줄이 역슬래시로 끝나지 않으면, 치환 걷기는 원문 한 줄을 내고 덧읽기 넷(줄 잇기 · PowerShell 낱말 규칙 · CR 지우기 · 그 줄 잇기)은
    #   원문과 같아 다시 훑지 않는다. 그래서 내는 것은 원문 · 원문 · 줄바꿈을 공백으로 바꾼 원문 세 줄이고, 줄마다 `printf`로 낸다(검사도 줄마다 C 수준 연산).
    #   글자 길 — 그 밖이면 줄을 글자 배열 S로 옮겨(`split(…, "")`) 글자를 배열 번호로 읽는다. 덧읽기도 배열에서 배열로 만들고, 바꾼 자리가
    #   있었는지를 표지로 들어 「바뀐 문자열만 다시 훑는다」를 문자열 비교 없이 지킨다. 치환 걷기의 버퍼는 원본 배열의 구간 목록으로 들고
    #   낼 때 그 구간을 길이 512 이하 조각으로 낸다.
    # 두 길 모두 내는 줄의 집합과 차례(바이트까지)는 문자열로 짜던 판본과 같다.
    # 셸 빠른 길(M115): 명령에 위 글자와 역슬래시가 하나도 없으면(`tr -cd`로 센다 — Git Bash의 grep은 CR을 먼저 떼어 쓰지 않는다) awk를 부르지 않고
    # 같은 세 줄을 `printf`와 `tr`로 낸다. 줄이 많은 명령에서 awk가 줄마다 드는 비용(BusyBox awk에서 줄 26만 개에 13초)을 피한다.
    # 역슬래시가 있으면 awk로 간다 — awk의 빠른 길은 마지막이 아닌 줄 끝의 역슬래시만 보므로 그 밖의 역슬래시는 거기서 받는다.
    special=$(printf '%s' "$cmd" | LC_ALL=C tr -cd '$<>`()\\\r\013\014\302\341\342\343')
    if [ -z "$special" ]; then
    verdict=$( { printf '%s\n%s\n' "$cmd" "$cmd"; printf '%s' "$cmd" | tr '\n' ' '; printf '\n'; } |
        tr '&|;\r\013\014' '\n\n\n\001\002\003' | LC_ALL=C awk "$judge_awk")
    else
    verdict=$(printf '%s' "$cmd" | LC_ALL=C awk '
        function emit(A, a, b, sp,    k, o, ol, c) {
            o = ""; ol = 0
            for (k = a; k <= b; k++) {
                c = A[k]; if (sp && c == "\n") c = " "
                o = o c
                if (++ol >= 512) { printf "%s", o; o = ""; ol = 0 }
            }
            if (ol) printf "%s", o
        }
        function seg(id, a, b) { if (b >= a) { NS[id]++; SA[id, NS[id]] = a; SB[id, NS[id]] = b } }
        function lit(id) { NS[id]++; SA[id, NS[id]] = 0 }
        function pbuf(A, id,    j) {
            for (j = 1; j <= NS[id]; j++) { if (SA[id, j]) emit(A, SA[id, j], SB[id, j], 0); else printf "%s", "_S_" }
            printf "\n"
        }
        function prep(A, n, B,    a, z, b, k, nb, cont, hi) {
            nb = 0; PCHG = 0; cont = 0
            if (n == 0) return 0
            for (a = 1; ; a = z + 1) {
                z = a; while (z <= n && A[z] != "\n") z++
                b = 0; while (b < z - a && A[z - 1 - b] == "\\") b++
                if (a > 1 && !cont) B[++nb] = "\n"
                hi = z - 1
                if (b % 2 && z <= n) { hi = z - 2; PCHG = 1 }
                for (k = a; k <= hi; k++) B[++nb] = A[k]
                cont = b % 2
                if (z > n) break
            }
            return nb
        }
        function psform(A, n, B,    k, nq, nb, c, T) {
            nq = 0; QCHG = 0
            for (k = 1; k <= n; k++) { c = A[k]; if (c == "\r") { c = "\n"; QCHG = 1 }; T[++nq] = c }
            T[nq + 1] = ""; nb = 0; k = 1
            while (k <= nq) {
                if (T[k] == "`" && T[k + 1] == "\n") { QCHG = 1; k += 2; continue }
                B[++nb] = T[k]; k++
            }
            n = nb; nb = 0; k = 1
            while (k <= n) {
                c = B[k]
                if (c == "\013" || c == "\014") { B[++nb] = " "; QCHG = 1; k++; continue }
                if (c == "\302" && (B[k + 1] == "\205" || B[k + 1] == "\240")) { B[++nb] = " "; QCHG = 1; k += 2; continue }
                if (c == "\341" && B[k + 1] == "\232" && B[k + 2] == "\200") { B[++nb] = " "; QCHG = 1; k += 3; continue }
                if (c == "\343" && B[k + 1] == "\200" && B[k + 2] == "\200") { B[++nb] = " "; QCHG = 1; k += 3; continue }
                if (c == "\342" && B[k + 1] == "\201" && B[k + 2] == "\237") { B[++nb] = " "; QCHG = 1; k += 3; continue }
                if (c == "\342" && B[k + 1] == "\200" && index("\200\201\202\203\204\205\206\207\210\211\212\250\251\257", B[k + 2]) && B[k + 2] != "") { B[++nb] = " "; QCHG = 1; k += 3; continue }
                B[++nb] = c; k++
            }
            return nb
        }
        function scan(A, n,    d, i, c, st, bt, par, bid) {
            d = 0; st = 1; bid[0] = ++NB
            for (i = 1; i <= n; i++) {
                c = A[i]
                if (c != "$" && c != "<" && c != ">" && c != "`" && c != "(" && c != ")") continue
                if ((c == "$" || c == "<" || c == ">") && i < n && A[i + 1] == "(") {
                    seg(bid[d], st, i - 1); lit(bid[d]); d++; bid[d] = ++NB; bt[d] = 0; par[d] = 0; i++; st = i + 1; continue
                }
                if (c == "`") {
                    seg(bid[d], st, i - 1); st = i + 1
                    if (d > 0 && bt[d]) { pbuf(A, bid[d]); d--; continue }
                    lit(bid[d]); d++; bid[d] = ++NB; bt[d] = 1; continue
                }
                if (d == 0 || bt[d] || c == "$" || c == "<" || c == ">") continue
                if (c == "(") par[d]++
                else if (par[d] > 0) par[d]--
                else { seg(bid[d], st, i - 1); st = i + 1; pbuf(A, bid[d]); d-- }
            }
            seg(bid[d], st, n)
            while (d > 0) { pbuf(A, bid[d]); d-- }
            pbuf(A, bid[0])
            emit(A, 1, n, 0); printf "\n"
            emit(A, 1, n, 1); printf "\n"
        }
        { L[NR] = $0 }
        END {
            for (k = 1; k <= NR; k++) {
                r = L[k]
                if (match(r, "[$<>`()\r\013\014]") || index(r, "\302") || index(r, "\341") || index(r, "\342") || index(r, "\343")) break
                if (k < NR && substr(r, length(r), 1) == "\\") break
            }
            if (k > NR) {
                for (j = 1; j <= 3; j++) {
                    for (k = 1; k <= NR; k++) printf "%s%s", L[k], (k < NR ? (j < 3 ? "\n" : " ") : "")
                    printf "\n"
                }
                exit
            }
            n = 0
            for (k = 1; k <= NR; k++) {
                if (k > 1) S[++n] = "\n"
                m = split(L[k], C, ""); for (j = 1; j <= m; j++) { S[++n] = C[j]; if (C[j] == "\r") cr = 1 }
            }
            scan(S, n); np = prep(S, n, P); if (PCHG) scan(P, np)
            nq = psform(S, n, Q); if (QCHG) scan(Q, nq)
            if (cr) {
                nx = 0; for (k = 1; k <= n; k++) if (S[k] != "\r") X[++nx] = S[k]
                scan(X, nx); ny = prep(X, nx, Y); if (PCHG) scan(Y, ny)
            }
        }' | tr '&|;\r\013\014' '\n\n\n\001\002\003' | LC_ALL=C awk "$judge_awk")
    fi
    if [ "$verdict" = W ]; then
        echo "$block_msg" >&2
        exit 2
    fi
    exit 0
else
    # 보수적 폴백 — **원본**(`raw_input`)을 훑는다. 정규화 사본을 쓰면 첫 '{' 앞의 git 쓰기가
    # 스캔 범위 밖으로 나간다(위 정규화 블록의 실측).
    if printf '%s' "$raw_input" | grep -Eq 'git[^&|;]*[^a-zA-Z](commit|tag|push|stash)([^a-zA-Z]|$)'; then
        echo "$block_msg" >&2
        exit 2
    fi
    exit 0
fi

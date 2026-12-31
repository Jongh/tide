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
# 서브커맨드 이름(commit-graph·cat-file commit)의 부분일치는 무시한다. tag는 인자 없음이나 목록 옵션(git을 목록 모드에
# 들게 하는 옵션뿐 — M117)과 함께면 목록(읽기), 쓰기 옵션이나 목록 옵션 없는 위치 인자(태그명)면 생성/삭제(쓰기).
# 리다이렉트 토큰은 판정 자리에서 걷고, 한 낱말 안에서 닫힌 따옴표 · 역슬래시로 감싼 git · 서브커맨드는 푼 값으로 본다(M117).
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
# tag의 판정은 그 tag 뒤부터 세그먼트 끝까지의 인자 전부로 한다(리다이렉트 토큰은 아래 주 블록이 이미 걷었다 — M117 · `#`로 시작하는 토큰부터는 주석이라 세지 않는다 — 재작업 3) — 쓰기 옵션이 있거나, 위치 인자가 있고 목록 옵션이 없으면 쓰기.
# 그 범위의 갈래 셋(쓰기 옵션 · 목록 옵션 · 위치 인자)은 세그먼트마다 한 번, 오른쪽에서 왼쪽으로 쌓아 자리마다 둔다(M114 리뷰 라운드 7 차단 2 —
# tag마다 끝까지 다시 읽던 판본은 tag 수 × 토큰 수가 들었다). 테두리를 벗겨야 옵션 꼴이나 리다이렉트 꼴이 되는 tag 인자는 위치 인자다(리뷰 라운드
# 7 차단 1 — bash는 `git tag {-d,v1}`을 중괄호 확장으로 `git tag -d v1`로 실행한다 · 리뷰 라운드 8 차단 1 — bash는 `{>x}`를 낱말 `{`와
# 리다이렉트로 읽는다 — 아래 주 블록이 첫 `<` `>` 앞에서 잘라 `{`만 남긴다). tag 인자의 갈래는 w 쓰기 옵션 · l 목록 옵션 · v 값을 받는 옵션(`--sort` · `--format` ·
# `--cleanup` — 다음 토큰은 그 값이라 o로 둔다) · o 그 밖의 옵션 · p 위치 인자다(M117). 목록 옵션은 git을 목록 모드에 들게 하는 옵션뿐이다 — `-i` · `--sort` 등은 o다.
# 묶은 짧은 옵션은 글자를 왼쪽부터 읽어 쓰기 글자면 w, `n`(뒤는 그 값)이나 `l` `v`가 있으면 l이다(M117).
# 리다이렉트(M117): 주 블록이 토큰을 가를 때 숫자 fd 머리 뒤 `<` `>`로 시작하는 토큰을 걷고(연산자만 있으면 다음 토큰까지), 낱말에 붙은 리다이렉트는
# 첫 `<` `>` 앞에서 자르며 잘린 꼬리가 연산자뿐이면 다음 토큰도 건너뛴다. `>&` `<&` `&>` `>|`의 `&` `|`는 아래 분리 awk의 emit이 지운다(세그먼트 구분자가 아니다).
# `<` `>`가 없는 세그먼트는 이 일을 건너뛴다. 이름 붙은 fd 머리(`{fd}>x`)는 숫자 fd 머리와 같다. 역슬래시 · 백틱 바로 뒤의 `<` `>`는 이스케이프된 글자라 리다이렉트가 아니다 —
# 세 일(emit의 `&` `|` 지우기 · `rpos`의 자르기 · 꼬리 건너뛰기) 모두 그렇게 본다(M117 재작업 1 · 리뷰 차단 1).
# 감싼 낱말(M117): `unq`는 한 낱말 안에서 닫힌 따옴표 · 역슬래시 · ANSI-C 따옴표(`$'…'` — 이스케이프 열은 해독하지 않고 역슬래시만 뗀다)를 푼다
# (닫히지 않거나 끝이 홀로 선 역슬래시면 원문 · 256글자를 넘으면 풀지 않는다). git 자리(`gitat`)와 그 뒤 전역 옵션 · 서브커맨드 자리에서만 쓴다(옵션 자리는 M117 재작업 1). 세그먼트 앞검사는 `git` 낱말이나 그 사이에 따옴표 · 역슬래시 · `$`만 든 꼴(GRE — `g$'it'` · M117 재작업 2)을 대소문자 없이 본다(`git`이 없는 줄은 g · G가 없으면 정규식 없이 넘기고 — BusyBox 정규식은 묶음 안의 `$`로 눈에 띄게 느려졌다 — 소문자 앞검사에 걸리지 않은 줄은 대문자 G · I · T가 있을 때만 `tolower`로 한 번 더 본다). 대문자 G · I · T가 든 세그먼트에서만(`UP`) 소문자로 바꿔 git 낱말로 보이는 토큰을 `git`으로 고쳐 둔다(`nrm` — 옵션 값 · 위치 인자 자리의 `GIT`도 `git`이 되지만 판정은 같다). 줄마다 · 토큰마다 대소문자를 다루거나 정규식을 하나 더 돌리면, 또 토큰 배열을 함수 인자로 넘기면 BusyBox awk에서 x-lines · push-tail · quoted-git이 눈에 띄게 느려졌다(재작업 2 실측 — 그래서 `T`는 전역이고 `toks`가 그것을 채운다).
# 명령 낱말 git은 대소문자를 가리지 않는다(`GIT push` — Windows · macOS 파일 시스템에서 실행된다 · ps1 사본과 같다 · M117 재작업 2).
# 공백 든 경로의 git도 git 토큰이다(`isgit`은 공백을 기각하지 않는다 — `& 'C:\Program Files\Git\cmd\git.exe' push` · M117 재작업 3).
# 두 모드(M118): 원래 읽기(`jdg`)에서는 `-v PM=1`로 돌아 tag 위치 인자만으로 선 쓰기를 곧장 막지 않고 `TP`로 남겨 END에서 `P`를 낸다 — 그 판단은
# 아래 낱말 스캐너가 내린다. 스캐너 조각을 읽을 때는 `-v FIN=1`로 돈다 — 조각은 이미 따옴표가 풀리고 주석이 걷혔으므로 `unq` · tag 뒤 `#` 주석 규칙 ·
# `rpos`의 이스케이프 건너뛰기를 쓰지 않고(따옴표 안 글자는 스캐너가 \004 · \005 · \006으로 가려 두었다) tag 위치 인자도 곧장 쓰기다.
# `git` 낱말이 없는 세그먼트는 쓰기일 수 없다 — 토큰을 가르지 않는다(M114 리뷰 라운드 2 사소 4).
judge_awk='
BEGIN { QRE = "[\"\047\\\\]"; GRE = "g[\"\047\\\\$]*i[\"\047\\\\$]*t" }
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
function unq(t,    n, k, c, s, o) {
    n = length(t); if (n > 256) return t
    o = ""; s = 0
    for (k = 1; k <= n; k++) {
        c = substr(t, k, 1)
        if (s == 1) { if (c == "\047") s = 0; else o = o c; continue }
        if (s == 3) { if (c == "\047") s = 0; else if (c == "\\" && k < n) { k++; o = o substr(t, k, 1) } else o = o c; continue }
        if (s == 2) {
            if (c == "\"") { s = 0; continue }
            if (c == "\\" && k < n && index("\"\\$`", substr(t, k + 1, 1))) { k++; o = o substr(t, k, 1); continue }
            o = o c; continue
        }
        if (c == "$" && k < n && index("\047\"", substr(t, k + 1, 1))) { k++; s = (substr(t, k, 1) == "\047") ? 3 : 2; continue }
        if (c == "\047") { s = 1; continue }
        if (c == "\"") { s = 2; continue }
        if (c == "\\") { if (k >= n) return t; k++; o = o substr(t, k, 1); continue }
        o = o c
    }
    return s ? t : o
}
function rpos(r,    k, n, c) {
    n = length(r)
    for (k = 1; k <= n; k++) {
        c = substr(r, k, 1)
        if (!FIN && (c == "\\" || c == "`")) { k++; continue }
        if (c == "<" || c == ">") return k
    }
    return 0
}
function quoted(t) { return t ~ QRE }
function gitat(r) {
    if (index(r, "git") && isgit(strip(r))) return 1
    return !FIN && quoted(r) && r ~ GRE && isgit(strip(unq(r)))
}
function nrm(n,    k) { for (k = 1; k <= n; k++) if ((index(T[k], "G") || index(T[k], "I") || index(T[k], "T")) && gitat(tolower(T[k]))) T[k] = "git" }
function toks(R, m,    j, n, r, sk, e, q) {
    n = 0; sk = 0
    for (j = 1; j <= m; j++) {
        r = R[j]; if (r == "") continue
        if (sk) { sk = 0; continue }
        if ((index(r, ">") || index(r, "<")) && (e = rpos(r))) {
            if (r ~ /^([0-9]*|[{][A-Za-z_][A-Za-z0-9_]*[}])[<>]/) { if (r ~ /^([0-9]*|[{][A-Za-z_][A-Za-z0-9_]*[}])[<>]+$/) sk = 1; continue }
            q = substr(r, e); r = substr(r, 1, e - 1)
            if (q ~ /^[<>]+$/) sk = 1
        }
        T[++n] = r
    }
    return n
}
function tagcls(raw,    t, k, c, b) {
    if (!index("-({@[", substr(raw, 1, 1))) return "p"
    t = strip(raw)
    if (t ~ /^-/ && raw !~ /^-/) return "p"
    if (index(" -a --annotate -s --sign -u --local-user -m --message -F --file -e --edit -f --force -d --delete --create-reflog ", " " t " ")) return "w"
    if (t ~ /^-[mFu]./) return "w"
    if (index(" -l --list --contains --no-contains --points-at --merged --no-merged -v --verify ", " " t " ")) return "l"
    if (t == "-n" || t ~ /^-n[0-9]/) return "l"
    if (t == "--sort" || t == "--format" || t == "--cleanup") return "v"
    if (t ~ /^-[a-zA-Z][a-zA-Z0-9]/) {
        b = 0
        for (k = 2; k <= length(t); k++) {
            c = substr(t, k, 1)
            if (index("asfedmFu", c)) return "w"
            if (c == "n") return "l"
            if (c == "l" || c == "v") b = 1
        }
        return b ? "l" : "o"
    }
    if (t ~ /^-/) return "o"
    return "p"
}
function segw(n,    k, i, sb, f, t, tf, a, b, p, j, c) {
    k = 0; tf = 0
    while (k < n) {
        k++
        if (!gitat(T[k])) continue
        i = k; sb = ""; f = 0
        while (i < n) {
            i++; t = strip(T[i]); if (!FIN && quoted(T[i])) t = strip(unq(T[i]))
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
            for (j = 1; j <= n; j++) {
                if (!FIN && substr(T[j], 1, 1) == "#") { for (; j <= n; j++) C[j] = "o"; break }
                C[j] = tagcls(T[j])
                if (C[j] == "v" && j < n) C[++j] = "o"
            }
            a = 0; b = 0; p = 0
            for (j = n; j > 0; j--) {
                c = C[j]
                if (c == "p") p = 1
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
        if (c == 1) { if (PM) TP = 1; else return 1 }
    }
    return 0
}
{
    if (!index($0, "git")) {
        if (!index($0, "g") && !index($0, "G")) next
        if ($0 !~ GRE) { if (!index($0, "G") && !index($0, "I") && !index($0, "T")) next; if (tolower($0) !~ GRE) next }
    }
    if (seen[$0]++) next
    m = split($0, R, " "); LT = index($0, ">") || index($0, "<"); UP = index($0, "G") || index($0, "I") || index($0, "T")
    n = 0
    if (!LT) { for (j = 1; j <= m; j++) if (R[j] != "") T[++n] = R[j] } else n = toks(R, m)
    if (UP) nrm(n)
    if (segw(n)) { print "W"; WD = 1; exit }
}
END { if (!WD && TP) print "P" }'

# 낱말 스캐너(M118 — M117의 가린 읽기 · 덧읽기를 대신한다): 세그먼트 분리는 따옴표를 보지 않으므로, 명령을 bash 낱말 규칙으로 한 번 읽어
# 판정이 볼 조각을 만든다. 작은따옴표 · 큰따옴표 · `$'…'` · `$"…"`를 풀고 그 안의 구분자는 \004, 공백 · 탭은 \005, 따옴표 · 리다이렉트 글자는 \006으로
# 가린다(빈 따옴표 낱말도 \006 하나). `$( )` · 백틱 · `<( )` `>( )`는 저마다 새 조각(줄)으로 내고, `$(( ))` · 낱말 머리 `(( ))`는 `_A_`, `${ }`는 `_E_`로
# 한 낱말이 된다(옛 산술 `$[ ]`도 `_A_`). 산술 셋 안의 따옴표 · 역슬래시는 `${ }`와 같이 괄호를 가린다(M118 재작업 2).
# 백틱 겹(NB개)이 열려 있으면 bash처럼 본문 전체에서 겹마다 \\ · \` · \$의 역슬래시를 한 겹씩 푼다 — `$( )` · 따옴표 · `${ }` · 산술 · heredoc 본문
# 안이어도 같다(M118 재작업 2). 역슬래시 m개 뒤의 백틱은 floor(m/2^i)가 짝수인 가장 작은 i로 가른다: i<NB면 i+1번째 겹과 그 안쪽을 모두
# 닫고, i=NB면 가장 안쪽 글의 백틱이라 따옴표 밖 · 큰따옴표 · 치환 안에서 겹을 열며 작은따옴표 · 따옴표 친 heredoc 안에서는 글자다.
# 명령 자리의 `case`는 단계를 센다(`case` 낱말 · 대상 · `in` · 패턴 자리) — 패턴 자리(`in` 뒤와 `;;` `;&` 뒤)에서는 `esac`만 낱말로 세고
# 패턴을 닫는 `)`가 그 자리를 끝낸다(빈 `case … in esac`도 닫는다). 리다이렉트 대상 낱말과 `&>` 뒤는 명령 자리가 아니다(M118 재작업 2).
# 낱말 머리의 `#`부터 줄 끝은 주석이고(백틱 안이면 겹을 닫는 백틱까지), 명령 자리의 `<<` `<<-`는 heredoc이라 본문을 버리되 끝 낱말을
# 따옴표로 감싸지 않았으면 본문 안의 `$( )` · 백틱은 꺼낸다. 치환 안의 heredoc은 끝 낱말 바로 뒤에 그 치환을 닫는 `)` · 백틱이 붙은 줄에서도
# 끝나고(M118 재작업 1), 백틱 안이면 끝 낱말을 감쌌어도 본문 줄의 백틱이 겹을 닫으며, 본문이 연 치환이 남아도 끝 낱말 줄에서 끝난다
# (M118 재작업 2). 줄 끝의 홀로 선 역슬래시는 줄 잇기다. `PS=1`이면 PowerShell 낱말 규칙이다 — 백틱이
# 이스케이프(줄 끝이면 줄 잇기)이고 `''` `""`는 따옴표 글자, `<# #>`는 블록 주석, 줄 끝 `@'` `@"`는 here-string(큰따옴표 꼴은 `$( )`를 꺼낸다)이며
# `<<` · `$((` · `((` · `<(`는 없고 `${…}`는 짝 없는 `}`에서만 끝나는 변수 이름이다(M118 재작업 2). 특수 글자가 없는 줄은 그대로 낸다. CR은 들어오기 전에 \001로 바꿔 낱말 글자로 남긴다.
# ps1 사본의 Get-Scan과 조각 단위로 같은 규칙이다(M118 T03 · 재작업 1 · 2 — 격자 전 칸을 두 모드에서 조각 단위로 대조했다. 칸 수는 M118 impl 보고서에 있다).
scan_awk='
BEGIN {
    MK[";"] = "\004"; MK["&"] = "\004"; MK["|"] = "\004"; MK[" "] = "\005"; MK["\t"] = "\005"
    MK["\047"] = "\006"; MK["\""] = "\006"; MK["<"] = "\006"; MK[">"] = "\006"; MK["`"] = "\006"
    sp = 1; X[1] = "T"; OD = 1; CT[1] = "T"; CB = ""; CL = 0; KN[1] = 0; WS = 1; NO = 0; CPN = 1
    RSV["then"] = RSV["do"] = RSV["else"] = RSV["elif"] = RSV["if"] = RSV["while"] = RSV["until"] = RSV["!"] = RSV["{"] = RSV["time"] = RSV["coproc"] = 1
    SPRE = PS ? "[\\\\\047\"$`#<>(@]" : "[\\\\\047\"$`#<>(]"
    # the blanks of PowerShell outside ASCII, one pattern each: mawk runs a gsub of an alternation in time quadratic in the line (M121 rework 3)
    UN = split("\302[\205\240] \341\232\200 \343\200\200 \342\201\237 \342\200[\200-\212\250\251\257]", URE, " ")
    SQRE = "\342\200[\230-\233]"; DQRE = "\342\200[\234-\236]"; GK = ("version" in PROCINFO)
}
# rp(S, RE, REP) -- S with every match of RE replaced. gawk 5.0.0 (Git Bash) runs a gsub in time proportional to the matches
# times the line, so a long line goes by split and a pairwise join there, as rs of bag_awk does (M121 rework 3 -- review
# round 2 recommendation 3: 65536 curly quotes took 48 seconds). gawk alone has PROCINFO["version"].
function rp(s, re, rep,    n, w, i) {
    if (!GK || length(s) <= 4096) { gsub(re, rep, s); return s }
    n = split(s, RA, re)
    for (w = 1; w < n; w *= 2) for (i = 1; i + w <= n; i += 2 * w) RA[i] = RA[i] rep RA[i + w]
    return RA[1]
}
function put(c) { if (NO) return; CB = CB c; if (++CL >= 512) { K[OD, ++KN[OD]] = CB; CB = ""; CL = 0 } }
function pm(c) { put((c in MK) ? MK[c] : c) }
function flush(    i) { for (i = 1; i <= KN[OD]; i++) printf "%s", K[OD, i]; printf "%s\n", CB; KN[OD] = 0; CB = ""; CL = 0 }
function opencmd(t) { SB[OD] = CB; SL[OD] = CL; SN[OD] = NO; SWK[OD] = WK; SCP[OD] = CPN; SCW[OD] = CPW; STM[OD] = TM; SRT[OD] = RT; OD++; CPN = 1; TM = 0; RT = 0; CT[OD] = t; if (t == "B") NB++; KN[OD] = 0; CB = ""; CL = 0; NO = 0; X[++sp] = t; PC[sp] = 0; CS[sp] = 0; CH[sp] = 0; WS = 1 }
function closecmd() { flush(); if (CT[OD] == "B") NB--; OD--; CB = SB[OD]; CL = SL[OD]; NO = SN[OD]; WK = SWK[OD]; CPN = SCP[OD]; CPW = SCW[OD]; TM = STM[OD]; RT = SRT[OD]; sp--; WS = 0 }
# popto(n): closes backtick layers until n are left, with every layer above them.
function popto(n,    t) { while (NB > n) { t = X[sp]; if (t == "C" || t == "B") closecmd(); else { if (index("EMRHQ", t)) NO--; if (t == "H") NH = 0; sp-- } } }
function hide(t) { X[++sp] = t; PC[sp] = 0; CS[sp] = 0; CH[sp] = 0; NO++ }
function qpush(t) { X[++sp] = t; QW[sp] = WS; QN[sp] = KN[OD] * 512 + CL; WS = 0 }
function qpop(k) { if (QW[sp] && !NO && KN[OD] * 512 + CL == QN[sp] && (k == M || index(" \t;&|", A[k + 1]))) put("\006"); sp-- }
# command position after a word: a reserved word in command position keeps it, and so do the options of `time` (`time -p -- case …`)
# and the one name word after `coproc` (`coproc y case …`). CH walks a counted `case` (M118 rework 2): 1 the `case` word, 2 the
# subject, 3 `in`, 4 pattern position (after `in` and after `;;` `;&` `;;&`, until the pattern closing `)`) where only `esac` counts.
function cpend(w) {
    if (CH[sp] == 1 || CH[sp] == 2) { CH[sp]++; CPN = 0; return }
    if (CH[sp] == 3) { CH[sp] = (w == "in") ? 4 : 0; CPN = 0; return }
    if (CH[sp] == 4) { CPN = 0; return }
    if (!CPW) { CPN = 0; TM = 0 } else if (w in RSV) { CPN = 1; TM = (w == "time") ? 1 : (w == "coproc") ? 2 : 0 } else if (TM == 1 && substr(w, 1, 1) == "-") CPN = 1; else if (TM == 2) { CPN = 1; TM = 0 } else { CPN = 0; TM = 0 }
}
function kw(k, w) { return substr(r, k, 4) == w && (k + 3 == M || index(" \t;&|()<>", A[k + 4])) }
# word start: a redirect target (RT) is never in command position.
function wstart(k) {
    CPW = CPN; WK = k; CPN = 0
    if (RT) { CPW = 0; RT = 0 }
    if (CH[sp] == 2 || CH[sp] == 3) { CPW = 0; return }
    if (CH[sp] == 4) { CPW = 0; if (kw(k, "esac") && CS[sp] > 0) { CS[sp]--; CH[sp] = 0 }; return }
    if (CPW && substr(r, k, 4) == "case" && A[k + 4] != "" && index(" \t", A[k + 4])) { CS[sp]++; CH[sp] = 1 }
    else if (CPW && kw(k, "esac") && CS[sp] > 0) CS[sp]--
}
# Backticks (M118 rework 2): bash takes one level of \\ \` \$ off the whole text of a backtick layer, whatever sits inside it.
# btlv(m): with m backslashes before a backtick inside NB layers, the layer depth i at which that backtick is unescaped
# (m / 2^i even) -- i < NB closes layer i+1 and everything inside it, i == NB is a backtick of the innermost text, -1 a literal.
function btlv(m,    e, q) { e = m; for (q = 0; q <= NB; q++) { if (e % 2 == 0) return q; e = int(e / 2) }; return -1 }
# btk(k, t): the backslash run or backtick at k inside NB >= 1 layers. A run before another character is cut to what the
# innermost text keeps (\$ halves, other characters keep the odd one) and the caller reads on from the returned index;
# a backtick is acted on here (BKD = 1, returns its index).
function btk(k, t,    j, m, x, e, q, i) {
    BKD = 0; j = k; while (j <= M && A[j] == "\\") j++
    m = j - k; x = A[j]; BKE = j
    if (x != "`") {
        if (m == 0 || j > M) return k
        e = m; for (q = 0; q < NB; q++) e = (x == "$") ? int(e / 2) : int((e + 1) / 2)
        return j - e
    }
    BKD = 1; i = btlv(m)
    if (i >= 0 && i < NB) { popto(i); return j }
    if (i == NB && (index("TCBDEMR", t) || (t == "H" && !HQ))) { if (t != "H") put("_S_"); opencmd("B"); return j }
    pm("`"); if (index("TCB", t)) WS = 0
    return j
}
function dollar(k, inq,    d) {
    d = A[k + 1]
    if (d == "(") {
        if (!PS && A[k + 2] == "(") { put("_A_"); hide("M"); return k + 2 }
        put("_S_"); opencmd("C"); return k + 1
    }
    if (d == "{") { put("_E_"); hide("E"); return k + 1 }
    if (!PS && d == "[") { put("_A_"); hide("R"); return k + 1 }
    if (!inq && !PS && (d == "\047" || d == "\"")) { qpush(d == "\047" ? "A" : "D"); return k + 1 }
    put("$"); return k
}
function hd(j,    d, t, c, q) {
    t = 0; d = ""; q = 0
    if (A[j] == "-") { t = 1; j++ }
    while (A[j] == " " || A[j] == "\t") j++
    while (j <= M) { c = A[j]; if (c == " " || c == "\t" || index(";&|<>()", c)) break; if (c == "\047" || c == "\"" || c == "\\") q = 1; else d = d c; j++ }
    if (d != "") { NQ++; HD[NQ] = d; HT[NQ] = t; HE[NQ] = !q }
}
{
    r = $0; st = 1; BKE = 0; HQ = 0
    if (PS && (index(r, "\302") || index(r, "\341") || index(r, "\342") || index(r, "\343"))) for (i = 1; i <= UN; i++) r = rp(r, URE[i], " ")
    if (PS && index(r, "\342\200")) r = rp(rp(r, SQRE, "\047"), DQRE, "\"")
    t = X[sp]
    # a heredoc ends on its delimiter line even inside a substitution its body opened (M118 rework 2)
    if (NH && t != "H") {
        for (q = sp; q > 1 && X[q] != "H"; q--) ;
        if (X[q] == "H") {
            u = r; sub(/\001$/, "", u); if (AT[HI]) sub(/^\t+/, "", u)
            if (u == AD[HI]) { while (sp > q) { if (X[sp] == "C" || X[sp] == "B") closecmd(); else { if (index("EMRQ", X[sp])) NO--; sp-- } }; t = "H" }
        }
    }
    if (t == "H") {
        u = r; sub(/\001$/, "", u); if (AT[HI]) sub(/^\t+/, "", u)
        if (u == AD[HI]) { HI++; if (HI > NH) { sp--; NO--; NH = 0 }; next }
        if ((CT[OD] == "C" || CT[OD] == "B") && substr(u, 1, length(AD[HI]) + 1) == AD[HI] (CT[OD] == "C" ? ")" : "`")) {
            sp--; NO--; NH = 0; st = length(r) - length(u) + length(AD[HI]) + 1; if (substr(r, length(r), 1) == "\001") st--
        } else if (!AE[HI]) { if (!NB) next; HQ = 1 }
    } else if (t == "Q") {
        if (substr(r, 1, 2) == QT[sp] "@") { sp--; NO--; st = 3 }
        else if (QT[sp] != "\"") next
    } else if (sp == 1 && !NQ && !CL && !KN[1] && r !~ SPRE) { printf "%s\n", r; next }
    M = split(r, A, ""); CONT = 0
    if (!WS) WK = st
    for (k = st; k <= M; k++) {
        c = A[k]; t = X[sp]
        if (!PS && NB && k >= BKE && (c == "\\" || c == "`") && t != "K" && t != "Q") {
            if (WS && index("TCB", t)) { wstart(k); WS = 0 }
            j = btk(k, t); if (BKD) { k = j; continue }
            if (j > k) { k = j - 1; continue }
        }
        if (t == "T" || t == "C" || t == "B") {
            if (c == " " || c == "\t") { if (!PS && !WS) cpend(substr(r, WK, k - WK)); put(c); WS = 1; continue }
            if (!PS && WS && !index(";&|()<>", c)) wstart(k)
            if ((!PS && c == "\\") || (PS && c == "`")) { if (k == M) { CONT = 1; break }; k++; pm(A[k]); WS = 0; continue }
            if (c == "`") { put("_S_"); opencmd("B"); continue }
            if (c == "\047") { qpush("S"); continue }
            if (c == "\"") { qpush("D"); continue }
            if (c == "$") { WS = 0; k = dollar(k, 0); continue }
            if (c == "#") {
                # a comment inside backticks ends at the first backtick that closes a layer
                if (WS) {
                    if (NB) {
                        for (j = k + 1; j <= M; j++) if (A[j] == "\\" || A[j] == "`") { i = j; while (i <= M && A[i] == "\\") i++; if (A[i] == "`") { q = btlv(i - j); if (q >= 0 && q < NB) break }; j = i }
                        if (j <= M) { k = j - 1; continue }
                    }
                    break
                }
                put(c); continue
            }
            if (c == "<") {
                if (PS && A[k + 1] == "#") { X[++sp] = "K"; k++; continue }
                if (!PS && A[k + 1] == "(") { put("_S_"); opencmd("C"); k++; continue }
                if (!PS && A[k + 1] == "<") {
                    if (A[k + 2] == "<") { put("<<<"); k += 2; WS = 1; RT = 1; continue }
                    hd(k + 2); put("<<"); k++; WS = 1; RT = 1; continue
                }
                put(c); if (A[k + 1] == "&") k++; WS = 1; RT = 1; continue
            }
            if (c == ">") {
                if (!PS && A[k + 1] == "(") { put("_S_"); opencmd("C"); k++; continue }
                put(c); if (A[k + 1] == "&" || A[k + 1] == "|") k++; WS = 1; RT = 1; continue
            }
            if (c == "&") { if (A[k + 1] != ">") { put(c); CPN = 1; RT = 0 }; WS = 1; continue }
            if (c == ";" || c == "|") {
                put(c); WS = 1; CPN = 1; RT = 0
                if (c == ";" && CS[sp] > 0 && (A[k + 1] == ";" || A[k + 1] == "&")) CH[sp] = 4
                continue
            }
            if (c == "(") {
                if (!PS && WS && A[k + 1] == "(") { put("_A_"); hide("M"); k++; continue }
                if (t == "C" && CH[sp] != 4) PC[sp]++
                put(c); WS = 1; CPN = 1; RT = 0; continue
            }
            if (c == ")") {
                if (CH[sp] == 4) CH[sp] = 0
                else if (t == "C") { if (PC[sp] > 0) PC[sp]--; else if (!CS[sp]) { closecmd(); continue } }
                put(c); WS = 1; CPN = 1; RT = 0; continue
            }
            if (PS && c == "@" && k + 1 == M && (A[k + 1] == "\047" || A[k + 1] == "\"")) { put("_H_"); hide("Q"); QT[sp] = A[k + 1]; k = M; continue }
            put(c); WS = 0; continue
        }
        if (t == "S") {
            if (c == "\047") { if (PS && A[k + 1] == "\047") { put("\006"); k++; continue }; qpop(k); continue }
            pm(c); continue
        }
        if (t == "D") {
            if (c == "\"") { if (PS && A[k + 1] == "\"") { put("\006"); k++; continue }; qpop(k); continue }
            if (!PS && c == "\\") { if (k == M) { CONT = 1; break }; if (index("$`\"\\", A[k + 1])) { k++; pm(A[k]) } else put(c); continue }
            if (PS && c == "`") { if (k < M) { k++; pm(A[k]) }; continue }
            if (c == "$") { k = dollar(k, 1); continue }
            if (!PS && c == "`") { put("_S_"); opencmd("B"); continue }
            pm(c); continue
        }
        if (t == "A") {
            if (c == "\\") { if (k < M) { k++; pm(A[k]) }; continue }
            if (c == "\047") { qpop(k); continue }
            pm(c); continue
        }
        if (t == "K") { if (c == "#" && A[k + 1] == ">") { k++; sp--; WS = 1 }; continue }
        if (t == "E") {
            # PowerShell ${...} is a braced variable name: only an unescaped } ends it (M118 rework 2)
            if (PS) { if (c == "`") k++; else if (c == "}") { sp--; NO-- }; continue }
            if (c == "}") { if (PC[sp] > 0) PC[sp]--; else { sp--; NO-- }; continue }
            if (c == "{") { PC[sp]++; continue }
            if (c == "\\") { k++; continue }
            if (c == "\047" && !PS) { qpush("S"); continue }
            if (c == "\"") { qpush("D"); continue }
            if (c == "$") { k = dollar(k, 1); continue }
            if (c == "`" && !PS) { put("_S_"); opencmd("B"); continue }
            continue
        }
        # arithmetic ($[ ], $(( )), (( ))): quotes and backslashes hide their brackets as in ${ } (M118 rework 2)
        if (t == "R") {
            if (c == "[") { PC[sp]++; continue }
            if (c == "]") { if (PC[sp] > 0) PC[sp]--; else { sp--; NO--; WS = 0 }; continue }
            if (c == "\\") { k++; continue }
            if (c == "\047") { qpush("S"); continue }
            if (c == "\"") { qpush("D"); continue }
            if (c == "$") { k = dollar(k, 1); continue }
            if (c == "`") { put("_S_"); opencmd("B"); continue }
            continue
        }
        if (t == "M") {
            if (c == "(") { PC[sp]++; continue }
            if (c == ")") { if (PC[sp] > 0) PC[sp]--; else { if (A[k + 1] == ")") k++; sp--; NO--; WS = 0 }; continue }
            if (c == "\\") { k++; continue }
            if (c == "\047") { qpush("S"); continue }
            if (c == "\"") { qpush("D"); continue }
            if (c == "$") { k = dollar(k, 1); continue }
            if (c == "`") { put("_S_"); opencmd("B"); continue }
            continue
        }
        if (t == "H" || t == "Q") {
            if (HQ) continue
            if ((!PS && c == "\\") || (PS && c == "`")) { k++; continue }
            if (c == "$" && (A[k + 1] == "(" || (!PS && A[k + 1] == "{"))) { k = dollar(k, 1); continue }
            if (!PS && c == "`") { opencmd("B"); continue }
            continue
        }
    }
    if (CONT) next
    t = X[sp]
    if (t == "T" || t == "C" || t == "B") {
        if (!PS && !WS) cpend(substr(r, WK, M - WK + 1))
        flush(); WS = 1; CPN = 1; RT = 0
        if (NQ) { NH = NQ; for (i = 1; i <= NQ; i++) { AD[i] = HD[i]; AT[i] = HT[i]; AE[i] = HE[i] }; NQ = 0; HI = 1; hide("H") }
    } else if (t == "S" || t == "D" || t == "A") put("\005")
}
END { while (OD > 1) { flush(); OD--; CB = SB[OD]; CL = SL[OD] }; flush() }'
cr=$(printf '\r')
# U+2018..U+201E (PowerShell reads these curly quotes as quotes) as one bracket of whole characters: BusyBox ash under
# UTF-8 does not match a pattern of partial UTF-8 bytes, while a C-locale shell matches the bracket bytewise (a wider gate only).
uq=$(printf '[\342\200\230\342\200\231\342\200\232\342\200\233\342\200\234\342\200\235\342\200\236]')
# bag reading (M119 -- rf-158; the spec is the bag-reading paragraph of docs/conventions.md, tide-guard hook section).
# Runs only when no reading above found a write. It does not count nesting: it reads the command as a row of words and
# takes a git word followed anywhere by commit / push / tag / stash as a write candidate, and blocks the candidate only
# when the command holds a construct outside the trusted set (an uncertainty mark). Commands of trusted constructs only
# keep the verdict above.
#   words: split at space, tab, CR, LF, VT, FF, ( ) { } ; & | < > and every byte or character outside ASCII. Quote
#     characters and a $ right before one are dropped without splitting, so are the curly quotes U+2018..U+201E;
#     backslashes are dropped when words are compared. A command with a CR is read again with every CR dropped.
#     A command with a backtick is read twice (split at the backtick, and joined across it); a command with a line
#     continuation is read twice (joined -- a backslash after an even run of backslashes -- and not joined), and any
#     reading that finds a candidate counts. A word longer than 64 characters is never a write word.
#   read exceptions: tag as the last word when nothing but blanks (space, tab, CR) stands between it and the end of the
#     command or one of ; | ) newline or an & not followed by > -- a quote, a curly quote, { } ( < > VT FF, a backtick
#     (PowerShell escapes the next character with it; only a backtick that is the last character of the command ends it)
#     or a character outside ASCII there is a tag name the word rule dropped or split (git tag "{}", git tag + Hangul,
#     1|%{git tag `;}) (M119 rework 2 -- review blocker 1; rework 3 -- review round 2 blocker 2); stash followed by list / show / create; tag followed by a run of - words that
#     reaches a list option (-l --list -v --verify --contains --no-contains --points-at --merged --no-merged -n -nN)
#     through options that take no value (-a --annotate -s --sign --no-sign -f --force -i --ignore-case --omit-empty
#     -e --edit --create-reflog) and --name=value words only (git tag -m -l v1 makes tag v1 with the message -l).
#     A ; & | ( ) { } backtick or newline between the two words ends the run, and so does a word that a curly quote or a
#     character outside ASCII touches (inside it, or right before it with nothing between): bash keeps them in the word, so
#     git tag U+00E9-l HEAD makes the tag U+00E9-l; such a word is no stash subcommand either (M119 rework 2).
#   clean words: an exception holds only on clean words -- the write word, the stash subcommand and every word of the
#     tag run. A word is clean when only blanks (and a curly quote or a character outside ASCII right before it) stand
#     between it and the word before, no quote, backslash or backtick was dropped inside it, and it is made of
#     - A-Z a-z 0-9 . _ / : = + % ^ only. Otherwise the shell argument there need not be the bag word: a redirect target
#     (1|%{git stash > list}), a space inside quotes (git tag --message="a -l" v1) (M119 rework 3 -- review round 2
#     blocker 1).
#   trusted set: plain words, balanced '...' and "...", backslash escapes other than a line continuation, ; && || | &,
#     redirections that start after a blank, a digit or an operator, a # comment at the start of a word (after the start,
#     a blank, a tab, a newline or ; & |), newlines.
#   uncertainty marks: $( ` ${ $[ $' << <# @' @" , a line continuation, < or > glued to a word, ( or ) outside quotes,
#     a reserved word standing alone outside quotes (case esac if then else elif fi for while until do done select
#     function { } coproc time ! [[ ]]), a quote left open at the end of the command, a # glued to what comes before it
#     (PowerShell opens a comment right after a quote, ] } $x.y, VT, FF or CR), and PowerShell's stop-parsing --%;
#     any { or } (a PowerShell script block glued to a word: try{git push}), an empty '' or "" (Windows PowerShell 5.1
#     drops an empty argument to a native program: git '' push) and a " inside '...' (5.1 passes it raw and git's
#     command line drops it: git 'pu"sh') (M119 rework 2 -- review blocker 2).
#     a variable or parameter $ followed by an ASCII letter, digit or one of _ @ * # ? ! - (an empty or unset value drops the
#     argument: git $null push, git $env:X push, git "$x" push in 5.1) (M119 rework 3 -- review round 2 recommendation 3).
#     $ followed by $ ^ or a character outside ASCII (PowerShell variables: git $$ push runs git push), an @ that starts a
#     word and is followed by a word character (a PowerShell splat drops the argument: git @x push), and a comma next to a
#     blank, an operator or the start or end of a line (Windows PowerShell 5.1 reads it as the array operator: git -C . ,push
#     runs git -C . push) (M120).
#   deletion readings: a command with a mark is also read with every construct deleted that a shell can turn into
#     nothing inside a word, once by the bash rule ($(...) and backtick substitutions, ${...}, $ with one of 0-9 @ * # ? $ ! -,
#     $ with a name of letters, digits and _) and once by the PowerShell rule ($(...), ${...}, $ with one of
#     $ ^ ?, $ with a name of letters, digits, _, : and characters outside ASCII, a comma next to a blank or the start or end
#     of a line): git push$x, git pu$(x)sh, git pu"$x"sh, git$x push (bash) and git -C . ,push (5.1) run the write (M120).
#     A deletion reading is read only if it differs from the command and still holds a git word and a write word.
#   piece reading: a command with a $( ${ or backtick is also read for a write word or git cut by substitutions, without
#     following quotes, comments or nesting: a piece of the word stands right before an opener, and the rest of it right
#     after a closer that may match (any later ) for $( , any later } for ${ , any later backtick for a backtick), through
#     any number of openers and closers. The write word must come after a git word (whole or cut). A write word right before
#     a $( or ${ counts too, and in such a command so does one with a $ name in or beside it. git pu$( (true) )sh,
#     git pu$(case x in x) esac)sh, git pu$(: SQ)SQ )sh and $a =#SQ before a line with git pu$( (true) )sh run the write (SQ
#     is an apostrophe). The read exceptions do not hold for such a word: git tag$(x) -l is blocked (M121 -- it replaces
#     the span reading of M120, which followed the quotes, comments and nesting of each shell).
# bag_awk prints W when the bag reading finds a candidate and a mark stands, and nothing otherwise.
bag_awk='
BEGIN { for (i = 128; i < 256; i++) HB[sprintf("%c", i)] = 1
    split("case esac if then else elif fi for while until do done select function { } coproc time ! [[ ]]", RW, " "); for (i in RW) RSV[RW[i]] = 1
    split("-l --list -v --verify --contains --no-contains --points-at --merged --no-merged", RW, " "); for (i in RW) LO[RW[i]] = 1
    split("-a --annotate -s --sign --no-sign -f --force -i --ignore-case --omit-empty -e --edit --create-reflog", RW, " "); for (i in RW) TS[RW[i]] = 1
    GL = "[^ \t\r\013\0140123456789&|<>()][<>]"; Q = "\047"
    RR = "[ \t\r;&|<>](case|esac|if|then|else|elif|fi|for|while|until|do|done|select|function|[{]|[}]|coproc|time|!|[[][[]|[]][]])[ \t\r;&|<>]"
    m = split(" \t\r\n\013\014(){};&|<>", RW, ""); for (i = 1; i <= m; i++) SP[RW[i]] = 1
    for (i in HB) SP[i] = 1
    m = split(";&|(){}\n\r", RW, ""); for (i = 1; i <= m; i++) BD[RW[i]] = 1
    SF = "^[-A-Za-z0-9._/:=+%^]+$"
    # M120 marks: $ before a character outside ASCII (or a control character), a word-start @ before a word character,
    # a comma next to a blank or an operator -- matched on the line padded with blanks (no anchors -- BWK awk)
    NA = "[$][^ -~\t\r]"; AT = "[ \t\r;&|<>]@[^ \t\r;&|<>]"; CM = "[ \t\r;&|<>],|,[ \t\r;&|<>]"
    # DS and DR (the ${ } of the bash rule) take a quoted string whole and stop at a backslash, a backtick, a # (DS only) or
    # (inside a double-quoted string) a $, and DP stops at a backtick (PowerShell escapes the } with it): such a substitution
    # is left to the piece reading (M120 rework 3, M121). Every pattern stops at the next opener of its own kind: DT at an
    # escaped backtick, DP at a { (PowerShell rejects a bare { in the name of a ${ }). One that read on from every opener to
    # the end of a line that closes none took time quadratic in the line: 128KB of escaped backticks 64 seconds in gawk
    # (M121 rework 3 -- review round 2 blocker 1)
    DS = "[$][(]([^()\047\"\\\\#`]|\047[^\047]*\047|\"[^\"\\\\$`]*\")*[)]"
    # the bash rule deletes $ names (DV) first and ${ } (DR) only on a line that holds ${, and dl writes DV as a regex
    # literal for the per-line gsub (keep the two equal): BusyBox awk compiles a regex string again at every gsub, and
    # one string for both cost del-lines 1.3x of v2.78.0 (M120 rework 3). DV first keeps $${x} as $$ then {x}
    DV = "[$]([0-9@*#?$!-]|[A-Za-z_][A-Za-z0-9_]*)"; DR = "[$][{]([^}\047\"\\\\`$]|\047[^\047]*\047|\"[^\"\\\\$`]*\")*[}]"; DT = "`([^`\\\\]|\\\\[^`])*`"
    DP = "[$]([{][^{}`]*[}]|[$^?]|([A-Za-z0-9_:]|[^ -~\t\r])([A-Za-z0-9_:?]|[^ -~\t\r])*)"
    # tables of the piece reading: PW the write words, PX a start of one to its rest, RM every rest, SB every piece of a
    # rest, RG the rests of git, BN and PN the characters of a bash and a PowerShell name
    m = split("commit push tag stash", RW, " ")
    for (i = 1; i <= m; i++) { PW[RW[i]] = 1; n = length(RW[i]); for (j = 1; j < n; j++) { r = substr(RW[i], j + 1); PX[substr(RW[i], 1, j)] = r; RM[r] = 1; for (k = 1; k <= n - j; k++) SB[substr(r, 1, k)] = 1 } }
    RG["it"] = 1; RG["t"] = 1
    m = split("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz_", RW, ""); for (i = 1; i <= m; i++) { BN[RW[i]] = 1; PN[RW[i]] = 1 }
    m = split("0123456789:", RW, ""); for (i = 1; i <= m; i++) PN[RW[i]] = 1
    for (i = 1; i < 32; i++) if (i != 9 && i != 10 && i != 13) PN[sprintf("%c", i)] = 1
    PN[sprintf("%c", 127)] = 1; for (i in HB) PN[i] = 1
    # PF: what the prefilter of dlall drops -- one class and no alternation (mawk runs a gsub of a top-level alternation in
    # time quadratic in the line). It drops [ ] ^ too, which only lets more through (M121 rework 3)
    PF = "[^ !#%&(-Z_a-~]"; GK = ("version" in PROCINFO); LG = 4096 }
{ L[NR] = $0 }
function mark(    k, m, j, c, r, q, sk, cm, wn, wq, wb, wl) {
    for (k = 1; k <= NR; k++) {
        r = L[k]
        if (index(r, "$(") || index(r, "`") || index(r, "${") || index(r, "$[") || index(r, "$" Q) || index(r, "<<") || index(r, "<#") || index(r, "@" Q) || index(r, "@\"")) return 1
        if (index(r, "{") || index(r, "}") || index(r, Q Q) || index(r, "\"\"")) return 1
        if (k < NR && (r ~ /\\$/ || r ~ /\\\r$/)) return 1
        # a variable or parameter: PowerShell drops $null, an unset $env:X and (5.1) an empty "$x" from the arguments of a
        # native program, and bash drops an unquoted empty $x (git $null push runs git push) (M119 rework 3 -- review 3)
        if (match(r, /\$[A-Za-z0-9_@*#?!$^-]/)) return 1
        if (match(r, NA) || match(" " r " ", AT) || match(" " r " ", CM)) return 1
        if (match(r, GL)) return 1
        # PowerShell starts a comment at a # right after any token (a quote, ] } $x.y) and after VT FF CR; --% hands the rest
        # of the line over verbatim (M119 rework 1 -- review blockers 1 and 2)
        if (match(r, /[^ \t;&|]#/) || index(r, "--%")) return 1
    }
    # fast path: with no quote, backslash or `#` the tracker below has no state, so a paren or a lone
    # reserved word is all it can find -- one index and one regex scan per line, no per-character loop and no
    # word array (M119 T05: splitting a 512KB line into words cost BusyBox awk 1.75x the M118 time on tag-list)
    for (k = 1; k <= NR; k++) if (index(L[k], Q) || index(L[k], "\"") || index(L[k], "\\") || index(L[k], "#")) break
    if (k > NR) {
        for (k = 1; k <= NR; k++) {
            if (index(L[k], "(") || index(L[k], ")")) return 1
            # one regex scan per line, padded so a word at either end has a separator (no anchors -- BWK awk)
            if (match(" " L[k] " ", RR)) return 1
        }
        return 0
    }
    q = ""; sk = 0; cm = 0; wn = 0; wq = 0; wb = ""; wl = 0
    for (k = 1; k <= NR; k++) {
        m = split(L[k], C, ""); if (k < NR) C[++m] = "\n"
        for (j = 1; j <= m; j++) {
            c = C[j]
            if (sk) { sk = 0; continue }
            if (cm) { if (c != "\n") continue; cm = 0 }
            if (q == Q) { if (c == Q) q = ""; else if (c == "\"") return 1; continue }
            if (q == "\"") { if (c == "\\") sk = 1; else if (c == "\"") q = ""; continue }
            if (c == "\\") { wn = 1; wq = 1; sk = 1; continue }
            if (c == Q || c == "\"") { q = c; wn = 1; wq = 1; continue }
            if (c == "#" && !wn) { cm = 1; continue }
            if (c == "(" || c == ")") return 1
            if (index(" \t\r\n;&|<>", c)) { if (wn && !wq && wl <= 8 && (wb in RSV)) return 1; wn = 0; wq = 0; wb = ""; wl = 0; continue }
            wn = 1; if (++wl <= 8) wb = wb c
        }
    }
    if (wn && !wq && wl <= 8 && (wb in RSV)) return 1
    return q != ""
}
function emit() { if (tw) { tx = 0; te = 0; n++; TK[n] = (tn <= 64) ? tk : "\001"; TB[n] = bf; TD[n] = td; TG[n] = (tn <= 64 && tolower(tk) ~ /(^|\/)git(\.exe)?$/) || (tn > 64 && tolower(tt) ~ /\/git(\.exe)?$/) || tolower(tr) ~ /\\git(\.exe)?$/; bf = 0 }; tw = 0; td = 0; tn = 0; tk = ""; tt = ""; tr = "" }
function toks(jn, cj, cd,    k, m, j, c, nb) {
    n = 0; bf = 0; tw = 0; tn = 0; tk = ""; tt = ""; tr = ""; tx = 0; te = 0; td = 0; pv = 0
    for (k = 1; k <= NR; k++) {
        m = split(L[k], C, ""); if (k < NR) C[++m] = "\n"
        for (j = 1; j <= m; j++) {
            c = C[j]; nb = (j > 1 && C[j - 1] == "\\") ? nb + 1 : 0
            # cd drops CR (Git Bash deletes a CR inside a word); curly quotes U+2018..U+201E are dropped without splitting
            # like ASCII quotes (pwsh joins them inside a word: pu, U+2018 U+2019, sh runs push) (M119 rework 1)
            if (cd && c == "\r") continue
            # tx: after the last word, something other than a blank came before the end of the command or one of
            # ; & | ) < > backtick newline (te) -- tag as the last word is a read only without it (M119 rework 2)
            # td: a curly quote or a character outside ASCII touched the word (inside it, or right before it: pv) -- bash
            # keeps them in the word (git tag U+00E9-l HEAD makes a tag), so such a word ends the tag run and is no stash
            # subcommand (M119 rework 2)
            # pv says the next word is dirty: 2 after any separator other than a blank or a character outside ASCII since the
            # last word (a redirection, an operator, VT FF CR) or a dropped quote or backtick before the word (M119 rework 3 --
            # review blocker 1: git stash > list, git tag > -l v1); 1 right after a character outside ASCII or a curly quote,
            # which a blank clears (git tag U+00E9 -l lists). The end of the command for tag as the last word is ; | ) newline and an &
            # that no > follows -- < > &> and a backtick are not (the redirection target or the escaped character comes next)
            if (c == "\342" && C[j + 1] == "\200" && index("\230\231\232\233\234\235\236", C[j + 2])) { j += 2; if (!tw && !te) tx = 1; if (tw) td = 1; else if (pv < 2) pv = 1; continue }
            if (c in SP) { emit(); if (c == " " || c == "\t") { if (pv == 1) pv = 0; continue }; if (c in HB) { if (pv < 2) pv = 1 } else pv = 2; if (c in BD) bf = 1; if (!te && c != "\r") { if (index(";|)\n", c) || (c == "&" && C[j + 1] != ">")) te = 1; else tx = 1 }; continue }
            # cj joins a line continuation: a backslash after an even run of backslashes (not itself escaped)
            if (cj && c == "\\" && nb % 2 == 0 && C[j + 1] == "\n") { j++; continue }
            if (cj && c == "\\" && nb % 2 == 0 && C[j + 1] == "\r" && C[j + 2] == "\n") { j += 2; continue }
            # a quote, a backtick or a $ before a quote is dropped: the word it stands in (or the next word) is dirty -- the
            # argument the shell passes there is not the bag word (git tag --message="a -l" v1) (M119 rework 3 -- review blocker 1)
            if (c == Q || c == "\"") { if (!tw && !te) tx = 1; if (tw) td = 1; else pv = 2; continue }
            # a backtick that is the last character of the command ends it in both shells (bash closes the substitution,
            # PowerShell has nothing left to escape): x=`git tag` lists (M119 rework 3)
            if (c == "`" && k == NR && j == m) { emit(); continue }
            if (c == "`") { if (!jn) emit(); bf = 1; if (!tw && !te) tx = 1; if (tw) td = 1; else pv = 2; continue }
            if (c == "$" && (C[j + 1] == Q || C[j + 1] == "\"")) { if (!tw && !te) tx = 1; if (tw) td = 1; else pv = 2; continue }
            # tr and tt keep at least the last 16 characters; they are trimmed every 48 characters, not every character
            if (pv) { td = 1; pv = 0 }; tw = 1; tr = tr c; if (length(tr) > 64) tr = substr(tr, 49)
            if (c == "\\") { td = 1; continue }
            if (++tn <= 64) tk = tk c
            tt = tt c; if (length(tt) > 64) tt = substr(tt, 49)
        }
    }
    emit()
}
function bag1(    i, j, t, rd) {
    s = 0
    for (i = 1; i <= n; i++) {
        if (TG[i]) { s = 1; continue }
        t = TK[i]
        if (!s || (t != "commit" && t != "push" && t != "tag" && t != "stash")) continue
        # a read exception holds only on clean words: the write word and every word it reads are not dirty (TD) and hold
        # only the characters of SF -- no $ * ? [ ~ , @ that the shell expands or splits (M119 rework 3)
        if (TD[i]) return 1
        if (i == n) { if (t == "tag" && !tx) continue; return 1 }
        if (t == "stash" && !TB[i + 1] && !TD[i + 1] && (TK[i + 1] == "list" || TK[i + 1] == "show" || TK[i + 1] == "create")) continue
        if (t == "tag") {
            rd = 0
            # a list option counts only after options known to take no value (or --name=value): -m -l is the message -l
            for (j = i + 1; j <= n && !TB[j] && !TD[j] && TK[j] ~ SF && substr(TK[j], 1, 1) == "-"; j++) {
                if ((TK[j] in LO) || TK[j] ~ /^-n[0-9]*$/) { rd = 1; break }
                if (!(TK[j] in TS) && TK[j] !~ /^--[^=]+=/) break
            }
            if (rd) continue
        }
        return 1
    }
    return 0
}
# dl R PS -- one line R with every construct deleted that the shell (PS 0: bash, 1: PowerShell) can turn into nothing
# inside a word (M120). A construct becomes a \001 mark first and the marks go at the end, so each construct is found
# where it stands in the line: deleting one outright would glue the text after it onto a name before it ($x then a
# backtick pair then sh would read as the name xsh). A $( ) becomes \002 (DS), every other construct \001. A pass marks the innermost substitutions; nested ones go from the
# inside out, eight passes at most. Every pattern starts with one character and has no top-level alternation: mawk runs
# a gsub of a top-level alternation in time quadratic in the line (M120 T06 -- 512KB of $x took 302 seconds).
# rs S RE REP -- S with every match of RE replaced by REP, the count in RN, by split and a pairwise join (tj). gawk
# (5.0.0 in Git Bash) runs a gsub in time proportional to the matches times the line, so a line of 100000 $x took
# minutes; split and tj are linear there. Only a long line in gawk takes this way (LG): BusyBox awk splits on a regex
# in quadratic time and its gsub is linear, and on short lines the plain gsub is cheaper in every awk (M120 T06 --
# measured on one line of $x words up to 786KB and on the latency forms).
function rs(s, re, rep,    k) {
    k = split(s, DLA, re); RN = (k > 1) ? k - 1 : 0
    return tj(k, rep)
}
function tj(k, sep,    w, i) {
    for (w = 1; w < k; w *= 2) for (i = 1; i + w <= k; i += 2 * w) DLA[i] = DLA[i] sep DLA[i + w]
    return k ? DLA[1] : ""
}
function dl(r, ps,    i, n) {
    if (GK && length(r) > LG) {
        for (i = 0; i < 8; i++) {
            r = rs(r, DS, "\002"); n = RN; if (n) D2 = 1
            r = rs(r, ps ? DP : DV, "\001"); n += RN
            if (!ps && index(r, "${")) { r = rs(r, DR, "\001"); n += RN }
            if (!ps) { r = rs(r, DT, "\001"); n += RN }
            if (!n) break
        }
        return r
    }
    # each pass runs only when the line holds its head character, and the next pass only when a `$` or backtick is
    # left -- every pattern starts with one (many short lines pay per gsub -- M120 T06)
    for (i = 0; i < 8; i++) {
        n = (DK && index(r, "$(")) ? gsub(DS, "\002", r) : 0; if (n) D2 = 1
        n += ps ? gsub(DP, "\001", r) : gsub(/[$]([0-9@*#?$!-]|[A-Za-z_][A-Za-z0-9_]*)/, "\001", r)   # = DV
        if (!ps && index(r, "${")) n += gsub(DR, "\001", r)
        if (!ps && index(r, "`")) n += gsub(DT, "\001", r)
        if (!n || !(index(r, "$") || (!ps && index(r, "`")))) break
    }
    return r
}
# dlfn R PS -- the marks of dl (\001 and \002) go, and by the PowerShell rule a comma next to a blank or the start or end of the line too
function dlfn(r, ps) {
    if (GK && length(r) > LG) {
        r = rs(rs(r, "\001", ""), "\002", "")
        if (!ps) return r
        r = rs(rs(rs(rs(" " r " ", " ,", " "), "\t,", "\t"), ", ", " "), ",\t", "\t")
        return substr(r, 2, length(r) - 2)
    }
    if (index(r, "\001")) gsub(/\001/, "", r)
    if (D2 && index(r, "\002")) gsub(/\002/, "", r)
    if (!ps || !index(r, ",")) return r
    r = " " r " "; gsub(/ ,/, " ", r); gsub(/\t,/, "\t", r); gsub(/, /, " ", r); gsub(/,\t/, "\t", r)
    return substr(r, 2, length(r) - 2)
}
# pcs V CJ CD -- the piece reading of the command (the lines O) by the bash rule (V 0) or the PowerShell rule (V 1); says
# whether it finds a write (M121; ps1 copy: Test-BagPiece). No quote, comment or nesting is followed: every ) } or backtick
# is taken as a closer of every opener of its kind that stands before it, so no context can hide the end of a
# substitution. The text is cut into fragments at the separators of toks, the openers $( ${ and (bash) backtick and the
# closers ) } and backtick. Inside a fragment a quote, a curly quote, a backslash, a $ that opens nothing and (PowerShell)
# a backtick are lost, and so are a \001 or \002, a $ name of the rule and a comma next to a blank or the start or end of a
# line, which mark the fragment (nm). A[T, R] says that the start of a word stood right before an opener of the kind T
# and that R is the rest of the word (! in front: git). A fragment right after a closer of the kind T goes on with every R
# of A[T, R], and one that ends at an opener hands its own rest on, so a word can be cut any number of times and a closer
# costs a bounded number of steps. git counts after a / or \ too, with a \ dropped inside it, in any case and with .exe. A write word counts only after
# git, and only when it was cut, stands right before $( or ${, or is marked (a plain one is left to the bag readings), or
# when git itself was one of those (gs). CJ joins a line continuation; CD drops every CR (else a CR separates). DF says that
# the PowerShell rule may read something else than the bash rule did. Only a word between blanks that can change the state
# is read by character. pcf RT ends a fragment at RT: ( or { for $( or ${, a backtick, or nothing for a separator or a closer.
function pcf(rt,    r, op) {
    op = (rt == "(" || rt == "{")
    if (g && fn < 7) {
        if (f in PW) { if (op) ht = 1; else if (gs || nm) wh = 1 }
        else if (rt != "" && (f in PX)) { A[rt, PX[f]] = 1; AN[rt] = 1 }
        if (lc in AN) {
            if (!fn) { if (rt != "" && rt != lc) { AN[rt] = 1; for (r in RM) if ((lc, r) in A) A[rt, r] = 1 } }
            else if (f in SB) for (r in RM) if ((lc, r) in A) {
                if (f == r) ht = 1
                else if (rt != "" && index(r, f) == 1) { A[rt, substr(r, fn + 1)] = 1; AN[rt] = 1 }
            }
        }
    }
    if (!gs) { pcg(rt, op, gf, gn, gm, gr); if (gb && !gs) pcg(rt, op, kf, kn, km, kr) }
    f = ""; gf = ""; fn = 0; gn = 0; nm = 0; gm = 0; gr = 0; gb = 0; lc = ""
}
# pcg RT OP U N M R -- the git part of pcf for one reading U of the fragment (N characters, marked M; R: it starts after a
# / or a backslash, so it does not go on with a cut word). A fragment with a backslash has two, as emit gives toks two:
# what stands after the last backslash (a PowerShell path), and the fragment with its backslashes dropped (bash reads
# g\it as git) (M121 rework 1 -- review round 0 blocker 1)
function pcg(rt, op, u, n, m, r0,    d, r) {
    if (n > 7 || !(n || (lc in GN))) return
    u = tolower(u); d = index(u, "."); if (d && index(".exe", substr(u, d)) == 1) u = substr(u, 1, d - 1)
    if (u == "git") { g = 1; if (op || m) gs = 1 }
    else if (rt != "" && (u == "g" || u == "gi")) { A[rt, (u == "g") ? "!it" : "!t"] = 1; GN[rt] = 1 }
    if (!r0 && (lc in GN)) for (r in RG) if ((lc, "!" r) in A) {
        if (u == r) { g = 1; gs = 1 }
        else if (rt != "" && (u == "" || index(r, u) == 1)) { A[rt, "!" substr(r, length(u) + 1)] = 1; GN[rt] = 1 }
    }
}
function pcs(v, cj, cd,    k, z, n, m, i, j, w, c, ds, ct, ce, ld, op, dt) {
    split("", A); split("", AN); split("", GN); f = ""; gf = ""; fn = 0; gn = 0; nm = 0; gm = 0; gr = 0; gb = 0; lc = ""
    g = 0; gs = 0; ht = 0; wh = 0; op = 0; ds = 0; ct = 0; dt = 0
    for (k = 1; k <= NR; k++) {
        z = O[k]; ce = 0
        if (cj && k < NR && z ~ /\\\r?$/) { sub(/\\\r?$/, "", z); ce = 1 }
        if (index(z, "\r")) z = rs(z, "\r", cd ? "" : ";")
        if (index(z, "\013") || index(z, "\014")) z = rs(z, "[\013\014]", ";")
        n = split(z, WD, " "); ld = (z ~ /^[ \t]/)
        if (dt && (!ct || ld)) { pcf(""); ds = 0; dt = 0 }
        for (j = 1; j <= n; j++) {
            if (j > 1 && dt) { pcf(""); ds = 0; dt = 0 }
            w = WD[j]
            if (!((ce && j == n) || dt) && !(gs ? w ~ /[$`)}\\"\047,;&|<>({\001\002cpts]/ : g ? w ~ /[$`)},\001\002]/ : w ~ /[gG$`)}]/)) continue
            m = split(w, CC, ""); dt = 1
            for (i = 1; i <= m; i++) {
                c = CC[i]
                if (ds == 1) {
                    ds = 0
                    if (c == "(" || c == "{") { pcf(c); op = 1; continue }
                    if (v) {
                        if (c == "$" || c == "^" || c == "?") { nm = 1; gm = 1; km = 1; continue }
                        if (c in PN) { ds = 2; nm = 1; gm = 1; km = 1; continue }
                    } else {
                        if (c in BN) { ds = 2; nm = 1; gm = 1; km = 1; continue }
                        if (c != "$" && c != "?" && c != "\"" && c != "\047") DF = 1
                        if (index("0123456789@*#?$!-", c)) { nm = 1; gm = 1; km = 1; continue }
                    }
                } else if (ds == 2) {
                    if (v ? ((c in PN) || c == "?") : ((c in BN) || index("0123456789", c))) continue
                    ds = 0; if (!v && ((c in PN) || c == "?")) DF = 1
                }
                if (c == "$") { ds = 1; continue }
                if (c == "\"" || c == "\047") continue
                if (c == "\001" || c == "\002") { nm = 1; gm = 1; km = 1; continue }
                if (c == "\\") { if (!gb) { gb = 1; kf = gf; kn = gn; km = gm; kr = gr }; gf = ""; gn = 0; gm = 0; gr = 1; continue }
                if (c == "`") { DF = 1; if (v) continue; pcf(c); lc = c; op = 1; continue }
                if (c == ")" || c == "}") { pcf(""); lc = (c == ")") ? "(" : "{"; continue }
                if (c in SP) {
                    if (c == "\342" && CC[i + 1] == "\200" && index("\230\231\232\233\234\235\236", CC[i + 2])) { i += 2; continue }
                    pcf(""); continue
                }
                if (c == "," && ((i == 1 && (j > 1 || !ct || ld)) || (i == m && (j < n || !ce || z ~ /[ \t]$/ || O[k + 1] ~ /^([ \t]|$)/)))) { nm = 1; gm = 1; km = 1; continue }
                if (fn < 7) { f = f c; fn++ }
                if (c == "/") { gf = ""; gn = 0; gm = 0; gr = 1; gb = 0 } else { if (gn < 8) { gf = gf c; gn++ }; if (gb && kn < 8) { kf = kf c; kn++ } }
            }
            if (ht) return 1
        }
        if (ce && dt && z ~ /[ \t]$/) { pcf(""); ds = 0; dt = 0 }
        ct = ce
    }
    pcf("")
    return ht || (wh && op)
}
# dlall PS -- puts the deletion reading of every line in L (the command itself stays in O) and says whether it is worth
# reading: it differs from the command and the reading, with every character that a word can lose dropped (quotes,
# backslashes, backticks, $, CR and anything outside printable ASCII -- at least what toks drops inside a word, so the
# prefilter never turns a reading down that bag1 would find a candidate in) and its lines joined, holds git and a write
# word. The lines are not joined into one string (appending is quadratic in mawk and BusyBox awk -- M114): each line is
# checked with the last five characters of the lines before it in front. The PowerShell reading is not worth reading
# when every line came out as the bash reading did: the same lines were already read (M120 T06). A reading sets CN when
# one of its lines ends in a backslash (a deletion can leave one: git pu\$x then sh on the next line) (M120 rework 2).
function dlall(ps,    k, z, ch, t, g, w, sm) {
    ch = 0; sm = 1
    for (k = 1; k <= NR; k++) {
        L[k] = O[k]
        if (index(O[k], "$") || index(O[k], "`") || index(O[k], ",")) {
            DK = PK[k]; L[k] = dl(O[k], ps)
            if ((GK && length(L[k]) > LG) || (ps && index(L[k], ","))) L[k] = dlfn(L[k], ps)
            else { if (index(L[k], "\001")) gsub(/\001/, "", L[k]); if (D2 && index(L[k], "\002")) gsub(/\002/, "", L[k]) }
            if (L[k] != O[k]) ch = 1
        }
        if (ps) { if (L[k] != DL0[k]) sm = 0 } else DL0[k] = L[k]
    }
    if (!ch || (ps && sm)) return 0
    t = ""; g = 0; w = 0
    for (k = 1; k <= NR && !(g && w); k++) {
        z = L[k]; if (GK && length(z) > LG) z = rs(z, PF, ""); else gsub(/[^ !#%&(-Z_a-~]/, "", z); z = t z   # = PF
        if (index(tolower(z), "git")) g = 1
        if (index(z, "commit") || index(z, "push") || index(z, "tag") || index(z, "stash")) w = 1
        t = (length(z) > 5) ? substr(z, length(z) - 4) : z
    }
    if (!(g && w)) return 0
    CN = 0; for (k = 1; k < NR && !CN; k++) if (L[k] ~ /\\\r?$/) CN = 1
    return 1
}
END {
    if (!mark()) exit
    bt = 0; cn = 0; hc = 0
    # PK: the lines with a paren, brace or backtick -- only they can hold a $( ) for DS or an opener for the piece reading
    # (one regex scan per line here instead of index calls per line and rule in dlall: BusyBox paid 2 to 3% on del-lines --
    # M120 rework 1). OP: a $( ${ or backtick stands in the command (or a $ that a dropped CR or a joined line
    # continuation may turn into one). D2 says a \002 can stand in a line of dl, so the marks are stripped: dl set it when
    # DS matched, and it is set here when the command itself holds one (the PowerShell copy strips [char]2 always -- M120
    # review round 1 minor 3)
    for (k = 1; k <= NR; k++) { if (index(L[k], "`")) bt = 1; if (k < NR && L[k] ~ /\\\r?$/) cn = 1; if (index(L[k], "\r")) hc = 1; if (L[k] ~ /[(){`\002]/) { PK[k] = 1; if (index(L[k], "\002")) D2 = 1; if (!OP && (index(L[k], "`") || index(L[k], "$(") || index(L[k], "${"))) OP = 1 } }
    if (!OP && (cn || hc)) for (k = 1; k <= NR; k++) if (index(L[k], "$\r") || (k < NR && L[k] ~ /[$]\\\r?$/)) OP = 1
    # a line continuation is read both ways: bash joins it outside comments, a comment and PowerShell do not
    # a command with a CR is read again with every CR dropped (Git Bash)
    for (d = 0; d <= hc; d++) for (c = 0; c <= cn; c++) { toks(0, c, d); if (bag1()) { print "W"; exit }; if (bt) { toks(1, c, d); if (bag1()) { print "W"; exit } } }
    # the piece reading (M121): the bash rule, and the PowerShell rule when it may differ (DF); a line continuation and a CR
    # are read both ways. It runs before the deletion readings: it is the cheaper one, and a hit skips them
    for (k = 1; k <= NR; k++) O[k] = L[k]
    if (OP) for (d = 0; d <= hc; d++) for (c = 0; c <= cn; c++) { DF = 0; if (pcs(0, c, d) || (DF && pcs(1, c, d))) { print "W"; exit } }
    # the deletion readings (M120): the bash rule, then the PowerShell rule; a line continuation is read both ways when the
    # reading has one (CN -- a deletion can leave a backslash at the end of a line)
    for (v = 0; v <= 1; v++) if (dlall(v)) for (d = 0; d <= hc; d++) for (c = 0; c <= CN; c++) { toks(0, c, d); if (bag1()) { print "W"; exit }; if (bt) { toks(1, c, d); if (bag1()) { print "W"; exit } } }
}'
# scn PS [COMMAND] -- reads COMMAND (or stdin) through scan_awk and judges the pieces with judge_awk (FIN).
scn() {
    if [ $# -gt 1 ]; then printf '%s' "$2"; else cat; fi | tr '\r' '\001' | LC_ALL=C awk -v PS="$1" "$scan_awk" |
        tr '&|;\r\013\014' '\n\n\n\001\002\003' | LC_ALL=C awk -v FIN=1 "$judge_awk"
}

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
    # CR LF와 홀로 선 CR은 줄바꿈 하나(M118 재작업 1), 줄 끝 백틱은 줄 잇기, VT · FF · 유니코드 공백(UTF-8 바이트열)은 공백 — 도 읽는다(리뷰 라운드 5 권장 2).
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
    jdg() {
    special=$(printf '%s' "$1" | LC_ALL=C tr -cd '$<>`()\\\r\013\014\302\341\342\343')
    if [ -z "$special" ]; then
    verdict=$( { printf '%s\n%s\n' "$1" "$1"; printf '%s' "$1" | tr '\n' ' '; printf '\n'; } |
        tr '&|;\r\013\014' '\n\n\n\001\002\003' | LC_ALL=C awk -v PM=1 "$judge_awk")
    else
    verdict=$(printf '%s' "$1" | LC_ALL=C awk '
        function ue(A, a, j,    n) { n = 0; while (j - 1 - n >= a && (A[j - 1 - n] == "\\" || A[j - 1 - n] == "`")) n++; return n % 2 == 0 }
        function emit(A, a, b, sp,    k, o, ol, c) {
            o = ""; ol = 0
            for (k = a; k <= b; k++) {
                c = A[k]; if (sp && c == "\n") c = " "
                if (c == "&" && (((A[k - 1] == ">" || A[k - 1] == "<") && ue(A, a, k - 1)) || (A[k + 1] == ">" && ue(A, a, k)))) continue
                if (c == "|" && A[k - 1] == ">" && ue(A, a, k - 1)) continue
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
            for (k = 1; k <= n; k++) { c = A[k]; if (c == "\r") { QCHG = 1; if (A[k + 1] == "\n") continue; c = "\n" }; T[++nq] = c }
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
        }' | tr '&|;\r\013\014' '\n\n\n\001\002\003' | LC_ALL=C awk -v PM=1 "$judge_awk")
    fi
    printf '%s' "$verdict"
    }
    # 읽기의 합(M118): 원래 읽기(jdg)가 W면 막는다. 아니면 명령에 따옴표(PowerShell의 둥근 따옴표 포함) · 역슬래시 · `$` · 백틱 · `#` · `<`가 있을 때만 낱말 스캐너가 판단한다 —
    # bash 규칙(CR이 있으면 CR을 지운 명령도) · PowerShell 규칙 가운데 하나라도 W면 막고, 아니면 원래 읽기의 P(tag 위치 인자로만 선 쓰기)는 거둔다
    # (따옴표 안 낱말이 위치 인자로 보인 것이다). 특수 글자가 없으면 P도 막는다.
    verdict=$(jdg "$cmd")
    if [ "$verdict" != W ]; then
        case $cmd in
            *[\'\"\\\$\`\#\<]*|*$uq*)
                verdict=$(scn 0 "$cmd")
                case $cmd in *"$cr"*) [ "$verdict" = W ] || verdict=$(printf '%s' "$cmd" | tr -d '\r' | scn 0) ;; esac
                [ "$verdict" = W ] || verdict=$(printf '%s' "$cmd" | sed "s/$cr\$//" | tr '\r\013\014' '\n  ' | scn 1) ;;
        esac
    fi
    # bag reading (M119): when no reading above found a write, a git write word anywhere after a git word blocks the command
    # if the command holds any construct outside the trusted set (bag_awk). Commands of trusted constructs only keep the verdict above.
    if [ "$verdict" != W ] && [ "$verdict" != P ]; then
        verdict=$(printf '%s' "$cmd" | LC_ALL=C awk "$bag_awk")
    fi
    if [ "$verdict" = W ] || [ "$verdict" = P ]; then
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

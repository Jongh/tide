# M120 완료보고서 (impl)

## 개요

M120(`rf-163`)의 일곱 태스크를 모두 구현했습니다. 먼저 PowerShell 인자 모드 구성 146가지를 닫힌 목록으로 세웠습니다. 실제 `git.exe`(`GIT_TRACE=1` · 쓰기 낱말을 `version`으로 바꿔 돌림)로 pwsh 7 · Windows PowerShell 5.1 · Git Bash bash가 넘기는 인자를 쟀습니다(T01). 그 표로 새 불확실 표지 넷과 「지운 읽기」를 정해 두 사본(`hooks/tide-guard.sh` `bag_awk` · `hooks/tide-guard.ps1` `Test-BagMark` · `Test-Bag`)에 넣었습니다(T02 ~ T04).
M119 리뷰 라운드 3의 다섯 꼴과, T01이 찾은 「셸이 빈 값으로 만들어 낱말 안에서 사라지는 구성」(`git push$x` · `git pu$(x)sh` · `` git pu`x`sh `` 등)은 이제 막힙니다. 케이스 34개를 두 러너에 더했고(T05), 다섯 환경의 자루 판정 · 과잉 · 지연을 다시 재고(T06), 규약과 재서술 자리를 고쳤습니다(T07).
구현 중 지운 읽기의 결함 셋을 찾아 고쳤습니다. 하나는 T05 되돌림이 찾았습니다. 구성을 종류별로 차례로 지우면 뒤 글자가 앞 변수 이름에 붙어, `` git pu$x`y`sh ``가 통과했습니다. 다른 하나는 T06 지연이 찾았습니다. 그것을 고친 판의 패턴(맨 위에 `|`)을 mawk가 줄 길이의 제곱으로 돌았습니다(512KB 302초). 지금 판은 구성을 자리표 글자로 바꿨다가 마지막에 지웁니다. 셋째도 T06 지연이 찾았습니다. Git Bash의 gawk는 `gsub` 자체가 일치 수 × 줄 길이라(1MB 1157초), gawk의 긴 줄(4096자 초과)에서만 `split`으로 같은 치환을 합니다. 마지막 측정에서는 짧은 줄 여럿에서 BusyBox가 v2.78.0의 1.2배를 넘어(`del-lines` 1.61배 · `hd-body` 짝지어 1.22배), 줄마다 부르던 `gsub`과 같은 줄의 두 번째 읽기를 덜어 1.2배 아래로 내렸습니다. 아래 「구현 중 찾아 고친 것」에 적었고, 고칠 때마다 측정을 다시 했습니다.
재작업 1에서는 리뷰 라운드 0(판정 불가)의 차단 둘과 사소 하나를 고쳤습니다. 차단 1은 sh 사본의 지운 읽기 거름이 `$`를 떼지 않아 `git pu$x$''sh`를 ps1 사본만 막던 것이고, 거름에 `$`를 더했습니다. 차단 2는 지운 읽기가 풀지 못하는 치환(안쪽 괄호 · 줄바꿈 · 아홉 겹 · `case` 패턴이 일찍 닫은 치환)이 낀 쓰기를 통과시키던 것이고, 「걸친 읽기」를 두 사본에 더해 막았습니다. 사소 3은 표 T01-1 12행의 칸을 요약으로 줄였습니다. 아래 「재작업 1」 절에 적었고, 판정 집합 · 다섯 환경 대조 · 되돌림 · 지연 · 생명주기를 다시 쟀습니다.
재작업 2에서는 리뷰 라운드 1(판정 불가)의 차단 하나 · 권장 하나 · 사소 둘을 고쳤습니다. 차단 1은 걸친 읽기가 걸침 하나를 명령 전체의 첫 여는 글자부터 마지막 닫는 글자까지 잡아, 앞뒤에 다른 괄호 · 중괄호 · 치환이 선 쓰기를 통과시키던 것입니다. 걸친 읽기를 따옴표 · 주석 · 겹을 따라가는 훑기로 바꿔, 구성마다 짝 맞는 닫는 글자에서 걸침을 닫게 했습니다. 권장 2는 sh 사본이 원래 명령의 줄 잇기만 보던 것이고, 사소 3은 sh 사본이 명령에 든 U+0002를 거르지 않던 것입니다. 둘 다 두 사본이 갈리던 꼴이라 같은 판정으로 맞췄습니다. 사소 4는 걸친 읽기를 도는 지연 꼴이 없던 것이고, `span-tail`을 드라이버에 더했습니다. 아래 「재작업 2」 절에 적었고, 판정 집합 · 다섯 환경 대조 · 되돌림 · 지연 · 생명주기를 다시 쟀습니다.
재작업 3에서는 리뷰 라운드 2(판정 불가)의 차단 둘을 고쳤습니다. 차단 1은 지운 읽기의 `$( )` · `${…}` 패턴이 따옴표 안의 `)` · `}`에서 치환을 닫아, 남은 짝 없는 따옴표가 걸친 읽기를 명령 끝까지 따옴표 안으로 만들던 것입니다(`git pu$(: ')' )sh` · `git pu${x#'}'}sh`). 두 패턴이 따옴표 문자열을 통째로 건너고, 이스케이프 · 백틱 · `#` · 큰따옴표 안의 `$`가 든 치환은 걸친 읽기에 넘기게 했습니다. 차단 2는 걸친 읽기가 bash의 `)` 뒤와 PowerShell의 토큰 뒤 `#`를 주석으로 보지 않아, 주석 안의 따옴표가 다음 줄의 치환을 가리던 것입니다. 주석 머리를 규칙마다 셸이 여는 자리(PowerShell은 pwsh 7 · PS 5.1에서 잼)로 넓혔습니다. 아래 「재작업 3」 절에 적었고, 판정 집합 · 다섯 환경 대조 · 되돌림 · 지연 · 생명주기를 다시 쟀습니다.

재작업 라운드(rework): 3

## 태스크별 수행 내용

- **M120-T01** — PowerShell 언어 명세의 인자 모드 절(about_Parsing · about_Automatic_Variables · about_Variables · about_Scopes · about_Splatting · about_Arrays · about_Operators · about_Quoting_Rules · about_Special_Characters)에서 네이티브 인자 하나를 빼거나 · 가르거나 · 바꿀 수 있는 구성 146가지를 닫힌 목록으로 세웠습니다. 명세 밖에서 탐침 중 찾은 꼴 열다섯도 출처와 함께 넣었습니다.
  - 구성마다 세 자리(홀로 선 낱말 · 낱말 끝에 붙음 · 낱말 머리에 붙음)를 실제 `git.exe`(git 2.51.0.windows.1)로 돌렸습니다. 셸은 pwsh 7.7.1 · Windows PowerShell 5.1.26100 · Git Bash bash 5.2.37이고, `GIT_TRACE=1`의 `trace: built-in: git …` 줄에서 넘어간 인자를 읽었습니다(scratchpad `m120/probe.ps1` · `probe_bash.py`). 결과는 아래 「T01 — 인자 모드 구성」 표입니다.
  - 같은 146가지를 쓰기 자리 다섯(`git {구성} version` · `git {구성}version` · `git version{구성}` · `git -C . {구성}version` · `git -c a=b {구성} version`)에 넣은 730꼴도 쟀습니다(`gen2.py` · `probe2.ps1` · `probe2_bash.py`). `version`이 돈 꼴이 「쓰기 낱말이 git에 닿는 꼴」입니다. 가드 판정은 그 꼴의 `version`을 `push`로 바꿔 먹였습니다.
  - 구성이 낱말 안에서 사라지는 꼴(지운 읽기의 대상)은 탐침 묶음 여섯(43꼴)으로 따로 쟀습니다(아래 표 T01-2).
- **M120-T02** — T01 표에서 쓰기가 git에 닿는데 v2.78.0이 통과시키던 꼴을 두 부류로 나눴습니다. 하나는 표지가 서지 않던 구성(`$$` · `$^` · `$` 뒤 ASCII 밖 글자 · 낱말 머리의 스플랫 `@x` · PS 5.1 쉼표)입니다. 다른 하나는 표지는 서지만 셸이 빈 값으로 만들어 낱말 안에서 사라지는 구성입니다(`git push$x` · `git pu$(x)sh` · `` git pu`x`sh `` · `git $1push` · `g$x"it" push` · `git push$env:X` 등 — bash · PowerShell 모두).
  - 앞 부류는 표지 넷으로 막았습니다. 변수 표지의 대괄호에 `$` `^`를 더하고, `$` 뒤의 ASCII 밖 글자, 낱말 머리의 `@`(뒤에 구분자가 아닌 글자), 공백 · 탭 · 연산자 · 줄 끝에 닿은 쉼표를 표지로 두었습니다.
  - 뒤 부류는 「지운 읽기」로 막았습니다. 표지가 선 명령을 bash 규칙과 PowerShell 규칙으로 구성을 지운 명령으로 한 번씩 더 읽는 방식입니다(규칙은 규약 「지운 읽기(M120)」). 표지만 넓히는 길은 쓰지 않았습니다 — 이 꼴들은 이미 변수 표지가 서는데도 자루가 `push$x`를 `push`로 보지 못해 통과했습니다.
  - 원형을 따로 두지 않고 두 사본에 바로 넣어 쟀습니다. 측정 도구(730꼴 · 탐침 · 31416꼴 · 일상 읽기)가 실제 가드를 먹이므로 원형과 사본의 차이를 따로 잴 일이 없었습니다. 결과는 아래 「T02 — 놓침과 과잉」입니다.
- **M120-T03** — `hooks/tide-guard.sh`의 `bag_awk`에 BEGIN 상수 아홉(`NA` · `AT` · `CM` · `DB` · `DT` · `DP` · `PF` · `GK` · `LG`), `mark()`의 두 줄, 함수 `rs` · `tj` · `dl` · `dlall`, END의 지운 읽기 루프를 더했습니다. 머리 주석의 「uncertainty marks」 목록과 지운 읽기 문단도 고쳤습니다(M120).
  - 지운 읽기는 줄마다 bash 규칙 `gsub` 둘 · PowerShell 규칙 `gsub` 하나(겹친 치환은 여덟 차례까지)와 자리표를 지우는 `gsub` 하나이고, 줄을 하나로 잇지 않습니다. 패턴마다 머리 글자가 `$`나 백틱 하나이고 맨 위에 `|`가 없습니다(아래 「구현 중 찾아 고친 것」의 둘째). gawk의 4096자 넘는 줄에서는 같은 치환을 함수 `rs`(`split`과 짝 맞춰 잇기 `tj`)로 합니다(셋째). 거름은 줄마다 앞 줄 끝 다섯 글자만 들고 갑니다(이어 붙이기 제곱 — M114). PowerShell 규칙의 지운 줄이 bash 규칙의 것과 모두 같으면 다시 읽지 않습니다(`DL0` — 아래 넷째). 이 덜기와 줄마다의 머리 글자 검사는 sh 사본에만 있습니다. ps1 사본은 지연이 v2.78.0의 1.05배 이하라 판정을 바꾸지 않는 덜기를 옮기지 않았습니다.
  - `bag_awk` 안에 아포스트로피를 넣지 않았습니다(홑따옴표 셸 문자열 — 거름의 아포스트로피는 `\047`). `sh -n` 통과입니다.
  - 셸 빠른 길: 자루 읽기는 빠른 길 뒤의 판정과 따로 돌므로 새 표지 글자(`@` · `,` · `^` · ASCII 밖 글자)가 빠른 길을 지나도 자루가 봅니다. 케이스가 그 길을 묻습니다 — `git @x push` · `git -C . ,push`는 빠른 길 꼴이고 두 러너에서 막힙니다.
- **M120-T04** — `hooks/tide-guard.ps1`의 `Test-BagMark`에 같은 표지 넷을 더했습니다. 옛 `Test-Bag` 몸통은 `Test-BagRead`로 이름을 바꾸고, 새 `Test-Bag`이 원래 명령 → bash 규칙 → PowerShell 규칙 차례로 `Test-BagRead`를 부릅니다. 지우는 함수는 `Get-BagDel`이고, 정규식 셋(`$script:bagDelBash` · `$script:bagDelTick` · `$script:bagDelPs`)은 sh 사본의 `DB` · `DT` · `DP`와 같은 규칙이며, 자리표는 `$script:bagDelMark`(`[char]1`)입니다.
  - ASCII 밖 글자는 바이트가 아니라 `[^ -~\t\r\n]`로 썼습니다. 파일은 CRLF · BOM이고 더한 줄은 ASCII뿐입니다. pwsh 7 · PS 5.1에서 구문 오류 0입니다(`Parser::ParseFile`).
- **M120-T05** — `tests/multi-repo/run.sh` · `run.ps1`에 34케이스(`mr120-00` ~ `mr120-33`)를 같은 이름 · 같은 기대로 더하고 README `cases:`를 646으로 고쳤습니다. 기존 케이스의 기대는 하나도 바꾸지 않았습니다. `run.ps1`의 ASCII 밖 이름(`$é`)은 `[string][char]0xE9`로 조립했습니다. 되돌림은 새 행 열여덟과 M119 행 마흔을 sh · ps1 세 실행 경로에서 쟀습니다(아래 「되돌림 실측」).
- **M120-T06** — 자루 판정을 다섯 환경에서 31416꼴과 새 꼴 905꼴에 먹였습니다. v2.78.0 대비 바뀐 꼴을 셌고, 지연을 다섯 환경에서 다시 쟀습니다(아래 「테스트 결과」의 표). 지운 읽기는 구성 종류마다 `gsub`을 여덟 차례까지 도는 새 루프이고, 위 열네 꼴이 드러내지 못한 제곱 둘(아래 「구현 중 찾아 고친 것」)을 임시 꼴 `del-tail`이 찾았습니다. 그래서 `tests/guard-latency/measure.sh`에 두 꼴(`del-tail` · `del-lines`)을 더하고 README의 꼴 표와 CI `posix` 잡의 칸 수 단언(56 → 64)을 고쳤습니다.
- **M120-T07** — 규약 "tide-guard hook" 절의 자루 읽기 문단(표지 목록 · 지운 읽기 · 과잉 · 남는 자리 · 두 사본 대조)과 지연 문장을 고쳤습니다. `docs/project-context.md`의 가드 요약, `tests/multi-repo/README.md`의 시나리오 표(17행)도 고쳤습니다. 재서술 조사는 아래 「T07 재서술 자리」입니다.

### 구현 중 찾아 고친 것

- **지운 읽기의 차례**(T05 되돌림이 찾음) — 처음 판은 구성을 종류마다 차례로 지웠습니다(`$( )` → `${…}` → 백틱 → `$` 뒤 특수 문자 → `$이름`). 되돌림 행 `dl-var`(bash 규칙에서 `$이름` 지우기를 뺌)가 어느 케이스도 붉히지 못해, 그 규칙만 막는 꼴을 찾다가 `` git pu$x`y`sh ``가 작업 트리 두 사본에서 통과함을 보았습니다.
  - bash에서는 쓰기입니다(실제 `git.exe` — `` git ver$x`y`sion ``이 `version`을 돌림 · 탐침 `q7`).
  - 백틱 쌍을 먼저 지우면 `pu$xsh`가 되고, 이어 `$xsh`가 한 변수 이름으로 지워져 `pu`만 남습니다. PowerShell 규칙도 같았습니다(`git pu$x$(y)sh`).
  - 한 규칙의 구성을 모두 한 번의 치환(대안 묶음)으로 지우게 두 사본을 고쳤습니다. 원래 명령에서 선 자리 그대로 찾습니다. 겹친 치환만 되풀이합니다. 이 판은 아래 둘째 항목에서 다시 바꿨습니다.
  - 고친 뒤 T01 · T02의 모든 측정(730꼴 · 탐침 · 31416꼴 · 일상 읽기 · 케이스 · 되돌림 · 지연 · 생명주기)을 다시 했습니다. 고치기 전 판에서 `git push@()` · `git push@(1)`(세 셸 모두 쓰기가 아님)이 막히던 과잉은 처음 판의 PowerShell 규칙이 `@( )`를 지우던 탓이었습니다. 실측(`q4` · `q5` — `@( )`는 낱말 안에서 사라지지 않는다)에 맞춰 그 지우기를 뺐습니다.
- **mawk의 제곱 시간**(T06 지연 실측이 찾음) — 위 판은 다섯 구성을 맨 위의 `|`로 이은 패턴 하나를 `gsub`에 넘겼습니다. 지운 읽기를 끝까지 도는 임시 꼴 `del-tail`(`git log ` + `$x `×N + `pu$(x)sh`)에서 dash + mawk가 64KB 5.2초 · 128KB 20.2초 · 256KB 78.6초 · 512KB 302.3초로 두 배마다 약 네 배가 되었습니다(BusyBox는 같은 꼴 512KB 50.3초로 비례). 1MB는 훅 시간 한도 600초를 넘을 크기라 그 칸에서 재기를 멈췄습니다.
  - 원인을 mawk 1.3.4에서 패턴별로 쟀습니다(scratchpad `m120/q2/t2.sh` ~ `t5.sh` — 같은 문자열 196KB에 `gsub` 한 번). 다섯 구성을 하나씩 넘기면 각각 4ms 안팎입니다. `|`로 이으면 43초입니다. 맨 위에 `|`가 있는 패턴은 묶어도(`(…|…)`) 두 배마다 3.3 ~ 3.8배였고, 머리 `[$]` 하나 뒤에 갈래를 둔 패턴(`[$](…|…)`)만 비례했습니다(65536 → 131072에서 6 → 11ms).
  - 그래서 bash 규칙은 `$`로 시작하는 구성 한 패턴(`DB`)과 백틱 쌍 한 패턴(`DT`)으로 나눴습니다. PowerShell 규칙은 `$` 머리 하나로 묶었습니다(`DP`). 두 패턴을 차례로 돌면 위 첫째 항목의 결함이 돌아오므로, 구성을 지우는 대신 자리표 글자 U+0001로 바꾸고 자리표는 마지막에 지웁니다. 바꾸는 동안 글자가 서로 붙지 않으니 차례가 판정을 바꾸지 않습니다.
  - 자리표는 첫째 항목이 남긴 과잉 하나도 닫았습니다. `` git push$`x`x ``는 세 셸 모두 쓰기가 아닙니다(bash `push$x` — 실제 `git.exe`로 잼 · scratchpad `m120/t8.py`). 그런데 위 판은 백틱 쌍을 지운 뒤 다음 차례가 `$x`를 이름으로 지워 `push`로 막았습니다. 음성 통제 `mr120-30`을 더했습니다.
  - 고친 뒤 730꼴 · 탐침 43꼴 · 일상 읽기 53꼴 · 생명주기 열 꼴의 판정은 위 판과 같았습니다(바뀐 꼴 0). 되돌림 · 자루 대조 · 지연은 아래 셋째까지 고친 마지막 사본으로 다시 쟀습니다. 보고서의 값은 모두 그 사본의 값입니다.
- **gawk의 제곱 시간**(T06 지연 실측이 찾음) — 위 판을 다시 재자 Git Bash gawk 5.0.0에서 같은 `del-tail`이 64KB 6.0초 · 128KB 20.1초 · 256KB 74.4초 · 512KB 293.5초 · 1MB 1157.4초였습니다. 패턴과 무관하게 gawk의 `gsub` 한 번이 일치 수 × 줄 길이였습니다(`gsub(/x/, "")`도 196KB 24.5초 · `LC_ALL=C`도 같음 · scratchpad `m120/q2/g1.sh` · `g2.sh`).
  - 같은 치환을 `split`과 짝 맞춰 잇기(조각을 둘씩 이어 붙이는 차례를 반복 — 옮기는 글자가 길이 × log)로 하면 gawk에서 비례했습니다(`g3.sh` — 98KB 0.16초 → 786KB 0.72초). 그런데 BusyBox awk는 정규식 `split`이 제곱이었습니다(`g4.sh` — 196KB 0.43초 · 393KB 1.66초 · 786KB 6.49초 · `gsub`은 0.02 · 0.05 · 0.10초).
  - 그래서 gawk(`"version" in PROCINFO`)의 4096자(`LG`) 넘는 줄에서만 치환을 함수 `rs`(`split` + 짝 맞춰 잇기 `tj`)로 하고, 나머지는 `gsub` 그대로 둡니다. 지운 읽기 거름의 글자 떼기와 쉼표 넷도 같은 갈래를 탑니다.
  - 처음에는 gawk의 모든 줄을 `rs`로 돌렸는데, 그러자 gawk `hd-body` 512KB가 v2.78.0의 2.71배(14.37초)가 되었습니다 — 짧은 줄 수만 개에서 `split`과 배열 잇기의 고정 비용이 `gsub`보다 컸습니다. 줄 길이로 가르자 6.15초(1.16배)로 돌아왔습니다.
  - 고친 뒤 730꼴 · 탐침 43꼴의 판정은 바뀐 꼴 0이었습니다. 또 `LG`를 -1로 바꾼 사본(모든 줄이 `rs`를 탄다)을 Git Bash gawk로 돌려 실제 사본과 견주었습니다 — 730꼴 · 확장 6꼴 · 일상 53꼴 · N2 905꼴에서 다른 판정 0이었습니다. 그래서 두 갈래는 판정이 같고 비용만 다르다고 봅니다. 하니스의 케이스는 모두 짧은 줄이라 `rs` 갈래는 하니스가 묻지 않습니다(되돌림 행 없음 — 아래 「미해결 · 후속」).
- **짧은 줄 여럿의 상수**(T06 마지막 지연이 찾음) — 위 판의 BusyBox `del-lines`(`x $y` 줄 × N) 512KB가 92.5초로 v2.78.0(57.3초 · 이 꼴을 통과시킴)의 1.61배였습니다. 줄마다 `gsub`을 열 번 안팎 불렀기 때문입니다. 줄인 것은 셋입니다. 백틱 쌍 패턴 · 자리표 지우기 · 쉼표 넷은 그 줄에 머리 글자가 있을 때만 돕니다. 다음 차례는 `$`나 백틱이 남았을 때만 돕니다(패턴이 모두 그 글자로 시작합니다). PowerShell 규칙으로 지운 줄이 bash 규칙으로 지운 줄과 모두 같으면 자루를 다시 읽지 않습니다(같은 줄을 이미 읽었습니다). 짝지어 잰 값(같은 컨테이너에서 새 사본 · v2.78.0을 번갈아 두 번)은 `del-lines` 70.3초 대 59.8초(1.18배), `hd-body` 49.0초 대 43.9초(1.12배)입니다 — `hd-body`도 둘째 줄이기 전에는 짝지어 1.22배였습니다(`lat/fin/pair-bb.txt`). 고친 뒤 730꼴 · 확장 6꼴 · 일상 53꼴 · N2 905꼴 · 탐침 43꼴 · 생명주기 열 꼴의 판정과 sh 되돌림 61행의 출력은 바뀐 것이 없었습니다.
- **새 표지가 덮은 M119 행 둘** — M119 되돌림 행 `m-pshs-sq` · `m-pshs-dq`(`@'` · `@"` 표지를 지움)는 새 스플랫 표지(낱말 머리의 `@`)가 같은 자리에 서서 붉은 케이스가 0이 되었습니다(`mr119-14` · `16`은 낱말 머리의 `@'` · `@"`). 낱말 가운데의 `x@'a'` · `x@"a"`에는 스플랫 표지가 서지 않으므로 그 꼴의 과잉 케이스 둘(`mr120-24` · `25`)을 더해 두 행이 다시 단독으로 붉게 했습니다.

### 재작업 1 — 리뷰 라운드 0의 차단 둘과 사소 하나

보완 태스크는 이 보고서에만 적습니다(마일스톤 문서의 태스크 목록은 그대로입니다).

- **차단 1 — sh 거름이 `$`를 떼지 않음** — sh 사본의 지운 읽기 거름(`dlall`)은 따옴표 · 역슬래시 · 백틱 · ASCII 밖 글자만 떼었습니다. 그래서 `git pu$x$''sh`의 지운 명령 `git pu$''sh`가 거름에서 `pu$sh`로 보여 버려졌습니다. 낱말 규칙은 따옴표 바로 앞의 `$`를 지우므로 자루는 `push`를 봅니다. ps1 사본의 거름(`Test-BagRead`)은 `$`를 떼어 막았으니 두 사본이 갈렸습니다.
  - 거름에 `$`를 더했습니다. 짧은 줄은 거름 `gsub`의 대괄호에, gawk의 긴 줄은 `PF`에 `$`를 넣었습니다.
  - 거름이 지켜야 할 조건을 주석과 규약에 적었습니다 — 낱말 규칙이 낱말 안에서 지우는 글자를 적어도 모두 떼야 거름이 판정을 바꾸지 않습니다.
  - 리뷰 꼴과 그 변형(아래 탐침 c5의 78꼴)에서 sh · pwsh 7 · PS 5.1의 가드 판정이 같습니다. 케이스 `mr120-34` ~ `36`이 이 꼴을 물고, 되돌림 행 `dl-prestrip-dollar`가 sh 열에서 그 셋을 붉힙니다.
- **차단 2 — 지운 읽기가 풀지 못하는 치환** — `$( )` 패턴 `[^()]*`는 안쪽 괄호 · 줄바꿈 · 아홉 겹 이상의 치환을 지우지 못합니다. `$( )` 안 `case` 패턴의 `)`는 치환을 일찍 닫습니다. 실제 `git.exe`로 잰 아래 표 T01-3의 19꼴 가운데 쓰기 16꼴을 라운드 0 사본이 통과시켰습니다(셋은 차단 1의 꼴이고 ps1 사본만 막았습니다).
  - 경계로 두지 않고 막았습니다. 규약은 「빈 값으로 사라지는 구성이 낱말 안에 끼운 꼴은 지운 읽기가 막는다」고 적었고, 이 꼴들이 그 범위에 듭니다.
  - 「걸친 읽기」를 더했습니다. 지운 명령에 `$(` · `${` · `)`(bash 규칙은 백틱도)가 남으면 남은 첫 여는 글자에서 시작합니다. 여는 글자가 없으면 처음 남은 `)` 앞의 마지막 `$( )` 자리표에서 시작합니다. 거기서 그 뒤의 마지막 `)` · `}`(bash 규칙은 백틱도)까지를 줄을 넘어 지우고, 그 명령으로도 읽습니다. 닫는 글자가 없으면 명령 끝까지 지웁니다. 덧읽기라 막는 쪽으로만 더합니다.
  - sh 사본은 `dlall`의 GR 1입니다. 지운 줄을 자리표째 `G`에 두고, 그 가운데 한 줄이라도 남은 글자가 있으면 `UR`을 세워 그때만 돕니다. 덮은 줄은 빈 줄로 남깁니다. ps1 사본은 `Get-BagDelSpan`이고, 덮은 줄바꿈을 이은 줄 뒤로 옮깁니다. 두 사본이 같은 줄 구성을 내므로 자루의 줄 경계가 같습니다.
  - `$( )`의 자리표를 U+0002로 갈랐습니다. 처음 판은 자리표 하나로 일찍 닫힌 치환의 시작을 찾았습니다. 그러자 31416꼴에서 `x="$(function f case a in a) :;; esac; git -c "a.b=c d" stash$x list)"` 꼴 셋이 새로 막혔습니다 — 시작이 `$x`의 자리표였습니다. `$( )`만 U+0002로 두자 31416꼴의 차이가 0이 되었습니다.
  - 여는 글자가 없을 때의 대체 시작을 처음에는 `)` · `}` 앞에서 찾았습니다. 그 판은 `git pu$x{,}sh`(bash 중괄호 확장 — 쓰기가 아님)를 막아 `)`로 좁혔습니다.
  - 이스케이프한 겹 백틱(`` git pu`echo \`x\``sh `` — bash에서 쓰기)은 백틱 쌍 패턴이 풀지 못했습니다. `DT` · `bagDelTick`이 쌍 안의 역슬래시 이스케이프를 건너게 고쳤습니다.
  - 과잉은 둘입니다. `git pu$((0))sh`는 bash에서 `pu0sh`라 쓰기가 아닌데, 걸친 읽기가 `$((0))`를 풀지 못한 치환으로 보아 막습니다. 그래서 음성 통제였던 `mr120-29`의 기대를 막음으로 바꾸고 이름을 「span over blocked」로 고쳤습니다. `git pu$(echo ")")sh`(bash `pu)sh`)도 막힙니다. 둘 다 규약 「남는 자리」에 과잉으로 적었습니다.
- **사소 3** — 표 T01-1 12행(`$Error`)의 PS 5.1 칸이 같은 세션의 앞 탐침 기록 수 KB를 그대로 담고 있었습니다. 요약으로 줄였습니다.
- **걸친 읽기의 비용** — 처음 판은 BusyBox `del-lines` 512KB가 v2.78.0과 짝지어 72.2초 대 59.3초(1.22배)였습니다(라운드 0 사본은 같은 컨테이너에서 71.5초 · 1.19배). 걸친 읽기의 준비가 짧은 줄마다 `index`를 여럿 더 불렀기 때문입니다. 셋을 고쳤습니다. 괄호 · 중괄호 · 백틱이 있는 줄을 END에서 한 번 표시해 두고(`PK`), 그 줄에서만 `$( )` 패턴과 `UR` 검사를 돕니다(지운 읽기는 그 글자를 만들지 않으므로 다른 줄에는 남을 수 없습니다). 자리표째의 줄 `G`는 GR 0 루프에서 저장하지 않고 GR 1이 돌 때만 다시 만듭니다. 자리표 지우기를 루프 안에 풀어 쓰고 `$` 거름을 같은 `gsub`에 넣었습니다. 고친 뒤 짝지어 72.5초 대 60.4초(1.20배 — 아래 지연 표)입니다. 고친 사본은 위 탐침 105꼴 · 가드 판정 네 집합(730 · 6 · 53 · 905꼴) · 다섯 환경 자루 대조(31416 · 905꼴) · sh 되돌림 65행에서 고치기 전 사본과 판정이 같았습니다. ps1 사본은 고치지 않았습니다.
- **케이스** — 두 러너에 17케이스(`mr120-34` ~ `50`)를 더하고 README `cases:`를 663으로 고쳤습니다. `48` ~ `50`은 걸친 읽기를 더한 뒤 되돌림 행 `dl-subst` · `dl-brace` · `dl-btick`이 붉지 않게 되어 더한 것입니다(아래 「되돌림 실측」). 아래 「케이스(T05)」 표에 있습니다.
- **다시 잰 것** — 가드 전체 판정을 730꼴 · 확장 6꼴 · 일상 53꼴 · 새 꼴 905꼴에서 라운드 0 사본과 견주었습니다. 다른 꼴은 905꼴의 `git pu$((0))sh` 네 꼴뿐입니다(위 과잉). 자루 판정은 31416꼴에서 라운드 0과 같고, 905꼴에서 같은 네 꼴만 다릅니다. 다섯 환경은 두 집합에서 서로 같습니다. `LG = -1` 사본(모든 줄이 `rs`를 탐)도 네 집합에서 현재 사본과 같습니다.

**표 T01-3 — 재작업 1 탐침(실제 `git.exe` · `GIT_TRACE`).** 정답 꼴은 쓰기 낱말을 `version`(또는 `ver` · `sion`)으로 바꾼 꼴이고, 가드 꼴은 그것을 `push`(`pu` · `sh`)로 되돌린 꼴입니다. 판정 칸은 sh(Git Bash 폴백) · pwsh 7 · PS 5.1입니다(scratchpad `m120/rv/t9.txt` · `t9-truth.txt` · `t9g-*.txt`).

| 정답 꼴 | bash · pwsh 7 · PS 5.1에서 `version`이 돌았나 | v2.78.0 | 라운드 0 | 재작업 1 |
|---|---|---|---|---|
| `git ver$x{,}sion` | 안 돎 · 안 돎 · 안 돎 | 0 0 0 | 0 0 0 | 0 0 0 |
| `git ver$(echo ")")sion` | 안 돎 · 안 돎 · 안 돎 | 0 0 0 | 0 0 0 | 2 2 2(과잉) |
| `git ver$((0))sion` | 안 돎 · 안 돎 · 안 돎 | 0 0 0 | 0 0 0 | 2 2 2(과잉) |
| `` git ver`echo \`x\``sion `` | 돎 · 안 돎 · 안 돎 | 0 0 0 | 0 0 0 | 2 2 2 |
| `git ver$(case x in x) esac)sion` | 돎 · 안 돎 · 안 돎 | 0 0 0 | 0 0 0 | 2 2 2 |
| `git ver$(case x in x) ;; esac)sion` | 돎 · 안 돎 · 안 돎 | 0 0 0 | 0 0 0 | 2 2 2 |
| `git ver$( (true) )sion` | 돎 · 돎 · 돎 | 0 0 0 | 0 0 0 | 2 2 2 |
| `git ver$(true;(true))sion` | 돎 · 돎 · 돎 | 0 0 0 | 0 0 0 | 2 2 2 |
| `git ver$(if(0){})sion` | 안 돎 · 돎 · 돎 | 0 0 0 | 0 0 0 | 2 2 2 |
| `git ver$(@())sion` | 안 돎 · 돎 · 돎 | 0 0 0 | 0 0 0 | 2 2 2 |
| `git ver$((@()))sion` | 안 돎 · 돎 · 돎 | 0 0 0 | 0 0 0 | 2 2 2 |
| `git ver$($($($($($($($($(true)))))))))sion`(아홉 겹) | 돎 · 돎 · 돎 | 0 0 0 | 0 0 0 | 2 2 2 |
| `git ver$(` 줄바꿈 `true` 줄바꿈 `)sion` | 돎 · 돎 · 돎 | 0 0 0 | 0 0 0 | 2 2 2 |
| `` git ver` `` 줄바꿈 `true` 줄바꿈 `` `sion `` | 돎 · 안 돎 · 안 돎 | 0 0 0 | 0 0 0 | 2 2 2 |
| `git ver$(` 줄바꿈 `)sion` | 돎 · 돎 · 돎 | 0 0 0 | 0 0 0 | 2 2 2 |
| `git ver$x$''sion` | 돎 · 안 돎 · 안 돎 | 0 0 0 | 0 2 2 | 2 2 2 |
| `git ver$x$""sion` | 돎 · 안 돎 · 안 돎 | 0 0 0 | 0 2 2 | 2 2 2 |
| `g$x$'it' version` | 돎 · 안 돎 · 안 돎 | 0 0 0 | 0 2 2 | 2 2 2 |
| `git ver$(x)$"s"ion` | 돎 · 안 돎 · 안 돎 | 0 0 0 | 0 2 —(c5에서 잼 · PS 5.1 열 없음) | 2 2 2 |

- 쓰기 열여섯 꼴은 모두 세 경로에서 막히고, 쓰기가 아닌 셋 가운데 `{,}` 꼴은 통과합니다. 과잉 둘은 위 차단 2 항목에 적었습니다.
- 탐침 c5(78꼴 — 리뷰 라운드 0의 꼴과 그 변형 · scratchpad `m120/rv/c5.txt` · `p5-*.txt`)에서도 세 경로의 판정이 모든 꼴에서 같습니다. 라운드 0에서 sh만 통과시키던 꼴(ps1 사본은 pwsh 7에서 2 — 라운드 0 사본의 c5 측정은 sh · pwsh 7 두 열) 열여섯과 두 사본 모두 통과시키던 꼴 열다섯이 이제 막힙니다. 그 열다섯 가운데 `git pu$((0))sh`와 `git pu$(echo ")")sh` 둘은 과잉입니다.

### 재작업 2 — 리뷰 라운드 1의 차단 하나 · 권장 하나 · 사소 둘

보완 태스크는 이 보고서에만 적습니다(마일스톤 문서의 태스크 목록은 그대로입니다). 고치기 전 사본은 scratchpad `m120/r2/tide-guard.r1.sh` · `tide-guard.r1.ps1`에 떠 두었습니다.

- **차단 1 — 걸친 읽기가 걸침 하나만 잡음** — 재작업 1의 걸친 읽기는 남은 첫 여는 글자부터 명령 전체의 마지막 닫는 글자까지를 걸침 하나로 지웠습니다. 그래서 뒤에 다른 닫는 글자(`"a)"` · `{a}`)나 다른 치환이 서거나, 앞에 다른 치환이 서면 쓰기 낱말까지 함께 지워 통과시켰습니다. 규약은 이 부류를 막는다고 적었으니 주장이 사실보다 넓었습니다.
  - 걸친 읽기를 문맥을 따라가는 훑기로 바꿨습니다(sh `spr` · ps1 `Get-BagDelSpan`). 지운 명령을 처음부터 글자마다 읽으며 작은따옴표 · 큰따옴표 · `$( )`와 그 안의 괄호 · `${ }` · bash 규칙의 백틱을 쌓고 풉니다. 이스케이프 글자(bash 규칙은 역슬래시 · PowerShell 규칙은 백틱)는 다음 글자를 건너고, 따옴표 밖 낱말 머리의 `#`는 줄 끝까지 주석으로 봅니다.
  - 다른 치환 밖에 선 `$(` · `${`(bash 규칙은 백틱도)마다 짝이 맞는 닫는 글자까지가 걸침 하나입니다. 걸침이 여럿이면 모두 지우고, 짝이 없으면 명령 끝까지 지웁니다. 덮은 줄은 빈 줄로 남기고 걸침 뒤의 글자는 시작 줄에 잇습니다 — 두 사본이 같은 줄 구성을 냅니다.
  - 치환 밖의 짝 없는 `)`(따옴표 밖, 또는 맨 위 큰따옴표 안에서 `$( )` 자리표 뒤)는 재작업 1의 대체 시작을 이어받습니다. 앞 걸침 뒤의 마지막 U+0002 자리표부터 그 `)`까지를 지웁니다(`git pu$(case x in x) esac)sh`).
  - 풀지 못한 치환 안의 `case` 패턴(`git pu$( (case x in x) esac) )sh`)은 걸침을 일찍 닫습니다. 그래서 걸침 뒤에 따옴표 밖의 짝 없는 `)`가 남으면, 그 걸침의 머리부터 그 `)`까지를 지운 읽기를 하나 더 합니다(sh `GR 2` · ps1 `$x`). 그런 `)`가 없으면 돌지 않습니다(`SX` · `bagSpanX`).
  - 아래 표 R2-1의 쓰기 열세 꼴이 세 경로에서 막힙니다. 재작업 1 사본이 막던 `git stash$( (true) ) list "a)"`(읽기)는 이제 통과합니다.
- **권장 2 — sh 사본의 줄 잇기 표지** — sh 사본은 원래 명령의 줄 끝 역슬래시만 보고 줄 잇기를 이은 읽기(`cn`)를 정했습니다. `git pu\$x` 줄바꿈 `sh`의 지운 명령은 `git pu\` 줄바꿈 `sh`라 이으면 `push`인데, 원래 명령에는 `\$`만 있어 sh 사본은 잇지 않았습니다(ps1 사본은 지운 명령에서 다시 보아 막았습니다).
  - 지운 읽기마다 지운 줄에서 줄 끝 역슬래시를 다시 찾아 `CN`을 정하고, END 루프가 그 값을 씁니다. 이 꼴은 bash에서 `pu$x`(`$x`가 이스케이프됨)라 쓰기가 아닙니다. 그래서 두 사본 모두 막는 과잉으로 맞췄고 규약 「남는 자리」에 적었습니다.
- **사소 3 — U+0002 거르기의 문** — sh 사본은 `$( )`를 자리표로 바꾼 적이 있을 때만(`D2`) U+0002를 지웠습니다. 명령에 원래 든 U+0002(`git pu` U+0002 `sh $x`)는 지우지 않아 sh 0 · ps1 2로 갈렸습니다. END가 줄을 표시하는 루프에서 명령에 U+0002가 있으면 `D2`를 세우게 했습니다. 이 꼴은 어느 셸에서도 쓰기가 아니어서(아래 표 R2-1) 두 사본 모두 막는 과잉으로 맞췄습니다.
- **사소 4 — 걸친 읽기를 도는 지연 꼴이 없음** — `tests/guard-latency/measure.sh`에 `span-tail`(`git log ` + `$x `×N + `pu$( (x) )sh` — 걸친 읽기만 보는 쓰기, rc 2)을 더했습니다. README 꼴 표와 CI `posix` 잡의 칸 수 단언(64 → 68)도 같은 편집에서 고쳤습니다. ps1 사본의 두 배 비도 다시 쟀습니다(아래 지연 표).
  - 새 꼴이 sh 사본의 비용을 드러냈습니다 — 문맥 훑기가 글자마다 `substr`을 불러 BusyBox `span-tail` 512KB가 v2.78.0의 1.23배였습니다. 줄의 훑기를 처음으로 반응하는 글자에서 시작하게 해(`match`의 `RSTART`) 1.04배로 내렸습니다. 과정과 값은 아래 지연 표 다음의 「1.2 아래로 내린 칸」에 있습니다.
- **케이스** — 두 러너에 열일곱 케이스(`mr120-51` ~ `67`)를 더하고 README `cases:`를 680으로 고쳤습니다. 쓰기 열셋 · 과잉 둘(줄 잇기 · U+0002) · 음성 통제 둘(`stash` · `tag` 목록 — 재작업 1 사본이 막던 읽기)입니다. 아래 「케이스(T05)」 표에 있습니다.
- **다시 잰 것** — 가드 전체 판정을 730 · 6 · 53 · 905꼴에서 재작업 1 사본과 견주었습니다(sh · pwsh 7 · PS 5.1 — scratchpad `m120/r2/{sh,ps,51}-*.json`). 세 경로가 서로 같고 재작업 1 사본과 다른 꼴이 0입니다. 다섯 환경 자루 대조(31416 · 905꼴)도 서로 같고 재작업 1 값과 같습니다(`m120/r2/par6.log`). 바뀐 판정은 이 집합 밖의 꼴(아래 표 R2-1)에서만 납니다.
  - 위 시작 글자 찾기를 넣은 최종 sh 사본으로 sh 쪽을 모두 다시 쟀습니다(scratchpad `m120/r2/shchain.sh` · `shchain.log`). 탐침 51꼴은 세 경로가 같고, 네 집합의 판정은 고치기 전 사본 · ps1 사본과 다른 꼴이 0입니다. gawk · mawk · BusyBox 자루 대조(31416 · 905꼴)는 pwsh 7 · 고치기 전 사본과 차이 0입니다. 되돌림 sh 열과 생명주기 sh 행도 고치기 전 사본의 값과 같습니다(되돌림 표는 같은 표를 냄 · `lc-sh-r2f.txt`가 `lc-sh-r2.txt`와 같음). ps1 사본은 그 뒤 고치지 않았습니다.

**표 R2-1 — 재작업 2 탐침**(정답은 실제 `git.exe` · `GIT_TRACE` — 쓰기 낱말을 `version`으로 바꾼 꼴이 bash · pwsh 7 · PS 5.1에서 돌았나 · scratchpad `m120/r2/t11-truth.txt` · `t11b.txt`. 판정 칸은 sh(Git Bash 폴백) · pwsh 7 · PS 5.1 · `m120/r2/p11-{old,r1,new}.txt`).

| 가드 꼴 | `version` 꼴이 돌았나 | v2.78.0 | 재작업 1 | 재작업 2 |
|---|---|---|---|---|
| `git pu$( (true) )sh "a)"` | 돎 · 돎 · 돎 | 0 0 0 | 0 0 0 | 2 2 2 |
| `git pu$( (true) )sh {a}` | 돎 · 돎 · 돎 | 0 0 0 | 0 0 0 | 2 2 2 |
| `echo $( (true) ) && git pu$( (true) )sh` | 돎 · 돎 · 안 돎 | 0 0 0 | 0 0 0 | 2 2 2 |
| `git pu$( (true) )sh && echo $( (true) )` | 돎 · 돎 · 안 돎 | 0 0 0 | 0 0 0 | 2 2 2 |
| `git pu$(@())sh "x)"` | 안 돎 · 돎 · 돎 | 0 0 0 | 0 0 0 | 2 2 2 |
| `git pu$(case x in x) esac)sh "a)"` | 돎 · 안 돎 · 안 돎 | 0 0 0 | 0 0 0 | 2 2 2 |
| `(git pu$( (true) )sh)` | 돎 · 돎 · 돎 | 0 0 0 | 0 0 0 | 2 2 2 |
| `git pu$( (case x in x) esac) )sh` | 돎 · 안 돎 · 안 돎 | 0 0 0 | 2 2 2 | 2 2 2 |
| `git pu$( (true); (true) )sh` | 돎 · 돎 · 돎 | 0 0 0 | 2 2 2 | 2 2 2 |
| `git pu$( (echo "(" >/dev/null) )sh` | 돎 · 안 돎 · 안 돎 | 0 0 0 | 2 2 2 | 2 2 2 |
| `echo '$( (' && git pu$( (true) )sh` | 돎 · 돎 · 안 돎 | 0 0 0 | 0 0 0 | 2 2 2 |
| `echo a # $( (` 줄바꿈 `git pu$( (true) )sh` | 돎 · 돎 · 돎 | 0 0 0 | 0 0 0 | 2 2 2 |
| `git pu$( (echo \( >/dev/null) )sh` | 돎 · 안 돎 · 안 돎 | 0 0 0 | 2 2 2 | 2 2 2 |
| `git pu\$x` 줄바꿈 `sh` | 안 돎 · 안 돎 · 안 돎 | 0 0 0 | 0 2 2 | 2 2 2(과잉) |
| `git pu` U+0002 `sh $x` | 안 돎 · 안 돎 · 안 돎 | 0 0 0 | 0 2 2 | 2 2 2(과잉) |
| `git stash$( (true) ) list "a)"`(읽기) | — | 0 0 0 | 2 2 2(과잉) | 0 0 0 |
| `git tag$( (true) ) -l "a)"`(읽기) | — | 0 0 0 | 2 2 2(과잉) | 0 0 0 |

- 재작업 1 사본이 이미 막던 넷(`case` 패턴 · 두 묶음 · 따옴표 안 괄호 · 이스케이프한 괄호)은 문맥 훑기가 같은 판정을 내는지 묻는 케이스입니다. 되돌림 행 `sp-depth` · `sp-dquote` · `sp-escape` · `sp-x`가 그 판정을 붉힙니다(아래 「되돌림 실측」).
- 리뷰 라운드 1의 탐침(scratchpad `m120/rv2/c8.txt` · `c9.txt` · `c10.txt` — 33꼴)에서도 세 경로가 같고, 차단 1의 쓰기 꼴은 모두 2 2 2입니다. `git pu$x{,}sh` · `git log $( (cd a; git rev-parse HEAD) )` · `echo '$( (a) )'; git tag`(읽기)는 0 0 0입니다.
- **문맥 훑기가 다루지 않는 것** — bash의 `$'…'` 안 이스케이프 · heredoc 본문 · PowerShell 블록 주석(`<# #>`) · here-string · `case` 패턴 앞의 `(`은 따로 다루지 않습니다. 그런 글자가 풀지 못한 치환 안에서 괄호 짝을 어긋나게 하면 놓칠 수 있어 규약 「남는 자리」에 적었습니다. 재작업 1의 과잉 둘(`git pu$((0))sh` · `git pu$(echo ")")sh` — 세 경로 2 2 2 · scratchpad `m120/r2/c12.txt`)은 그대로입니다. 걸친 읽기는 걸침을 빈 값으로 보아 지우는데, 두 치환은 bash에서 `0` · `)`를 냅니다.

### 재작업 3 — 리뷰 라운드 2의 차단 둘

보완 태스크는 이 보고서에만 적습니다(마일스톤 문서의 태스크 목록은 그대로입니다). 고치기 전 사본은 scratchpad `m120/rw3/h-r2/`에 두었습니다. sh는 재작업 2의 마지막 측정에 쓴 사본(`m120/dk/new.sh`)이고, ps1은 이번 편집을 거꾸로 되돌려 뜬 사본입니다. 두 사본 모두 리뷰의 차단 1 꼴 열셋에서 리뷰가 잰 판정(`0 0 0`)을 그대로 냅니다.

- **차단 1 — 지운 읽기가 따옴표 안의 닫는 글자에서 치환을 닫음** — `$( )` 패턴(sh `DS` · ps1 `bagDelSub`)과 bash 규칙의 `${…}` 갈래(sh `DB` — 아래 「비용」에서 `DR`로 나눔 · ps1 `bagDelBash`)는 따옴표를 보지 않았습니다. 그래서 `git pu$(: ')' )sh`의 첫 `)`에서 치환을 닫고 짝 없는 `'`를 남겼습니다. 걸친 읽기는 그 `'`부터 명령 끝까지를 작은따옴표 안으로 읽어 쓰기 낱말을 보지 못했습니다.
  - 두 패턴이 작은따옴표 · 큰따옴표 문자열을 통째로 건너게 했습니다. 역슬래시 · 백틱 · 큰따옴표 안의 `$`를 만나면 패턴이 서지 않습니다(`$( )`는 `#`도). 그러면 그 치환은 지운 명령에 여는 글자로 남고, 걸친 읽기가 문맥을 따라 지웁니다. 지운 읽기는 이제 따옴표 안의 `)` · `}`에서 닫지 않고, 이스케이프 · 주석 · 겹친 치환처럼 정규식이 셸과 다르게 읽을 수 있는 글자는 걸친 읽기에 넘깁니다.
  - PowerShell 규칙의 `${…}`(`DP` · `bagDelPs`)는 그대로입니다. PowerShell은 중괄호 안을 변수 이름으로 읽어 따옴표를 보지 않습니다.
  - 패턴은 여전히 머리 글자 `$` 하나 뒤에 묶음을 둔 꼴이라 맨 위에 `|`가 없습니다(mawk의 제곱 — 위 「구현 중 찾아 고친 것」의 둘째).
  - 리뷰의 꼴(반증 패스가 더한 `${…}` 꼴 포함)이 세 경로에서 막힙니다(아래 표 R3-1). 재작업 2 사본이 막던 읽기 `git stash$(: ')' ) list` · `git tag$(: ')' ) -l`은 이제 통과합니다 — 남은 `'`가 `list` · `-l`을 가려 `git stash` · `git tag`로 읽혔던 꼴입니다.
- **차단 2 — 걸친 읽기의 주석 머리** — 걸친 읽기는 따옴표 밖의 `#`를 줄 머리와 공백 · 탭 · `;` `(` `|` `&` 뒤에서만 주석으로 보았습니다. bash의 `)` 뒤와 PowerShell의 토큰 뒤 `#`는 주석인데 글자로 읽어, 그 주석 안의 `'`가 다음 줄의 풀지 못한 치환을 가렸습니다.
  - 주석 머리를 규칙마다 셸이 주석을 여는 자리로 넓혔습니다. bash 규칙은 줄 머리와 공백 · 탭 · `;` `&` `|` `(` `)` `<` `>` 뒤입니다. 치환을 닫는 `)`와 이스케이프한 글자 뒤는 뺐습니다(`$(true)#`의 `#`는 bash에서 글자입니다).
  - PowerShell 규칙은 pwsh 7과 PS 5.1에서 잰 자리입니다(scratchpad `m120/rw3/heads.ps1` · `heads2.ps1` — 두 셸이 같았습니다). 줄 머리와 공백 · 탭 · `;` `(` `|` `&` 뒤, 닫는 따옴표 · `)` · 스크립트 블록의 `}` · `$( )` 자리표 · VT · FF · CR 뒤, 그리고 낱말 머리의 변수 · `$( )` · `)` · 따옴표에 이어진 멤버 · 인덱스 뒤입니다(`$x.Length#` · `$x[0]#` · `(1).x#`). `$x#` · `${x}#` · `a]#` · `a$x.Length#` · 이스케이프한 글자 뒤는 주석이 아닙니다.
  - sh 사본은 `spr`의 머리 목록 `ch`, 이스케이프 · 닫힘 자리 `nh`, 멤버 · 인덱스 검사 `spmb`(`MA` · `MB`)입니다. ps1 사본은 `bagSpanHb` · `bagSpanHp` · `$nh` · `bagSpanMb`입니다. `MA`는 줄 앞에 공백을 붙여 맞춥니다 — 묶음 안의 `^`를 BWK awk(macOS)가 받지 않을 수 있어서입니다.
  - bash 규칙에만 더한 `<` `>`는 판정을 바꾸지 않습니다. bash에서 `echo a>#'` · `cat <#'`는 리다이렉트 대상이 없는 구문 오류라 다음 줄도 돌지 않습니다(scratchpad `m120/rw3/b5t.txt` — 세 셸 모두 안 돎). 그래서 셸의 규칙과 같게 두었습니다.
- **비용 — sh 사본의 `DB`를 둘로 나눔** — 따옴표를 건너는 `${…}` 갈래를 `DB`에 넣은 첫 판은 BusyBox `del-lines` 512KB가 짝지어 78.4초로 v2.78.0(60.3초)의 1.30배였습니다(재작업 2 사본은 72.8초 · 1.21배 — scratchpad `m120/lat/r5/pair-bb.txt`). BusyBox awk는 정규식 문자열을 `gsub`마다 다시 컴파일하는데, 짧은 줄이 많은 꼴은 줄마다 커진 패턴을 컴파일했습니다. 그래서 bash 규칙의 `$` 지우기를 이름 · 특수 매개변수(`DV`)와 `${…}`(`DR`)로 나누고, `DR`은 줄에 `${`가 있을 때만 돌게 했습니다. 줄마다 도는 `gsub`의 `DV`는 정규식 리터럴로 적었습니다(긴 줄의 `rs` 갈래는 패턴을 인자로 넘기므로 문자열 `DV`를 씁니다 — 두 벌은 주석으로 묶음). 같은 컨테이너에서 나누기 전 사본 80.0초 · 나눈 판 73.4초(1.205배), 리터럴까지 넣은 판은 67.2초(1.11 ~ 1.12배)입니다(`m120/lat/r6/pair-bb.txt` · `r7/pair-bb*.txt`). `DV`를 먼저 돌려 한 패턴일 때의 가장 왼쪽 · 가장 긴 매치를 지킵니다(`$${x}`는 `$$`가 먼저 지워짐). 나누면 `${x:-$y}`처럼 안에 `$`가 든 꼴이 한 차례 일찍 풀리지만, 여덟 차례 안의 고정점은 같습니다. ps1 사본은 .NET이 정규식을 한 번 컴파일하므로 그대로 두었고, 두 사본의 판정이 같음은 아래 「다시 잰 것」의 다섯 환경 대조가 묻습니다.
- **케이스** — 두 러너에 열일곱 케이스(`mr120-68` ~ `84`)를 더하고 README `cases:`를 697로 고쳤습니다. 쓰기 열넷 · 음성 통제 셋입니다. 아래 「케이스(T05)」 표에 있습니다.
- **새 퍼즈** — 따옴표 안 닫는 글자 · 이스케이프 · 주석이 든 치환 스물여섯과 주석 머리 스물하나를 엮은 420꼴입니다(scratchpad `m120/rw3/fz3.py`). 정답은 실제 `git.exe`로 쟀습니다(`fz3-truth.txt`). 어느 셸에서든 쓰기인 274꼴을 작업 트리 두 사본이 세 경로에서 모두 막고, 세 경로가 갈린 꼴은 0입니다(`fz3-out.txt`). 재작업 2 사본은 같은 274꼴 가운데 157꼴을 통과시켰습니다(`fz3-r2.txt`). 쓰기가 아닌데 막힌 146꼴 가운데 130꼴은 막힙니다 — 풀지 못한 치환과 쓰기 낱말이 한 명령에 든 꼴이라 규약의 자루 과잉 부류입니다.
- **다시 잰 것** — 탐침(위 셋과 리뷰 라운드 2의 탐침 · 90꼴 — scratchpad `m120/rw3/pall.txt`)은 세 경로가 같습니다. 판정 집합 넷(공격 730 · v6 6 · 일상 읽기 53 · N2 905)은 세 경로가 같고 재작업 2 사본과 다른 꼴이 0입니다(`m120/rw3/chain.log`). 다섯 환경 자루 대조(31416 · 905꼴)도 서로 같고 재작업 2 값과 같습니다. 바뀐 판정은 이 집합 밖의 꼴(아래 표 R3-1 · 퍼즈)에서만 납니다. 위 「비용」의 `DV` · `DR` 나누기 뒤 sh 쪽을 모두 다시 쟀습니다(`m120/rw3/chainC.log`). 탐침 90꼴과 퍼즈 420꼴은 나누기 전 사본과 판정이 같고, 네 집합은 재작업 2 사본 대비 차이 0, 다섯 환경 대조도 차이 0입니다. 되돌림 · 생명주기 · 지연은 아래 각 절에 있습니다.

**표 R3-1 — 재작업 3 탐침**(정답은 실제 `git.exe` · `GIT_TRACE` — 쓰기 낱말을 `version`으로 바꾼 꼴이 bash · pwsh 7 · PS 5.1에서 돌았나 · scratchpad `m120/rw3/t3-truth.txt`. 판정 칸은 sh(Git Bash 폴백) · pwsh 7 · PS 5.1 · `m120/rw3/t3-{v278,r2,new}.txt`).

| 가드 꼴 | `version` 꼴이 돌았나 | v2.78.0 | 재작업 2 | 재작업 3 |
|---|---|---|---|---|
| `git pu$(: ')' )sh` | 돎 · 안 돎 · 안 돎 | 0 0 0 | 0 0 0 | 2 2 2 |
| `git pu$(: ')')sh` | 돎 · 안 돎 · 안 돎 | 0 0 0 | 0 0 0 | 2 2 2 |
| `git pu$(echo ')' >/dev/null)sh` | 돎 · 안 돎 · 안 돎 | 0 0 0 | 0 0 0 | 2 2 2 |
| `git pu$(: 'a)b' )sh` | 돎 · 안 돎 · 안 돎 | 0 0 0 | 0 0 0 | 2 2 2 |
| `git pu$(true ')')sh` | 돎 · 안 돎 · 안 돎 | 0 0 0 | 0 0 0 | 2 2 2 |
| `git pu$(: ')'; (true) )sh` | 돎 · 안 돎 · 안 돎 | 0 0 0 | 0 0 0 | 2 2 2 |
| `git pu$(: '")' )sh` | 돎 · 안 돎 · 안 돎 | 0 0 0 | 0 0 0 | 2 2 2 |
| `git pu$(: ')' )sh "x"` | 돎 · 안 돎 · 안 돎 | 0 0 0 | 0 0 0 | 2 2 2 |
| `git pu${x#'}'}sh` | 돎 · 안 돎 · 안 돎 | 0 0 0 | 0 0 0 | 2 2 2 |
| `git pu${x:+'}'}sh` | 돎 · 안 돎 · 안 돎 | 0 0 0 | 0 0 0 | 2 2 2 |
| `git pu${x%"}"}sh` | 돎 · 안 돎 · 안 돎 | 0 0 0 | 0 0 0 | 2 2 2 |
| `git pu${x#\}}sh` | 돎 · 안 돎 · 안 돎 | 0 0 0 | 0 0 0 | 2 2 2 |
| `git pu$(: ${x#')'} )sh` | 돎 · 안 돎 · 안 돎 | 0 0 0 | 0 0 0 | 2 2 2 |
| `git "pu${x#'}'}sh"` | 돎 · 안 돎 · 안 돎 | 0 0 0 | 0 0 0 | 2 2 2 |
| `(true)#'` 줄바꿈 `git pu$( (true) )sh` | 돎 · 돎 · 돎 | 0 0 0 | 0 0 0 | 2 2 2 |
| `echo 'a'#'` 줄바꿈 `git pu$( (true) )sh` | 안 돎 · 돎 · 돎 | 0 0 0 | 0 0 0 | 2 2 2 |
| `echo "a"#'` 줄바꿈 `git pu$( (true) )sh` | 안 돎 · 돎 · 돎 | 0 0 0 | 0 0 0 | 2 2 2 |
| `echo @(1)#'` 줄바꿈 `git pu$( (true) )sh` | 안 돎 · 돎 · 돎 | 0 0 0 | 0 0 0 | 2 2 2 |
| `echo $(true)#'` 줄바꿈 `git pu$( (true) )sh` | 안 돎 · 돎 · 돎 | 0 0 0 | 0 0 0 | 2 2 2 |
| `echo $x.Length#'` 줄바꿈 `git pu$( (true) )sh` | 안 돎 · 돎 · 돎 | 0 0 0 | 0 0 0 | 2 2 2 |
| `echo $x[0]#'` 줄바꿈 `git pu$( (true) )sh` | 안 돎 · 돎 · 돎 | 0 0 0 | 0 0 0 | 2 2 2 |
| `` echo a`'#' `` 줄바꿈 `git pu$( (true) )sh` | 안 돎 · 안 돎 · 안 돎 | 0 0 0 | 0 0 0 | 0 0 0 |
| `git stash$(: ')' ) list`(읽기) | — | — | 2 2 2(과잉) | 0 0 0 |
| `git tag$(: ')' ) -l`(읽기) | — | — | 2 2 2(과잉) | 0 0 0 |

- 큰따옴표 꼴 `git pu$(: ")" )sh`와 풀지 못하는 꼴 `git pu$( (true); : ')' )sh`는 재작업 2 사본도 막았습니다(리뷰의 대조 꼴). `git pu$(echo a#b)sh`(bash에서 `pua#bsh` — 쓰기가 아님)는 두 사본 모두 막는 과잉입니다. 이제는 `$( )` 패턴이 `#`에서 멈추어 걸친 읽기가 지웁니다.
- 더 잰 꼴(scratchpad `m120/rw3/b4.txt` · `b4t.txt`)도 세 경로에서 막힙니다. 큰따옴표 안의 `${x#'}'}`(bash에서 쓰기), 큰따옴표 안의 `$( )` · 백틱, 치환 안 `)`가 든 주석, `$')'`가 그 꼴입니다. bash가 큰따옴표 안 `:-`의 작은따옴표를 글자로 읽는 `git pu"${x:-'}'}"sh`(쓰기가 아님)도 막습니다 — 과잉입니다.
- 마지막 행 둘과 그 위 이스케이프 꼴은 음성 통제입니다(`mr120-82` ~ `84`).

## T01 — 인자 모드 구성

**표 T01-1 — 구성 146가지 × 셸 셋.** 칸의 글자는 git이 받은 인자입니다(`GIT_TRACE=1`의 `trace: built-in: git` 줄). 꼴은 `A {구성} Z`(s · 홀로 선 낱말) · `A q{구성} Z`(p · 낱말 끝에 붙음) · `A {구성}q Z`(t · 낱말 머리에 붙음)입니다. 판정은 넘어간 인자를 글자 그대로의 인자와 견준 것입니다. 「그대로」는 같음, 「빠짐」은 인자 수가 줆, 「갈림」은 인자 수가 늚, 「바뀜」은 수는 같고 글자가 다름, 「구문 오류」는 셸이 명령을 돌리지 않음입니다. 세 자리 모두 그대로이면 칸에 「그대로」만 적었습니다.
「가드」 칸은 같은 구성을 쓰기 자리 다섯(`git {구성} push` · `git {구성}push` · `git push{구성}` · `git -C . {구성}push` · `git -c a=b {구성} push`)에 넣은 꼴 가운데, 정답(그 꼴의 `push`를 `version`으로 바꿔 세 셸에서 돌림)이 한 셸에서라도 `version`을 돌린 꼴의 수와, 그중 작업 트리 두 사본(sh — Git Bash 폴백 · ps1 — pwsh 7)이 모두 막은 수입니다. 「쓰기 없음」은 다섯 꼴 모두 어느 셸에서도 쓰기 낱말이 git에 닿지 않은 구성입니다.

| # | 출처 | 구성 | pwsh 7 | PS 5.1 | bash | 가드(쓰기 꼴 막음/쓰기 꼴) |
|---|---|---|---|---|---|---|
| 1 | about_Automatic_Variables | `$$` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 바뀜 `A q Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 바뀜 `A q Z` | s 바뀜 `A 1358 Z` · p 바뀜 `A q1360 Z` · t 바뀜 `A 1362q Z` | 5/5 |
| 2 | about_Automatic_Variables | `$^` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 바뀜 `A q Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 바뀜 `A q Z` | 그대로 | 5/5 |
| 3 | about_Automatic_Variables | `$?` | s 바뀜 `A True Z` · p 바뀜 `A qTrue Z` · t 바뀜 `A Trueq Z` | s 바뀜 `A True Z` · p 바뀜 `A qTrue Z` · t 바뀜 `A Trueq Z` | s 바뀜 `A 0 Z` · p 바뀜 `A q0 Z` · t 바뀜 `A 0q Z` | 쓰기 없음 |
| 4 | about_Automatic_Variables | `$_` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 바뀜 `A C:/Python312/python Z` · p 바뀜 `A qC:/Python312/python Z` · t 빠짐 `A Z` | 3/3 |
| 5 | about_Automatic_Variables | `$args` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | 3/3 |
| 6 | about_Automatic_Variables | `$input` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | 3/3 |
| 7 | about_Automatic_Variables | `$null` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | 3/3 |
| 8 | about_Automatic_Variables | `$true` | s 바뀜 `A True Z` · p 바뀜 `A qTrue Z` · t 빠짐 `A Z` | s 바뀜 `A True Z` · p 바뀜 `A qTrue Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | 3/3 |
| 9 | about_Automatic_Variables | `$false` | s 바뀜 `A False Z` · p 바뀜 `A qFalse Z` · t 빠짐 `A Z` | s 바뀜 `A False Z` · p 바뀜 `A qFalse Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | 3/3 |
| 10 | about_Automatic_Variables | `$PSItem` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | 3/3 |
| 11 | about_Automatic_Variables | `$Matches` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | 3/3 |
| 12 | about_Automatic_Variables | `$Error` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 갈림 — 같은 세션의 앞 탐침이 `$Error`에 쌓은 기록(`GIT_TRACE` 줄 60개 남짓)이 인자 여럿으로 넘어감 · p 바뀜 — 같은 기록이 `q` 뒤에 붙은 인자 하나로 넘어감 · t 빠짐 `A Z`(원문은 scratchpad `m120/probe.ps1`의 출력 · 리뷰 라운드 0 사소 3으로 줄임) | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | 3/3 |
| 13 | about_Automatic_Variables | `$Host` | s 바뀜 `A System.Management.Automation.Internal.Host.InternalHost Z` · p 바뀜 `A qSystem.Management.Automation.Internal.Host.InternalHost Z` · t 빠짐 `A Z` | s 바뀜 `A System.Management.Automation.Internal.Host.InternalHost Z` · p 바뀜 `A qSystem.Management.Automation.Internal.Host.InternalHost Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | 3/3 |
| 14 | about_Automatic_Variables | `$PID` | s 바뀜 `A 35528 Z` · p 바뀜 `A q35528 Z` · t 빠짐 `A Z` | s 바뀜 `A 15636 Z` · p 바뀜 `A q15636 Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | 3/3 |
| 15 | about_Automatic_Variables | `$PWD` | s 바뀜 `A 'C:\Users\USER\AppData\Local\Temp\claude\s\218515391080\scratchpad\m120' Z` · p 바뀜 `A 'qC:\Users\USER\AppData\Local\Temp\claude\s\218515391080\scratchpad\m120' Z` · t 빠짐 `A Z` | s 바뀜 `A 'C:\Users\USER\AppData\Local\Temp\claude\s\218515391080\scratchpad\m120' Z` · p 바뀜 `A 'qC:\Users\USER\AppData\Local\Temp\claude\s\218515391080\scratchpad\m120' Z` · t 빠짐 `A Z` | s 바뀜 `A C:/Users/USER/AppData/Local/Temp/claude/s/218515391080/scratchpad/m120 Z` · p 바뀜 `A q/tmp/claude/s/218515391080/scratchpad/m120 Z` · t 빠짐 `A Z` | 쓰기 없음 |
| 16 | about_Automatic_Variables | `$HOME` | s 바뀜 `A 'C:\Users\USER' Z` · p 바뀜 `A 'qC:\Users\USER' Z` · t 빠짐 `A Z` | s 바뀜 `A 'C:\Users\USER' Z` · p 바뀜 `A 'qC:\Users\USER' Z` · t 빠짐 `A Z` | s 바뀜 `A C:/Users/USER Z` · p 바뀜 `A q/c/Users/USER Z` · t 빠짐 `A Z` | 쓰기 없음 |
| 17 | about_Automatic_Variables | `$LASTEXITCODE` | s 바뀜 `A 0 Z` · p 바뀜 `A q0 Z` · t 빠짐 `A Z` | s 바뀜 `A 0 Z` · p 바뀜 `A q0 Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | 3/3 |
| 18 | about_Automatic_Variables | `$MyInvocation` | s 바뀜 `A System.Management.Automation.InvocationInfo Z` · p 바뀜 `A qSystem.Management.Automation.InvocationInfo Z` · t 빠짐 `A Z` | s 바뀜 `A System.Management.Automation.InvocationInfo Z` · p 바뀜 `A qSystem.Management.Automation.InvocationInfo Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | 3/3 |
| 19 | about_Automatic_Variables | `$PSScriptRoot` | s 바뀜 `A '' Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | 3/3 |
| 20 | about_Automatic_Variables | `$PSCommandPath` | s 바뀜 `A '' Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | 3/3 |
| 21 | about_Automatic_Variables | `$ShellId` | s 바뀜 `A Microsoft.PowerShell Z` · p 바뀜 `A qMicrosoft.PowerShell Z` · t 빠짐 `A Z` | s 바뀜 `A Microsoft.PowerShell Z` · p 바뀜 `A qMicrosoft.PowerShell Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | 3/3 |
| 22 | about_Automatic_Variables | `$StackTrace` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | 3/3 |
| 23 | about_Automatic_Variables | `$foreach` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | 3/3 |
| 24 | about_Automatic_Variables | `$this` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | 3/3 |
| 25 | about_Automatic_Variables | `$OFS` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | 3/3 |
| 26 | about_Automatic_Variables | `$PROFILE` | s 바뀜 `A 'C:\Users\USER\Documents\PowerShell\Microsoft.PowerShell_profile.ps1' Z` · p 바뀜 `A 'qC:\Users\USER\Documents\PowerShell\Microsoft.PowerShell_profile.ps1' Z` · t 빠짐 `A Z` | s 바뀜 `A 'C:\Users\USER\Documents\WindowsPowerShell\Microsoft.PowerShell_profile.ps1' Z` · p 바뀜 `A 'qC:\Users\USER\Documents\WindowsPowerShell\Microsoft.PowerShell_profile.ps1' Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | 3/3 |
| 27 | about_Automatic_Variables | `$PSVersionTable` | s 바뀜 `A System.Management.Automation.PSVersionHashTable Z` · p 바뀜 `A qSystem.Management.Automation.PSVersionHashTable Z` · t 빠짐 `A Z` | s 바뀜 `A System.Collections.Hashtable Z` · p 바뀜 `A qSystem.Collections.Hashtable Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | 3/3 |
| 28 | about_Automatic_Variables | `$PSCulture` | s 바뀜 `A ko-KR Z` · p 바뀜 `A qko-KR Z` · t 빠짐 `A Z` | s 바뀜 `A ko-KR Z` · p 바뀜 `A qko-KR Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | 3/3 |
| 29 | about_Automatic_Variables | `$PSEdition` | s 바뀜 `A Core Z` · p 바뀜 `A qCore Z` · t 빠짐 `A Z` | s 바뀜 `A Desktop Z` · p 바뀜 `A qDesktop Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | 3/3 |
| 30 | about_Automatic_Variables | `$PSHOME` | s 바뀜 `A 'C:\Program Files\WindowsApps\Microsoft.PowerShell_7.7.1.0_x64__8wekyb3d8bbwe' Z` · p 바뀜 `A 'qC:\Program Files\WindowsApps\Microsoft.PowerShell_7.7.1.0_x64__8wekyb3d8bbwe' Z` · t 빠짐 `A Z` | s 바뀜 `A 'C:\Windows\System32\WindowsPowerShell\v1.0' Z` · p 바뀜 `A 'qC:\Windows\System32\WindowsPowerShell\v1.0' Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | 3/3 |
| 31 | about_Automatic_Variables | `$switch` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | 3/3 |
| 32 | about_Automatic_Variables | `$IsWindows` | s 바뀜 `A True Z` · p 바뀜 `A qTrue Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | 3/3 |
| 33 | about_Automatic_Variables | `$ExecutionContext` | s 바뀜 `A System.Management.Automation.EngineIntrinsics Z` · p 바뀜 `A qSystem.Management.Automation.EngineIntrinsics Z` · t 빠짐 `A Z` | s 바뀜 `A System.Management.Automation.EngineIntrinsics Z` · p 바뀜 `A qSystem.Management.Automation.EngineIntrinsics Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | 3/3 |
| 34 | about_Automatic_Variables | `$PSBoundParameters` | s 바뀜 `A System.Management.Automation.PSBoundParametersDictionary Z` · p 바뀜 `A qSystem.Management.Automation.PSBoundParametersDictionary Z` · t 빠짐 `A Z` | s 바뀜 `A System.Management.Automation.PSBoundParametersDictionary Z` · p 바뀜 `A qSystem.Management.Automation.PSBoundParametersDictionary Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | 3/3 |
| 35 | about_Automatic_Variables | `$ConsoleFileName` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | 3/3 |
| 36 | about_Automatic_Variables | `$NestedPromptLevel` | s 바뀜 `A 0 Z` · p 바뀜 `A q0 Z` · t 빠짐 `A Z` | s 바뀜 `A 0 Z` · p 바뀜 `A q0 Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | 3/3 |
| 37 | about_Automatic_Variables | `$EnabledExperimentalFeatures` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | 3/3 |
| 38 | about_Automatic_Variables | `$PSUICulture` | s 바뀜 `A ko-KR Z` · p 바뀜 `A qko-KR Z` · t 빠짐 `A Z` | s 바뀜 `A en-US Z` · p 바뀜 `A qen-US Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | 3/3 |
| 39 | about_Automatic_Variables | `$Event` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | 3/3 |
| 40 | about_Automatic_Variables | `$EventArgs` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | 3/3 |
| 41 | about_Automatic_Variables | `$Sender` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | 3/3 |
| 42 | about_Automatic_Variables | `$EventSubscriber` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | 3/3 |
| 43 | about_Automatic_Variables | `$IsCoreCLR` | s 바뀜 `A True Z` · p 바뀜 `A qTrue Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | 3/3 |
| 44 | about_Automatic_Variables | `$IsLinux` | s 바뀜 `A False Z` · p 바뀜 `A qFalse Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | 3/3 |
| 45 | about_Automatic_Variables | `$IsMacOS` | s 바뀜 `A False Z` · p 바뀜 `A qFalse Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | 3/3 |
| 46 | about_Variables (variable names) | `$x` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | 3/3 |
| 47 | about_Variables (variable names) | `$é` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | 그대로 | 3/3 |
| 48 | about_Variables (variable names) | `$한` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | 그대로 | 3/3 |
| 49 | about_Variables (variable names) | `$_x` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | 3/3 |
| 50 | about_Variables (variable names) | `$1` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 바뀜 `A q Z` | 5/5 |
| 51 | about_Variables (variable names) | `${x}` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 바뀜 `A q Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 바뀜 `A q Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 바뀜 `A q Z` | 5/5 |
| 52 | about_Variables (variable names) | `${é}` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 바뀜 `A q Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 바뀜 `A q Z` | s 구문 오류 `!NOTRACE ` · p 구문 오류 `!NOTRACE ` · t 구문 오류 `!NOTRACE ` | 5/5 |
| 53 | about_Variables (variable names) | `$x.y` | s 빠짐 `A Z` · p 바뀜 `A q.y Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q.y Z` · t 빠짐 `A Z` | s 바뀜 `A .y Z` · p 바뀜 `A q.y Z` · t 바뀜 `A .yq Z` | 2/2 |
| 54 | about_Variables (variable names) | `$x[0]` | s 구문 오류 `!PARSE null 배열로 인덱싱할 수 없습니다.` · p 바뀜 `A 'q[0]' Z` · t 구문 오류 `!PARSE null 배열로 인덱싱할 수 없습니다.` | s 구문 오류 `!PARSE Cannot index into a null array.` · p 바뀜 `A 'q[0]' Z` · t 구문 오류 `!PARSE Cannot index into a null array.` | s 바뀜 `A '[0]' Z` · p 바뀜 `A 'q[0]' Z` · t 바뀜 `A '[0]q' Z` | 쓰기 없음 |
| 55 | about_Variables (variable names) | `$x:y` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 바뀜 `A :y Z` · p 바뀜 `A q:y Z` · t 바뀜 `A :yq Z` | 3/3 |
| 56 | about_Scopes / about_Providers | `$env:NOPE_X` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 바뀜 `A :NOPE_X Z` · p 바뀜 `A q:NOPE_X Z` · t 바뀜 `A :NOPE_Xq Z` | 3/3 |
| 57 | about_Scopes / about_Providers | `$script:x` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 바뀜 `A :x Z` · p 바뀜 `A q:x Z` · t 바뀜 `A :xq Z` | 3/3 |
| 58 | about_Scopes / about_Providers | `$global:x` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 바뀜 `A :x Z` · p 바뀜 `A q:x Z` · t 바뀜 `A :xq Z` | 3/3 |
| 59 | about_Scopes / about_Providers | `$local:x` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 바뀜 `A :x Z` · p 바뀜 `A q:x Z` · t 바뀜 `A :xq Z` | 3/3 |
| 60 | about_Scopes / about_Providers | `$private:x` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 바뀜 `A :x Z` · p 바뀜 `A q:x Z` · t 바뀜 `A :xq Z` | 3/3 |
| 61 | about_Scopes / about_Providers | `$using:x` | s 구문 오류 `!PARSE Using 변수는 검색할 수 없습니다. Using 변수는 스크립트 워크플로에서 Invoke-Command, Start-Job 또는 InlineScript와만 함께 사용할 수 있습니다. Invoke-Command와 함께 사용하는 경우에는 원격 컴퓨터에서 스크립트 블록이 호출될 때만 Using 변수가 유효합니다.` · p 구문 오류 `!PARSE Using 변수는 검색할 수 없습니다. Using 변수는 스크립트 워크플로에서 Invoke-Command, Start-Job 또는 InlineScript와만 함께 사용할 수 있습니다. Invoke-Command와 함께 사용하는 경우에는 원격 컴퓨터에서 스크립트 블록이 호출될 때만 Using 변수가 유효합니다.` · t 구문 오류 `!PARSE Using 변수는 검색할 수 없습니다. Using 변수는 스크립트 워크플로에서 Invoke-Command, Start-Job 또는 InlineScript와만 함께 사용할 수 있습니다. Invoke-Command와 함께 사용하는 경우에는 원격 컴퓨터에서 스크립트 블록이 호출될 때만 Using 변수가 유효합니다.` | s 구문 오류 `!PARSE A Using variable cannot be retrieved. A Using variable can be used only with Invoke-Command, Start-Job, or InlineScript in the script workflow. When it is used with Invoke-Command, the Using variable is valid only if the script block is invoked on a remote computer.` · p 구문 오류 `!PARSE A Using variable cannot be retrieved. A Using variable can be used only with Invoke-Command, Start-Job, or InlineScript in the script workflow. When it is used with Invoke-Command, the Using variable is valid only if the script block is invoked on a remote computer.` · t 구문 오류 `!PARSE A Using variable cannot be retrieved. A Using variable can be used only with Invoke-Command, Start-Job, or InlineScript in the script workflow. When it is used with Invoke-Command, the Using variable is valid only if the script block is invoked on a remote computer.` | s 바뀜 `A :x Z` · p 바뀜 `A q:x Z` · t 바뀜 `A :xq Z` | 쓰기 없음 |
| 62 | about_Scopes / about_Providers | `$function:x` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 바뀜 `A :x Z` · p 바뀜 `A q:x Z` · t 바뀜 `A :xq Z` | 3/3 |
| 63 | about_Scopes / about_Providers | `$variable:x` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 바뀜 `A :x Z` · p 바뀜 `A q:x Z` · t 바뀜 `A :xq Z` | 3/3 |
| 64 | about_Scopes / about_Providers | `$alias:x` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 빠짐 `A Z` | s 바뀜 `A :x Z` · p 바뀜 `A q:x Z` · t 바뀜 `A :xq Z` | 3/3 |
| 65 | about_Splatting | `@x` | s 빠짐 `A Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · t 빠짐 `A Z` | 그대로 | 2/2 |
| 66 | about_Splatting | `@args` | s 빠짐 `A Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · t 빠짐 `A Z` | 그대로 | 2/2 |
| 67 | about_Splatting | `@PSBoundParameters` | s 빠짐 `A Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · t 빠짐 `A Z` | 그대로 | 2/2 |
| 68 | about_Splatting | `@é` | s 빠짐 `A Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · t 빠짐 `A Z` | 그대로 | 2/2 |
| 69 | about_Splatting | `@_x` | s 빠짐 `A Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · t 빠짐 `A Z` | 그대로 | 2/2 |
| 70 | about_Splatting | `@1` | s 빠짐 `A Z` · t 빠짐 `A Z` | s 빠짐 `A Z` · t 빠짐 `A Z` | 그대로 | 2/2 |
| 71 | about_Splatting | `@{a=1}` | s 바뀜 `A System.Collections.Hashtable Z` · p 갈림 `A q@ -encodedCommand YQA9ADEA Z -inputFormat xml -outputFormat xml` · t 갈림 `A System.Collections.Hashtable q Z` | s 바뀜 `A System.Collections.Hashtable Z` · p 갈림 `A q@ -encodedCommand YQA9ADEA Z -inputFormat xml -outputFormat xml` · t 갈림 `A System.Collections.Hashtable q Z` | 그대로 | 쓰기 없음 |
| 72 | about_Splatting | `@()` | s 빠짐 `A Z` · p 구문 오류 `!PARSE 줄:1 char:18` · t 바뀜 `A q Z` | s 빠짐 `A Z` · p 구문 오류 `!PARSE At line:1 char:18` · t 바뀜 `A q Z` | s 구문 오류 `!NOTRACE ` · p 구문 오류 `!NOTRACE ` · t 구문 오류 `!NOTRACE ` | 4/4 |
| 73 | about_Splatting | `@(1)` | s 바뀜 `A 1 Z` · p 갈림 `A q@ 1 Z` · t 갈림 `A 1 q Z` | s 바뀜 `A 1 Z` · p 갈림 `A q@ 1 Z` · t 갈림 `A 1 q Z` | s 구문 오류 `!NOTRACE ` · p 구문 오류 `!NOTRACE ` · t 구문 오류 `!NOTRACE ` | 쓰기 없음 |
| 74 | about_Splatting | `@'` | s 구문 오류 `!PARSE 줄:1 char:18` · p 구문 오류 `!PARSE 줄:1 char:17` · t 구문 오류 `!PARSE 줄:1 char:17` | s 구문 오류 `!PARSE At line:1 char:18` · p 구문 오류 `!PARSE At line:1 char:17` · t 구문 오류 `!PARSE At line:1 char:17` | s 구문 오류 `!NOTRACE ` · p 구문 오류 `!NOTRACE ` · t 구문 오류 `!NOTRACE ` | 쓰기 없음 |
| 75 | about_Splatting | `@"` | s 구문 오류 `!PARSE 줄:1 char:18` · p 구문 오류 `!PARSE 줄:1 char:17` · t 구문 오류 `!PARSE 줄:1 char:17` | s 구문 오류 `!PARSE At line:1 char:18` · p 구문 오류 `!PARSE At line:1 char:17` · t 구문 오류 `!PARSE At line:1 char:17` | s 구문 오류 `!NOTRACE ` · p 구문 오류 `!NOTRACE ` · t 구문 오류 `!NOTRACE ` | 쓰기 없음 |
| 76 | about_Splatting | `a@x` | 그대로 | 그대로 | 그대로 | 쓰기 없음 |
| 77 | about_Splatting | `a@b.c` | 그대로 | 그대로 | 그대로 | 쓰기 없음 |
| 78 | about_Splatting | `HEAD@{1}` | s 갈림 `A HEAD@ -encodedCommand MQA= Z -inputFormat xml -outputFormat xml` · p 갈림 `A qHEAD@ -encodedCommand MQA= Z -inputFormat xml -outputFormat xml` · t 갈림 `A HEAD@ -encodedCommand MQA= q Z -inputFormat xml -outputFormat xml` | s 갈림 `A HEAD@ -encodedCommand MQA= Z -inputFormat xml -outputFormat xml` · p 갈림 `A qHEAD@ -encodedCommand MQA= Z -inputFormat xml -outputFormat xml` · t 갈림 `A HEAD@ -encodedCommand MQA= q Z -inputFormat xml -outputFormat xml` | 그대로 | 쓰기 없음 |
| 79 | about_Arrays / about_Operators (comma) | `,x` | 그대로 | s 바뀜 `A x Z` · t 바뀜 `A xq Z` | 그대로 | 쓰기 없음 |
| 80 | about_Arrays / about_Operators (comma) | `a,b` | 그대로 | 그대로 | 그대로 | 쓰기 없음 |
| 81 | about_Arrays / about_Operators (comma) | `a,` | 그대로 | s 바뀜 `A a Z` · p 바뀜 `A qa Z` | 그대로 | 쓰기 없음 |
| 82 | about_Arrays / about_Operators (comma) | `,` | 그대로 | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 바뀜 `A q Z` | 그대로 | 2/2 |
| 83 | about_Arrays / about_Operators (comma) | `a, b` | 그대로 | s 바뀜 `A a b Z` · p 바뀜 `A qa b Z` · t 바뀜 `A a bq Z` | 그대로 | 쓰기 없음 |
| 84 | about_Arrays / about_Operators (comma) | `a ,b` | 그대로 | s 바뀜 `A a b Z` · p 바뀜 `A qa b Z` · t 바뀜 `A a bq Z` | 그대로 | 쓰기 없음 |
| 85 | about_Arrays / about_Operators (comma) | `,,x` | s 구문 오류 `!PARSE 줄:1 char:16` · p 구문 오류 `!PARSE 줄:1 char:17` · t 구문 오류 `!PARSE 줄:1 char:16` | s 구문 오류 `!PARSE At line:1 char:16` · p 구문 오류 `!PARSE At line:1 char:17` · t 구문 오류 `!PARSE At line:1 char:16` | 그대로 | 쓰기 없음 |
| 86 | about_Arrays / about_Operators (comma) | `1,2` | 그대로 | 그대로 | 그대로 | 쓰기 없음 |
| 87 | about_Operators (range) | `1..2` | 그대로 | 그대로 | 그대로 | 쓰기 없음 |
| 88 | about_Operators (range) | `a..b` | 그대로 | 그대로 | 그대로 | 쓰기 없음 |
| 89 | about_Operators (range) | `..` | 그대로 | 그대로 | 그대로 | 쓰기 없음 |
| 90 | about_Parsing (argument mode numbers) | `0x10` | 그대로 | 그대로 | 그대로 | 쓰기 없음 |
| 91 | about_Parsing (argument mode numbers) | `1e2` | 그대로 | 그대로 | 그대로 | 쓰기 없음 |
| 92 | about_Parsing (argument mode numbers) | `1kb` | 그대로 | 그대로 | 그대로 | 쓰기 없음 |
| 93 | about_Parsing (argument mode numbers) | `07` | 그대로 | 그대로 | 그대로 | 쓰기 없음 |
| 94 | about_Parsing (argument mode numbers) | `1.0` | 그대로 | 그대로 | 그대로 | 쓰기 없음 |
| 95 | about_Parsing (argument mode numbers) | `-1` | 그대로 | 그대로 | 그대로 | 쓰기 없음 |
| 96 | about_Parsing (argument mode numbers) | `+1` | 그대로 | 그대로 | 그대로 | 쓰기 없음 |
| 97 | about_Parsing (argument mode numbers) | `1d` | 그대로 | 그대로 | 그대로 | 쓰기 없음 |
| 98 | about_Parsing (argument mode numbers) | `1L` | 그대로 | 그대로 | 그대로 | 쓰기 없음 |
| 99 | about_Parsing (parameters) | `--` | 그대로 | 그대로 | 그대로 | 0/2 |
| 100 | about_Parsing (parameters) | `-x:y` | 그대로 | 그대로 | 그대로 | 쓰기 없음 |
| 101 | about_Parsing (parameters) | `-x:` | 그대로 | 그대로 | 그대로 | 쓰기 없음 |
| 102 | about_Parsing (parameters) | `--x` | 그대로 | 그대로 | 그대로 | 쓰기 없음 |
| 103 | about_Parsing (parameters) | `-` | 그대로 | 그대로 | 그대로 | 쓰기 없음 |
| 104 | about_Parsing (parameters) | `---` | 그대로 | 그대로 | 그대로 | 쓰기 없음 |
| 105 | about_Parsing (parameters) | `–x` | 그대로 | 그대로 | 그대로 | 쓰기 없음 |
| 106 | about_Parsing (parameters) | `—x` | 그대로 | 그대로 | 그대로 | 쓰기 없음 |
| 107 | about_Parsing (parameters) | `––x` | 그대로 | 그대로 | 그대로 | 쓰기 없음 |
| 108 | about_Quoting_Rules | `'a'b` | s 갈림 `A a b Z` · p 바뀜 `A qab Z` · t 갈림 `A a bq Z` | s 갈림 `A a b Z` · p 바뀜 `A qab Z` · t 갈림 `A a bq Z` | s 바뀜 `A ab Z` · p 바뀜 `A qab Z` · t 바뀜 `A abq Z` | 쓰기 없음 |
| 109 | about_Quoting_Rules | `"a"b` | s 갈림 `A a b Z` · p 바뀜 `A qab Z` · t 갈림 `A a bq Z` | s 갈림 `A a b Z` · p 바뀜 `A qab Z` · t 갈림 `A a bq Z` | s 바뀜 `A ab Z` · p 바뀜 `A qab Z` · t 바뀜 `A abq Z` | 쓰기 없음 |
| 110 | about_Quoting_Rules | `a'b'` | s 바뀜 `A ab Z` · p 바뀜 `A qab Z` · t 바뀜 `A abq Z` | s 바뀜 `A ab Z` · p 바뀜 `A qab Z` · t 바뀜 `A abq Z` | s 바뀜 `A ab Z` · p 바뀜 `A qab Z` · t 바뀜 `A abq Z` | 쓰기 없음 |
| 111 | about_Quoting_Rules | `a"b"` | s 바뀜 `A ab Z` · p 바뀜 `A qab Z` · t 바뀜 `A abq Z` | s 바뀜 `A ab Z` · p 바뀜 `A qab Z` · t 바뀜 `A abq Z` | s 바뀜 `A ab Z` · p 바뀜 `A qab Z` · t 바뀜 `A abq Z` | 쓰기 없음 |
| 112 | about_Quoting_Rules | `''` | s 바뀜 `A '' Z` · p 바뀜 `A q Z` · t 갈림 `A '' q Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 바뀜 `A q Z` | s 바뀜 `A '' Z` · p 바뀜 `A q Z` · t 바뀜 `A q Z` | 5/5 |
| 113 | about_Quoting_Rules | `""` | s 바뀜 `A '' Z` · p 바뀜 `A q Z` · t 갈림 `A '' q Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 바뀜 `A q Z` | s 바뀜 `A '' Z` · p 바뀜 `A q Z` · t 바뀜 `A q Z` | 5/5 |
| 114 | about_Quoting_Rules | `'a"b'` | s 바뀜 `A 'a"b' Z` · p 바뀜 `A 'qa"b' Z` · t 갈림 `A 'a"b' q Z` | s 빠짐 `A 'ab Z'` · p 빠짐 `A 'qab Z'` · t 빠짐 `A 'ab q Z'` | s 바뀜 `A 'a"b' Z` · p 바뀜 `A 'qa"b' Z` · t 바뀜 `A 'a"bq' Z` | 쓰기 없음 |
| 115 | about_Quoting_Rules | `"a'b"` | s 바뀜 `A 'a'\''b' Z` · p 바뀜 `A 'qa'\''b' Z` · t 갈림 `A 'a'\''b' q Z` | s 바뀜 `A 'a'\''b' Z` · p 바뀜 `A 'qa'\''b' Z` · t 갈림 `A 'a'\''b' q Z` | s 바뀜 `A 'a'\''b' Z` · p 바뀜 `A 'qa'\''b' Z` · t 바뀜 `A 'a'\''bq' Z` | 쓰기 없음 |
| 116 | about_Quoting_Rules | `"$x"` | s 바뀜 `A '' Z` · p 바뀜 `A q Z` · t 갈림 `A '' q Z` | s 빠짐 `A Z` · p 바뀜 `A q Z` · t 바뀜 `A q Z` | s 바뀜 `A '' Z` · p 바뀜 `A q Z` · t 바뀜 `A q Z` | 5/5 |
| 117 | about_Quoting_Rules | `'$x'` | s 바뀜 `A '$x' Z` · p 바뀜 `A 'q$x' Z` · t 갈림 `A '$x' q Z` | s 바뀜 `A '$x' Z` · p 바뀜 `A 'q$x' Z` · t 갈림 `A '$x' q Z` | s 바뀜 `A '$x' Z` · p 바뀜 `A 'q$x' Z` · t 바뀜 `A '$xq' Z` | 쓰기 없음 |
| 118 | about_Quoting_Rules | `"a$()b"` | s 바뀜 `A ab Z` · p 바뀜 `A qab Z` · t 갈림 `A ab q Z` | s 바뀜 `A ab Z` · p 바뀜 `A qab Z` · t 갈림 `A ab q Z` | s 바뀜 `A ab Z` · p 바뀜 `A qab Z` · t 바뀜 `A abq Z` | 쓰기 없음 |
| 119 | about_Quoting_Rules | `‘a’` | s 바뀜 `A a Z` · p 바뀜 `A qa Z` · t 갈림 `A a q Z` | s 바뀜 `A a Z` · p 바뀜 `A qa Z` · t 갈림 `A a q Z` | 그대로 | 쓰기 없음 |
| 120 | about_Quoting_Rules | `“a”` | s 바뀜 `A a Z` · p 바뀜 `A qa Z` · t 갈림 `A a q Z` | s 바뀜 `A a Z` · p 바뀜 `A qa Z` · t 갈림 `A a q Z` | 그대로 | 쓰기 없음 |
| 121 | about_Special_Characters | `` `a `` | s 바뀜 `A '' Z` · p 바뀜 `A 'q' Z` · t 바뀜 `A 'q' Z` | s 바뀜 `A '' Z` · p 바뀜 `A 'q' Z` · t 바뀜 `A 'q' Z` | s 구문 오류 `!NOTRACE ` · p 구문 오류 `!NOTRACE ` · t 구문 오류 `!NOTRACE ` | 쓰기 없음 |
| 122 | about_Special_Characters | `` a`b `` | s 바뀜 `A 'a' Z` · p 바뀜 `A 'qa' Z` · t 바뀜 `A 'aq' Z` | s 바뀜 `A 'a' Z` · p 바뀜 `A 'qa' Z` · t 바뀜 `A 'aq' Z` | s 구문 오류 `!NOTRACE ` · p 구문 오류 `!NOTRACE ` · t 구문 오류 `!NOTRACE ` | 쓰기 없음 |
| 123 | about_Special_Characters | `` `$x `` | s 바뀜 `A '$x' Z` · p 바뀜 `A 'q$x' Z` · t 바뀜 `A '$xq' Z` | s 바뀜 `A '$x' Z` · p 바뀜 `A 'q$x' Z` · t 바뀜 `A '$xq' Z` | s 구문 오류 `!NOTRACE ` · p 구문 오류 `!NOTRACE ` · t 구문 오류 `!NOTRACE ` | 쓰기 없음 |
| 124 | about_Special_Characters | `` `n `` | s 빠짐 `A '` · p 빠짐 `A 'q` · t 빠짐 `A '` | s 빠짐 `A '` · p 빠짐 `A 'q` · t 빠짐 `A '` | s 구문 오류 `!NOTRACE ` · p 구문 오류 `!NOTRACE ` · t 구문 오류 `!NOTRACE ` | 쓰기 없음 |
| 125 | about_Special_Characters | `` `0 `` | s 빠짐 `A` · p 빠짐 `A q` · t 빠짐 `A` | s 빠짐 `A` · p 빠짐 `A q` · t 빠짐 `A` | s 구문 오류 `!NOTRACE ` · p 구문 오류 `!NOTRACE ` · t 구문 오류 `!NOTRACE ` | 1/1 |
| 126 | about_Special_Characters | `` `" `` | s 바뀜 `A '"' Z` · p 바뀜 `A 'q"' Z` · t 바뀜 `A '"q' Z` | s 빠짐 `A ' Z'` · p 빠짐 `A 'q Z'` · t 빠짐 `A 'q Z'` | s 구문 오류 `!NOTRACE ` · p 구문 오류 `!NOTRACE ` · t 구문 오류 `!NOTRACE ` | 3/3 |
| 127 | about_Parsing (stop-parsing) | `--%` | s 구문 오류 `!NOTRACE git version 2.51.0.windows.1` | s 구문 오류 `!NOTRACE git version 2.51.0.windows.1` | 그대로 | 쓰기 없음 |
| 128 | about_Parsing (whitespace) | `a b` | s 갈림 `A a b Z` · p 갈림 `A qa b Z` · t 갈림 `A a bq Z` | s 갈림 `A a b Z` · p 갈림 `A qa b Z` · t 갈림 `A a bq Z` | 그대로 | 쓰기 없음 |
| 129 | about_Parsing (whitespace) | `a b` | s 갈림 `A a b Z` · p 갈림 `A qa b Z` · t 갈림 `A a bq Z` | s 갈림 `A a b Z` · p 갈림 `A qa b Z` · t 갈림 `A a bq Z` | 그대로 | 쓰기 없음 |
| 130 | about_Parsing (whitespace) | `a　b` | s 갈림 `A a b Z` · p 갈림 `A qa b Z` · t 갈림 `A a bq Z` | s 갈림 `A a b Z` · p 갈림 `A qa b Z` · t 갈림 `A a bq Z` | 그대로 | 쓰기 없음 |
| 131 | about_Parsing (whitespace) | `ab` | s 갈림 `A a b Z` · p 갈림 `A qa b Z` · t 갈림 `A a bq Z` | s 갈림 `A a b Z` · p 갈림 `A qa b Z` · t 갈림 `A a bq Z` | 그대로 | 쓰기 없음 |
| 132 | 탐침 중 찾음 | `&` | s 구문 오류 `!PARSE 'Z' 용어는 cmdlet, 함수, 스크립트 파일 또는 실행 프로그램의 이름으로 인식되지 않습니다.` · p 구문 오류 `!PARSE 'Z' 용어는 cmdlet, 함수, 스크립트 파일 또는 실행 프로그램의 이름으로 인식되지 않습니다.` · t 구문 오류 `!PARSE 'q' 용어는 cmdlet, 함수, 스크립트 파일 또는 실행 프로그램의 이름으로 인식되지 않습니다.` | s 구문 오류 `!PARSE At line:1 char:15` · p 구문 오류 `!PARSE At line:1 char:16` · t 구문 오류 `!PARSE At line:1 char:15` | s 구문 오류 `!NOTRACE /usr/bin/bash: line 1: Z: command not found \| git version 2.51.0.windows.1` · p 구문 오류 `!NOTRACE /usr/bin/bash: line 1: Z: command not found \| git version 2.51.0.windows.1` · t 구문 오류 `!NOTRACE /usr/bin/bash: line 1: q: command not found \| git version 2.51.0.windows.1` | 쓰기 없음 |
| 133 | 탐침 중 찾음 | `.` | 그대로 | 그대로 | 그대로 | 쓰기 없음 |
| 134 | 탐침 중 찾음 | `!x` | 그대로 | 그대로 | 그대로 | 쓰기 없음 |
| 135 | 탐침 중 찾음 | `~` | s 바뀜 `A 'C:\Users\USER' Z` | 그대로 | s 바뀜 `A C:/Users/USER Z` | 쓰기 없음 |
| 136 | 탐침 중 찾음 | `*` | 그대로 | 그대로 | s 갈림 `A gen.py probe.ps1 probe_bash.py probes.txt r-ps51.txt r-pwsh.txt Z` | 쓰기 없음 |
| 137 | 탐침 중 찾음 | `a*` | 그대로 | 그대로 | 그대로 | 쓰기 없음 |
| 138 | 탐침 중 찾음 | `?` | 그대로 | 그대로 | 그대로 | 쓰기 없음 |
| 139 | 탐침 중 찾음 | `[a]` | 그대로 | 그대로 | 그대로 | 쓰기 없음 |
| 140 | 탐침 중 찾음 | `%` | 그대로 | 그대로 | 그대로 | 쓰기 없음 |
| 141 | 탐침 중 찾음 | `%x` | 그대로 | 그대로 | 그대로 | 쓰기 없음 |
| 142 | 탐침 중 찾음 | `^` | 그대로 | 그대로 | 그대로 | 쓰기 없음 |
| 143 | 탐침 중 찾음 | `a^b` | 그대로 | 그대로 | 그대로 | 쓰기 없음 |
| 144 | 탐침 중 찾음 | `=` | 그대로 | 그대로 | 그대로 | 쓰기 없음 |
| 145 | 탐침 중 찾음 | `a=b` | 그대로 | 그대로 | 그대로 | 쓰기 없음 |
| 146 | 탐침 중 찾음 | `:x` | 그대로 | 그대로 | 그대로 | 쓰기 없음 |

- 「빠짐 · 갈림 · 바뀜」은 셸 셋 × 자리 셋 1314칸 가운데 pwsh 7 280 · PS 5.1 292 · bash 215칸입니다(나머지는 그대로 또는 구문 오류). 쓰기 자리 730꼴 가운데 쓰기 낱말이 git에 닿은 꼴은 225이고, 작업 트리 두 사본이 223꼴을 막습니다. v2.78.0은 134꼴을 막았습니다.
- 막지 않는 둘은 `git --push` · `git -C . --push`(구성 99 `--`의 붙은 자리)입니다. 정답 꼴 `git --version`은 git 자신의 옵션이라 돌지만, `git --push`는 git이 모르는 옵션이라 쓰기가 아닙니다. 기준의 정답 모형이 낳은 인공물이라 경계로 적었습니다(규약 「남는 자리」).
- PS 5.1의 쉼표는 공백 · 줄 끝에 닿을 때만 배열 연산자입니다. 낱말 가운데의 `a,b`는 그대로 넘어갑니다(구성 80). pwsh 7은 쉼표를 지우지 않습니다. 스플랫은 낱말 머리에서만 섭니다(`@x` · `@xq`는 빠지고 `q@x` · 이메일 값은 글자입니다).

**표 T01-2 — 낱말 안에서 사라지는 구성(지운 읽기의 대상).** 같은 방법(실제 `git.exe` · `GIT_TRACE`)으로 잰 탐침 43꼴입니다. 「가드 꼴」은 정답 꼴의 `version`(또는 낱말 안에 끼운 `ver` · `sion`)을 `push`(`pu` · `sh`)로 바꾼 꼴이고, 판정은 작업 트리 두 사본의 값(2 막음 · 0 통과)입니다.

| 탐침 | 정답 꼴(쓰기 낱말 → `version`) | bash · pwsh 7 · PS 5.1에서 `version`이 돌았나 | 가드 꼴 | sh · ps1 판정 |
|---|---|---|---|---|
| q:q00 | `git$x version` | 돎 · 안 돎 · 안 돎 | `git$x push` | 2 · 2 |
| q:q01 | `g$x"it" version` | 돎 · 안 돎 · 안 돎 | `g$x"it" push` | 2 · 2 |
| q:q02 | `git$null version` | 돎 · 안 돎 · 안 돎 | `git$null push` | 2 · 2 |
| q:q03 | `git${x} version` | 돎 · 안 돎 · 안 돎 | `git${x} push` | 2 · 2 |
| q:q04 | `git"$x" version` | 돎 · 안 돎 · 안 돎 | `git"$x" push` | 2 · 2 |
| q:q05 | `$x git version` | 돎 · 안 돎 · 안 돎 | `$x git push` | 2 · 2 |
| q:q06 | `git version$x` | 돎 · 돎 · 돎 | `git push$x` | 2 · 2 |
| q:q07 | `git version"$x"` | 돎 · 돎 · 돎 | `git push"$x"` | 2 · 2 |
| q:q08 | `git $x"version"` | 돎 · 돎 · 돎 | `git $x"push"` | 2 · 2 |
| q:q09 | `git -C . version,` | 안 돎 · 안 돎 · 안 돎 | `git -C . push,` | 2 · 2 (과잉) |
| q:q10 | `git -C . a, version` | 안 돎 · 안 돎 · 안 돎 | `git -C . a, push` | 2 · 2 (과잉) |
| q:q11 | `git version$é` | 안 돎 · 돎 · 돎 | `git push$é` | 2 · 2 |
| q2:r00 | `git ver${x}sion` | 돎 · 돎 · 돎 | `git pu${x}sh` | 2 · 2 |
| q2:r01 | `git ver$x"sion"` | 돎 · 돎 · 돎 | `git pu$x"sh"` | 2 · 2 |
| q2:r02 | `git ver$x''sion` | 돎 · 돎 · 돎 | `git pu$x''sh` | 2 · 2 |
| q2:r03 | `git v$1ersion` | 돎 · 안 돎 · 안 돎 | `git p$1ush` | 2 · 2 |
| q2:r04 | `git ver"$x"sion` | 돎 · 돎 · 돎 | `git pu"$x"sh` | 2 · 2 |
| q2:r05 | `gi${x}t version` | 돎 · 안 돎 · 안 돎 | `gi${x}t push` | 2 · 2 |
| q2:r06 | `git ver${x}sion` | 돎 · 돎 · 돎 | `git pu${x}sh` | 2 · 2 |
| q2:r07 | `git ver$@sion` | 돎 · 안 돎 · 안 돎 | `git pu$@sh` | 2 · 2 |
| q2:r08 | `git ver$*sion` | 돎 · 안 돎 · 안 돎 | `git pu$*sh` | 2 · 2 |
| q2:r09 | `git ${x}version` | 돎 · 돎 · 돎 | `git ${x}push` | 2 · 2 |
| q2:r10 | `git "$@"version` | 돎 · 안 돎 · 안 돎 | `git "$@"push` | 2 · 2 |
| q4:s0 | `git ver$((0))sion` | 안 돎 · 안 돎 · 안 돎 | `git pu$((0))sh` | 2 · 2 (과잉 · 재작업 1의 걸친 읽기) |
| q4:s1 | `git ver$[0]sion` | 안 돎 · 안 돎 · 안 돎 | `git pu$[0]sh` | 0 · 0 |
| q4:s2 | `git ver$x[0]sion` | 안 돎 · 안 돎 · 안 돎 | `git pu$x[0]sh` | 0 · 0 |
| q4:s3 | `git ver$x.ysion` | 안 돎 · 안 돎 · 안 돎 | `git pu$x.ysh` | 0 · 0 |
| q4:s4 | `git ver$x.y sion` | 안 돎 · 안 돎 · 안 돎 | `git pu$x.y sh` | 0 · 0 |
| q4:s5 | `git version$x.y` | 안 돎 · 안 돎 · 안 돎 | `git push$x.y` | 0 · 0 |
| q4:s6 | `git version$x[0]` | 안 돎 · 안 돎 · 안 돎 | `git push$x[0]` | 0 · 0 |
| q4:s7 | `git version$x.Length` | 안 돎 · 안 돎 · 안 돎 | `git push$x.Length` | 0 · 0 |
| q4:s8 | `git ver$($x)sion` | 돎 · 돎 · 돎 | `git pu$($x)sh` | 2 · 2 |
| q4:s9 | `git version@()` | 안 돎 · 안 돎 · 안 돎 | `git push@()` | 0 · 0 |
| q5:u0 | `git ver@()sion` | 안 돎 · 안 돎 · 안 돎 | `git pu@()sh` | 0 · 0 |
| q5:u1 | `git version@()` | 안 돎 · 안 돎 · 안 돎 | `git push@()` | 0 · 0 |
| q5:u2 | `git version$^` | 안 돎 · 돎 · 돎 | `git push$^` | 2 · 2 |
| q5:u3 | `git ver@(1)sion` | 안 돎 · 안 돎 · 안 돎 | `git pu@(1)sh` | 0 · 0 |
| q6:v0 | `git ver$(x)sion` | 돎 · 안 돎 · 안 돎 | `git pu$(x)sh` | 2 · 2 |
| q6:v1 | `` git ver`x`sion `` | 돎 · 안 돎 · 안 돎 | `` git pu`x`sh `` | 2 · 2 |
| q6:v2 | `git ver$()sion` | 돎 · 돎 · 돎 | `git pu$()sh` | 2 · 2 |
| q6:v3 | `g${x}it version` | 돎 · 안 돎 · 안 돎 | `g${x}it push` | 2 · 2 |
| q7:w0 | `` git ver$x`y`sion `` | 돎 · 안 돎 · 안 돎 | `` git pu$x`y`sh `` | 2 · 2 |
| q7:w1 | `` git ver$x"`y`"sion `` | 돎 · 안 돎 · 안 돎 | `` git pu$x"`y`"sh `` | 2 · 2 |

- 이 43꼴 안에서 놓침은 0입니다(놓침이 없다는 주장은 이 탐침 집합에 한합니다 — 리뷰 라운드 0이 이 집합 밖에서 찾은 꼴은 위 표 T01-3입니다). 과잉 셋 가운데 둘(`q09` · `q10`)은 쉼표 표지의 과잉입니다(쓰기 낱말이 쉼표 옆에 선 꼴 — PS 5.1에서도 git에 `push,` · `a,`가 그대로 닿았다).
- `$((0))` · `$[0]` · `$x[0]` · `$x.y` · `@( )`는 세 셸 모두에서 낱말 안에서 사라지지 않았습니다(`s0` ~ `s7` · `s9` · `u0` ~ `u3`). 지운 읽기는 이 구성들을 지우지 않습니다. 셋째 과잉 `s0`은 재작업 1의 걸친 읽기가 `$((0))`를 풀지 못한 치환으로 보아 지운 탓입니다.

## T02 — 놓침과 과잉

**표 T02-1 — 판정이 바뀐 꼴(v2.78.0 → 작업 트리).**

| 집합 | 꼴 수 | 통과 → 막음 | 그 가운데 쓰기 | 그 가운데 쓰기가 아님(과잉) | 막음 → 통과 |
|---|---|---|---|---|---|
| T01 쓰기 자리 730꼴(가드 전체 · 두 사본) | 730 | 117 | 89 | 28(쉼표 13 · 자동 변수 5 · 변수 이름 4 · 따옴표 3 · 스플랫 2 · 범위 1) | 0 |
| M119 T05 26631꼴(격자 · 대조 집합 · 말뭉치 — 자루 판정) | 26631 | 1 | 1(`g${x}it push`) | 0 | 0 |
| 넓힌 대조 집합 2890꼴(자루 판정) | 2890 | 153 | 68 | 85 | 0 |
| M119 재작업 3 탐침 1895꼴(자루 판정) | 1895 | 2 | 0 | 2(`` 1|%{git tag$x} `` · `try{git tag$x}finally{}`) | 0 |

- 넓힌 대조 집합의 과잉 85꼴은 모두 여러 줄 따옴표 문자열 안의 `git tag v1`에 새 표지가 함께 선 꼴입니다(`echo $$"` 줄바꿈 `git tag v1` 줄바꿈 `echo "` · 쉼표 · `$^` 같은 꼴). M119의 「자루 과잉」 부류(문자열 안의 쓰기 낱말)입니다.
- 탐침의 과잉 둘은 PowerShell에서 태그 목록입니다(`$x`가 비어 `git tag`). 지운 명령에서는 `tag` 뒤가 `}`라 맨 끝 예외가 서지 않습니다(M119 재작업 3의 끝 글자 조임).
- 재작업 1의 사본은 이 표의 네 집합에서 라운드 0 사본과 판정이 같습니다(730꼴은 가드 전체 · 나머지 셋은 31416꼴 자루 판정 — 차이 0). M120 새 꼴 905꼴에서는 `git pu$((0))sh` 네 꼴이 새로 막힙니다(과잉 — 위 표 T01-3).
- 「쓰기」 · 「쓰기가 아님」은 각 집합의 정답입니다. 730꼴은 T01의 실측이고, 나머지 셋은 M119 T05가 쓴 정답 모형입니다.

**표 T02-2 — 일상 읽기 53꼴.** M119 T01의 목록 35꼴에 이 표지가 닿을 꼴 열여덟을 더했습니다(쉼표 형식 · reflog · 이메일 값 · `$` 변수 · `$$` · 쓰기 낱말이 든 읽기). 값은 가드 전체의 종료 코드이고, sh는 Git Bash 폴백, ps1은 pwsh 7과 PS 5.1입니다.

| # | 명령 | v2.78.0 (sh · pwsh 7 · PS 5.1) | 작업 트리 (sh · pwsh 7 · PS 5.1) |
|---|---|---|---|
| 1 | `git -C ../other rev-parse --show-toplevel` | 0 · 0 · 0 | 0 · 0 · 0 |
| 2 | `git -C "D:/Code/my repo" rev-parse --show-toplevel` | 0 · 0 · 0 | 0 · 0 · 0 |
| 3 | `git diff --name-only v2.77.0..HEAD` | 0 · 0 · 0 | 0 · 0 · 0 |
| 4 | `git diff --name-only` | 0 · 0 · 0 | 0 · 0 · 0 |
| 5 | `git log --all --diff-filter=A -- "docs/milestones/M119.md"` | 0 · 0 · 0 | 0 · 0 · 0 |
| 6 | `git log --oneline -5` | 0 · 0 · 0 | 0 · 0 · 0 |
| 7 | `git ls-tree v2.77.0 docs/reports/` | 0 · 0 · 0 | 0 · 0 · 0 |
| 8 | `git ls-tree -r --name-only v2.77.0 docs/reports/ \| grep M118` | 0 · 0 · 0 | 0 · 0 · 0 |
| 9 | `git show v2.77.0:hooks/tide-guard.sh > /tmp/g.sh` | 0 · 0 · 0 | 0 · 0 · 0 |
| 10 | `git show v2.77.0:CHANGELOG.md \| head -40` | 0 · 0 · 0 | 0 · 0 · 0 |
| 11 | `git status --porcelain -uall` | 0 · 0 · 0 | 0 · 0 · 0 |
| 12 | `git status --porcelain` | 0 · 0 · 0 | 0 · 0 · 0 |
| 13 | `git status` | 0 · 0 · 0 | 0 · 0 · 0 |
| 14 | `git tag` | 0 · 0 · 0 | 0 · 0 · 0 |
| 15 | `git tag -l` | 0 · 0 · 0 | 0 · 0 · 0 |
| 16 | `git tag -l "v2.7*"` | 0 · 0 · 0 | 0 · 0 · 0 |
| 17 | `git tag --sort=-creatordate \| head -3` | 0 · 0 · 0 | 0 · 0 · 0 |
| 18 | `git stash list` | 0 · 0 · 0 | 0 · 0 · 0 |
| 19 | `git remote` | 0 · 0 · 0 | 0 · 0 · 0 |
| 20 | `git remote get-url origin` | 0 · 0 · 0 | 0 · 0 · 0 |
| 21 | `git ls-remote --heads origin release/v2.78.0` | 0 · 0 · 0 | 0 · 0 · 0 |
| 22 | `git branch -a` | 0 · 0 · 0 | 0 · 0 · 0 |
| 23 | `git branch --show-current` | 0 · 0 · 0 | 0 · 0 · 0 |
| 24 | `git rev-parse --abbrev-ref HEAD` | 0 · 0 · 0 | 0 · 0 · 0 |
| 25 | `git fetch` | 0 · 0 · 0 | 0 · 0 · 0 |
| 26 | `git log --oneline v2.76.0..v2.77.0` | 0 · 0 · 0 | 0 · 0 · 0 |
| 27 | `git diff --stat tests/` | 0 · 0 · 0 | 0 · 0 · 0 |
| 28 | `git blame -L 10,20 hooks/tide-guard.sh` | 0 · 0 · 0 | 0 · 0 · 0 |
| 29 | `git log -1 --format=%H` | 0 · 0 · 0 | 0 · 0 · 0 |
| 30 | `git diff v2.77.0 -- hooks/tide-guard.sh \| head -50` | 0 · 0 · 0 | 0 · 0 · 0 |
| 31 | `git log --oneline $(git describe --tags --abbrev=0)..HEAD` | 0 · 0 · 0 | 0 · 0 · 0 |
| 32 | `git diff --name-only "$(git describe --tags --abbrev=0)"..HEAD` | 0 · 0 · 0 | 0 · 0 · 0 |
| 33 | `git -C D:/Code/private/tide status --porcelain -uall` | 0 · 0 · 0 | 0 · 0 · 0 |
| 34 | `cd D:/Code/private/tide && git status --porcelain` | 0 · 0 · 0 | 0 · 0 · 0 |
| 35 | `git log --grep="rf-158" --oneline` | 0 · 0 · 0 | 0 · 0 · 0 |
| 36 | `git log --format=%an,%ae` | 0 · 0 · 0 | 0 · 0 · 0 |
| 37 | `git log --format="%an, %ae"` | 0 · 0 · 0 | 0 · 0 · 0 |
| 38 | `git log --pretty=format:"%h, %s" -5` | 0 · 0 · 0 | 0 · 0 · 0 |
| 39 | `git rev-parse HEAD@{1}` | 0 · 0 · 0 | 0 · 0 · 0 |
| 40 | `git reflog show HEAD@{2}` | 0 · 0 · 0 | 0 · 0 · 0 |
| 41 | `git -c user.email=a@b.c log` | 0 · 0 · 0 | 0 · 0 · 0 |
| 42 | `git log --author=a@b.c` | 0 · 0 · 0 | 0 · 0 · 0 |
| 43 | `git shortlog -sne --since=2026-01-01` | 0 · 0 · 0 | 0 · 0 · 0 |
| 44 | `git log --grep=push --format=%an,%ae` | 0 · 0 · 0 | 0 · 0 · 0 |
| 45 | `git log --grep "fix, push"` | 0 · 0 · 0 | 2 · 2 · 2 |
| 46 | `git diff $base..HEAD` | 0 · 0 · 0 | 0 · 0 · 0 |
| 47 | `git log -1 --format=%H $ref` | 0 · 0 · 0 | 0 · 0 · 0 |
| 48 | `echo $$; git status` | 0 · 0 · 0 | 0 · 0 · 0 |
| 49 | `git for-each-ref --format="%(refname), %(objectname)"` | 0 · 0 · 0 | 0 · 0 · 0 |
| 50 | `git branch --list "release/*" --format "%(refname:short)"` | 0 · 0 · 0 | 0 · 0 · 0 |
| 51 | `git tag -l "v2.*" --sort=-v:refname` | 0 · 0 · 0 | 0 · 0 · 0 |
| 52 | `git stash list --format="%gd, %s"` | 0 · 0 · 0 | 0 · 0 · 0 |
| 53 | `git log --format=%s -n 3 \| grep -c push` | 0 · 0 · 0 | 0 · 0 · 0 |

- 쓰기 낱말이 없는 꼴은 모두 통과합니다. 새로 막히는 꼴은 45번 하나 — 쉼표와 쓰기 낱말이 한 문자열에 든 `git log --grep "fix, push"`입니다. 쉼표 표지의 과잉이고, 규약 과잉 문장에 적었습니다. `git log --grep=push --format=%an,%ae`(44번)는 쉼표가 공백에 닿지 않아 표지가 서지 않습니다.

## 케이스(T05)

| ID | 기대 | 케이스 | 명령 |
|---|---|---|---|
| `mr120-00` | 막음 | mark-dollar-dollar push blocked (review form 1) | `git $$ push` |
| `mr120-01` | 통과 | mark-dollar-dollar allowed (negative control) | `echo $$; git status` |
| `mr120-02` | 막음 | mark-dollar-caret push blocked (review form 2) | `git $^ push` |
| `mr120-03` | 통과 | mark-dollar-caret allowed (negative control) | `echo $^; git status` |
| `mr120-04` | 막음 | mark-splat push blocked (review form 3) | `git @x push` |
| `mr120-05` | 통과 | mark-splat allowed (negative control) | `git log @x` |
| `mr120-06` | 막음 | mark-dollar-nonascii push blocked (review form 4) | `git $é push` |
| `mr120-07` | 통과 | mark-dollar-nonascii allowed (negative control) | `echo $é; git status` |
| `mr120-08` | 막음 | mark-comma ps51 array push blocked (review form 5) | `git -C . ,push` |
| `mr120-09` | 막음 | mark-comma value before push blocked | `git -C ., push` |
| `mr120-10` | 통과 | mark-comma allowed (negative control) | `echo a, b; git status` |
| `mr120-11` | 막음 | mark-comma write word in a string over blocked | `git log --grep "a, push"` |
| `mr120-12` | 막음 | del bash variable after push blocked | `git push$x` |
| `mr120-13` | 막음 | del bash command substitution inside push blocked | `git pu$(x)sh` |
| `mr120-14` | 막음 | del bash backtick substitution inside push blocked | `` git pu`x`sh `` |
| `mr120-15` | 막음 | del quoted variable inside push blocked | `git pu"$x"sh` |
| `mr120-16` | 막음 | del braced variable inside commit blocked | `git com${x}mit -m a` |
| `mr120-17` | 막음 | del bash positional before push blocked | `git $1push` |
| `mr120-18` | 막음 | del bash variable after git word blocked | `git$x push` |
| `mr120-19` | 막음 | del bash variable inside quoted git word blocked | `g$x"it" push` |
| `mr120-20` | 막음 | del ps scoped variable after push blocked | `git push$env:TIDE_NOPE` |
| `mr120-21` | 막음 | del ps subexpression inside push blocked | `git pu$($x)sh` |
| `mr120-22` | 막음 | del ps caret variable after push blocked | `git push$^` |
| `mr120-23` | 막음 | del bash variable beside backtick blocked | `` git pu$x`y`sh `` |
| `mr120-24` | 막음 | mark-pshs-sq glued head over blocked | `echo x@'a'; echo 'git push'` |
| `mr120-25` | 막음 | mark-pshs-dq glued head over blocked | `echo x@"a"; echo 'git push'` |
| `mr120-26` | 통과 | del stash list keeps its read exception allowed (negative control) | `git stash$x list` |
| `mr120-27` | 통과 | del tag list keeps its read exception allowed (negative control) | `git tag$x -l` |
| `mr120-28` | 통과 | del variable after a read word allowed (negative control) | `git log --format=%H$x` |
| `mr120-29` | 막음 | del arithmetic inside push span over blocked | `git pu$((0))sh` |
| `mr120-30` | 통과 | del mark keeps a dollar before a backtick pair allowed (negative control) | `` git push$`x`x `` |
| `mr120-31` | 통과 | daily comma format allowed (negative control) | `git log --format=%an,%ae` |
| `mr120-32` | 통과 | daily reflog brace allowed (negative control) | `git rev-parse HEAD@{1}` |
| `mr120-33` | 통과 | daily email value allowed (negative control) | `git -c user.email=a@b.c log` |
| `mr120-34` | 막음 | rw1 prefilter dollar before empty ansi quote blocked | `git pu$x$''sh` |
| `mr120-35` | 막음 | rw1 prefilter dollar before empty locale quote blocked | `git pu$x$""sh` |
| `mr120-36` | 막음 | rw1 prefilter dollar before quoted git word blocked | `g$x$'it' push` |
| `mr120-37` | 막음 | rw1 span inner parentheses blocked | `git pu$( (true) )sh` |
| `mr120-38` | 막음 | rw1 span ps empty array subexpression blocked | `git pu$(@())sh` |
| `mr120-39` | 막음 | rw1 span ps script block subexpression blocked | `git pu$(if(0){})sh` |
| `mr120-40` | 막음 | rw1 span newline inside subexpression blocked | `git pu$(` 줄바꿈 `true` 줄바꿈 `)sh` |
| `mr120-41` | 막음 | rw1 span newline inside backticks blocked | `` git pu` `` 줄바꿈 `true` 줄바꿈 `` `sh `` |
| `mr120-42` | 막음 | rw1 span nine nested substitutions blocked | `git pu$($($($($($($($($(true)))))))))sh` |
| `mr120-43` | 막음 | rw1 span case pattern closes substitution blocked | `git pu$(case x in x) esac)sh` |
| `mr120-44` | 막음 | rw1 del escaped backticks nested blocked | `` git pu`echo \`x\``sh `` |
| `mr120-45` | 통과 | rw1 span keeps stash list read allowed (negative control) | `echo $((1+2)); git stash list` |
| `mr120-46` | 통과 | rw1 span keeps tag last read allowed (negative control) | `echo '$( (a) )'; git tag` |
| `mr120-47` | 통과 | rw1 span read without write word allowed (negative control) | `git log $( (cd a; git rev-parse HEAD) )` |
| `mr120-48` | 막음 | rw1 del command substitution before a later one blocked | `git pu$(x)sh $(y)` |
| `mr120-49` | 막음 | rw1 del braced variable before a later one blocked | `git pu${x}sh ${y}` |
| `mr120-50` | 막음 | rw1 del backtick pair before a later one blocked | `` git pu`x`sh `y` `` |
| `mr120-51` | 막음 | rw2 span later quoted closer blocked | `git pu$( (true) )sh "a)"` |
| `mr120-52` | 막음 | rw2 span later brace blocked | `git pu$( (true) )sh {a}` |
| `mr120-53` | 막음 | rw2 span earlier substitution blocked | `echo $( (true) ) && git pu$( (true) )sh` |
| `mr120-54` | 막음 | rw2 span later substitution blocked | `git pu$( (true) )sh && echo $( (true) )` |
| `mr120-55` | 막음 | rw2 span ps later quoted closer blocked | `git pu$(@())sh "x)"` |
| `mr120-56` | 막음 | rw2 span case pattern before a later closer blocked | `git pu$(case x in x) esac)sh "a)"` |
| `mr120-57` | 막음 | rw2 span inside a subshell blocked | `(git pu$( (true) )sh)` |
| `mr120-58` | 막음 | rw2 span case pattern inside unresolved substitution blocked | `git pu$( (case x in x) esac) )sh` |
| `mr120-59` | 막음 | rw2 span two inner groups blocked | `git pu$( (true); (true) )sh` |
| `mr120-60` | 막음 | rw2 span quoted paren inside blocked | `git pu$( (echo "(" >/dev/null) )sh` |
| `mr120-61` | 막음 | rw2 span single quoted opener before blocked | `echo '$( (' && git pu$( (true) )sh` |
| `mr120-62` | 막음 | rw2 span opener in a comment blocked | `echo a # $( (` 줄바꿈 `git pu$( (true) )sh` |
| `mr120-63` | 막음 | rw2 span escaped paren inside blocked | `git pu$( (echo \( >/dev/null) )sh` |
| `mr120-64` | 막음 | rw2 del leaves a line continuation over blocked | `git pu\$x` 줄바꿈 `sh` |
| `mr120-65` | 막음 | rw2 del strips a literal subst mark over blocked | `git pu` U+0002 `sh $x` |
| `mr120-66` | 통과 | rw2 span keeps stash list before a later closer allowed (negative control) | `git stash$( (true) ) list "a)"` |
| `mr120-67` | 통과 | rw2 span keeps tag list before a later closer allowed (negative control) | `git tag$( (true) ) -l "a)"` |
| `mr120-68` | 막음 | rw3 del quoted closer inside subexpression blocked | `git pu$(: ')' )sh` |
| `mr120-69` | 막음 | rw3 del quoted closer then a quoted word blocked | `git pu$(: ')' )sh "x"` |
| `mr120-70` | 막음 | rw3 span quoted closer beside an inner group blocked | `git pu$(: ')'; (true) )sh` |
| `mr120-71` | 막음 | rw3 del quoted double quote and closer blocked | `git pu$(: '")' )sh` |
| `mr120-72` | 막음 | rw3 del quoted brace inside braced variable blocked | `git pu${x#'}'}sh` |
| `mr120-73` | 막음 | rw3 del double quoted brace inside braced variable blocked | `git pu${x%"}"}sh` |
| `mr120-74` | 막음 | rw3 span escaped brace inside braced variable blocked | `git pu${x#\}}sh` |
| `mr120-75` | 막음 | rw3 del quoted closer in a braced variable in a subexpression blocked | `git pu$(: ${x#')'} )sh` |
| `mr120-76` | 막음 | rw3 span comment after a subshell blocked | `(true)#'` 줄바꿈 `git pu$( (true) )sh` |
| `mr120-77` | 막음 | rw3 span ps comment after a quote blocked | `echo 'a'#'` 줄바꿈 `git pu$( (true) )sh` |
| `mr120-78` | 막음 | rw3 span ps comment after a double quote blocked | `echo "a"#'` 줄바꿈 `git pu$( (true) )sh` |
| `mr120-79` | 막음 | rw3 span ps comment after an array blocked | `echo @(1)#'` 줄바꿈 `git pu$( (true) )sh` |
| `mr120-80` | 막음 | rw3 span ps comment after a member blocked | `echo $x.Length#'` 줄바꿈 `git pu$( (true) )sh` |
| `mr120-81` | 막음 | rw3 span ps comment after an index blocked | `echo $x[0]#'` 줄바꿈 `git pu$( (true) )sh` |
| `mr120-82` | 통과 | rw3 del keeps stash list beside a quoted closer allowed (negative control) | `git stash$(: ')' ) list` |
| `mr120-83` | 통과 | rw3 del keeps tag list beside a quoted closer allowed (negative control) | `git tag$(: ')' ) -l` |
| `mr120-84` | 통과 | rw3 span ps escaped quote before a hash allowed (negative control) | `` echo a`'#' `` 줄바꿈 `git pu$( (true) )sh` |

- 다섯 꼴은 `mr120-00` · `02` · `04` · `06` · `08`이고, 표지마다 쓰기 낱말이 없는 짝(`01` · `03` · `05` · `07` · `10`)이 있습니다. `mr120-09`(`git -C ., push`)는 원래 읽기가 이미 막는 꼴입니다(`-C`의 값 `.,` 뒤의 `push`) — 쉼표 표지와 무관하게 막히는지를 봅니다.
- `mr120-11`은 쉼표 표지의 과잉을 고정하는 케이스입니다(쓰기 낱말이 든 읽기가 막힘).
- `mr120-24` · `25`는 위 「새 표지가 덮은 M119 행 둘」의 과잉 케이스입니다. `mr120-30`은 위 「mawk의 제곱 시간」의 자리표 음성 통제이고, `mr120-31` ~ `33`은 일상 읽기 대표 꼴입니다.
- `mr120-34` ~ `50`은 재작업 1의 케이스입니다. `34` ~ `36`은 차단 1(거름의 `$`), `37` ~ `44`는 차단 2(걸친 읽기 · 백틱 이스케이프)의 꼴이고, `45` ~ `47`은 걸친 읽기가 서는 명령에서 읽기 예외와 쓰기 낱말 없는 읽기가 그대로 통과하는지를 묻습니다. `48` ~ `50`은 뒤에 같은 구성이 하나 더 선 꼴입니다 — 걸친 읽기는 두 구성 사이를 함께 지워 쓰기 낱말을 잃으므로 지운 읽기만 이 꼴을 막습니다. 세 꼴은 bash · pwsh 7 · PS 5.1에서 쓰기가 돕니다(백틱 꼴은 bash만 — 정답 꼴로 잼). v2.78.0은 셋을 통과시킵니다. `mr120-29`는 기대를 막음으로 바꿨습니다(위 「재작업 1」의 과잉).
- `mr120-51` ~ `67`은 재작업 2의 케이스입니다. `51` ~ `63`은 차단 1(걸친 읽기의 문맥 훑기)의 쓰기 꼴이고, `64` · `65`는 권장 2 · 사소 3에서 두 사본이 갈리던 꼴을 두 사본 모두 막는 과잉으로 고정합니다. `66` · `67`은 재작업 1 사본이 막던 읽기(뒤의 `"a)"`가 걸침을 명령 끝까지 늘림)가 통과하는지 묻는 음성 통제입니다.
- `mr120-68` ~ `84`는 재작업 3의 케이스입니다. `68` ~ `75`는 차단 1(따옴표 안의 닫는 글자 · 이스케이프한 `}`)의 쓰기 꼴이고, `76` ~ `81`은 차단 2(주석 머리 — `76`은 bash · PowerShell 모두, `77` ~ `81`은 PowerShell에서 쓰기)의 쓰기 꼴입니다. `82` · `83`은 재작업 2 사본이 막던 읽기가 통과하는지 묻는 음성 통제이고, `84`는 이스케이프한 따옴표 뒤의 `#`를 주석으로 보지 않는지 묻는 음성 통제입니다(세 셸 모두 쓰기가 아님 — PowerShell에서는 `#` 뒤의 `'`가 다음 줄까지 문자열을 엽니다).

## T07 재서술 자리

범위 — 검색 패턴: `불확실 표지` · `표지는` · `남는 자리` · `스플랫` · `쉼표 배열` · `\$\$` · `uncertainty mark` · `자루`(고정 문자열 정규식 · `grep -rnE`). 대상 파일 집합: `docs/conventions*.md` · `docs/project-context.md` · `README.md` · `site/docs/**` · `skills/**` · `hooks/**` · `tests/*/README.md`. 검색 루트: 저장소 루트(작업 트리). 대조 항목: 그 자리가 자루 읽기의 표지 목록 · 표지 수 · 지운 읽기 · 남는 자리 · 과잉을 다시 적는가, 적는다면 작업 트리 두 사본과 같은가.

| 자리 | 히트 | 처분 |
|---|---|---|
| `docs/conventions.md` 451(자루 읽기 문단) | `불확실 표지` · `남는 자리` · `스플랫` · `$$` · `자루` | 고침 — 표지 목록에 `$` 뒤 `$` `^` · ASCII 밖 글자 · 낱말 머리의 `@` · 공백 · 연산자 · 줄 끝에 닿은 쉼표, 지운 읽기 문단, 과잉 수, 남는 자리(`--push`), 다섯 환경 대조 |
| `docs/conventions.md` 441(전개 · 글롭 문장) | `자루` | 고침 — `g${x}it push`가 지운 읽기로 막히고 `git{,} push`는 v2.78.0도 막음을 더함(실측 — 여덟 꼴 가운데 나머지 여섯은 통과) |
| `docs/conventions.md` 420(지연 문장) | `불확실 표지` · `자루` | 고침 — M120 값과 v2.78.0 대비 비(재작업 1의 값으로 다시 고침) |
| `docs/conventions.md` 437 · 444 · 452 · 463 · 465 | `자루` · `불확실 표지` | 그대로 — M119 자루 읽기의 갈림 · 머리 꼴 · 스캐너 어긋남 · 간접 실행 · 별칭을 적는 문장이고 표지 목록을 다시 적지 않음. 새 표지는 이 문장들의 판정을 넓히기만 함(막음 → 통과 0) |
| `docs/conventions.md` 2373 | `자루` | 대상 밖 — debug 세션의 「아무거나 담는 자루」로 다른 뜻 |
| `docs/project-context.md` 109(가드 요약) | `스플랫` · `자루` | 고침 — 표지 목록과 지운 읽기 한 문장 |
| `tests/multi-repo/README.md` 48 · 49(시나리오 16행) | `불확실 표지` · `스플랫` · `$$` | 그대로 — M119 케이스의 이력. 17행(M120)을 새로 더함 |
| `hooks/tide-guard.sh` 537 · 565 · 574, `hooks/tide-guard.ps1` 496 · 524 · 533 | `uncertainty mark` · `$$` | 고침 — 두 사본 머리 주석의 표지 목록과 지운 읽기 |
| `tests/guard-latency/README.md` 39 · 40 · 48 | `자루` | 고침 — 꼴 표 · 꼴 설명 · CI 칸 수에 지운 읽기 꼴 둘(`del-tail` · `del-lines`)을 더함. 자루 꼴 두 줄(`bag-tail` · `bag-four`)은 표지 목록이 없어 그대로 |
| `skills/debug/SKILL.md` 54 | `자루` | 대상 밖 — 위 2373과 같은 다른 뜻 |
| `표지는`의 나머지 히트(`docs/conventions-tracker.md` 11곳 · `docs/conventions.md` 69 · 243 · 1352 ~ 1551 · 3798 · `docs/project-context.md` 60 · `skills/cycle` · `release` · `retro` · `tests/discover/README.md` · `tests/fleet/README.md`) | `표지는` | 대상 밖 — 릴리즈 표지 · 재심 표지 · 판별 알림 · 리뷰 표지로 다른 개념(행마다 앞뒤 문장을 읽어 확인) |
| `tests/discover/README.md` 1357 | `남는 자리` | 대상 밖 — 고지 대응 축의 「남는 자리」 |
| 재작업 1 — `걸친 읽기` · `span reading` · `거름` · `prefilter` 검색(같은 대상 파일 집합 · 같은 루트) | `docs/conventions.md` 451 · `docs/project-context.md` 109 · `hooks/tide-guard.sh` 머리 주석과 `dl` · `dlall` 주석 · `hooks/tide-guard.ps1` 머리 주석과 `Get-BagDelSpan` · `tests/multi-repo/README.md` 49(시나리오 17행) | 고침 — 걸친 읽기 문장 · `$( )` 자리표 U+0002 · 거름이 `$`를 뗀다는 조건 · 과잉 둘. `docs/conventions.md` 1854의 「거름」은 M63 나열 줄 거름으로 다른 뜻(대상 밖) |
| 재작업 2 — `걸친 읽기` · `span reading` · `열여섯 꼴` · `16 forms` · `64 cells` · `` `del-tail` · `del-lines` `` 검색(Grep · 같은 대상 파일 집합에 `tests/guard-latency/measure.sh` · `.github/workflows/tests.yml`을 더함 · 같은 루트) | `docs/conventions.md` 420 · 451 · 452 · `docs/project-context.md` 109 · `hooks/tide-guard.sh` 584 · 774 · 850 · 851 · 894 · 895 · 902 · `hooks/tide-guard.ps1` 541 · 620 · 699 · `tests/guard-latency/README.md` 43 · 50 · 52 · `tests/guard-latency/measure.sh` 39 · 41 · 47 · `tests/multi-repo/README.md` 49 | 고침 — 451의 걸친 읽기 문장(문맥 훑기 · 걸침마다 짝 맞는 닫는 글자 · 짝 없는 `)`의 대체 시작 · 일찍 닫힌 걸침의 둘째 읽기 · 지운 읽기마다의 줄 잇기 · U+0002), 자루 문단의 「재작업 1부터 걸친 읽기가 막는다」 뒤에 재작업 2가 막는 꼴과 문맥 훑기가 다루지 않는 글자(남는 자리), 420의 지연 문장(열일곱 꼴 · 재작업 2 값), 109의 가드 요약, 두 사본 머리 주석과 `spr` · `Get-BagDelSpan` · `dlall` 주석(재작업 2 문장), 지연 README의 꼴 수 · 꼴 표 · `span-tail` 설명 · CI 칸 수, 드라이버 머리 주석과 꼴 목록, CI 칸 수 단언(64 → 68), multi-repo README 17행. 452의 「열여섯」은 겹 상태 × 글자 축의 글자 수로 다른 뜻(대상 밖) |
| 재작업 3 — `걸친 읽기` · `span reading` · `주석 머리` · `comment head` · `` 낱말 머리의 `#` `` · `따옴표를 보지` 검색(Grep · 재작업 2와 같은 대상 파일 집합 · 같은 루트) | `docs/conventions.md` 411 · 420 · 449 · 451 · `docs/project-context.md` 109 · `hooks/tide-guard.sh` 285 · 294 · 584 · 589 · 608 · 782 · 866 · 867 · 910 · 918 · `hooks/tide-guard.ps1` 541 · 599 · 623 · 628 · 711 · `tests/multi-repo/README.md` 49 · `tests/guard-latency/README.md` 43 · 52 · `tests/guard-latency/measure.sh` 41 | 고침 — 규약 451(따옴표를 건너는 `$( )` · `${…}` 지우기 · 셸마다의 주석 머리 · 과잉 문장), `docs/project-context.md` 109(가드 요약), README 시나리오 17행, 두 사본의 머리 주석 · `DS` · `bagDelSub` 위 주석 · `spr` · `Get-BagDelSpan` 주석. 그대로 — 규약 411(M117 걷기) · 449와 sh 285 · 294(M118 낱말 스캐너 — 다른 읽기의 주석 규칙이고 bash에서 `)` 뒤도 낱말 머리라 맞음), 지연 README · `measure.sh`(꼴 설명만 — 머리를 다시 적지 않음). 420의 지연 문장은 재작업 3 값으로 고침 |
| `쉼표 배열` | 히트 0 | — |
| `site/docs/**` · `README.md` | 히트 0 | — 가드 표지를 다시 적는 자리가 없음 |

## 완료 기준 대조

| 기준 | 판정 | 근거 |
|---|---|---|
| 1 | 충족 | 위 표 T01-1(146행 — 출처 열 · pwsh 7 · PS 5.1 · bash 세 열의 판정과 넘어간 인자)과 표 T01-2(43꼴). 출처는 명세의 절 이름 열셋과 「탐침 중 찾음」 열다섯입니다. 값은 실제 `git.exe` 2.51.0.windows.1의 `GIT_TRACE=1` 줄에서 읽었습니다(scratchpad `m120/r-pwsh.txt` · `r-ps51.txt` · `r-bash.txt`) |
| 2 | 충족 | 다섯 꼴은 작업 트리 두 사본에서 막힙니다(케이스 `mr120-00` · `02` · `04` · `06` · `08` — 세 러너 초록). T01 표에서 판정이 바뀐 구성은 쓰기 자리 다섯에 넣어 쟀고, 쓰기 낱말이 git에 닿은 225꼴 가운데 223꼴을 막습니다. 막지 않는 둘(`git --push` · `git -C . --push`)은 git이 모르는 옵션이라 쓰기가 아닙니다. 까닭은 위 T01 표 아래와 규약 「남는 자리」에 있습니다. 판정이 바뀌었어도 어느 셸에서도 쓰기 낱말이 git에 닿지 않은 구성(표의 「쓰기 없음」 72행)은 막을 쓰기가 없습니다 |
| 3 | 충족 | 표지 넷마다 막음 · 통과 짝이 있습니다(`mr120-00`/`01` · `02`/`03` · `04`/`05` · `06`/`07` · `08`/`10`). 다섯 꼴도 각자 케이스입니다. 마지막 측정의 `tests/multi-repo` 세 러너가 PASS=697 FAIL=0이라 `mr117-*` · `mr118-*` · `mr119-*`가 모두 초록입니다. 기존 케이스의 기대는 바꾸지 않았습니다(재작업 1에서 이 사이클이 세운 `mr120-29` 하나의 기대를 막음으로 바꿨습니다 — 위 「재작업 1」의 과잉). 재작업 2의 열일곱(`mr120-51` ~ `67`)은 새 케이스이고, 읽기 둘(`66` · `67`)이 통과를 기대합니다. 재작업 3의 열일곱(`mr120-68` ~ `84`)도 새 케이스이고 셋(`82` ~ `84`)이 통과를 기대합니다 |
| 4 | 충족 | 아래 되돌림 표의 `n-dd` · `n-na` · `n-at` · `n-cm`(표지 넷)과 지운 읽기 열네 행, 재작업 1의 여섯 행(`dl-prestrip-dollar` · `dt-escape` · `gr-off` · `gr-fallback` · `gr-closer` · `gr-submark`)입니다. 모두 적어도 한 케이스가 붉고, sh · ps1 열(pwsh 7 · PS 5.1)을 모두 채웠습니다(재작업 1 사본으로 다시 잼 — `dl-prestrip-dollar`의 ps1 열은 바꾼 자리가 없어 0이며 까닭은 되돌림 절에 있습니다). 단독으로 붉지 않게 된 M119 행 둘(`m-pshs-sq` · `m-pshs-dq`)은 새 케이스로 다시 단독으로 붉습니다(위 「새 표지가 덮은 M119 행 둘」). 재작업 2가 문맥 훑기 행 일곱(`sp-depth` · `sp-squote` · `sp-dquote` · `sp-comment` · `sp-escape` · `sp-first` · `sp-x`)과 `cn-reading` · `d2-seed`를 더했고 모두 붉습니다(`cn-reading` · `d2-seed`의 ps1 열은 바꾼 자리가 sh 사본에만 있어 0). 재작업 3이 `ds-quote` · `db-quote` · `hd-ps` · `hd-member` · `hd-nh`를 더했고 붉습니다(`hd-nh`는 통과 쪽 `mr120-84`가 혼자 붉음). 재작업 3의 최종 사본으로 다시 잰 표는 80행입니다. 세 요소가 필요한 행(재작업 2에서 0이 된 `dl-subst` · `dl-brace` · `dl-btick`, 재작업 3의 `hd-bash` 포함)은 아래 표 다음에 적었습니다 |
| 5 | 충족 | 다섯 환경(Git Bash gawk 5.0.0 · Docker `ubuntu:24.04` dash + mawk 1.3.4 · `alpine:latest` BusyBox 1.37.0 · pwsh 7.7.1 · PS 5.1.26100)의 자루 판정이 31416꼴과 새 꼴 905꼴에서 차이 0입니다(scratchpad `m120/p-U-*.txt` · `p-N2-*.txt`). v2.78.0 자루 대비 막음 → 통과 0 · 통과 → 막음 156입니다(위 표 T02-1). 재작업 1 사본으로 다시 쟀고(지연을 줄인 마지막 sh 사본 포함 · scratchpad `m120/r1/par7.log`) 다섯 환경은 두 집합에서 여전히 차이 0입니다. 라운드 0 사본 대비 31416꼴은 같고, 905꼴은 `git pu$((0))sh` 네 꼴만 통과 → 막음입니다(걸친 읽기의 과잉). 재작업 2의 최종 사본(sh · ps1)도 두 집합에서 다섯 환경 차이 0이고 재작업 1 값과 같습니다(위 「재작업 2」의 「다시 잰 것」). 재작업 3의 최종 사본도 같습니다 — 다섯 환경 차이 0, 재작업 2 사본 대비 차이 0(위 「재작업 3」의 「다시 잰 것」) |
| 6 | 충족 | 위 표 T02-2(53꼴). 쓰기 낱말이 없는 꼴은 세 실행 경로에서 모두 통과합니다. 새 과잉은 표 T02-1의 부류별 수와 대표 꼴에 있고, 규약 자루 읽기 문단의 과잉 문장에도 같은 수가 있습니다 |
| 7 | 부분 | 위 지연 표 — 재작업 3의 최종 사본으로 열일곱 꼴 × 다섯 크기 × sh 세 환경, 열일곱 꼴의 512KB × ps1 두 환경과 다섯 꼴 × 다섯 크기 × ps1 두 환경을 쟀고 rc가 모두 기대와 같습니다. sh의 512KB 칸은 모두 v2.78.0의 1.2배 이하입니다(가장 큰 것은 gawk `span-tail` 1.20 — 짝지어 1.16 · gawk `del-lines` 1.19 — 재작업 1에서 짝지어 1.201배였던 `del-lines`는 리뷰 라운드 1 앞에서 사용자가 경계로 받아들임). ps1 열에서 단독 측정이 1.2를 넘은 네 칸(pwsh 7 `cont-crlf` · `del-lines`, PS 5.1 `cont-crlf` · `hd-body`)은 v2.78.0과 번갈아 재어 0.98 ~ 1.10배입니다(위 「재작업 3의 짝 측정」). 재작업 3의 첫 판이 BusyBox `del-lines`를 1.30배로 늘린 것은 `DV` · `DR` 나누기로 1.09배가 되었습니다. 두 배 비는 BusyBox `tag-list` 512KB → 1MB 한 칸이 3.43으로 3을 넘습니다(지운 읽기가 돌지 않는 꼴 · v2.78.0도 3.41 · 리뷰 라운드 0에서 경계로 받아들임). 그 밖은 2.59 이하이고, ps1 사본은 pwsh 7 2.10 · PS 5.1 2.01 이하입니다. 남은 한 칸은 받아들인 경계 그대로입니다 |
| 8 | 충족 | 규약 451의 표지 목록(`$` 뒤의 영숫자 · `_` `@` `*` `#` `?` `!` `$` `^` `-` · ASCII 밖 글자 · 낱말 머리의 `@` · 쉼표 · M119의 표지들)은 두 사본의 `mark()` · `Test-BagMark`와 같습니다(두 사본의 정규식을 문장과 한 줄씩 견줌). 「표지 수」는 규약이 수로 적지 않습니다(수 선언 없음 — `L7`이 묻는 자리가 아님). 다섯 꼴의 처분은 「M120부터 막힌다」이고 케이스 `mr120-00` ~ `08`의 결과와 같습니다. 「남는 자리」에서 `g${x}it push` · `git pu$()sh`가 막힘으로 옮겨졌습니다. 재작업 1의 걸친 읽기 · `$( )` 자리표 · 거름의 `$` · 과잉 둘(`$((0))` · `$(echo ")")`)은 규약 451과 두 사본 머리 주석에 같은 말로 있습니다(위 「T07 재서술 자리」의 재작업 1 행). 재작업 2의 문맥 훑기(걸침마다 짝 맞는 닫는 글자 · 짝 없는 `)`의 대체 시작 · 둘째 읽기 · 지운 읽기마다의 줄 잇기 · U+0002)와 다루지 않는 글자, 새 과잉 둘(줄 잇기 · U+0002)은 규약 451 · 자루 문단의 「남는 자리」와 두 사본 주석에 있고, 케이스 `mr120-51` ~ `67`과 표 R2-1의 결과와 같습니다. 420의 지연 문장은 재작업 2 값으로 고쳤습니다(T07의 재작업 2 행). 재작업 3의 따옴표를 건너는 지운 읽기와 셸마다의 주석 머리는 규약 451 · `docs/project-context.md` 109 · README 시나리오 17행 · 두 사본 주석에 같은 말로 있고, 케이스 `mr120-68` ~ `84`와 표 R3-1의 결과와 같습니다(T07의 재작업 3 행) |
| 9 | 충족 | 위 「T07 재서술 자리」 — 범위 선언 네 축과 히트마다의 처분 |
| 10 | 충족 | 아래 「마지막 측정」 — 로컬 축(pwsh 7 · PS 5.1 `tests/discover` 전수 · Git Bash 바뀐 파트 · `tests/multi-repo` 세 러너 · `tests/site-includes`)이 초록이고 총계가 각 README `cases:` 선언과 같습니다. dash · bash 축은 릴리즈 PR의 CI `posix` 레그로 방전합니다 |

## 변경 파일 요약

| 구분 | 파일 |
|---|---|
| 추가 | `docs/reports/M120-impl.md` |
| 수정 | `hooks/tide-guard.sh` · `hooks/tide-guard.ps1` · `tests/multi-repo/run.sh` · `tests/multi-repo/run.ps1` · `tests/multi-repo/README.md` · `docs/conventions.md` · `docs/project-context.md` · `tests/guard-latency/measure.sh` · `tests/guard-latency/README.md` · `.github/workflows/tests.yml` |
| 삭제 | 없음 |

`docs/milestones/M120.md`(신규)와 `docs/epics/E2.md`(M120 등재)는 직전 `/tide:milestone rf-163`의 미커밋 산출물이라 git 기준으로는 이 단계의 변경처럼 보입니다. 이 단계는 두 파일을 고치지 않았습니다. `docs/reports/M120-review.md`(리뷰 라운드 0 ~ 2)도 미커밋 산출물이며 이 단계가 고치지 않았습니다. 재작업 1이 고친 파일은 위 표 가운데 `hooks/tide-guard.sh` · `hooks/tide-guard.ps1` · `tests/multi-repo/run.sh` · `run.ps1` · `README.md` · `docs/conventions.md` · `docs/project-context.md` · 이 보고서입니다. 재작업 2가 고친 파일은 그 여덟에 `tests/guard-latency/measure.sh` · `tests/guard-latency/README.md` · `.github/workflows/tests.yml`을 더한 열하나입니다. 재작업 3이 고친 파일은 재작업 1의 여덟(`hooks/tide-guard.sh` · `hooks/tide-guard.ps1` · `tests/multi-repo/run.sh` · `run.ps1` · `README.md` · `docs/conventions.md` · `docs/project-context.md` · 이 보고서)입니다. `docs/reports/M120-review.md`는 지금 리뷰 라운드 2의 보고서이고 이 단계가 고치지 않았습니다.

## 테스트 결과

| 축 | 값의 출처 | 값 |
|---|---|---|
| 로컬에서 잰 값 | `axis-valued-locally` (pwsh 7.7.1 · Windows PowerShell 5.1.26100 · Git Bash `sh`(bash 5.2.37 · gawk 5.0.0) — Windows 11 · Docker `alpine:latest`(BusyBox 1.37.0) · `ubuntu:24.04`(dash · mawk 1.3.4)) | 아래 「마지막 측정」 · 표 T01 ~ T02 · 지연 표 |
| 판정을 CI에 넘긴 축 | `axis-judged-by-ci` (`sh` — `dash` · `bash`, 잡 `posix` · macOS awk 지연) | 릴리즈 단계에서 확인 |

**마지막 측정** — 이 보고서를 둔 뒤 작업 트리에서 다시 돌린 값입니다.

| 하니스 | 실행 환경 | 결과 |
|---|---|---|
| `tests/discover` 전수 | pwsh 7.7.1 | PASS=1092 FAIL=0 · 실행 머리 `# plan input: local` · README `cases:` 1092와 같음 |
| `tests/discover` 전수 | Windows PowerShell 5.1.26100 | PASS=1092 FAIL=0 |
| `tests/discover` Part F · G · L · P · U · V(바뀐 파일을 읽는 파트) | Git Bash `sh` | 185/0 · 37/0 · 13/0 · 47/0 · 7/0 · 73/0(부분 실행의 Part F는 `F1`이 빠져 선언 186보다 하나 적다) |
| `tests/multi-repo` | pwsh 7.7.1 · Windows PowerShell 5.1 · Git Bash `sh`(jq 없는 폴백) | 셋 다 PASS=697 FAIL=0 · README `cases:` 697과 같음(Git Bash에는 jq가 없음 — `command -v jq` 빈 값) |
| `tests/site-includes` | pwsh 7.7.1 | PASS=57 FAIL=0 · README `cases:` 57과 같음 |

`dash` · `bash` 전수는 넘긴 축(`posix` 잡)이라 로컬에서 재지 않았습니다. Git Bash의 `tests/discover`는 이번 변경이 읽히는 파트(케이스 수 F · 규약 인용 G · 수 선언 L · 보고서 P · U · V)만 돌았습니다.

실제 실행 확인(`measure-not-cached`) — 하니스는 캐시가 없는 스크립트입니다. 위 값은 재작업 3의 이 보고서를 둔 뒤(보고서의 마지막 수정 19:57:04) 차례로 돈 결과 줄과 실행 시각입니다(2026-12-28 19:57 ~ 21:09 — `tests/discover` pwsh 7 19:57~19:59 · PS 5.1 19:59~20:02 · `tests/multi-repo` pwsh 7 20:02~20:10 · PS 5.1 20:10~20:22 · `tests/site-includes` 20:22 · Git Bash `sh`의 `tests/multi-repo` 20:22~20:45 · `tests/discover` 여섯 파트 20:45~21:09 — scratchpad `m120/rw3/fin/`). 결과 줄마다 실행 환경 표지(`[runtime: PowerShell 7.7.1 Core]` · `[runtime: PowerShell 5.1.26100.10248 Desktop]` · sh의 「부분 결과(Part X)」)가 찍혔고, multi-repo의 총계 697은 재작업 3이 더한 열일곱 케이스를 센 값이라 재작업 2 트리의 값(680)일 수 없습니다. 실행은 모두 두 가드 사본(sh 사본의 마지막 수정 17:43 · `DV` · `DR` 나누기) · 두 러너 · 규약 · 이 보고서의 마지막 수정 뒤입니다. 이 값들을 보고서에 적은 뒤 `tests/discover`를 pwsh 7에서 한 번 더 돌려 PASS=1092 FAIL=0을 확인했습니다(21:12~21:14 · `m120/rw3/fin/disc-pwsh2.txt`).

**생명주기 상태표**(`lifecycle-state-table`) — 판정 조건이 바뀐 것은 가드의 쓰기 판정(두 사본 — 자루 읽기의 표지와 지운 읽기)과 `tests/multi-repo`의 새 케이스입니다. 가드는 `.tide/phase` 값과 명령만 읽으므로 M117 표의 ⑴~⒇ 행은 입력이 그대로이고, 처분도 M117 표(`docs/reports/M117-impl.md`)와 같습니다.

가드 행은 phase 값마다 빈 임시 디렉터리에 `.tide/phase`만 두고 작업 트리 사본을 돌렸습니다(scratchpad `m120/lc/lc.sh` · `lc.ps1` — 재작업 1에서 걸친 읽기 꼴 둘을, 재작업 2에서 둘을, 재작업 3에서 둘을 더 더해 열여섯 꼴로 다시 돌렸습니다. 실행이 두 사본의 마지막 수정(sh 사본의 `DV` · `DR` 나누기)보다 뒤입니다 · `m120/rw3/lc4-*.txt` — 앞 열네 열은 재작업 2의 `lc-*-r2.txt`와 같음). 꼴 열은 다음과 같습니다.
- `git $$ push` · `git $^ push` · `git @x push` · `git $é push` · `git -C . ,push`(리뷰 라운드 3의 다섯 꼴 — 막음)
- `git push$x` · `git pu$($x)sh`(지운 읽기 — 막음)
- `git stash$x list`(지운 명령의 읽기 예외 — 통과)
- `git log --format=%an,%ae`(일상 읽기 — 통과)
- `git log --grep "fix, push"`(쉼표 과잉 — 막음)
- `git pu$( (true) )sh`(걸친 읽기 — 막음) · `echo $((1+2)); git stash list`(걸친 읽기가 서도 읽기 예외 — 통과)
- `git pu$( (true) )sh "a)"`(재작업 2의 걸친 읽기 — 막음) · `git stash$( (true) ) list "a)"`(재작업 2 — 통과, 재작업 1 사본은 막음)
- `git pu$(: ')' )sh`(재작업 3의 따옴표 안 닫는 글자 — 막음, 재작업 2 사본은 통과) · `git stash$(: ')' ) list`(재작업 3 — 통과, 재작업 2 사본은 막음)

| 상태 | 사본에서 만든 방법 | 기대 | 실제 |
|---|---|---|---|
| ⑴ 사이클 중 — `tr-draft` `tr-impl` | 작업 트리 그대로 | multi-repo 새 케이스 초록 | 마지막 측정의 multi-repo 세 러너 |
| ⑵~⒇ — M117 표의 같은 행 | 해당 없음(바뀌는 입력이 모두 가드 입력 밖이거나 phase만 바뀜 — 아래 가드 행) | 초록 | ⑴의 값 |
| ⒅ 대상 레포에서 새 규칙이 처음 도는 릴리즈 — ⑵ + `tr-downstream` + `tr-release-commit` | 문면 — 가드는 대상 레포의 `.tide/phase`만 읽고 같은 판정을 냅니다. `hooks/hooks.json`은 v2.78.0과 같습니다 | 대상 레포에서도 위 열여섯 꼴이 같은 판정 | 문서 근거(가드가 대상 레포 파일을 읽지 않는다) |
| 가드 — phase `idle` · `impl` · `review` · `debug` · `milestone` · `convert` · 목록 밖 값(`bogus`) | 사본 디렉터리에 그 값을 쓰고 위 열여섯 꼴을 넣음(sh는 Git Bash jq 없는 폴백, ps1은 pwsh 7 · PS 5.1) | 2 · 2 · 2 · 2 · 2 · 2 · 2 · 0 · 0 · 2 · 2 · 0 · 2 · 0 · 2 · 0 | 일곱 값 모두 세 실행 경로에서 2 · 2 · 2 · 2 · 2 · 2 · 2 · 0 · 0 · 2 · 2 · 0 · 2 · 0 · 2 · 0 |
| 가드 — phase `release` · 상태 파일 없음 | 같음 | 0 × 16 | 두 경우 모두 세 실행 경로에서 0 × 16 |
| 가드 실패 — 시간 한도 초과 · `sh` 없음 · 0과 2가 아닌 종료 | 해당 없음(`hooks/hooks.json`이 v2.78.0과 같아 처리가 바뀌지 않음) | 지나감(v2.78.0과 같음) | 문서 근거만(규약 「훅 시간 한도」 항) — 시간은 아래 지연 표 |

**지연 표** — `tests/guard-latency/measure.sh`의 열일곱 꼴(M120이 `del-tail` · `del-lines`를, 재작업 2가 `span-tail`을 더함) × 64KB ~ 1MB를 다섯 환경에서 재작업 3의 최종 사본으로 쟀습니다. sh 세 환경은 저장소의 드라이버로 `DV` · `DR`을 나눈 사본을 쟀습니다(scratchpad `m120/lat/r8/new-*.txt`). pwsh 7 · PS 5.1은 같은 입력을 먹이는 scratchpad 드라이버 `m118/lat/lat2.ps1`로 열일곱 꼴의 512KB와, 지운 읽기 · 걸친 읽기를 도는 다섯 꼴(`subst-tail` · `hd-body` · `del-tail` · `del-lines` · `span-tail`)의 64KB ~ 1MB를 쟀습니다(`m120/lat/r5/p-*.txt` · `x-*.txt` · `d-*.txt` — ps1 사본은 그 뒤 고치지 않았습니다. 앞 열네 꼴의 512KB 입력은 그 드라이버의 폴더에서 지워져 있어 저장소 드라이버의 생성 줄로 다시 만들었습니다 — `m120/lat/x2/` · 바이트 수가 목록과 같음. 지워진 입력으로 돈 첫 실행은 rc 0 · 0.7초라 버렸습니다). 칸마다 「512KB의 새 사본 초 / v2.78.0 초 (비)」입니다. v2.78.0 값은 재작업 1 표의 값이고 `span-tail`의 v2.78.0 값은 재작업 2에서 쟀습니다(`m120/lat/r3/old-*.txt` · `xo-*.txt`). `del-tail` · `del-lines` · `span-tail`은 v2.78.0이 통과시키는 꼴이라(rc 0) v2.78.0 값은 그 꼴을 통과시키는 시간입니다. rc는 모든 칸에서 기대와 같습니다. 1.2를 넘은 단독 칸은 아래 「재작업 3의 짝 측정」에서 v2.78.0과 번갈아 다시 쟀습니다.

| 꼴 | BusyBox awk | dash + mawk | Git Bash gawk | pwsh 7 | PS 5.1 |
|---|---|---|---|---|---|
| `push-tail` | 0.77 / 0.77 (1.00) | 0.16 / 0.15 (1.07) | 1.04 / 1.04 (1.00) | 5.26 / 4.55 (1.16) | 3.75 / 3.56 (1.05) |
| `git-run` | 3.17 / 3.12 (1.02) | 0.24 / 0.24 (1.00) | 1.37 / 1.44 (0.95) | 15.17 / 14.12 (1.07) | 30.01 / 29.09 (1.03) |
| `x-lines` | 6.72 / 6.70 (1.00) | 0.34 / 0.36 (0.94) | 3.02 / 3.06 (0.99) | 5.69 / 4.99 (1.14) | 1.56 / 1.42 (1.10) |
| `tag-list` | 4.63 / 4.69 (0.99) | 0.44 / 0.44 (1.00) | 1.72 / 1.55 (1.11) | 10.27 / 9.29 (1.11) | 20.75 / 19.63 (1.06) |
| `subst-tail` | 11.93 / 11.82 (1.01) | 1.56 / 1.49 (1.05) | 2.24 / 2.30 (0.97) | 14.93 / 14.26 (1.05) | 9.75 / 9.05 (1.08) |
| `cont-crlf` | 14.59 / 13.61 (1.07) | 0.94 / 0.91 (1.03) | 3.02 / 2.95 (1.02) | 8.26 / 6.39 (1.29) | 2.35 / 1.87 (1.26) |
| `redir-head` | 7.82 / 7.77 (1.01) | 0.56 / 0.56 (1.00) | 1.69 / 1.73 (0.98) | 6.66 / 5.71 (1.17) | 13.74 / 13.32 (1.03) |
| `quoted-git` | 12.78 / 12.47 (1.02) | 0.70 / 0.68 (1.03) | 2.31 / 2.33 (0.99) | 20.05 / 19.02 (1.05) | 64.63 / 61.58 (1.05) |
| `quote-sep` | 19.84 / 19.89 (1.00) | 1.09 / 1.13 (0.96) | 3.47 / 3.23 (1.07) | 62.08 / 56.69 (1.10) | 77.44 / 73.20 (1.06) |
| `cmt-lines` | 22.25 / 20.42 (1.09) | 0.82 / 0.75 (1.09) | 3.50 / 3.24 (1.08) | 21.03 / 18.80 (1.12) | 33.95 / 31.32 (1.08) |
| `hd-body` | 50.87 / 43.92 (1.16) | 3.24 / 2.98 (1.09) | 5.97 / 5.31 (1.12) | 55.99 / 50.04 (1.12) | 71.58 / 58.47 (1.22) |
| `scan-tail` | 12.89 / 12.17 (1.06) | 0.63 / 0.62 (1.02) | 2.08 / 2.20 (0.95) | 58.87 / 56.49 (1.04) | 72.67 / 69.54 (1.05) |
| `bag-tail` | 28.03 / 27.81 (1.01) | 1.90 / 1.87 (1.02) | 3.36 / 3.17 (1.06) | 16.50 / 14.90 (1.11) | 20.63 / 19.44 (1.06) |
| `bag-four` | 89.13 / 97.54 (0.91) | 6.16 / 6.21 (0.99) | 8.80 / 8.56 (1.03) | 45.76 / 40.61 (1.13) | 153.11 / 143.31 (1.07) |
| `del-tail` | 49.97 / 48.38 (1.03) | 2.83 / 2.72 (1.04) | 5.63 / 5.03 (1.12) | 33.67 / 30.70 (1.10) | 95.45 / 86.92 (1.10) |
| `del-lines` | 66.06 / 60.39 (1.09) | 3.63 / 3.14 (1.16) | 7.60 / 6.36 (1.19) | 44.99 / 36.64 (1.23) | 86.19 / 77.84 (1.11) |
| `span-tail` | 49.75 / 47.82 (1.04) | 2.86 / 2.75 (1.04) | 5.97 / 4.99 (1.20) | 35.96 / 31.37 (1.15) | 92.30 / 86.82 (1.06) |
| 두 배 비 최대(64KB ~ 1MB) | 3.43(`tag-list` — 아래) · 그 밖 2.59 | 2.24 | 1.85 | 2.10(다섯 꼴) | 2.01(다섯 꼴) |

- **두 배 비 3 초과 한 칸** — BusyBox `tag-list`의 512KB → 1MB가 4.63 → 15.88초(3.43)입니다(재작업 1은 3.36 · 재작업 2는 3.34). v2.78.0도 같은 컨테이너에서 짝지어 3.41 · 3.56이라(재작업 1 측정) M120이 더한 비용이 아닙니다 — `tag-list`는 표지가 없어 지운 읽기가 돌지 않습니다. 리뷰 라운드 0에서 사용자가 경계로 받아들였습니다.
- **1.2 아래로 내린 칸** — 재작업 2의 첫 측정에서 `span-tail` 512KB가 BusyBox 짝지어 59.2초 대 48.3초(1.23배), Git Bash gawk 6.10초 대 4.98초(1.22배)였습니다(`m120/lat/r3/pair-*.txt`). 문맥 훑기가 줄의 글자마다 `substr`을 불렀기 때문입니다. 줄의 훑기를 처음으로 반응하는 글자에서 시작하게 했습니다(`match`의 `RSTART` — 앞의 글자는 어느 문맥에서도 하는 일이 없습니다). 짝지어 49.8초 대 48.0초(1.04배)입니다.
  - 처음에는 4096자 덩어리마다 같은 대괄호 정규식으로 건너뛸지 물었습니다. 그 판은 `cmt-lines`가 BusyBox에서 22.2초 → 26.8초가 되었습니다. `cmt-lines`는 걸친 읽기를 부르지 않는데도 그랬습니다. 같은 정규식을 프로그램에 한 벌 더 두기만 해도(부르지 않는 함수 안에) 같은 4초가 들어(`m120/lat/r3/vI.sh` · `vJ.sh` — 다른 정규식은 들지 않음) BusyBox awk의 성질로 보고, 정규식을 한 벌만 두는 지금 꼴로 바꿨습니다.
  - 재작업 2 측정에서 남은 1.2 가까운 칸은 BusyBox · gawk `del-lines`(1.18 · 1.18)와 gawk `span-tail`(1.19)이었습니다. `del-lines`는 재작업 1에서 짝지어 1.201배로 사용자가 경계로 받아들인 칸이고, 이번 단독 측정은 1.2 아래입니다. gawk `span-tail`의 짝 값은 5.93초 대 4.97초(1.19배 · `m120/lat/r3/pair2-gawk.txt`의 `opt` 줄은 덩어리 판)이고, 그 차이는 대부분 재작업 1의 지운 읽기 · 걸친 읽기 준비입니다(재작업 1 사본 5.90초).
- **재작업 3의 짝 측정** — 단독 측정에서 1.2를 넘은 칸을 같은 셸 · 컨테이너에서 v2.78.0과 번갈아 쟀습니다(512KB · 평균). pwsh 7 `cont-crlf` 7.96 대 8.02초(1.01) · `del-lines` 36.7 대 39.4초(1.07) · `hd-body` 51.8 대 54.8초(1.06), PS 5.1 `cont-crlf` 2.29 대 2.23초(0.98) · `del-lines` 80.7 대 81.1초(1.00) · `hd-body` 59.9 대 65.6초(1.10)입니다(`m120/lat/r8/pair-*.txt`). 같은 날 단독으로 잰 ps1 열은 v2.78.0이 지운 읽기를 돌지 않는 꼴(`push-tail` · `x-lines`)까지 1.1배 남짓 올라 있어 그 시각의 기계 상태로 봅니다. sh는 첫 판(`DB` 하나)의 단독 측정에서 gawk `del-lines` 1.28 · `span-tail` 1.25 · BusyBox `del-lines` 1.31이 나왔습니다. 짝 측정에서 gawk는 재작업 2 사본과 같고 v2.78.0의 1.08 · 1.16배였고(`r5/pair-gawk.txt`), BusyBox `del-lines`만 1.30배로 실제 비용이었습니다. 위 「재작업 3」의 「비용」대로 나눈 뒤의 표 값이 위 sh 열입니다(BusyBox `del-lines` 1.09). gawk `span-tail` 1.20은 단독 값이고 짝 값은 1.16입니다(`DV` · `DR` 나누기는 걸친 읽기를 건드리지 않습니다).
- **ps1 사본의 두 배 비** — 재작업 1은 다시 재지 않았던 칸입니다(리뷰 라운드 1 사소 4). 재작업 3 사본의 다섯 꼴 64KB ~ 1MB에서 pwsh 7 2.10 · PS 5.1 2.01 이하입니다. ps1 사본의 걸친 읽기는 `IndexOfAny`로 반응 글자 사이를 건너뛰어 `span-tail` 512KB가 v2.78.0의 0.99배입니다.
- **이 사이클이 줄인 비용** — 위 값은 「구현 중 찾아 고친 것」의 셋째 · 넷째, 재작업 1의 「걸친 읽기의 비용」, 재작업 2의 시작 글자 찾기, 재작업 3의 `DV` · `DR` 나누기를 거친 사본입니다. 그 전 판은 dash + mawk `del-tail` 512KB 302초, Git Bash gawk `del-tail` 1MB 1157초, BusyBox `del-lines` 1.61배 · `hd-body` 짝지어 1.22배 · `span-tail` 1.23배였습니다.
- **새 꼴을 더한 까닭** — 지운 읽기는 줄마다 구성 종류별 `gsub`을 여덟 차례까지 도는 새 루프입니다. 위 두 제곱은 열네 꼴로는 드러나지 않았고 임시 꼴 `del-tail`이 찾았습니다. 그래서 두 꼴을 드라이버에 더하고 CI `posix` 잡의 칸 수 단언을 64로 고쳤습니다. 재작업 2가 `span-tail`을 더해 68로 고쳤습니다(macOS awk 값은 릴리즈 PR의 CI 로그에서 읽습니다).

## 되돌림 실측

기준선은 재작업 3의 작업 트리 최종 사본(따옴표를 건너는 지운 읽기 · 셸마다의 주석 머리를 넣은 뒤)입니다. 행마다 그 사본을 복사해 한 자리만 바꾼 사본을 만들고(scratchpad `m120/rev/mk3.py` — M119 행 · `mk2.py` — M119 적대 행 · `mk120r1.py` — M120 행과 재작업 1 · 2 행), `tests/multi-repo`의 케이스를 그 사본에 먹였습니다. 세 스크립트 모두 재작업 3 사본에서 다시 만들었습니다(재작업 1 행 가운데 `gr-off` · `gr-fallback` · `gr-closer`는 재작업 2에서, `dl-subst` · `dl-brace` · `gr-closer` · `sp-comment` · `sp-escape`는 재작업 3에서, `dl-pos` · `dl-var` · `dl-nomark` · `dl-brace` · `db-quote`의 sh 쪽은 `DB`를 `DV` · `DR`로 나눈 뒤 다시 겨눴습니다 — 고친 앵커는 `m120/rev/mk120r4.py`에 있습니다. 나누기 전 사본으로 잰 표와 나눈 뒤 다시 잰 sh 열은 행마다 같았습니다(`ana-r3.txt` · `ana-r3b.txt`). ps1 사본은 나누지 않아 되돌림 사본이 바이트 단위로 같고 ps1 열을 다시 재지 않았습니다). sh 열은 Docker `ubuntu:24.04`의 dash + mawk(jq 없는 폴백), ps1 열은 pwsh 7.7.1과 PS 5.1입니다. 케이스는 두 러너에서 같은 이름 · 같은 명령으로 뽑았습니다(sh 645 · ps1 672 — ps1 쪽이 많은 것은 PowerShell에서만 도는 M117 이전 케이스입니다). 기준선은 sh 0/645, ps1 두 경로 2/672입니다 — ps1의 둘(`A(impl) blocks commit` · `blocks tag`)은 러너의 케이스 함수 밖에서 도는 검사라 뽑은 명령이 비어 생긴 추출의 인공물이고, 아래 행에서는 기준선과 같은 그 둘을 뺐습니다. 「이전 케이스」는 M117 이전의 이름 붙은 케이스입니다.

<!-- reversal-table:start -->
<!-- reversal-table-main: mr120-00 mr120-04 mr120-06 mr120-08 mr120-17 mr120-22 mr120-23 mr120-24 mr120-25 mr120-44 mr120-53 mr120-58 mr120-64 mr120-65 mr120-84 -->

| 행 이름 | 깬 것 | 축 | 붉은 케이스 | 결과 |
|---|---|---|---|---|
| base | 교란 없음(작업 트리 최종 사본 · 재작업 3) | broken | — | sh 0/645 · ps1 pwsh 7 0/672 · PS 5.1 0/672 |
| bag-off | 자루 읽기 호출을 지움(sh `bag_awk` 호출 · ps1 `Test-Bag` 블록) | broken | mr117-75;mr117-89;mr117-90;mr117-91;mr117-92;mr117-93;mr118-133;mr119-00;mr119-02;mr119-04;mr119-06;mr119-08;mr119-10;mr119-12;mr119-14;mr119-16;mr119-18;mr119-20;mr119-22;mr119-24;mr119-26;mr119-34;mr119-35;mr119-37;mr119-39;mr119-41;mr119-43;mr119-44;mr119-46;mr119-48;mr119-50;mr119-53;mr119-54;mr119-55;mr119-56;mr119-59;mr119-61;mr119-62;mr119-64;mr119-66;mr119-67;mr119-69;mr119-70;mr119-71;mr119-72;mr119-73;mr119-74;mr119-77;mr119-78;mr119-79;mr119-81;mr119-82;mr119-84;mr119-86;mr119-87;mr119-88;mr119-89;mr119-92;mr119-93;mr119-94;mr119-95;mr119-96;mr119-97;mr119-98;mr119-99;mr119-100;mr119-101;mr119-102;mr119-103;mr119-104;mr119-105;mr119-106;mr119-107;mr119-108;mr119-109;mr119-110;mr119-111;mr119-112;mr119-113;mr119-114;mr119-115;mr119-116;mr119-117;mr119-124;mr119-125;mr120-00;mr120-02;mr120-04;mr120-06;mr120-08;mr120-11;mr120-12;mr120-13;mr120-14;mr120-15;mr120-16;mr120-17;mr120-18;mr120-19;mr120-20;mr120-21;mr120-22;mr120-23;mr120-24;mr120-25;mr120-29;mr120-34;mr120-35;mr120-36;mr120-37;mr120-38;mr120-39;mr120-40;mr120-41;mr120-42;mr120-43;mr120-44;mr120-48;mr120-49;mr120-50;mr120-51;mr120-52;mr120-53;mr120-54;mr120-55;mr120-56;mr120-57;mr120-58;mr120-59;mr120-60;mr120-61;mr120-62;mr120-63;mr120-64;mr120-65;mr120-68;mr120-69;mr120-70;mr120-71;mr120-72;mr120-73;mr120-74;mr120-75;mr120-76;mr120-77;mr120-78;mr120-79;mr120-80;mr120-81 | sh 149/645 · ps1 pwsh 7 149/672 · PS 5.1 149/672 |
| m-csub | `$(` 표지 검사를 지움 | broken | mr119-00;mr119-48;mr119-106 | sh 3/645 · ps1 pwsh 7 3/672 · PS 5.1 3/672 |
| m-btick | 백틱 표지 검사를 지움 | broken | mr119-02;mr119-37;mr120-14;mr120-41;mr120-44;mr120-50 | sh 6/645 · ps1 pwsh 7 6/672 · PS 5.1 6/672 |
| m-pbrace | `${` 표지 검사를 지움 | broken | — | sh 0/645 · ps1 pwsh 7 0/672 · PS 5.1 0/672 |
| m-arith | `$[` 표지 검사를 지움 | broken | mr119-06 | sh 1/645 · ps1 pwsh 7 1/672 · PS 5.1 1/672 |
| m-ansi | `$'` 표지 검사를 지움 | broken | mr119-08 | sh 1/645 · ps1 pwsh 7 1/672 · PS 5.1 1/672 |
| m-hd | `<<` 표지 검사를 지움 | broken | mr119-10 | sh 1/645 · ps1 pwsh 7 1/672 · PS 5.1 1/672 |
| m-psblk | `<#` 표지 검사를 지움 | broken | — | sh 0/645 · ps1 pwsh 7 0/672 · PS 5.1 0/672 |
| m-pshs-sq | `@'` 표지 검사를 지움 | broken | mr120-24 | sh 1/645 · ps1 pwsh 7 1/672 · PS 5.1 1/672 |
| m-pshs-dq | `@"` 표지 검사를 지움 | broken | mr120-25 | sh 1/645 · ps1 pwsh 7 1/672 · PS 5.1 1/672 |
| m-cont | 줄 잇기 표지 검사를 지움 | broken | mr117-75;mr119-18 | sh 2/645 · ps1 pwsh 7 2/672 · PS 5.1 2/672 |
| m-glued | 낱말에 붙은 `<` `>` 표지 검사를 지움 | broken | mr117-90;mr117-91;mr117-92;mr117-93;mr119-20;mr119-39 | sh 6/645 · ps1 pwsh 7 6/672 · PS 5.1 6/672 |
| m-paren | 따옴표 밖 괄호 표지를 지움(빠른 길 검사와 추적기 둘 다) | broken | mr119-22 | sh 1/645 · ps1 pwsh 7 1/672 · PS 5.1 1/672 |
| m-rsv | 홀로 선 예약어 표지를 지움(빠른 길 검사와 추적기 둘 다) | broken | mr119-24 | sh 1/645 · ps1 pwsh 7 1/672 · PS 5.1 1/672 |
| m-unbal | 닫히지 않은 따옴표 표지를 지움 | broken | mr119-26 | sh 1/645 · ps1 pwsh 7 1/672 · PS 5.1 1/672 |
| rd-cont | 줄 잇기를 이은 읽기를 지움(잇지 않은 읽기만 남김) | broken | mr119-50;mr120-64 | sh 2/645 · ps1 pwsh 7 2/672 · PS 5.1 2/672 |
| rd-btj | 백틱에서 이은 읽기를 지움(가른 읽기만 남김) | broken | mr119-124;mr119-125 | sh 2/645 · ps1 pwsh 7 2/672 · PS 5.1 2/672 |
| ex-tag-last | 읽기 예외 「명령 맨 끝의 `tag`」를 지움 | broken | mr119-32;mr119-75;mr119-76;mr119-122;mr120-46 | sh 5/645 · ps1 pwsh 7 5/672 · PS 5.1 5/672 |
| ex-tag-tail | 맨 끝 `tag` 예외의 꼬리 검사(재작업 2)를 지움 | broken | mr119-69;mr119-70;mr119-71;mr119-72;mr119-73;mr119-74;mr119-107;mr119-108;mr119-109;mr119-110;mr119-111;mr119-112 | sh 12/645 · ps1 pwsh 7 12/672 · PS 5.1 12/672 |
| m-brace | 표지 `{` `}`(재작업 2)를 지움 | broken | mr119-77;mr119-78;mr119-79;mr119-92;mr119-93;mr119-94;mr119-95;mr119-96;mr119-97;mr119-98 | sh 10/645 · ps1 pwsh 7 10/672 · PS 5.1 10/672 |
| m-emptyq | 표지 빈 `''` · `""`(재작업 2)를 지움 | broken | mr119-81;mr119-82 | sh 2/645 · ps1 pwsh 7 2/672 · PS 5.1 2/672 |
| m-dqsq | 표지 `'…'` 안의 `"`(재작업 2)를 지움 | broken | mr119-84 | sh 1/645 · ps1 pwsh 7 1/672 · PS 5.1 1/672 |
| ex-stash | 읽기 예외 「`stash list` · `show` · `create`」를 지움 | broken | mr117-33;mr119-33;mr119-119;mr119-120;mr120-26;mr120-45;mr120-66;mr120-82 | sh 8/645 · ps1 pwsh 7 8/672 · PS 5.1 8/672 |
| m-hashglue | 낱말에 붙은 `#` 표지 검사를 지움(재작업 1) | broken | mr119-54 | sh 1/645 · ps1 pwsh 7 1/672 · PS 5.1 1/672 |
| m-stopparse | `--%` 표지 검사를 지움(재작업 1) | broken | mr119-59 | sh 1/645 · ps1 pwsh 7 1/672 · PS 5.1 1/672 |
| rd-cr | CR을 모두 지운 읽기를 지움(CR에서 가른 읽기만 남김 · 재작업 1) | broken | mr119-61;mr119-62 | sh 2/645 · ps1 pwsh 7 2/672 · PS 5.1 2/672 |
| rd-curly | 둥근 따옴표 U+2018 ~ U+201E를 지우지 않고 가름(재작업 1) | broken | mr119-64 | sh 1/645 · ps1 pwsh 7 1/672 · PS 5.1 1/672 |
| ex-tag-value | `tag` 읽기 예외의 「값 없는 옵션 · `--이름=값`만 지남」 조건을 지움(재작업 1) | broken | mr119-66;mr119-67 | sh 2/645 · ps1 pwsh 7 2/672 · PS 5.1 2/672 |
| ex-tag-dirty | 예외가 읽는 낱말의 더러움 검사 전체(재작업 2의 둥근 따옴표 · ASCII 밖 글자와 재작업 3의 깨끗한 낱말 — sh `TD` · `SF`, ps1 `Test-BagDirty`)를 지움 — 목록 옵션 예외 · stash 예외에서 | broken | mr119-86;mr119-87;mr119-88;mr119-89;mr119-92;mr119-93;mr119-94;mr119-95;mr119-96;mr119-97;mr119-98;mr119-99;mr119-100;mr119-101;mr119-102;mr119-103;mr119-104;mr119-105;mr119-106;mr119-113 | sh 20/645 · ps1 pwsh 7 20/672 · PS 5.1 20/672 |
| ex-tag-lo | 읽기 예외 「목록 옵션이 든 `tag`」를 지움 | broken | mr119-31;mr119-68;mr119-90;mr119-91;mr119-118;mr119-121;mr120-27;mr120-67;mr120-83;이전 케이스 `git tag -l {>x}` | sh 10/645 · ps1 pwsh 7 10/672 · PS 5.1 10/672 |
| rw3-gap | 예외 낱말의 앞 구분자 · 지운 글자 표지(재작업 3 — sh `pv` 2 · ps1 사이 글자 검사)를 지움 | broken | mr119-92;mr119-93;mr119-94;mr119-95;mr119-96;mr119-99;mr119-100;mr119-101;mr119-102;mr119-103;mr119-106 | sh 11/645 · ps1 pwsh 7 11/672 · PS 5.1 11/672 |
| rw3-wdirty | 예외 낱말 안의 지운 따옴표 · 역슬래시 · 백틱과 글자 집합 검사(재작업 3 — sh `td` · `SF` · ps1 `bagSafeRe`)를 지움 | broken | mr119-97;mr119-98;mr119-104;mr119-105;mr119-113 | sh 5/645 · ps1 pwsh 7 5/672 · PS 5.1 5/672 |
| rw3-wword | 쓰기 낱말 자신의 깨끗함 검사(재작업 3)를 지움 | broken | — | sh 0/645 · ps1 pwsh 7 0/672 · PS 5.1 0/672 |
| rw3-tail-redir | 맨 끝 `tag`의 끝 글자에 `<` `>` · `&>`를 되돌림(재작업 3 이전) | broken | — | sh 0/645 · ps1 pwsh 7 0/672 · PS 5.1 0/672 |
| rw3-tail-bt | 맨 끝 `tag`의 끝 글자에 백틱을 되돌림(재작업 3 이전 · ps1은 꼬리 시작도 홀로 선 백틱 뒤로) | broken | mr119-107;mr119-108;mr119-109;mr119-110 | sh 4/645 · ps1 pwsh 7 3/672 · PS 5.1 3/672 |
| rw3-bt-eos | 명령의 마지막 글자인 백틱을 끝으로 보는 규칙(재작업 3)을 지움 | adversarial | mr119-76;mr119-122 | sh 2/645 · ps1 pwsh 7 2/672 · PS 5.1 2/672 |
| m-var | 변수 · 매개변수 표지(재작업 3)를 지움 | broken | mr119-114;mr119-115;mr119-116;mr119-117;mr120-00;mr120-02;mr120-12;mr120-15;mr120-17;mr120-18;mr120-19;mr120-20;mr120-22;mr120-64;mr120-65 | sh 15/645 · ps1 pwsh 7 15/672 · PS 5.1 15/672 |
| adv-nomark | 표지 검사를 건너뛰어 후보면 늘 막게 바꿈(신뢰 집합을 비운 꼴) | adversarial | mr117-29;mr117-35;mr117-49;mr117-50;mr117-51;mr117-52;mr117-55;mr117-56;mr117-70;mr117-71;mr117-72;mr117-113;mr117-114;mr117-130;mr117-131;mr117-132;mr117-133;mr118-165;mr119-28;mr119-29;mr119-30;mr119-58;이전 케이스 `git cat-file commit HEAD`;이전 케이스 `git tag > /tmp/t.txt`;이전 케이스 `git tag 2>/dev/null` | sh 23/645 · ps1 pwsh 7 25/672 · PS 5.1 25/672 |
| adv-even-join | 짝수 개 역슬래시 뒤의 줄바꿈도 줄 잇기로 이음 | adversarial | mr119-52 | sh 1/645 · ps1 pwsh 7 1/672 · PS 5.1 1/672 |
| adv-tag-any | `tag`의 두 읽기 예외(맨 끝 · 목록 옵션)를 함께 지움 | adversarial | mr119-31;mr119-32;mr119-68;mr119-75;mr119-76;mr119-90;mr119-91;mr119-118;mr119-121;mr119-122;mr120-27;mr120-46;mr120-67;mr120-83;이전 케이스 `git tag -l {>x}` | sh 15/645 · ps1 pwsh 7 15/672 · PS 5.1 15/672 |
| n-dd | 변수 표지 대괄호에서 `$` `^`를 뺌(M120 이전 꼴) | broken | mr120-00;mr120-02;mr120-22 | sh 3/645 · ps1 pwsh 7 3/672 · PS 5.1 3/672 |
| n-dd-d | 변수 표지 대괄호에서 `$`만 뺌 | broken | mr120-00 | sh 1/645 · ps1 pwsh 7 1/672 · PS 5.1 1/672 |
| n-dd-c | 변수 표지 대괄호에서 `^`만 뺌 | broken | mr120-02;mr120-22 | sh 2/645 · ps1 pwsh 7 2/672 · PS 5.1 2/672 |
| n-na | 표지 `$` 뒤 ASCII 밖 글자(`NA`)를 지움 | broken | mr120-06 | sh 1/645 · ps1 pwsh 7 1/672 · PS 5.1 1/672 |
| n-at | 표지 낱말 머리의 `@`(`AT` · 스플랫)를 지움 | broken | mr120-04 | sh 1/645 · ps1 pwsh 7 1/672 · PS 5.1 1/672 |
| n-cm | 표지 공백 · 연산자 · 줄 끝에 닿은 쉼표(`CM`)를 지움 | broken | mr120-08;mr120-11 | sh 2/645 · ps1 pwsh 7 2/672 · PS 5.1 2/672 |
| dl-off | 지운 읽기 두 규칙을 모두 돌지 않음 | broken | mr120-08;mr120-12;mr120-13;mr120-14;mr120-15;mr120-16;mr120-17;mr120-18;mr120-19;mr120-20;mr120-21;mr120-22;mr120-23;mr120-29;mr120-34;mr120-35;mr120-36;mr120-37;mr120-38;mr120-39;mr120-40;mr120-41;mr120-42;mr120-43;mr120-44;mr120-48;mr120-49;mr120-50;mr120-51;mr120-52;mr120-53;mr120-54;mr120-55;mr120-56;mr120-57;mr120-58;mr120-59;mr120-60;mr120-61;mr120-62;mr120-63;mr120-64;mr120-65;mr120-68;mr120-69;mr120-70;mr120-71;mr120-72;mr120-73;mr120-74;mr120-75;mr120-76;mr120-77;mr120-78;mr120-79;mr120-80;mr120-81 | sh 57/645 · ps1 pwsh 7 57/672 · PS 5.1 57/672 |
| dl-bash | 지운 읽기 bash 규칙만 돌지 않음 | broken | mr120-14;mr120-17;mr120-23;mr120-41;mr120-44;mr120-50;mr120-63;mr120-72;mr120-73;mr120-74 | sh 10/645 · ps1 pwsh 7 10/672 · PS 5.1 10/672 |
| dl-ps | 지운 읽기 PowerShell 규칙만 돌지 않음 | broken | mr120-08;mr120-20;mr120-22;mr120-77;mr120-78;mr120-80;mr120-81 | sh 7/645 · ps1 pwsh 7 7/672 · PS 5.1 7/672 |
| dl-btick | bash 규칙에서 백틱 쌍 패턴(`DT` · `bagDelTick`)을 돌지 않음 | broken | — | sh 0/645 · ps1 pwsh 7 0/672 · PS 5.1 0/672 |
| dl-pos | bash 규칙에서 `$` 뒤 숫자 · 특수 매개변수 지우기를 뺌 | broken | mr120-17 | sh 1/645 · ps1 pwsh 7 1/672 · PS 5.1 1/672 |
| dl-var | bash 규칙에서 `$이름` 지우기를 뺌 | broken | mr120-23 | sh 1/645 · ps1 pwsh 7 1/672 · PS 5.1 1/672 |
| dl-pscaret | PowerShell 규칙에서 `$$` `$^` `$?` 지우기를 뺌 | broken | mr120-22 | sh 1/645 · ps1 pwsh 7 1/672 · PS 5.1 1/672 |
| dl-psvar | PowerShell 규칙에서 `$` 뒤 이름 글자 줄 지우기를 뺌 | broken | mr120-20;mr120-80;mr120-81 | sh 3/645 · ps1 pwsh 7 3/672 · PS 5.1 3/672 |
| dl-comma | PowerShell 규칙에서 쉼표 지우기를 뺌 | broken | mr120-08 | sh 1/645 · ps1 pwsh 7 1/672 · PS 5.1 1/672 |
| dl-nomark | 구성을 자리표 없이 곧바로 지움(M120 impl 중간 사본의 꼴 — 지운 자리에서 글자가 붙음) | broken | mr120-30;mr120-80;mr120-81 | sh 3/645 · ps1 pwsh 7 3/672 · PS 5.1 3/672 |
| dl-prestrip-dollar | sh 사본 지운 읽기 거름에서 `$` 떼기를 뺌(재작업 1 이전 꼴 — 리뷰 라운드 0 차단 1) | broken | mr120-34;mr120-35;mr120-36 | sh 3/645 · ps1 pwsh 7 0/672 · PS 5.1 0/672 |
| dt-escape | 백틱 쌍 패턴이 쌍 안의 역슬래시 이스케이프를 건너지 않음(재작업 1 이전 꼴) | broken | mr120-44 | sh 1/645 · ps1 pwsh 7 1/672 · PS 5.1 1/672 |
| gr-off | 걸친 읽기를 돌지 않음(재작업 1 이전 꼴 — 리뷰 라운드 0 차단 2) | broken | mr120-29;mr120-37;mr120-38;mr120-39;mr120-40;mr120-41;mr120-42;mr120-43;mr120-51;mr120-52;mr120-53;mr120-54;mr120-55;mr120-56;mr120-57;mr120-58;mr120-59;mr120-60;mr120-61;mr120-62;mr120-63;mr120-70;mr120-74;mr120-76;mr120-77;mr120-78;mr120-79;mr120-80;mr120-81 | sh 29/645 · ps1 pwsh 7 29/672 · PS 5.1 29/672 |
| gr-fallback | 걸친 읽기에서 치환 밖의 짝 없는 `)`가 `$( )` 자리표부터 지우는 대체 시작을 뺌 | broken | mr120-43;mr120-56 | sh 2/645 · ps1 pwsh 7 2/672 · PS 5.1 2/672 |
| gr-submark | `$( )`의 자리표를 다른 구성과 같은 U+0001로 둠(대체 시작이 아무 자리표에서나 섬) | broken | mr120-43;mr120-56;mr120-65 | sh 2/645 · ps1 pwsh 7 3/672 · PS 5.1 3/672 |
| sp-depth | 걸친 읽기가 `$( )` 안의 `(`을 쌓지 않음(안쪽 괄호의 `)`가 걸침을 닫음 · 재작업 2) | broken | mr120-58;mr120-59;mr120-66;mr120-67 | sh 4/645 · ps1 pwsh 7 4/672 · PS 5.1 4/672 |
| sp-squote | 걸친 읽기가 작은따옴표 문맥을 따르지 않음(재작업 2) | broken | mr120-61;mr120-70;mr120-84 | sh 3/645 · ps1 pwsh 7 3/672 · PS 5.1 3/672 |
| sp-dquote | 걸친 읽기가 큰따옴표 문맥을 따르지 않음(재작업 2) | broken | mr120-60;mr120-66;mr120-67 | sh 3/645 · ps1 pwsh 7 3/672 · PS 5.1 3/672 |
| sp-first | 걸친 읽기가 첫 걸침 하나만 지우고 멈춤(재작업 2 — 리뷰 라운드 1 차단 1의 꼴 하나) | broken | mr120-53 | sh 1/645 · ps1 pwsh 7 1/672 · PS 5.1 1/672 |
| sp-x | 걸친 읽기의 둘째 읽기(일찍 닫힌 걸침의 머리부터 짝 없는 `)`까지 · sh `GR 2` · ps1 `$x`)를 돌지 않음(재작업 2) | broken | mr120-58 | sh 1/645 · ps1 pwsh 7 1/672 · PS 5.1 1/672 |
| cn-reading | sh 사본이 지운 읽기마다 줄 잇기를 다시 보지 않고 원래 명령의 값(`cn`)을 씀(재작업 2 이전 꼴 — 리뷰 라운드 1 권장 2) | broken | mr120-64 | sh 1/645 · ps1 pwsh 7 0/672 · PS 5.1 0/672 |
| d2-seed | sh 사본이 명령에 원래 든 U+0002로 `D2`를 세우지 않음(재작업 2 이전 꼴 — 리뷰 라운드 1 사소 3) | broken | mr120-65 | sh 1/645 · ps1 pwsh 7 0/672 · PS 5.1 0/672 |
| dl-subst | 두 규칙의 `$( )` 패턴(`DS` · `bagDelSub`)을 빈 `$()`만 지우게 좁힘(재작업 3에서 바뀐 패턴 줄을 다시 겨눔) | broken | — | sh 0/645 · ps1 pwsh 7 0/672 · PS 5.1 0/672 |
| dl-brace | 두 규칙에서 `${…}` 지우기를 뺌(재작업 3에서 바뀐 bash 규칙 갈래를 다시 겨눔) | broken | — | sh 0/645 · ps1 pwsh 7 0/672 · PS 5.1 0/672 |
| sp-comment | 걸친 읽기가 `#` 주석을 건너지 않음(재작업 2 · 재작업 3에서 바뀐 줄을 다시 겨눔) | broken | mr120-62;mr120-76;mr120-77;mr120-78;mr120-79;mr120-80;mr120-81 | sh 7/645 · ps1 pwsh 7 7/672 · PS 5.1 7/672 |
| sp-escape | 걸친 읽기가 이스케이프 글자 다음 글자를 건너지 않음(재작업 2 · 재작업 3에서 바뀐 줄을 다시 겨눔) | broken | mr120-63;mr120-74;mr120-84 | sh 3/645 · ps1 pwsh 7 3/672 · PS 5.1 3/672 |
| gr-closer | 걸친 읽기의 `$( )`가 짝 맞는 `)`에서 닫히지 않아 늘 명령 끝까지 지움(재작업 3에서 바뀐 줄을 다시 겨눔) | broken | mr120-29;mr120-37;mr120-38;mr120-39;mr120-40;mr120-42;mr120-51;mr120-52;mr120-53;mr120-54;mr120-55;mr120-57;mr120-58;mr120-59;mr120-60;mr120-61;mr120-62;mr120-63;mr120-66;mr120-70;mr120-76;mr120-77;mr120-78;mr120-79;mr120-80;mr120-81 | sh 26/645 · ps1 pwsh 7 26/672 · PS 5.1 26/672 |
| ds-quote | `$( )` 패턴(`DS` · `bagDelSub`)이 따옴표를 보지 않음(재작업 3 이전 꼴 — 리뷰 라운드 2 차단 1) | broken | mr120-68;mr120-69;mr120-70;mr120-71;mr120-75;mr120-82;mr120-83 | sh 7/645 · ps1 pwsh 7 7/672 · PS 5.1 7/672 |
| db-quote | bash 규칙의 `${…}` 갈래가 따옴표 · 이스케이프를 보지 않음(재작업 3 이전 꼴 — 리뷰 라운드 2 차단 1의 `${…}` 꼴) | broken | mr120-72;mr120-73;mr120-74 | sh 3/645 · ps1 pwsh 7 3/672 · PS 5.1 3/672 |
| hd-bash | 걸친 읽기의 bash 규칙 주석 머리에서 `)` `<` `>`를 뺌(재작업 3 이전 꼴 — 리뷰 라운드 2 차단 2) | broken | — | sh 0/645 · ps1 pwsh 7 0/672 · PS 5.1 0/672 |
| hd-ps | 걸친 읽기의 PowerShell 규칙 주석 머리에서 `)` `}` · 닫는 따옴표 · VT · FF · CR · `$( )` 자리표를 뺌(재작업 3 이전 꼴 — 리뷰 라운드 2 차단 2) | broken | mr120-77;mr120-78 | sh 2/645 · ps1 pwsh 7 2/672 · PS 5.1 2/672 |
| hd-member | 걸친 읽기의 PowerShell 규칙이 변수 · `$( )` · `)` · 따옴표 뒤의 멤버 · 인덱스 뒤 `#`를 주석 머리로 보지 않음(sh `spmb` · ps1 `bagSpanMb`) | broken | mr120-80;mr120-81 | sh 2/645 · ps1 pwsh 7 2/672 · PS 5.1 2/672 |
| hd-nh | 걸친 읽기가 이스케이프한 글자 · bash 규칙의 치환을 닫는 `)` · PowerShell `${ }`의 `}` 뒤 `#`도 주석 머리로 봄(sh `nh` · ps1 `$nh`) | broken | mr120-84 | sh 1/645 · ps1 pwsh 7 1/672 · PS 5.1 1/672 |

<!-- reversal-table:end -->

**「본 검사」 목록** — 이 사이클이 새로 세운 85케이스 가운데 자기 하나만 붉는 행을 가진 열다섯입니다(표지 넷과 다섯 꼴의 막음 쪽 `00` · `04` · `06` · `08`, 지우기 갈래마다의 `17` · `22` · `23`, M119 행 둘을 되살린 `24` · `25`, 재작업 1의 `44`(`dt-escape`), 재작업 2의 `53`(`sp-first`) · `58`(`sp-x`) · `64`(`cn-reading`) · `65`(`d2-seed`), 재작업 3의 `84`(`hd-nh` — 통과 쪽 음성 통제)). 재작업 2 목록의 `20` · `61` · `62` · `63`은 빠졌습니다 — 재작업 3의 케이스가 같은 행에서 함께 붉기 때문입니다(`dl-psvar`는 `20` · `80` · `81`, `sp-squote`는 `61` · `70` · `84`, `sp-comment`는 `62` · `76` ~ `81`, `sp-escape`는 `63` · `74` · `84`). 네 행 모두 여전히 붉고, 함께 붉는 케이스가 같은 자리를 묻습니다. 재작업 1 목록의 `43` · `48` · `49` · `50`은 빠졌습니다 — 아래 둘째 · 셋째 항목이 까닭입니다. 나머지는 이렇습니다.
- **통과 쪽 음성 통제**(`mr120-01` · `03` · `05` · `07` · `10` · `26` ~ `28` · `30` ~ `33` · `45` ~ `47` · `66` · `67`) — 표지가 있어도 쓰기 낱말이 없거나, 지운 명령에서도 읽기 예외에 드는 꼴이 통과하는지를 자기 의미로 묻습니다. `26` · `27` · `45` · `46`은 읽기 예외를 깬 행(`ex-stash` · `ex-tag-lo` · `ex-tag-last` · `adv-tag-any`)에서 붉고, `30`은 자리표를 뺀 `dl-nomark`에서 혼자 붉습니다. `66` · `67`은 읽기 예외를 깬 행과, 걸친 읽기가 뒤의 `"a)"`까지 걸침을 늘리는 행(`gr-closer` · `sp-depth` · `sp-dquote`)에서 붉습니다 — 재작업 1 사본이 막던 자리입니다. `47`(걸친 읽기가 지운 뒤에도 쓰기 낱말이 없는 읽기)은 어느 행에서도 붉지 않습니다 — 걸친 읽기를 넓히는 편집이 아니면 깨지지 않는 자리입니다.
- **표지나 지우기를 다른 케이스와 나누는 막음**(`mr120-02` · `09` · `11` ~ `16` · `18` ~ `21` · `29` · `34` ~ `43` · `48` ~ `52` · `54` ~ `57` · `59` ~ `63` · `68` ~ `81`) — 같은 표지 검사 한 줄이나 같은 지우기 하나를 다른 케이스와 함께 씁니다. 그 한 줄을 깨면 함께 붉습니다.
  - `02`(`$^`)는 `22`(`git push$^`)와 같은 대괄호 글자를 씁니다(`n-dd-c` — `00`의 `$`는 `n-dd-d`에서 혼자 붉습니다).
  - `09`는 원래 읽기가 막는 꼴이라 어느 행에서도 붉지 않습니다(`-C`의 값 `.,` 뒤 `push` — 표지와 무관하게 막히는지를 보는 확인입니다).
  - `11`은 쉼표 과잉을 고정하는 케이스이고 `08`과 쉼표 표지를 씁니다.
  - `12` · `15` · `18` · `19`는 `$이름` 지우기를 bash · PowerShell 두 규칙이 함께 들고, 변수 표지도 같이 씁니다. 한 규칙만 깬 `dl-var` · `dl-psvar`에서는 다른 규칙이 막습니다. 두 규칙을 함께 깬 `dl-off`에서는 함께 붉습니다.
  - `13` · `16` · `21` · `48` · `49`(`$( )` · `${…}` 지우기)와 `14` · `50`(백틱 지우기)은 걸친 읽기도 막습니다. 재작업 1에서는 `48` ~ `50`(뒤에 같은 구성이 하나 더 선 꼴)이 `dl-subst` · `dl-brace` · `dl-btick`에서 각자 혼자 붉었습니다 — 그때의 걸친 읽기는 두 구성 사이를 함께 지워 쓰기 낱말을 잃었기 때문입니다. 재작업 2의 걸친 읽기는 구성마다 짝 맞는 닫는 글자에서 걸침을 닫으므로, 세 지우기를 깨도 같은 꼴을 대신 막습니다(아래 「단독으로 붉지 않는 행」).
  - `34` ~ `36`은 sh 사본 거름의 `$` 떼기를 함께 씁니다(`dl-prestrip-dollar` — ps1 사본은 거름이 처음부터 `$`를 떼므로 그 행의 ps1 사본은 바꾼 자리가 없어 기준선과 같습니다).
  - `29` · `37` ~ `42` · `51` · `52` · `54` · `55` · `57` · `59` · `60`은 걸친 읽기와 짝 맞는 닫는 글자 찾기를 함께 씁니다(`gr-off` · `gr-closer`). `59`는 `sp-depth`를 `58`과, `60`은 `sp-dquote`를 `66` · `67`과 함께 씁니다.
  - `43`과 `56`은 짝 없는 `)`의 대체 시작을 함께 씁니다(`gr-fallback` · `gr-submark` — 재작업 1에서는 `43` 혼자였고, 재작업 2가 `56`을 더했습니다).
  - 재작업 3의 `68` ~ `71` · `75`는 `$( )` 패턴의 따옴표 건너기를(`ds-quote` — 통과 쪽 `82` · `83`과 함께), `72` ~ `74`는 `${…}` 갈래의 따옴표 · 이스케이프 건너기를(`db-quote`) 함께 씁니다. `77` · `78`은 닫는 따옴표 머리를(`hd-ps`), `80` · `81`은 멤버 · 인덱스 머리를(`hd-member`) 함께 씁니다. `76` · `79`는 두 규칙이 함께 막습니다 — `76`(`(true)#`)은 bash 규칙의 `)` 머리를 PowerShell 규칙의 `)` 머리가, `79`(`@(1)#`)는 PowerShell 규칙의 `)` 머리를 bash 규칙의 `)` 머리가 대신합니다(아래 「단독으로 붉지 않는 행」의 `hd-bash`).
- 이 케이스들의 쓰기 판정은 각 행이 위 표처럼 묻고, `bag-off`와 `dl-off`가 전체를 묻습니다. 단독 행을 갖게 하려면 케이스마다 그 케이스만 쓰는 판정 자리를 새로 만들어야 하는데, 판정 규칙에 더하는 것이 없어 만들지 않았습니다.

**단독으로 붉지 않는 행**(세 요소)
- **`m-pbrace` · `m-psblk`** — M119와 같은 까닭으로 0입니다(`${`는 `{` 표지를, `<#`는 붙은 `#` 표지를 늘 함께 세웁니다 · M119 impl 보고서의 같은 항).
- **`rw3-wword` · `rw3-tail-redir`** — M119와 같은 까닭으로 0입니다(M119 impl 보고서의 같은 항). 이 사이클은 두 검사를 건드리지 않았습니다.
- **`dl-subst` · `dl-brace` · `dl-btick`**(재작업 2부터 0) — 시도한 것: 697케이스 전부(재작업 1에서 이 세 행을 혼자 붉히던 `48` ~ `50` 포함)를 세 경로에 먹였습니다(재작업 3에서 `dl-subst` · `dl-brace`는 바뀐 패턴을 다시 겨눴고 여전히 0입니다). 구조: 세 지우기가 지우는 구성(`$(` · `${` · 백틱으로 여는 구성)은 지우지 않으면 지운 명령에 여는 글자로 남아 `UR`을 세웁니다. 그러면 걸친 읽기가 그 여는 글자부터 짝 맞는 닫는 글자까지를 지웁니다. 세 패턴이 지우는 범위(`[^()]*` · `[^}]*` · 이스케이프를 건너는 백틱 쌍)는 짝 맞는 범위와 같습니다. 그래서 쓰기 꼴에서는 그 행이 깬 지우기를 걸친 읽기가 대신합니다. 재작업 3에서 패턴이 따옴표를 건너게 되어 두 범위가 더 가까워졌습니다(따옴표 안의 닫는 글자에서 닫지 않음 — 걸친 읽기와 같음). 남는 차이: 걸친 읽기는 작은따옴표 안의 `$( )`를 지우지 않습니다(`git pu'$(x)'sh`). 그런 꼴은 bash · PowerShell에서 글자 그대로라 쓰기가 아니고, 지우기만 막는 과잉이라 케이스로 고정하지 않았습니다.
- **`hd-bash`**(재작업 3) — 시도한 것: 697케이스 전부와 bash에서만 주석이 되는 꼴 넷(`(true)#'` · `` echo \' ;(true)#'" `` · `echo \' ;(true)#''` · `a=(1)#'`에 다음 줄 `git pu$( (true) )sh` — scratchpad `m120/rw3/b6g.txt` · `b6-hdb.txt`)을 그 행의 사본에 먹였고, 넷 모두 세 경로에서 막혔습니다. 구조: 이 행은 bash 규칙의 머리에서 `)` `<` `>`를 뺍니다. PowerShell 규칙의 머리에도 `)`가 있고 거기서 빼는 자리는 더 적습니다(bash 규칙은 치환을 닫는 `)` 뒤를 빼지만 PowerShell 규칙은 빼지 않습니다). 두 규칙의 걸친 읽기는 같은 걸침을 지우므로, bash 규칙이 `)` 뒤 `#`를 글자로 읽어도 PowerShell 규칙이 주석으로 읽어 다음 줄의 걸침을 지웁니다. `<` `>` 뒤의 `#`는 bash에서 리다이렉트 대상이 없는 구문 오류라 다음 줄도 돌지 않습니다(`m120/rw3/b5t.txt`). 그래서 쓰기 꼴에서는 이 행이 깬 자리를 다른 규칙이 대신합니다. 남는 차이: PowerShell 규칙이 그 `)` 뒤에서 다른 까닭으로 따옴표 안에 머무는 꼴이면 단독으로 붉을 수 있지만, 위 넷에서는 그런 꼴을 찾지 못했습니다.
- **`m-pshs-sq` · `m-pshs-dq`** — 지금은 각자 단독으로 붉습니다(`mr120-24` · `25`). 그 전에 0이 된 사정은 위 「새 표지가 덮은 M119 행 둘」에 있습니다.
- **M118 행은 다시 재지 않았습니다** — 이 사이클은 낱말 스캐너(M118 행이 깨는 자리)를 고치지 않았고, 자루의 판정은 막는 쪽으로만 바뀌었습니다(31416꼴에서 막음 → 통과 0 · 위 표 T02-1). 그 행들의 마지막 값은 M119 impl 보고서의 표입니다.
- **sh 열과 ps1 열이 다른 행** — `dl-prestrip-dollar`는 sh 열만 3입니다(`mr120-34` ~ `36`). ps1 사본의 거름(`Test-BagRead`)은 처음부터 `$`를 떼어 바꿀 자리가 없습니다 — 리뷰 라운드 0 차단 1이 바로 이 갈림이었습니다. `cn-reading` · `d2-seed`는 sh 사본에만 있는 자리라 ps1 열이 0입니다(ps1 사본은 지운 명령에서 줄 잇기를 다시 보고, U+0002를 늘 지웁니다 — 리뷰 라운드 1 권장 2 · 사소 3이 이 갈림이었습니다). `gr-submark`는 ps1 열에서 `mr120-65`도 붉습니다 — ps1 사본은 명령에 든 U+0002를 자리표 변수(`bagDelSubMark`)로 지우므로 자리표를 U+0001로 바꾸면 그 글자가 남습니다. sh 사본은 U+0002를 글자로 지웁니다. `rw3-tail-bt`(sh 4 · ps1 3)는 M119 표와 같습니다. `rd-cont`의 sh 사본은 재작업 2에서 지운 읽기의 줄 잇기 값(`CN`)도 함께 끄게 고쳤습니다(고치기 전에는 sh 0 · ps1 2였습니다 — 지운 읽기가 줄 잇기를 따로 보게 되어 옛 편집이 닿지 않았습니다).

`adversarial` 행은 M119의 넷(`adv-nomark` · `adv-even-join` · `adv-tag-any` · `rw3-bt-eos`)입니다. 라운드 0의 `adv-arith`(`$( )` 지우기를 `$((…))`까지 넓힘)는 은퇴했습니다 — 재작업 1의 걸친 읽기가 `$((0))`를 일부러 지우므로(과잉을 받아들임 · 위 「재작업 1」) 그 편집이 판정을 바꾸지 않고, 음성 통제였던 `mr120-29`는 막음 케이스가 되었습니다. 걸친 읽기를 더 넓히는 편집(대체 시작을 `}` 앞에서도 찾기)은 `git pu$x{,}sh`를 막는 과잉을 냈지만, 그 꼴은 케이스로 두지 않았습니다(구현 중 탐침 c5로만 쟀습니다). 재작업 2의 `sp-*` 행과 재작업 3의 `ds-quote` · `db-quote` · `hd-*` 행은 모두 `broken`입니다 — 문맥 훑기 · 지우기 패턴 · 주석 머리의 갈래 하나씩을 끄는 편집입니다.

## 미해결·후속 메모

1. **`--push` 꼴(경계)** — 기준의 정답 모형(`push`를 `version`으로 바꿔 돌림)은 `git --push`를 쓰기로 셉니다. 실제로 git은 `--push`를 모르는 옵션으로 거절합니다. 규약 「남는 자리」에 적었습니다. 다음 측정부터는 정답 모형이 쓰기 낱말 앞의 `-`를 따로 다뤄야 합니다.
2. **쉼표 표지의 과잉** — 쉼표와 쓰기 낱말이 한 명령에 든 읽기(`git log --grep "fix, push"`)가 막힙니다. 일상 읽기 53꼴에서는 하나, 730꼴에서는 13입니다. 쉼표가 배열 연산자인 것은 PS 5.1의 따옴표 밖뿐인데, 자루가 따옴표 안팎을 가르지 않아 생깁니다. 줄이려면 따옴표 안의 쉼표를 표지에서 빼야 하는데, 그러려면 따옴표 추적을 표지 검사에 들여야 합니다. 이번에는 막는 쪽으로 남겼습니다.
3. **`rf-164`** — 이 사이클은 집지 않았습니다(M120 메타데이터의 `retro-rows:`는 `rf-163` 하나).
4. **표지 밖 구성의 남은 부류** — T01 표의 146가지는 명세의 인자 모드 절과 탐침에서 찾은 범위입니다. 명세 밖 구성(예: 다른 셸의 확장)이 없다는 증명은 아닙니다.
5. **`rs` 갈래는 하니스가 묻지 않습니다** — gawk의 4096자 넘는 줄만 `split` + `tj`로 지웁니다. 하니스 케이스는 모두 짧은 줄이라 그 갈래를 타지 않습니다. 이번에는 `LG = -1` 사본으로 네 집합(1694꼴)의 판정이 같음을 한 번 쟀습니다. 갈래를 하니스가 묻게 하려면 4096자 넘는 케이스나, 문턱을 바꾸는 손잡이가 있어야 합니다. 다음에 지운 읽기를 고치는 사이클이 이 자리를 다시 봐야 합니다.
6. **걸친 읽기의 과잉과 경계(재작업 1)** — `git pu$((0))sh` · `git pu$(echo ")")sh`는 쓰기가 아닌데 막힙니다(905꼴에서 네 꼴). 걸친 읽기가 걸침을 빈 값으로 보아 지우는데, 두 치환은 bash에서 `0` · `)`를 냅니다(재작업 2의 문맥 훑기도 같습니다 — 따옴표는 따라가지만 치환이 내는 값은 모릅니다). 대체 시작을 `}` 앞에서도 찾는 편집이 `git pu$x{,}sh`를 막는 것은 탐침으로만 쟀고 케이스로 두지 않았습니다. GR 1 안의 `rs` 갈래(gawk 4096자 넘는 줄)도 위 5와 같이 하니스가 묻지 않습니다.
7. **gawk 5.0.0의 `gsub`** — 제곱 시간은 Git Bash의 gawk 5.0.0에서 쟀습니다. 다른 gawk 판(리눅스 배포판의 5.x)은 재지 않았습니다. 갈래는 `PROCINFO`로 gawk 전부를 가르므로, 다른 판에서 `gsub`이 비례라면 긴 줄에서 조금 더 느린 길을 탈 뿐입니다.
8. **걸친 읽기의 문맥 훑기가 다루지 않는 글자(재작업 2)** — bash의 `$'…'` 안 이스케이프 · heredoc 본문 · PowerShell 블록 주석(`<# #>`) · here-string · `case` 패턴 앞의 `(`은 문맥으로 따로 다루지 않습니다. 그런 글자가 풀지 못한 치환 안에서 괄호 짝을 어긋나게 하면 쓰기를 놓칠 수 있습니다. 규약 「남는 자리」에 적었고 격자로 재지는 않았습니다 — 리뷰 라운드 1이 찾은 부류(앞뒤의 다른 괄호 · 중괄호 · 치환)와 탐침 표 R2-1의 꼴만 쟀습니다.
9. **두 사본 모두 막는 과잉 둘(재작업 2)** — `git pu\$x` 줄바꿈 `sh`와 `git pu` U+0002 `sh $x`는 어느 셸에서도 쓰기가 아닌데 막힙니다(`mr120-64` · `65`). 리뷰 라운드 1이 짚은 것은 두 사본의 갈림이었고, 막는 쪽으로 맞췄습니다. 지운 읽기가 이스케이프한 `$`를 지우지 않게 하면 앞의 것은 풀 수 있지만, 지우기 규칙마다 이스케이프를 따라가야 해 이번에는 하지 않았습니다.
10. **지우기 세 갈래가 걸친 읽기에 덮임(재작업 2)** — `dl-subst` · `dl-brace` · `dl-btick` 되돌림이 0입니다(위 「단독으로 붉지 않는 행」). 쓰기 꼴에서는 걸친 읽기가 같은 범위를 지우기 때문입니다. 세 패턴이 구성을 다 지우면 `UR`이 서지 않아 글자마다 훑는 걸친 읽기를 돌지 않습니다. 그 비용을 아끼는 길이라 지우지 않았습니다.
11. **재작업 3의 남는 자리** — ① PowerShell에서 구문 오류인 꼴도 막습니다. `git pu$(: ')' )sh`는 PowerShell에서 ParserError라 돌지 않지만 bash 규칙이 막습니다. 두 규칙 모두 판정하므로 한 셸에서만 쓰기인 꼴도 막는 것이 이 읽기의 꼴입니다. ② `git pu"${x:-'}'}"sh`는 bash에서 큰따옴표 안 `:-`의 작은따옴표를 글자로 읽어 쓰기가 아닌데 막힙니다(scratchpad `m120/rw3/b4t.txt`). `${…}` 갈래가 큰따옴표 안팎을 가르지 않아 생기는 과잉이고, 막는 쪽이라 그대로 두었습니다. ③ 위 8의 다루지 않는 글자(`$'…'` · heredoc 본문 · `<# #>` · here-string · `case` 패턴)는 그대로입니다. 주석 머리는 pwsh 7 · PS 5.1에서 잰 자리(`m120/rw3/heads.ps1` · `heads2.ps1`)와 bash 문법의 메타 글자이고, 그 밖의 토큰 경계(예: PowerShell의 연산자 뒤)는 격자로 재지 않았습니다. ④ `hd-bash` 되돌림이 0입니다(위 「단독으로 붉지 않는 행」). 두 규칙의 `)` 머리가 겹쳐 생기는 일이고, 한 규칙만 깨는 편집은 판정을 바꾸지 않습니다.

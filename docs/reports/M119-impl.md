# M119 완료보고서 (impl)

## 개요

M119(M118 리뷰 라운드 2 재분해 — 모르는 겹은 쓰기로 본다)의 일곱 태스크를 구현했습니다. 가드 두 사본에 **자루 읽기**를 더했습니다 — 겹을 세지 않고 git 낱말 뒤의 쓰기 낱말만 보는 읽기이고, 명령에 신뢰 집합 밖 구성(불확실 표지)이 하나라도 있을 때만 막습니다. M118 리뷰 라운드 2의 차단 셋 · 사소 하나는 모두 `$(` 표지가 든 꼴이라 자루가 막습니다. 원래 읽기 · 낱말 스캐너는 그대로 두었고(두 사본 모두 순수 추가), 격자 · 대조 집합 · 말뭉치를 여섯 환경에서 다시 재 놓침이 늘지 않았음을 확인했습니다.

**재작업 1**(M119 리뷰 라운드 0 판정 불가 — 차단 넷)에서 자루를 고쳤습니다. 네 차단은 모두 신뢰 집합이나 자루의 낱말 규칙이 셸의 실제 읽기와 갈리는 자리였습니다.
- 차단 1: PowerShell은 토큰 바로 뒤의 `#`에서 주석을 엽니다. 낱말에 붙은 `#`을 불확실 표지로 두고, 신뢰하는 `#`을 앞이 명령 머리 · 공백 · 탭 · 줄바꿈 · `;` `&` `|`인 것으로 좁혔습니다.
- 차단 2: PowerShell 멈춤 토큰 `--%`를 불확실 표지로 두었습니다.
- 차단 3: Git Bash bash는 낱말 안의 CR을 지우고, pwsh 7은 낱말 안의 둥근 따옴표를 따옴표로 읽어 잇습니다. 자루가 둥근 따옴표를 지우되 가르지 않게 하고, CR이 든 명령은 CR을 모두 지운 읽기를 함께 하게 했습니다.
- 차단 4: `tag` 읽기 예외는 값을 받지 않는 옵션과 `--이름=값` 낱말만 지나 목록 옵션에 닿을 때로 좁혔습니다(git 2.51.0은 `git tag -m -l v1`로 태그를 만듭니다).

리뷰의 탐침 46꼴과 반증 퍼즈 2844꼴을 대조 집합에 더해, 그 2890꼴에서 여섯 환경 모두 놓침 0을 확인했습니다(그 집합의 생성 축 안의 값입니다 — 리뷰 라운드 1 · 2가 그 밖에서 놓침을 찾았습니다). 격자 · 대조 집합 693꼴 · 말뭉치의 값은 바뀌지 않았습니다 — 26631꼴에서 자루 판정이 바뀐 꼴은 셋이고 모두 스캐너가 이미 막던 쓰기입니다. 케이스는 열다섯을 더했습니다(`mr119-54` ~ `68`). 되돌림은 모든 행을 다시 쟀고, 지연도 다섯 환경에서 다시 쟀습니다. 리뷰의 권장 5 · 6 · 사소 8 · 9를 반영했고, 권장 7(기준 9의 사용자 결정)은 재작업 뒤의 값으로 넘깁니다.

**재작업 2**(M119 리뷰 라운드 1 판정 불가 — 차단 둘)에서 자루를 다시 고쳤습니다.
- 차단 1: 맨 끝 `tag` 읽기 예외가 낱말 규칙이 지우거나 가르는 글자로 된 태그 이름(한글 · `é` · `"{}"` · `"()"` · `"&"` · `'|'` · 둥근 따옴표)에 속았습니다. 예외는 이제 `tag` 낱말과 명령 끝(또는 `;` `&` `|` `)` `<` `>` · 백틱 · 줄바꿈) 사이에 공백 · 탭 · CR만 있을 때만 섭니다 — 따옴표 · `{` `}` `(` · VT · FF · 비-ASCII 글자가 그 사이에 있으면 서지 않습니다. 리뷰가 물은 stash · 목록 옵션 예외도 같은 부류였습니다 — 목록 옵션 예외는 둥근 따옴표나 ASCII 밖 글자가 닿은 낱말에서 `-l`을 보아, 스캐너를 속이는 머리 뒤의 `git tag é-l HEAD` · `git tag ‘-l’ HEAD`(bash는 태그 `é-l` · `‘-l’`을 만든다)를 통과시켰습니다. 그런 낱말은 이제 목록 옵션 줄을 끊고 stash 서브커맨드도 되지 못합니다(케이스 `mr119-86` ~ `91` · 탐침 715꼴은 표 2-R2 아래). 26631꼴과 넓힌 대조 집합 2890꼴에는 이 꼴이 하나도 없었습니다 — 원형을 바꿔도 두 집합의 판정은 하나도 바뀌지 않았습니다.
- 차단 2: 규약의 「불확실 표지는 그 밖 전부를 이름으로 든다」가 코드보다 넓었습니다. 리뷰가 든 넷 가운데 셋을 표지로 옮겼습니다 — `{` `}`(낱말에 붙은 스크립트 블록 `1|%{git push}` · `.{git push}`) · 빈 따옴표 `''` `""`(PS 5.1은 빈 인자를 버린다 — `git '' push`) · `'…'` 안의 `"`(PS 5.1은 인자 안 `"`를 떼어 넘긴다 — `git 'pu"sh'`). 낱말 안에 끼운 치환 `git pu$()sh`와 따옴표 없는 변수 `git $x push`는 규약의 「남는 자리」에 경계로 들었고, 규약 문장을 「이제까지 찾은 구성을 이름으로 든다」로 좁혔습니다.

원형(`m119/bag6.py`) 대비 다섯 환경의 자루 판정 동등성을 26631꼴에서 다시 쟀고(차이 0), 재작업 1 원형 대비 자루가 바뀐 꼴은 26631꼴에서 412꼴 · 넓힌 대조 집합에서 329꼴이며 모두 통과 → 막음입니다. 격자는 바뀌지 않았고 대조 집합 693꼴에서 과잉이 둘 늘었습니다(표 2-R2). 케이스는 스물셋을 더했습니다(`mr119-69` ~ `91`). 되돌림은 모든 행을 다시 쟀고, 지연은 자루가 도는 여섯 꼴을 512KB에서 다시 쟀습니다(표 6-R2). 기준 9의 pwsh 7 지연은 사용자가 2026-12-23에 경계로 남기기로 했습니다.

**재작업 3**(M119 리뷰 라운드 2 판정 불가 — 차단 둘 · 권장 하나)에서 자루를 다시 고쳤습니다. 고치기 전에 예외 자리에 낱말을 만드는 구성 × 셸 셋의 탐침 1895꼴(scratchpad `rw3/gen.py` — 머리 다섯 × 리다이렉트 · 따옴표 · 백틱 · 변수 · 글자 붙임 × 꼬리)을 먼저 돌렸고, 재작업 2 사본은 그 탐침에서 쓰기 94꼴을 놓쳤습니다.
- 차단 1: 읽기 예외가 보는 낱말이 셸 인자와 달랐습니다 — 리다이렉트 대상(`1|%{git stash > list}` · `stash >list`)과 따옴표 안 공백(`--message="a -l"`). 예외는 이제 **깨끗한 낱말**에서만 섭니다. 쓰기 낱말 · stash 하위 낱말 · tag 줄의 낱말마다, 앞 낱말과의 사이에 공백만 있고(둥근 따옴표 · ASCII 밖 글자는 바로 앞에 붙은 것만 허용), 낱말 안에서 지운 따옴표 · 역슬래시 · 백틱이 없고, 글자가 `- A-Z a-z 0-9 . _ / : = + % ^`뿐이어야 합니다.
- 차단 2: 맨 끝 `tag` 예외의 끝 글자에서 백틱과 `<` `>` · `&>`를 뺐습니다. PowerShell의 백틱은 다음 글자를 이스케이프하므로(`` 1|%{git tag `;} ``는 태그 `;`를 만든다) 끝이 아니고, 명령의 마지막 글자인 백틱만 끝으로 봅니다(`` x=`git tag` ``). 이은 읽기만 막는 케이스(`` 1|%{git pu`sh} `` · `` 1|%{git ta`g v1} ``)를 더해 `rd-btj`가 붉습니다.
- 권장 3: 변수 · 매개변수 `$x`를 표지로 옮겼습니다(`git $null push` · `git $env:X push` · PS 5.1의 빈 `"$x"` · bash의 빈 `$x` — 네이티브 인자에서 빠진다). 표지는 스물입니다.

탐침 1895꼴에서 놓침은 94 → 21이고, 남은 21꼴은 모두 쓰기 낱말에 글자가 붙은 꼴(`listé` · `-lé` · `list}` 등)입니다 — 정답 모형이 모르는 서브커맨드 · 옵션을 쓰기로 보는 꼴이고, 실제 git은 거절합니다(리뷰 라운드 2 반증 패스의 기록과 같음 · 표 2-R3). 다섯 환경의 자루 판정은 31416꼴(26631꼴 + 넓힌 대조 집합 2890꼴 + 탐침 1895꼴)에서 서로 같습니다(차이 0 — 처음 잰 ps1 사본은 56꼴에서 갈렸고, 정규식 끝 `$`가 끝 줄바꿈 앞에서도 맞던 것을 `\z`로 고쳐 0이 되었습니다). 격자 · 말뭉치에서 판정이 바뀐 꼴은 모두 통과 → 막음이고(새 과잉 — 격자 292칸 · 말뭉치 124꼴 · 넓힌 대조 집합 24꼴), 막음 → 통과는 가드 판정에서 0입니다(표 2-R3). 케이스는 서른다섯을 더했습니다(`mr119-92` ~ `126`). 되돌림은 모든 행을 다시 쟀고(새 행 일곱), 지연은 자루가 도는 여섯 꼴을 512KB에서 다시 쟀습니다(표 6-R3).

재작업 라운드(rework): 3

## 태스크별 수행 내용

- **M119-T01** — 자루 읽기 · 신뢰 집합 · 불확실 표지를 scratchpad 원형(`m119/bag.py`)으로 정하고, M118 격자 17426칸 · 대조 집합 693꼴 · M117 말뭉치 9691꼴에 먹여 놓침과 과잉을 쟀습니다. 결과는 아래 「T01 — 자루 읽기 · 신뢰 집합」 절의 표입니다.
  - 원형의 첫 판은 줄 잇기를 이은 읽기 하나로만 보아 `# note\` 줄바꿈 `git push`(주석 줄 끝의 `\`는 줄 잇기가 아니다)와 `Set-Location C:\work\` 줄바꿈 `git push`(PowerShell은 `\`를 잇지 않는다)를 놓쳤습니다. 줄 잇기는 이은 읽기와 잇지 않은 읽기를 함께 하도록 고쳤습니다.
  - 이은 읽기가 짝수 개 역슬래시 뒤의 줄바꿈까지 이어 과잉을 냈습니다(`git -C "a b" pu\\` 줄바꿈 `sh`는 두 셸 모두 쓰기가 아니다). 이스케이프되지 않은 역슬래시만 잇도록 고쳤습니다.
  - `tag` 뒤가 옵션뿐이면 읽기로 보는 완화를 시험했으나 버렸습니다. 자루는 따옴표를 보지 않으므로 `git tag --sort="x;y z" v1` · `git tag --sort=x ";" v1`이 놓침이 됩니다. 그래서 `x=$(git tag | head -1)`은 과잉으로 남기고 케이스(`mr119-53`)로 적었습니다.
- **M119-T02** — `hooks/tide-guard.sh`에 `bag_awk`를 더했습니다. 스캐너가 W(쓰기) · P(이미 막음)를 내지 않은 명령에만 돕니다. `$(...)`가 끝 LF를 떼므로 ps1 사본도 `TrimEnd([char]10)`으로 맞췄습니다. 표지 검사가 먼저 돌아 표지가 없으면 낱말을 내지 않습니다. 따옴표 · 역슬래시 · `#`이 없는 명령은 글자마다 도는 추적기 대신 빠른 길(줄마다 괄호 `index` 한 번 · 예약어 정규식 `match` 한 번)로 표지를 묻습니다 — 낱말 배열로 가르던 첫 판은 BusyBox `tag-list` 512KB가 M118의 1.75배였습니다(표 6). 낱말 버퍼는 48글자마다 한 번 다듬어 글자마다의 `substr`을 피합니다. `scan_awk`와 같은 홑따옴표 셸 문자열이라 `'`를 넣지 않았습니다(`\047`). 자루는 스캐너의 특수 글자 앞거름(따옴표 · 역슬래시 · `$` · 백틱 · `#` · `<`)과 무관하게 W · P가 아닌 모든 명령에 돕니다 — 괄호 · 붙은 `>` · 홀로 선 예약어 표지는 그 앞거름의 글자가 아니기 때문입니다(케이스 `mr119-22` · `mr119-24` · `mr119-39`). jq 경로와 폴백은 추출한 명령 하나를 같은 `bag_awk`에 먹입니다.
- **M119-T03** — `hooks/tide-guard.ps1`에 같은 규칙을 `Get-BagToks` · `Test-Bag` · `Test-Bag1` · `Test-BagMark`로 더했습니다(CRLF · BOM · ASCII 주석). sh 사본의 SPEC 주석과 같은 이름 · 같은 차례를 씁니다. ps1에서 `Test-Bag1($T)`의 매개변수가 `$t`와 대소문자만 달라 덮이던 것을 `$bt`로 고쳤습니다. 지연 때문에 세 군데를 고쳤습니다(표 6). ⑴ 표지 추적기가 `Regex.Match(s, pos)`를 루프로 불러 길이의 제곱이 들었습니다 — pwsh 7 `bag-tail` 64KB 60초 · 128KB 234초로, 256KB부터는 훅 시간 한도 600초를 넘어 명령이 지나갔을 것입니다(어림 · 재지 않음). 낱말 하나를 한 일치로 읽는 `NextMatch()`로 바꾸고(주석은 일치 하나로 줄 끝까지), 따옴표 · 역슬래시 · `#`이 없으면 추적기를 건너뛰는 빠른 길을 sh 사본과 같이 두었습니다. ⑵ sh 사본처럼 표지를 먼저 묻고 낱말은 표지가 있을 때만 가릅니다(`tag-list` pwsh 7 512KB 18.6초 → 9.8초). ⑶ `Test-Bag1`의 낱말마다 부르던 두 함수 가운데 비싼 부분을 루프 안에 풀었습니다(512KB 낱말 26만 개에서 6.1초 → 1.9초). 셋 모두 판정을 바꾸지 않습니다 — 26631꼴에서 원형 기대와 같습니다(표 2 아래).
- **M119-T04** — `tests/multi-repo/run.sh` · `run.ps1`에 54케이스(`mr119-00` ~ `mr119-53`)를 같은 이름 · 같은 기대로 더하고 README `cases:`를 539로 고쳤습니다. 기존 케이스 일곱의 기대를 바꿨습니다(아래 「기대를 바꾼 케이스」). 되돌림은 M119 갈래 20행 · 과잉을 키우는 3행 · M118 되돌림 53행을 새 사본 위에서 다시 쟀습니다.
- **M119-T05** — 격자 · 대조 집합을 여섯 환경, 말뭉치를 두 환경, 일상 읽기를 두 사본, 지연을 다섯 환경에서 쟀습니다. `tests/guard-latency/measure.sh`에 자루가 끝까지 읽는 꼴 둘(`bag-tail` · `bag-four`)을 더했습니다(열네 꼴 — CI macOS 칸 수 단언 56).
- **M119-T06** — 규약 "tide-guard hook" 절에 「자루 읽기(M119)」 문단을 더하고, 경계 ⑸ · 「놓치는 꼴은 찾지 못했다」 문장 · 서브커맨드 자리 치환 · PowerShell 머리 꼴 · 함수 정의 꼴의 서술을 자루 읽기 뒤의 사실로 고쳤습니다. `docs/project-context.md` 가드 요약에 한 문장을 더했습니다.
- **M119-T07** — 재서술 자리를 조사했고(아래 「T07 재서술 자리」), 보고서를 쓴 뒤 하니스를 다시 돌렸습니다.
- **재작업 1** — 리뷰 라운드 0의 차단 넷을 두 사본에서 같은 규칙으로 고쳤습니다(T02 · T03의 자리 — sh `bag_awk`의 `mark()` · `toks()` · `bag1()` · END, ps1 `Get-BagToks` · `Test-Bag` · `Test-Bag1` · `Test-BagMark`, 두 사본의 SPEC 주석). 원형도 같은 규칙으로 고쳐 `m119/bag4.py`로 두었습니다.
  - 새 음성 통제 둘이 첫 판에서 붉었습니다. `git log -1 # x; git push`는 원래 읽기가 `; git push` 세그먼트를 쓰기로 보고, `x=$(git tag --sort=-v:refname -f -l)`은 원래 읽기가 `tag -f`를 쓰기로 봅니다 — 자루와 무관한 앞 읽기의 판정이라, 묻는 것이 자루뿐인 꼴(`git log -1 # then push` · `x=$(git tag -i --sort=-v:refname -l)`)로 바꿨습니다.
  - 리뷰 드라이버(`m119rv/t.py`)의 쓰기 판정이 `tag -m -l v1`을 읽기로 보던 것을 값 받는 옵션을 건너뛰게 고쳐(`m119rv/tlib.py`) 탐침 정답을 다시 쟀습니다.
  - 지연 꼴 수의 출처 서술(사소 8)을 `tests/guard-latency/README.md` · `.github/workflows/tests.yml` 두 곳에서 고쳤습니다(M115 여섯 · M117 둘 · M118 넷 · M119 둘).
- **재작업 2** — 리뷰 라운드 1의 차단 둘을 두 사본에서 같은 규칙으로 고쳤습니다(sh `bag_awk`의 `mark()` · `toks()` · `emit()` · `bag1()`, ps1 `Get-BagToks` · `Test-Bag1` · `Test-BagMark` · 새 `$script:bagTailRe`, 두 사본의 SPEC 주석). 원형은 `m119/bag5.py`(차단 둘) · `bag6.py`(목록 옵션 · stash 예외의 같은 부류)입니다.
  - sh 사본은 낱말을 가르는 동안 꼬리 상태 둘(`tx` — 마지막 낱말 뒤에 더러운 글자가 섰다 · `te` — 끝 구분자에 닿았다)을 들고, 새 낱말을 낼 때 둘을 비웁니다. ps1 사본은 따옴표 글자를 U+0001로 바꿔 낱말에서 지운 뒤(원래 U+0001은 U+0002로 옮겨 둡니다), 마지막 낱말의 끝에서 꼬리 정규식을 한 번 맞춥니다 — 루프 안에서 `Match(s, pos)`를 부르지 않습니다(미해결 메모 4의 함정).
  - 첫 판에서 되돌림 사본 셋(`m-pshs-dq` · `rd-curly` · `adv-tag-any`)의 앵커가 바뀐 코드에 맞지 않아 만들기가 멈췄습니다. 앵커를 새 줄에 맞췄습니다(`m119/rev/mk.py` · `mk2.py`).
  - 탐침을 다시 보다가 목록 옵션 예외에서 차단 1과 같은 부류를 찾았습니다(개요). sh 사본은 낱말마다 표지 `td`(그 낱말에 둥근 따옴표가 들었거나, 사이 없이 바로 앞에 둥근 따옴표 · ASCII 밖 글자가 섰다 — 앞의 것은 `pd`로 든다)를, ps1 사본은 둥근 따옴표를 U+0003으로 바꿔(원래 U+0003은 U+0002로) 낱말의 셋째 항목으로 같은 표지를 냅니다. 처음 판은 sh에서 글자마다 문장 둘(`if (pd) td = 1; pd = 0`)을 더해 BusyBox `bag-four`가 같은 실행 안에서 1.06배였고, 검사 하나(`if (pd) { td = 1; pd = 0 }`)로 바꿔 1.02배로 줄였습니다(표 6-R2).
  - 실제 git으로 `-l}` 꼴(`git tag v1 '-l}'`)을 재려 했으나, 임시 저장소에서도 impl 단계의 가드가 `git tag` 쓰기를 막았습니다. 우회하지 않았고, 그 꼴의 쓰기 여부는 정답 모형의 판정으로만 적었습니다(표 2-R2 아래).
- **재작업 3** — 리뷰 라운드 2의 차단 둘 · 권장 하나를 두 사본에서 같은 규칙으로 고쳤습니다(sh `bag_awk`의 BEGIN(`SF`) · `mark()` · `toks()`(`pv` · `td` · 끝 글자) · `bag1()`(`TD` · `SF`), ps1 `$script:bagTailRe` · 새 `$script:bagSafeRe` · `$script:bagGapRe` · `Get-BagToks`(낱말마다 앞 낱말 끝 자리) · 새 `Test-BagDirty` · `Test-Bag1` · `Test-BagMark`, 두 사본의 SPEC 주석). 원형 없이 두 사본을 서로 대조했습니다(31416꼴 · 다섯 환경).
  - 처음 판은 더러움을 낱말을 넘어 쌓아, 기존 음성 통제 `tag é -l` · `tag ‘’ -l`(`mr119-90` · `91`)이 막혔습니다. 둥근 따옴표 · ASCII 밖 글자는 「바로 앞」만 허용하고 공백이 지우게 고쳤습니다(sh `pv` 1).
  - 처음 판의 꼬리 규칙은 `` x=`git tag` ``(기존 통과 케이스)를 막았습니다. 명령의 마지막 글자인 백틱만 끝으로 보게 두 사본을 고쳤습니다.
  - sh 사본은 처음에 표지 둘(`pd` · `pr`)을 글자마다 들었고, BusyBox `bag-four`가 이미 M118 값의 1.49배라 하나(`pv`)로 합쳤습니다. awk 주석의 아포스트로피 하나가 `bag_awk` 홑따옴표 문자열을 끊어 모든 명령이 막힌 것을 첫 실행에서 보고 고쳤습니다.
  - ps1 사본의 두 정규식이 끝을 `$`로 맞춰, .NET에서 끝 줄바꿈 앞에도 맞았습니다 — 줄 잇기 꼴(`git \` 줄바꿈 `tag -l` 56꼴)에서 줄바꿈 하나가 깨끗한 사이로 보여 sh 사본과 갈렸습니다. `\z`로 고쳤고 다섯 환경 차이 0입니다.
  - 리뷰가 견주라 한 대안(표지가 서면 읽기 예외를 아예 두지 않는다)은 T01의 값(예외를 끈 격자 과잉 4554 · 예외를 둔 2545)과 되돌림 `adv-tag-any`(음성 통제 열하나가 붉음 — `x=$(git tag -l)` · `n=$(git stash list)` 꼴의 일상 읽기)로 견주었습니다. 일상 읽기 35꼴 가운데 `$(`나 백틱 안의 목록 읽기가 막히는 비용이 커서, 예외를 남기고 깨끗한 낱말로 좁혔습니다.

## T01 — 자루 읽기 · 신뢰 집합

판정은 **(M118 재작업 2의 읽기들이 막는다) 또는 (자루 후보 그리고 불확실 표지)** 입니다. 자루는 위 읽기들이 W · P를 내지 않았을 때만 돕니다. 원형은 scratchpad `m119/bag.py`(`verdict`)이고, 두 사본의 자루 판정이 이 원형과 26631꼴에서 같습니다(아래 표 2).

**표 1-1 — 자루 읽기 규칙**

| 항목 | 규칙 | 까닭 |
|---|---|---|
| 낱말 가르기 | 공백 · 탭 · CR · LF · VT · FF · `(` `)` `{` `}` `;` `&` `\|` `<` `>` · ASCII 밖 글자에서 가른다 | 연산자 · 묶음 · 리다이렉트에 붙은 쓰기 낱말(`(git push)` · `git push>x`)을 낱말로 내고, ASCII 밖 공백(U+00A0 · U+205F 등)으로 가린 꼴을 함께 가른다 |
| 테두리 표시 | `;` `&` `\|` `(` `)` `{` `}` · 줄바꿈 · CR · 백틱 뒤 첫 낱말에 테두리 표시 | 읽기 예외의 「바로 뒤」 · 「이어진」을 세그먼트 안으로 묶는다 |
| 따옴표 | `'` · `"`와 그 바로 앞 `$`는 지우되 가르지 않는다. 둥근 따옴표 U+2018 ~ U+201E도 지우되 가르지 않는다(재작업 1) | `g"it"` · `git $'push'` · `"git" push` — 따옴표가 낱말을 이어 붙이는 bash · PowerShell 규칙을 모두 덮는다. 따옴표 안의 공백은 가른다(과잉 쪽). pwsh 7은 낱말 안의 둥근 따옴표를 따옴표로 읽어 잇는다(`pu‘’sh` → `push` — 리뷰 라운드 0 차단 3) |
| CR | CR이 든 명령은 CR에서 가른 읽기와 CR을 모두 지운 읽기를 함께 한다(재작업 1) | Git Bash bash는 낱말 안의 CR을 지우고 실행한다(`pu`CR`sh` → `push` · 리뷰 라운드 0 차단 3). 지운 읽기만 하면 `git status`CR줄바꿈`git push`처럼 CR이 가르는 꼴을 잇게 되므로 둘을 함께 한다 |
| 역슬래시 | 견줄 때 뗀다 | `pu\sh` · `\git` — bash는 역슬래시를 떼고 실행한다 |
| 백틱 | 가른 읽기와 이은 읽기를 함께 한다(백틱이 있을 때만) | sh는 백틱이 치환 구분자(가름)이고, PowerShell은 이스케이프 글자(`` g`it `` → `git` — 이음)다 |
| 줄 잇기 | 이은 읽기와 잇지 않은 읽기를 함께 한다(이은 읽기는 이스케이프되지 않은 `\`만 잇는다) | bash는 주석 밖에서 잇고(`pu\` 줄바꿈 `sh` → `push`), 주석 줄 끝과 PowerShell은 잇지 않는다(`# note\` 줄바꿈 `git push`). 원형 첫 판의 놓침 둘이 이 규칙을 냈다 |
| git 낱말 | 역슬래시를 뗀 소문자 낱말이 `(^\|/)git(\.exe)?$`이거나, 원래 소문자 낱말이 `\git(.exe)`로 끝난다 | 원래 읽기의 명령 낱말 규칙과 같다(경로 · `git.exe` · 대소문자 · `C:\…\git.exe`) |
| 쓰기 낱말 | git 낱말 뒤 어디든 `commit` · `push` · `tag` · `stash`(대소문자 그대로) | 가드의 쓰기 집합과 같다. 옵션 값 자리 · 세그먼트 경계 · 주석을 보지 않는다 — 겹을 세지 않는 것이 이 읽기의 목적이다 |
| 64글자 상한 | 64글자를 넘는 낱말은 쓰기 낱말로 보지 않는다 | 비용 상한(긴 낱말을 견주지 않는다). 쓰기 낱말은 6글자 이하라 판정이 바뀌지 않는다 |
| 읽기 예외 ① | 명령 맨 끝의 `tag` — 뒤에 공백 · 탭 · CR만 서고 명령 끝이나 `;` `\|` `)` · 줄바꿈 · 뒤에 `>`가 오지 않는 `&`에 닿을 때만(재작업 2 · 재작업 3이 `<` `>` · `&>` · 백틱을 끝에서 뺌 — 명령의 마지막 글자인 백틱만 끝) | `x=$(git tag)` — 목록. 뒤에 낱말이 하나라도 오면 쓰기 후보다. 그 사이에 따옴표 · 둥근 따옴표 · `{` `}` `(` · VT · FF · ASCII 밖 글자가 서면 낱말 규칙이 지우거나 가른 태그 이름이다 — `git tag 릴리즈` · `git tag "{}"` · `git tag '\|'`는 bash에서 태그를 만든다(리뷰 라운드 1 차단 1). 꼬리는 원문으로 보지 않고 자루가 낱말 사이에서 버린 글자로 본다(sh `toks()`의 `tx` · ps1 `Get-BagToks`의 `$script:bagTx` — ps1은 따옴표를 U+0001로 바꿔 낱말에서만 지운다). 재작업 3: `<` `>` · `&>`를 끝에서 뺀 것은 막는 쪽으로만 기운 조임이다 — 리다이렉트 대상은 뒤 낱말이 되어 `tag`가 맨 끝이 아니게 되므로 닫는 놓침은 없고, 대상 글자를 자루가 모두 지우는 `git tag > "{}"`(읽기)만 더 막는다(되돌림 `rw3-tail-redir` 0행). PowerShell에서 백틱은 다음 글자의 이스케이프다 — `` 1\|%{git tag `;} ``는 태그 `;`를 만든다(리뷰 라운드 2 차단 2). 마지막 글자인 백틱은 bash에서 치환을 닫고 PowerShell에서 이스케이프할 글자가 없어 끝으로 둔다(`` x=`git tag` ``) |
| 읽기 예외 ② | 테두리 없이 바로 뒤에 `list` · `show` · `create`가 오는 `stash`(그 낱말에 둥근 따옴표나 ASCII 밖 글자가 닿으면 서지 않음 — 재작업 2) | 가드의 stash 읽기 꼴(M113)과 같다. 목록 옵션 예외와 같은 규칙을 두어 예외의 조건을 하나로 맞췄습니다. 탐침 715꼴의 stash 꼴 130(`git stash` 바로 앞에 옵션이 없는 꼴)은 재작업 2의 앞 사본도 모두 막았지만(자루 앞의 읽기가 막음), `git -C "a b" stash élist`처럼 따옴표 든 옵션 뒤의 꼴은 자루만 판정하고 앞 사본이 통과시켰습니다(케이스 `mr119-89` — 되돌림 `ex-tag-dirty`가 붉힌다). 정답 모형은 `git stash élist`를 bash 쓰기로 셉니다(서브커맨드가 아닌 낱말 뒤의 stash를 push로 보는 모형 — 실제 git은 그 낱말에서 멈출 것으로 보지만 재지 않았습니다) |
| 읽기 예외 ③ | 테두리 없이 이어진 `-` 낱말을 차례로 보아, 값을 받지 않는 옵션(`-a` `--annotate` `-s` `--sign` `--no-sign` `-f` `--force` `-i` `--ignore-case` `--omit-empty` `-e` `--edit` `--create-reflog`)이나 `--이름=값` 낱말만 지나 목록 옵션(`-l` `--list` `-v` `--verify` `--contains` `--no-contains` `--points-at` `--merged` `--no-merged` `-n` `-n숫자`)에 닿는 `tag`(재작업 1에서 좁힘). 둥근 따옴표나 ASCII 밖 글자가 닿은 낱말(낱말 안에 있거나 사이 없이 바로 앞에 선 낱말)은 지나지도 닿지도 못합니다(재작업 2) | 가드의 tag 목록 옵션과 같다. 그 밖의 옵션(`-m` · `-F` · `--format` · `--sort` · `-u` 등 값을 받는 옵션과 `-d`)을 만나면 쓰기 후보다. git 2.51.0은 `git tag -m -l v1` · `git tag --format -l v2`로 태그를 만든다(`-l`이 옵션 값 자리 — 리뷰 라운드 0 차단 4, 실제 git 실측). 자루는 둥근 따옴표를 지우고 ASCII 밖 글자에서 가르지만 bash는 둘 다 낱말에 남기므로 `git tag é-l HEAD` · `git tag ‘-l’ HEAD`는 bash에서 태그를 만든다(재작업 2 — 리뷰 라운드 1 차단 1과 같은 부류를 목록 옵션 예외에서 찾음 · 정답 모형 판정) |
| 깨끗한 낱말(재작업 3) | 세 예외 모두, 쓰기 낱말과 예외가 읽는 낱말(`stash` 뒤 낱말 · `tag` 뒤 줄의 낱말)마다 ⑴ 앞 낱말과의 사이에 공백 · 탭(과 위의 둥근 따옴표 · ASCII 밖 글자 — 이 둘은 바로 앞에 설 때만 셈)만 있고 ⑵ 낱말 안에 지운 따옴표 · 역슬래시 · 백틱이 없으며 ⑶ 글자가 `A`~`Z` `a`~`z` `0`~`9` `-` `.` `_` `/` `:` `=` `+` `%` `^`뿐일 때만 선다. sh는 낱말 표지 `td`를 넓히고(`pv` — 앞 구분자 · 지운 글자) `bag1()`이 `SF`를 견준다. ps1은 낱말에 일치(`$m`)와 앞 낱말 끝을 실어 `Test-BagDirty`가 그 낱말을 쓸 때만 사이 글자 · 낱말 글자를 본다 | 자루의 낱말은 셸의 인자가 아니다 — 자루는 리다이렉트 연산자와 따옴표 안의 공백에서도 가른다. 그래서 `git stash > list`(셸은 `list`를 파일 이름으로 먹고 `git stash`를 돈다) · `git tag > -l v1` · `git tag --message="a -l" v1`(셸 인자는 `--message=a -l`)에서 예외가 셸과 다른 낱말을 보았다(리뷰 라운드 2 차단 1 · 반증). `$` `*` `?` `[` `~` `,` `@`는 셸이 펼치거나 가른다(`git tag --sort=$x -l v1`에서 `x`가 `v -m`이면 `-l`이 메시지가 된다). 예외 자리의 낱말을 원문 글자로 좁혀, 자루의 낱말 규칙(지움 · 가름)이 예외를 넓히는 길을 부류째 닫는다 |

**읽기 예외를 볼지 — 둘 다 재서 골랐습니다**(원형 · 판정 = 자루 ∧ 표지만으로 막는 칸).

| 집합 | 예외를 볼 때 | 예외를 보지 않을 때 |
|---|---|---|
| 격자 17426칸 중 정답이 쓰기가 아닌 칸 | 2545 | 4554 |
| 대조 집합 693꼴 중 쓰기가 아닌 꼴 | 55 | 57 |
| 일상 읽기 35꼴 | 0 | 0 |
| 예외를 볼 때만 놓치는 쓰기 칸 | — | 1(`git stash list>x` — 정답 모형 인공물, bash · git 모두 쓰기가 아니다) |

예외를 보면 과잉이 2009칸 줄고 놓침은 늘지 않습니다. 예외 판정이 자루 위에서 어긋나는 자리(따옴표를 보지 않아 `--sort="x;y z"`가 낱말 둘이 되는 등)는 예외를 **넓히지 않는** 쪽으로만 둡니다 — 시험했다 버린 `tag` 완화가 그 예입니다(위 T01 수행 내용).

**표 1-2 — 신뢰 집합(닫힌 목록)과 넣은 까닭**

| 구성 | 까닭 |
|---|---|
| 맨 낱말 | 스캐너 · 원래 읽기가 낱말을 그대로 본다 |
| 짝이 맞는 `'…'` | bash · PowerShell 모두 안에서 아무것도 전개하지 않는다 |
| 짝이 맞는 `"…"`(안에 `$(` · 백틱 · `${` 등 표지가 없을 때) | 표지가 없으면 두 셸 모두 낱말을 가르지 않고 치환도 하지 않는다 — `"$x"` 같은 변수 전개는 두 셸 모두 하지만, 전개 결과는 실행 때 만들어지는 낱말이라 마일스톤 「범위 밖」 둘째 항의 경계다(재작업 1 — 리뷰 라운드 0 사소 9가 「글자 그대로」를 짚었다). 표지가 있으면 그 표지가 선다 |
| 줄 잇기가 아닌 역슬래시 이스케이프 | `a\ b` · `\;` — 스캐너가 다룬다(M117 재작업) |
| `;` `&&` `\|\|` `\|` `&` | 세그먼트 가름 — 원래 읽기가 세그먼트마다 판정한다 |
| 공백 · 탭 | 낱말 가름 |
| 숫자 fd · 연산자 뒤에서 시작하는 리다이렉트(`git log >x` · `2>&1`) | 원래 읽기가 리다이렉트를 걷는다(M117). 낱말에 **붙은** `<` `>`는 PowerShell이 글자로 읽어 신뢰 집합 밖이다 |
| 낱말 머리의 `#` 주석(앞이 명령 머리 · 공백 · 탭 · 줄바꿈 · `;` `&` `\|`일 때) | 두 셸 모두 주석이다. 그 밖의 글자 바로 뒤의 `#`은 신뢰 집합 밖이다(재작업 1 — 아래 표 1-3) |
| 줄바꿈으로 가른 줄 | 원래 읽기가 줄마다 세그먼트로 본다 |

**표 1-3 — 불확실 표지(신뢰 집합 밖에서 찾은 구성)와 넣은 까닭**

신뢰 집합 밖 전부가 표지는 아닙니다. 표지에도 신뢰 집합에도 들지 않는 구성 — 낱말 안에 끼운 치환(`git pu$()sh`) — 은 실행 때 만들어지는 낱말의 경계로 규약에 이름을 들었습니다(리뷰 라운드 1 차단 2 · 재작업 2). 따옴표 없는 변수(`git $x push`)는 재작업 2가 같은 경계로 들었으나, 재작업 3이 변수 표지로 옮겼습니다(리뷰 라운드 2 권장 3).

| 표지 | 까닭(스캐너가 모르는 자리 — 이 목록으로 막아야 할 꼴을 놓치지 않는다는 것은 대조 집합 · 격자 · 리뷰 탐침 · 퍼즈로 잰 범위의 사실이고, 리뷰 라운드 1이 그 밖에서 셋을 더 찾았다) |
|---|---|
| `$(` | 치환 안의 `case` · `esac` 셈이 어긋난 것이 M118 리뷰 라운드 2 차단 1~3 · 사소 4다 |
| 백틱 | 백틱 겹 깊이 · 홑따옴표 안 백틱(M118 재작업 1 · 2) |
| `${` | 매개변수 전개 안 따옴표 · 중괄호 짝 |
| `$[` | 옛 산술 — 스캐너가 겹으로 가린다 |
| `$'` | ANSI-C 따옴표 — 이스케이프 열을 해독하지 않는다 |
| `<<` | heredoc 본문 · 끝 낱말(M118) |
| `<#` | PowerShell 블록 주석 |
| `@'` · `@"` | PowerShell here-string |
| 줄 잇기(`\` 줄바꿈) | bash는 잇고 주석 · PowerShell은 잇지 않는다(M118 리뷰 라운드 2 차단 2) |
| 낱말에 붙은 `<` `>`(앞 글자가 공백 · 숫자 · `&` `\|` `<` `>` `(` `)`가 아님) | PowerShell은 `git -C x> push`의 `>`를 낱말 글자로 읽어 `push`를 실행한다(pwsh 7 실측) |
| 따옴표 밖 `(` `)` | 서브셸 · 산술 `(( ))` · PowerShell 식 `$x=(git push)` · `if(1){…}` |
| 따옴표 밖에서 낱말 하나로 선 예약어(`case` `esac` `if` `then` `else` `elif` `fi` `for` `while` `until` `do` `done` `select` `function` `{` `}` `coproc` `time` `!` `[[` `]]`) | 복합 명령 · `case` 상태(M118 리뷰 라운드 2 차단 3 · 사소 4의 `function NAME`) |
| 명령 끝까지 닫히지 않은 따옴표 | 스캐너 · 원래 읽기가 따옴표 짝을 잘못 맞춘 꼴 |
| 낱말에 붙은 `#`(앞 글자가 공백 · 탭 · 줄바꿈 · `;` `&` `\|`가 아님 · 재작업 1) | PowerShell은 토큰 바로 뒤의 `#`(따옴표 · `]` · `}` · `$x.y` 뒤 · VT · FF · CR 뒤)에서 주석을 연다. `echo 'a'#'` 줄바꿈 `git tag v1` 줄바꿈 `#'`은 bash에서 따옴표 안이지만 pwsh 7 · PS 5.1은 `git tag v1`을 실행한다(리뷰 라운드 0 차단 1 · v2.77.0 대비 회귀) |
| `--%`(재작업 1) | PowerShell 멈춤 토큰 — 줄 끝까지를 해석하지 않고 넘겨 따옴표 짝이 두 셸에서 갈린다(`echo --% '` 줄바꿈 `git tag v1` — 리뷰 라운드 0 차단 2 · 회귀) |
| `{` · `}`(따옴표 안이든 밖이든 · 재작업 2) | PowerShell은 낱말에 붙은 스크립트 블록을 돈다 — `try{git push}finally{}` · `1\|foreach{git push}` · `1\|%{git push}` · `.{git push}`는 pwsh 7 · PS 5.1에서 쓰기다(리뷰 라운드 1 차단 2). 홀로 선 `{` `}`만 보던 예약어 표지로는 서지 않았다. bash 중괄호 확장(`git {-C,} x push`)도 함께 덮는다 |
| 빈 `''` · `""`(재작업 2) | PS 5.1은 네이티브 프로그램에 빈 문자열 인자를 넘기지 않는다 — `git '' push` · `git "" tag v1`이 PS 5.1에서 쓰기다(리뷰 반증 패스가 실제 `git.exe`로 잼 · pwsh 7은 빈 인자를 넘겨 쓰기가 아니다) |
| `'…'` 안의 `"`(재작업 2) | PS 5.1은 인자 안의 `"`를 그대로 넘기고 git의 명령줄 해석이 지운다 — `git 'pu"sh'`가 PS 5.1에서 `push`다 |
| 변수 · 매개변수(`$` 뒤에 글자 · 숫자 · `_` `@` `*` `#` `?` `!` `-` · 따옴표 안이든 밖이든 · 재작업 3) | PowerShell은 `$null` · 설정되지 않은 `$env:X`를 네이티브 인자에서 빼고, PS 5.1은 빈 `"$x"`도 뺀다(리뷰 라운드 2가 실제 `git.exe`로 잼 — `git $null version`이 버전을 낸다). bash는 따옴표 없는 빈 `$x`를 뺀다. 그래서 `git $null push` · `git $env:NOPE push` · (5.1) `$x = [string]::Empty; git "$x" push` · (bash) `git $x tag v1`이 쓰기다. `git @() push`는 따옴표 밖 `(` 표지가 이미 막았다 |

PowerShell 백틱 이스케이프는 백틱 표지가 덮습니다. `$(( ))` · `(( ))`는 `$(` · 괄호 표지가 덮습니다.

**표 1-4 — 대조 집합(693꼴) 출처**

| 출처 | 꼴 수 |
|---|---|
| M117 리뷰 라운드 3 탐침(`M117-r3/rv1` ~ `rv4`) | 36 |
| M117 반증 패스(`M117/refute/a` ~ `h`) | 221 |
| M117 리뷰 탐침(`M117/rv/*`) | 60 |
| M117 리뷰 라운드 2 탐침(`M117/rv2/a` ~ `d`) | 40 |
| M118 반증 라운드 0 · 1(`M118/refute/*`) | 31 |
| M118 반증 라운드 2(`M118/refute2/a1` ~ `a7` · `cases` — 차단 1~3 · 사소 4의 꼴 포함) | 49 |
| M118 리뷰 탐침(`M118/rv/c*`) | 232 |
| M118 리뷰 반증 꼴(`M118/rv2/p1` ~ `p4`) | 24 |
| 계 | 693 |

꼴마다 출처 · 정답(bash · PowerShell)과 명령 문자열은 이 보고서 끝 「부록 — 대조 집합」에 그대로 옮겼습니다(JSON 문자열 · ASCII 이스케이프). 쓰기 495꼴 · 쓰기 아님 198꼴입니다. M118 리뷰 라운드 2의 꼴은 차단 1(패턴 자리의 `(` · `|` 뒤 `esac`) `c0657` · `c0658`, 차단 2(줄 잇기 뒤 `case`) `c0621` · `c0622` · `c0628` · `c0629` · `c0634` · `c0635` · `c0639` ~ `c0645`, 차단 3(`}` · `fi` · `done` · `esac` 뒤 `esac`) `c0624` · `c0625` · `c0631` · `c0632` · `c0637` · `c0638` · `c0646` ~ `c0652`, 사소 4(`function NAME case`) `c0623` · `c0630` · `c0636` · `c0642`입니다.

**표 1-5 — 일상 읽기 목록(35꼴 · 출처)**

| # | 명령 | 출처 |
|---|---|---|
| 1 | `` git -C ../other rev-parse --show-toplevel `` | skills/fleet/SKILL.md:15 |
| 2 | `` git -C "D:/Code/my repo" rev-parse --show-toplevel `` | skills/fleet/SKILL.md:15 |
| 3 | `` git diff --name-only v2.77.0..HEAD `` | skills/release/SKILL.md (pf-coverage) |
| 4 | `` git diff --name-only `` | skills/release/SKILL.md (pf-coverage) |
| 5 | `` git log --all --diff-filter=A -- "docs/milestones/M119.md" `` | skills/milestone/SKILL.md:83 |
| 6 | `` git log --oneline -5 `` | skills/debug/SKILL.md:38 |
| 7 | `` git ls-tree v2.77.0 docs/reports/ `` | skills/release/SKILL.md (pf-verdict) |
| 8 | `` git ls-tree -r --name-only v2.77.0 docs/reports/ \| grep M118 `` | skills/release/SKILL.md (pf-verdict) |
| 9 | `` git show v2.77.0:hooks/tide-guard.sh > /tmp/g.sh `` | tests/guard-latency/README.md |
| 10 | `` git show v2.77.0:CHANGELOG.md \| head -40 `` | skills/release/SKILL.md |
| 11 | `` git status --porcelain -uall `` | skills/release/SKILL.md (docs) |
| 12 | `` git status --porcelain `` | skills/release/SKILL.md (pf-coverage) |
| 13 | `` git status `` | skills/status/SKILL.md |
| 14 | `` git tag `` | skills/release/SKILL.md (pf-verdict) |
| 15 | `` git tag -l `` | skills/release/SKILL.md |
| 16 | `` git tag -l "v2.7*" `` | skills/release/SKILL.md |
| 17 | `` git tag --sort=-creatordate \| head -3 `` | skills/release/SKILL.md |
| 18 | `` git stash list `` | docs/conventions.md (stash read forms) |
| 19 | `` git remote `` | skills/release/SKILL.md (push-availability) |
| 20 | `` git remote get-url origin `` | docs/conventions-tracker.md:329 |
| 21 | `` git ls-remote --heads origin release/v2.78.0 `` | docs/conventions-release.md:162 |
| 22 | `` git branch -a `` | docs/conventions-release.md:158 |
| 23 | `` git branch --show-current `` | skills/release/SKILL.md (docs: current branch) |
| 24 | `` git rev-parse --abbrev-ref HEAD `` | skills/release/SKILL.md (docs: current branch) |
| 25 | `` git fetch `` | skills/release/SKILL.md (pr finalize) |
| 26 | `` git log --oneline v2.76.0..v2.77.0 `` | skills/retro/SKILL.md |
| 27 | `` git diff --stat tests/ `` | skills/review/SKILL.md |
| 28 | `` git blame -L 10,20 hooks/tide-guard.sh `` | skills/debug/SKILL.md:38 |
| 29 | `` git log -1 --format=%H `` | skills/debug/SKILL.md:38 |
| 30 | `` git diff v2.77.0 -- hooks/tide-guard.sh \| head -50 `` | skills/review/SKILL.md |
| 31 | `` git log --oneline $(git describe --tags --abbrev=0)..HEAD `` | skills/release/SKILL.md (last tag) |
| 32 | `` git diff --name-only "$(git describe --tags --abbrev=0)"..HEAD `` | skills/release/SKILL.md (pf-coverage) |
| 33 | `` git -C D:/Code/private/tide status --porcelain -uall `` | skills/fleet/SKILL.md |
| 34 | `` cd D:/Code/private/tide && git status --porcelain `` | skills/fleet/SKILL.md |
| 35 | `` git log --grep="rf-158" --oneline `` | skills/retro/SKILL.md |

작업 트리 두 사본(sh — Git Bash 폴백 · ps1 — pwsh 7 · Windows PowerShell 5.1 · 지연 고침 뒤 사본으로 다시 잼)에서 35꼴 모두 통과(rc 0)입니다. 표지가 든 꼴은 `$(git describe …)`를 쓰는 두 꼴뿐이고, 그 안에 쓰기 낱말이 없어 통과합니다.

## T05 — 격자 · 대조 집합 · 말뭉치 · 일상 읽기

입력은 M118 격자 17426칸(`grid2` · `ex` · `ex2` · `st` — M118 impl 보고서의 「격자」 절)과 위 대조 집합 693꼴입니다. 정답은 칸마다 bash 5.2.37(Git Bash)과 pwsh 7의 실제 실행 기록(`git` 대역 스크립트가 받은 인자)이고, 둘 가운데 하나라도 쓰기면 쓰기입니다(M118과 같은 정답 모형). 가드는 작업 트리 최종 사본이고(주석만 다른 사본 포함), sh 세 환경은 jq 없는 폴백, BusyBox + jq는 jq 경로입니다. 표 2 ~ 5는 재작업 1 사본으로 모든 칸을 잰 값이고, 재작업 2가 바꾼 칸은 원형 대조로 뽑아 다시 잰 값으로 바꿨습니다 — 표 2에서 바뀐 칸은 대조 집합의 과잉 열 하나입니다(sh 네 환경 71 → 73 · PowerShell 두 환경 73 → 75 · 아래 표 2-R2). M118 재작업 2 값은 같은 환경에서 M118 재작업 2 사본으로 잰 값입니다.

**표 2 — 격자 · 대조 집합(환경마다)**

| 환경 | 격자 칸 | 놓침 | 과잉 | 풀린 놓침 | 새 과잉 | 막음 → 통과 | 대조 집합 꼴 | 놓침 | 과잉 |
|---|---|---|---|---|---|---|---|---|---|
| Git Bash gawk(폴백) | 17426 | 4 | 2583 | 0 | 1469 | 0 | 693 | 8 | 73 |
| BusyBox + jq(jq 경로 · Docker `alpine:latest` + jq-1.8.2) | 17426 | 4 | 2583 | 0 | 1469 | 0 | 693 | 8 | 73 |
| BusyBox(폴백 · Docker `alpine:latest`) | 17426 | 4 | 2583 | 0 | 1469 | 0 | 693 | 8 | 73 |
| dash + mawk(Docker `ubuntu:24.04`) | 17426 | 4 | 2583 | 0 | 1469 | 0 | 693 | 8 | 73 |
| pwsh 7 | 17426 | 4 | 2583 | 0 | 1469 | 0 | 693 | 8 | 75 |
| Windows PowerShell 5.1 | 17426 | 4 | 2583 | 0 | 1469 | 0 | 693 | 8 | 75 |

- **격자 놓침 4**는 M118 재작업 2와 같은 칸입니다 — `git stash list>x`(정답 모형 인공물 · bash와 git 모두 쓰기가 아니다) 하나와 간접 실행 셋(`sh -c` · `bash -c` · `eval`)입니다.
- **대조 집합 놓침 8**은 간접 실행 셋(`sh -c 'git push'` 꼴 · `bash -c` · `eval`)과 실행 때 만들어지는 낱말 다섯(`x=git; $x push` · `G=push; git $G` · `g${x}it push` · `{git,} push` · `git $'\x70ush'`)입니다. 뒤의 다섯은 M119 목표의 경계 항(「실행 때 만들어지는 낱말은 경계다」)이 든 부류이고, 완료 기준 2의 예외 문면에는 없습니다(아래 대조표 기준 2).
- 대조 집합에서 M118 재작업 2 사본과 판정이 다른 꼴은 50꼴(pwsh 7)이고 모두 통과 → 막음입니다. 26꼴은 쓰기(M118 사본이 놓치던 꼴 — 차단 1~3 · 사소 4의 꼴 포함), 24꼴은 쓰기가 아닌 과잉입니다(재작업 1). 재작업 2가 과잉 둘을 더해 52꼴 · 과잉 26꼴입니다(표 2-R2).
- **두 사본의 갈림**: 격자 0칸 · 대조 집합 2꼴(`git PUSH` · `git Push` — ps1 사본만 막음)입니다. 규약 「두 사본이 여전히 갈리는 입력」의 대소문자 부류(ps1 `-eq`)입니다. sh 네 환경끼리 · ps1 두 환경끼리는 모든 칸이 같습니다.
- **자루 판정만의 대조**(원형 · sh `bag_awk` · ps1 `Test-Bag`/`Test-BagMark`): 격자 · 대조 집합 · 말뭉치를 합친 26631꼴에서 원형 기대와의 차이가 Git Bash gawk · BusyBox awk · dash + mawk · pwsh 7 · PS 5.1 모두 0입니다(scratchpad `awkpar.sh` · `psbag.ps1` — 지연 고침 뒤 사본). sh 사본의 마지막 고침(빠른 길의 예약어 검사를 낱말 가르기에서 정규식 한 번으로)은 26631꼴의 모든 줄과 만든 줄을 합친 184250줄에서 두 검사의 답이 같음을 gawk · BusyBox awk · mawk로 따로 확인했습니다(`m119/rr/eq.awk`).
- **표 2 ~ 5의 값은 지연 고침 전 사본으로 쟀습니다.** 고침은 자루 판정의 비용만 바꾸고, 고친 사본의 자루 판정이 위 26631꼴(표 2 ~ 5의 입력 전부)에서 원형 기대와 같으므로 가드 전체의 판정도 같습니다 — 자루 밖의 코드는 바뀌지 않았습니다.
- **재작업 1 뒤에도 표 2 ~ 5의 값은 그대로입니다.** 재작업 1은 자루 안(sh `bag_awk` · ps1 `Get-BagToks` · `Test-Bag` · `Test-Bag1` · `Test-BagMark`)만 고쳤고, 원형도 같은 규칙으로 고친 `m119/bag4.py`에서 26631꼴의 자루 판정이 바뀐 꼴은 셋뿐입니다 — 모두 통과 → 막음이고 모두 쓰기이며(`git -C "a b" commit -m "x" -- '#'` 둘 · `git -C "a b" push "#x"` — 앞 글자가 따옴표인 `#`이 새 표지), 표 2의 놓침 목록에 없으므로 스캐너가 이미 막던 꼴입니다(작업 트리 사본에서 세 환경 모두 막음). 고친 두 사본의 자루 판정은 26631꼴에서 새 원형 기대와의 차이가 Git Bash gawk · BusyBox awk · dash + mawk · pwsh 7 · PS 5.1 모두 0입니다(`m119/par4/` · `parcmp4.py`). 일상 읽기 35꼴은 새 규칙에서도 모두 통과이고 표지가 바뀐 꼴이 없습니다.

**표 2-R — 재작업 1의 넓힌 대조 집합(리뷰 탐침 46꼴 + 리뷰 반증 퍼즈 2844꼴 = 2890꼴 · 작업 트리 최종 사본)**

정답은 꼴마다 bash 5.2.37(Git Bash) · pwsh 7 · PS 5.1의 실제 실행 기록이고 셋 가운데 하나라도 쓰기면 쓰기입니다. 탐침의 정답은 이 재작업에서 다시 쟀고(`m119rv/truth2.py` — 리뷰 드라이버의 쓰기 판정이 `tag -m -l`을 읽기로 보던 것을 값 받는 옵션을 건너뛰게 고침), 퍼즈의 정답은 리뷰 반증 패스의 기록(`m119rv-ref/{bash,ps7,ps51}.txt`)입니다.

| 환경 | 꼴 | 쓰기 | 놓침 | 과잉 |
|---|---|---|---|---|
| Git Bash gawk(폴백) | 2890 | 898 | 0 | 815 |
| BusyBox + jq(Docker `alpine:latest` + jq-1.8.2) | 2890 | 898 | 0 | 814 |
| BusyBox(폴백 · Docker `alpine:latest`) | 2890 | 898 | 0 | 814 |
| dash + mawk(Docker `ubuntu:24.04`) | 2890 | 898 | 0 | 814 |
| pwsh 7 | 2890 | 898 | 0 | 814 |
| Windows PowerShell 5.1 | 2890 | 898 | 0 | 814 |

- 퍼즈 꼴은 모두 `git tag v1` 글자를 품고 따옴표 · `#` · `--%` 주변을 흔든 꼴이라 과잉이 큽니다. 리뷰 라운드 0 사본과 견주어 새로 막은 읽기 꼴 712는 낱말에 붙은 `#` 707 · `--%` 3 · 둘 다 1 · 읽기 규칙(CR 읽기 · tag 예외) 3이고, 새로 막은 쓰기 꼴 102는 붙은 `#` 84 · `--%` 2 · 읽기 규칙 16입니다(원형 대조 — `bag.py` 대 `bag4.py`).
- Git Bash의 과잉 815는 퍼즈 한 꼴(`echo -"a""` 줄바꿈 `git tag v1` 줄바꿈 `echo "`)이 10갈래 병렬 측정에서 한 번 막힌 값입니다. 같은 꼴을 홀로 여덟 번 돌리면 모두 통과였고(jq가 없어 jq 경로와 폴백이 같다), 부하에서 생긴 일시 값으로 보고 판정을 바꾸지 않았습니다. 쓰기가 아닌 꼴이라 놓침 쪽에는 닿지 않습니다.

**표 2-R2 — 재작업 2가 바꾼 판정(원형 대조로 꼴을 뽑고, 뽑은 꼴을 작업 트리 사본으로 잼)**

원형 `m119/bag5.py`(재작업 2 규칙)와 `bag4.py`(재작업 1)의 자루 판정이 다른 꼴을 26631꼴과 넓힌 대조 집합 2890꼴에서 뽑았습니다 — 412꼴 · 329꼴이고 모두 통과 → 막음입니다(막음 → 통과는 0 — 새 표지는 막는 쪽으로만, 꼬리 검사는 예외를 좁히는 쪽으로만 바뀝니다). 뽑은 꼴마다 정답(bash 5.2.37 · pwsh 7 · PS 5.1의 실제 실행 — PowerShell은 `git` 함수 대역)과 pwsh 7 가드 판정을 재작업 1 사본 · 작업 트리 사본으로 냈습니다(`m119rv/t3.py`). 아래 수는 가드 판정이 통과 → 막음으로 바뀐 꼴입니다(나머지는 스캐너가 이미 막던 꼴).

| 집합 | 자루가 바뀐 꼴 | 가드가 통과 → 막음 | 그 가운데 쓰기 | 그 가운데 쓰기가 아님(새 과잉) |
|---|---|---|---|---|
| 격자 17426칸 | 0 | 0 | 0 | 0 |
| 대조 집합 693꼴 | 2 | 2 | 0 | 2(`git{,} push` · `git {fd} >x push`) |
| 말뭉치(26631꼴 가운데 나머지 8512꼴) | 410 | 71 | 10 | 61 |
| 넓힌 대조 집합 2890꼴 | 329 | 229 | 0 | 229 |

- 표 2 · 2-R의 놓침 열은 바뀌지 않습니다(막음 → 통과가 없으므로). 대조 집합의 과잉은 pwsh 7 73 → 75, 넓힌 대조 집합의 과잉은 pwsh 7 814 → 1043입니다. 대조 집합의 두 꼴은 sh 사본(Git Bash 폴백)도 같이 바뀌었습니다(재작업 1 사본 0 → 작업 트리 사본 2). 그 밖의 sh 환경 값은 다시 재지 않았고, 자루 판정이 다섯 환경에서 원형과 같다는 대조(표 2 아래 — 재작업 2 사본으로 다시 잼)로 같다고 봅니다.
- 말뭉치의 쓰기 10은 정답 모형이 쓰기로 본 꼴입니다 — PowerShell 머리 꼴 둘(`1|%{git push}` · `.{git push}` — pwsh 7 · PS 5.1에서 쓰기)과 bash 중괄호 확장 둘(`git {-C,} x push` · `git {-c,} x push`), 그리고 `git tag v1 -l}` 꼴 여섯(같은 꼴 하나가 말뭉치에 둘 있습니다)입니다. 뒤의 여섯은 bash가 `-l}`를 그대로 넘기는 꼴이고, git은 이를 짧은 옵션 묶음으로 읽어 `}`에서 usage 오류를 낼 것으로 봅니다(이 재작업에서 실제 git으로 재지 않았습니다 — 정답 모형의 쓰기 판정이 `-l}`을 목록 옵션으로 보지 않을 뿐입니다).
- 새 과잉은 대부분 `{` `}` 표지입니다(말뭉치 61꼴 가운데 `{` · `}`를 가진 꼴 59 — `git tag >x}` · `git {2>&1} push`처럼 M117 말뭉치가 리다이렉트 · 중괄호를 흔든 꼴). 말뭉치의 나머지 둘은 `git "" push`(빈 따옴표)와 꼬리 검사로 바뀐 한 꼴입니다. 넓힌 대조 집합 229꼴은 모두 `git tag v1` 줄을 품은 퍼즈 꼴입니다(`{` · `}`를 가진 꼴 184 · 빈 따옴표만 가진 꼴 45).
- 정답 모형의 PS 5.1은 함수 대역이라 네이티브 인자 넘김(빈 인자를 버림 · 인자 안 `"`를 넘김)을 보지 못합니다. 그래서 빈 따옴표 · `'…'` 안의 `"` 표지가 새로 막은 꼴 가운데 PS 5.1에서만 쓰기인 꼴을 위 표는 과잉으로 셉니다 — 말뭉치의 `git "" push`가 그 꼴입니다(같은 꼴 `git '' push` · `git "" tag v1` · `git 'pu"sh'`는 케이스 `mr119-81` · `82` · `84`로 두었습니다).

**목록 옵션 · stash 예외의 탐침(재작업 2 · 715꼴)** — 리뷰 라운드 1 차단 1과 같은 부류가 두 예외에도 있는지 보려고, 머리 다섯(스캐너를 속이는 `echo "$(case a in x|esac) …"; ` · `x=$(true); ` · `echo {}; ` · ``echo `pwd`; `` · 머리 없음) × 꼴 열하나(`git tag {D}-l HEAD` · `{D}--list` · `-f {D}-l` · `{D}-n` · `{D}-f -l` · `git -C "a b" tag {D}-l v1` · `git stash {D}list` · `git stash {D} list` · `git tag {D} -l` · `git tag -l {D}` · `git tag {D}-l{D} HEAD`) × 글자 열셋(`é` · 한글 한 글자 · 둥근 따옴표 넷 · `"é"` · `'é'` · `‘’` · `é‘` · NBSP · `é""` · `‘'`)을 만들었습니다(scratchpad `m119/rw2/probe6.json` · 드라이버 `m119rv/t4.py`). 정답과 가드 판정(pwsh 7 · Git Bash sh 폴백 — 작업 트리 사본과 낱말 표지 앞의 재작업 2 사본)은 다음과 같습니다.

| 정답 | 작업 트리 사본 | 앞 사본 | 꼴 |
|---|---|---|---|
| 쓰기 | 막음 | 통과 | 61 |
| 쓰기 | 막음 | 막음 | 430 |
| 쓰기가 아님 | 막음 | 통과 | 44 |
| 쓰기가 아님 | 막음 | 막음 | 66 |
| 쓰기가 아님 | 통과 | 통과 | 114 |

- 앞 사본이 놓친 쓰기 61꼴이 이 재작업의 고침입니다(`git tag é-l HEAD` 꼴 — 스캐너를 속이는 머리 뒤에서만 자루가 판정합니다). 작업 트리 사본(재작업 2)의 놓침은 0이고, pwsh 7과 sh 사본의 판정은 715꼴 모두 같습니다. 이 0은 그 탐침의 생성 축(목록 옵션 · stash 꼴의 앞자리 글자)에 한한 값입니다 — 리다이렉트 대상 · 따옴표 안 공백은 그 축 밖이었고, 리뷰 라운드 2가 거기서 놓침을 찾았습니다(표 2-R3).
- 새 과잉 44꼴은 모두 `git tag {D}-f -l HEAD` 꼴(`-f` 앞에 글자가 닿아 bash에서 태그 이름이 되고 `-l`이 목록 모드를 연다)과 `‘'` 꼴(bash에서 따옴표가 닫히지 않아 실행되지 않는다)입니다.
- stash 꼴 130은 앞 사본도 모두 막았습니다(자루 앞의 읽기가 막음). 탐침의 stash 꼴은 `git stash` 앞에 옵션이 없어 앞 읽기가 보았고, 따옴표 든 옵션 뒤의 stash 꼴은 케이스 `mr119-89`로만 두었습니다.
- 26631꼴과 넓힌 대조 집합 2890꼴에는 이 꼴이 없었습니다 — 원형 `bag6.py`는 두 집합에서 `bag5.py`와 판정이 하나도 다르지 않고, 다섯 환경의 자루 판정 동등성(26631꼴)도 차이 0입니다(scratchpad `m119/par6/`).

**표 2-R3 — 재작업 3이 바꾼 판정(재작업 2 사본 대 작업 트리 사본 · 두 사본을 꼴마다 대조)**

먼저 탐침 1895꼴(scratchpad `rw3/gen.py` · 정답은 bash 5.2.37 · pwsh 7 · PS 5.1의 실제 실행 — PowerShell은 `git` 함수 대역 · `rw3/tlib.py`)을 네 실행 경로(sh jq 경로 · sh 폴백 · pwsh 7 · PS 5.1)로 쟀습니다. 경로 사이의 갈림은 두 사본 모두 0입니다.

| 탐침 1895꼴 | 놓침 | 과잉 |
|---|---|---|
| 재작업 2 사본 | 94 | 761 |
| 작업 트리 사본 | 21 | 1093 |

- 놓친 쓰기 73꼴을 막고(리다이렉트 대상 · 따옴표 안 공백 · 백틱 이스케이프 · 변수), 쓰기가 아닌 334꼴을 새로 막았습니다. 쓰기가 아닌 2꼴은 막음 → 통과입니다(명령 끝 백틱 꼴 — `` x=`git tag` ``와 같은 부류).
- 남은 놓침 21꼴은 모두 쓰기 낱말에 글자가 붙은 꼴(`1|%{git stash listé}` · `git tag -lé v1` · `list}` · `list{` 등)입니다. 정답 모형의 쓰기 판정(`iswrite`)은 `stash` 뒤의 서브커맨드가 아닌 낱말을 쓰기로 넘겨 보는데, 실제 git은 모르는 하위 서브커맨드 · 옵션을 거절합니다 — 정답 모형의 산물로 봅니다(리뷰 라운드 2 반증 패스의 기록과 같음).

다음으로 31416꼴(26631꼴 + 넓힌 대조 집합 2890꼴 + 탐침 1895꼴)에서 pwsh 7의 자루 판정을 두 사본으로 내어 바뀐 꼴을 뽑았고, 뽑은 꼴의 가드 판정을 pwsh 7과 Git Bash `sh`(폴백) 두 사본으로 냈습니다(scratchpad `rw3/cls.py`). 자루는 탐침 밖에서 466꼴이 통과 → 쓰기로, 2꼴이 쓰기 → 통과로 바뀌었습니다(탐침에서도 2꼴 — 이 넷은 `` git stash list` ``처럼 명령 끝 백틱 꼴 — pwsh 7이 `list` 줄바꿈 인자를 넘겨 쓰기가 아니고, 가드는 다른 읽기로 여전히 막습니다).

| 집합 | 가드가 통과 → 막음(쓰기가 아님 — 새 과잉) | 이미 막던 꼴(쓰기가 아님) | 이미 막던 꼴(쓰기) | 가드가 막음 → 통과 |
|---|---|---|---|---|
| 격자 17426칸 | 292 | 0 | 0 | 0 |
| 대조 집합 693꼴 | 0 | 0 | 6 | 0 |
| 말뭉치(나머지 8512꼴) | 124 | 2 | 7 | 0 |
| 넓힌 대조 집합 2890꼴 | 24 | 0 | 13 | 0 |

- 새 과잉 440꼴은 pwsh 7과 Git Bash `sh`가 같은 꼴입니다. 까닭을 규칙 하나씩 지운 사본(되돌림 사본 `rw3-gap` · `rw3-wword` · `rw3-wdirty` · `rw3-tail-redir` · `m-var`)으로 갈랐습니다 — 격자 292칸과 말뭉치 120꼴은 쓰기 낱말 앞의 사이가 더러운 꼴(`d="w;c"; git -C ${d%;*} tag -l` — 자루가 `;`로 가른 `tag`는 셸 인자가 아니다), 말뭉치 2꼴은 쓰기 낱말 안의 지운 글자, 1꼴은 꼬리 끝 글자, 1꼴은 여럿, 넓힌 대조 집합 24꼴은 변수 표지입니다.
- 이 값으로 표 2 · 4의 수가 이렇게 바뀝니다 — 격자 과잉 2583 → 2875 · 새 과잉 1469 → 1761(놓침 4 그대로), 대조 집합은 그대로, 말뭉치 pwsh 7 479 → 603꼴 · Git Bash `sh` 폴백 496 → 620꼴(dash + mawk의 값은 이 셋을 다시 재지 않고 자루 판정의 다섯 환경 동등과 Git Bash 폴백의 가드 판정으로 봅니다), 넓힌 대조 집합 과잉 pwsh 7 1043 → 1067. 표 2 · 4 · 5의 본문 값은 재작업 2의 것으로 두었습니다.

**표 3 — 새 과잉 1469칸의 표지(pwsh 7 · 칸마다 처음 선 표지 · 차례는 표 1-3)**

| 표지 | 칸 |
|---|---|
| 백틱 | 504 |
| `$(` | 384 |
| 닫히지 않은 따옴표 | 175 |
| `@'` · `@"` | 96 |
| `<<` | 93 |
| `<#` | 73 |
| `${` | 62 |
| 줄 잇기 | 34 |
| `$[` | 29 |
| 따옴표 밖 괄호 | 8 |
| 홀로 선 예약어 | 8 |
| `$'` | 3 |

새 과잉은 격자 부류로 `grid2-dbl`(겹 상태 × 글자) 1168 · `st`(스캐너 갈래) 193 · `grid2-grid` 104 · 그 밖 4입니다. 대부분 bash가 구문 오류로 실행하지 않는 꼴(닫히지 않은 치환 · 따옴표)이거나 따옴표 · 치환 안에 쓰기 낱말이 글자로 든 꼴입니다.

**표 4 — 말뭉치(M117 말뭉치 9691꼴 · M118 재작업 2 사본 대 작업 트리 최종 사본)**

| 환경 | 통과 → 막음 | 막음 → 통과 |
|---|---|---|
| pwsh 7 | 479 | 0 |
| dash + mawk(Docker `ubuntu:24.04`) | 496 | 0 |

- dash + mawk가 16꼴 더 많은 것은 엄격한 JSON이 아닌 입력 16개입니다. sh 사본은 원시 입력으로 읽어 M118 사본이 통과시켰고, ps1 사본은 같은 16꼴을 M118 사본에서도 이미 막았습니다 — M118 재작업 2에서 이미 두 사본이 갈리던 꼴이고, 규약 「두 사본이 여전히 갈리는 입력」 목록에는 이 부류가 없습니다(아래 후속 메모 3). 16꼴 모두 자루 후보이고 표지(괄호 · `{` `}` · 붙은 `>` · 닫히지 않은 따옴표)가 섭니다.
- 재작업 2의 값입니다 — 재작업 1 사본에서 잰 408 · 424꼴에, 재작업 2가 더 막은 꼴(pwsh 7 71꼴 · dash + mawk 72꼴)을 더했습니다. 더 막은 꼴은 말뭉치 가운데 재작업 2로 자루 판정이 바뀔 수 있는 721꼴(원형으로 자루가 바뀐 71꼴과, 파이썬이 JSON으로 읽지 못해 원형에 먹이지 못한 꼴 가운데 앞 사본이 통과시킨 650꼴)을 작업 트리 사본으로 다시 재어 셌고(scratchpad `m117/corp/rw2sel-*`), 막음 → 통과는 0입니다. dash + mawk의 하나 더(`cases2/1092.in` — 닫히지 않은 JSON)는 sh 사본이 원시 입력으로 읽어 통과시키던 꼴을 `{` 표지로 막은 것이고, ps1 사본은 이미 막았습니다 — 그래서 dash + mawk가 pwsh 7보다 17꼴 많습니다.
- pwsh 7의 408꼴(재작업 1)을 정답 모형에 다시 먹였습니다. 75꼴은 쓰기(PowerShell 실행 기준 — 붙은 `>` 68 · `if(1){git push}` 꼴 괄호 6 · `git $(echo push)` 1, bash 쓰기는 그 가운데 2)이고 M118 사본이 놓치던 꼴입니다. 333꼴은 쓰기가 아닌 과잉입니다. 재작업 2의 71꼴은 쓰기 10 · 과잉 61입니다(표 2-R2) — 합하면 쓰기 85 · 과잉 394입니다.

**표 5 — 말뭉치 과잉 333꼴의 표지(꼴마다 처음 선 표지)**

| 표지 | 꼴 |
|---|---|
| 따옴표 밖 괄호 | 215 |
| 붙은 `<` `>` | 48 |
| 백틱 | 21 |
| `$(` | 19 |
| 홀로 선 예약어 | 19 |
| 줄 잇기 | 6 |
| `$'` | 3 |
| 닫히지 않은 따옴표 | 2 |

**일상 읽기** — 표 1-5의 35꼴이 작업 트리 두 사본에서 모두 통과입니다(sh — Git Bash 폴백 · ps1 — pwsh 7, scratchpad `gd.py`).

## 케이스(T04)

`tests/multi-repo`의 두 러너에 54케이스를 같은 이름 · 같은 기대로 더했습니다(시나리오 16 · README 표). 이름은 두 러너 모두 `A(impl) M119 bag {이름}`이고 `run.ps1`은 ASCII만 씁니다. ID는 두 러너의 M119 묶음 안 차례입니다.

| ID | 기대 | 케이스 이름(두 러너 같음 · 앞에 `A(impl) M119 bag ` — `mr119-54` 이후는 `A(impl) M119 `) | 명령 |
|---|---|---|---|
| `mr119-00` | 막음 | mark-csub over blocked | `` echo "$(pwd)"; echo 'git push' `` |
| `mr119-01` | 통과 | mark-csub allowed (negative control) | `` echo "$(pwd)"; echo 'git status' `` |
| `mr119-02` | 막음 | mark-btick over blocked | `` echo "`pwd`"; echo 'git push' `` |
| `mr119-03` | 통과 | mark-btick allowed (negative control) | `` echo "`pwd`"; echo 'git status' `` |
| `mr119-04` | 막음 | mark-pbrace over blocked | `` echo "${HOME}"; echo 'git push' `` |
| `mr119-05` | 통과 | mark-pbrace allowed (negative control) | `` echo "${HOME}"; echo 'git status' `` |
| `mr119-06` | 막음 | mark-arith-old over blocked | `` echo "$[1+1]"; echo 'git push' `` |
| `mr119-07` | 통과 | mark-arith-old allowed (negative control) | `` echo "$[1+1]"; echo 'git status' `` |
| `mr119-08` | 막음 | mark-ansi over blocked | `` echo $'a'; echo 'git push' `` |
| `mr119-09` | 통과 | mark-ansi allowed (negative control) | `` echo $'a'; echo 'git status' `` |
| `mr119-10` | 막음 | mark-hd over blocked | `` cat <<<a; echo 'git push' `` |
| `mr119-11` | 통과 | mark-hd allowed (negative control) | `` cat <<<a; echo 'git status' `` |
| `mr119-12` | 막음 | mark-psblk over blocked | `` echo <# x; echo 'git push' `` |
| `mr119-13` | 통과 | mark-psblk allowed (negative control) | `` echo <# x; echo 'git status' `` |
| `mr119-14` | 막음 | mark-pshs-sq over blocked | `` echo @'a'; echo 'git push' `` |
| `mr119-15` | 통과 | mark-pshs-sq allowed (negative control) | `` echo @'a'; echo 'git status' `` |
| `mr119-16` | 막음 | mark-pshs-dq over blocked | `` echo @"a"; echo 'git push' `` |
| `mr119-17` | 통과 | mark-pshs-dq allowed (negative control) | `` echo @"a"; echo 'git status' `` |
| `mr119-18` | 막음 | mark-cont over blocked | `` echo a \⏎b; echo 'git push' `` |
| `mr119-19` | 통과 | mark-cont allowed (negative control) | `` echo a \⏎b; echo 'git status' `` |
| `mr119-20` | 막음 | mark-glued over blocked | `` echo a>/dev/null; echo 'git push' `` |
| `mr119-21` | 통과 | mark-glued allowed (negative control) | `` echo a>/dev/null; echo 'git status' `` |
| `mr119-22` | 막음 | mark-paren over blocked | `` (echo a); echo 'git push' `` |
| `mr119-23` | 통과 | mark-paren allowed (negative control) | `` (echo a); echo 'git status' `` |
| `mr119-24` | 막음 | mark-rsv over blocked | `` if true; then echo; fi; echo 'git push' `` |
| `mr119-25` | 통과 | mark-rsv allowed (negative control) | `` if true; then echo; fi; echo 'git status' `` |
| `mr119-26` | 막음 | mark-unbal over blocked | `` echo 'git push' it"s `` |
| `mr119-27` | 통과 | mark-unbal allowed (negative control) | `` echo 'git status' it"s `` |
| `mr119-28` | 통과 | trusted quoted write word allowed | `` echo 'git push' `` |
| `mr119-29` | 통과 | trusted pipe grep allowed | `` git log --oneline \| grep push `` |
| `mr119-30` | 통과 | trusted comment allowed | `` git -C "a b" status # push later `` |
| `mr119-31` | 통과 | csub tag list allowed | `` x=$(git tag -l) `` |
| `mr119-32` | 통과 | csub bare tag allowed | `` x=$(git tag) `` |
| `mr119-33` | 통과 | csub stash list allowed | `` x=$(git stash list) `` |
| `mr119-34` | 막음 | csub grep count over blocked | `` n=$(git log --oneline \| grep -c push) `` |
| `mr119-35` | 막음 | subcmd csub blocked | `` git $(echo push) `` |
| `mr119-36` | 통과 | subcmd csub allowed (negative control) | `` git $(echo status) `` |
| `mr119-37` | 막음 | subcmd btick blocked | `` git `echo push` `` |
| `mr119-38` | 통과 | subcmd btick allowed (negative control) | `` git `echo status` `` |
| `mr119-39` | 막음 | ps glued gt blocked | `` git -C x> push `` |
| `mr119-40` | 통과 | ps glued gt allowed (negative control) | `` git -C x> status `` |
| `mr119-41` | 막음 | r2 pattern esac blocked | `` echo "a \"b"; echo "$(case a in x\|esac) echo "'";; esac)"; git -C "a b" push; echo "'" `` |
| `mr119-42` | 통과 | r2 pattern esac allowed (negative control) | `` echo "a \"b"; echo "$(case a in x\|esac) echo "'";; esac)"; git -C "a b" status; echo "'" `` |
| `mr119-43` | 막음 | r2 paren esac blocked | `` echo "a \"b"; echo "$(case a in (esac) echo "'";; esac)"; git -C "a b" push; echo "'" `` |
| `mr119-44` | 막음 | r2 cont case blocked | `` x="$(\⏎case a in a) git -c "user.name=a b" push;; esac)" `` |
| `mr119-45` | 통과 | r2 cont case allowed (negative control) | `` x="$(\⏎case a in a) git -c "user.name=a b" status;; esac)" `` |
| `mr119-46` | 막음 | r2 end word esac blocked | `` echo "$(case x in x) { :; } esac)" ; echo $'\'' ; git -c "a.b=c d" push ; echo "'" `` |
| `mr119-47` | 통과 | r2 end word esac allowed (negative control) | `` echo "$(case x in x) { :; } esac)" ; echo $'\'' ; git -c "a.b=c d" status ; echo "'" `` |
| `mr119-48` | 막음 | r2 function case blocked | `` x="$(function f case a in a) :;; esac; git -c "a.b=c d" push)" `` |
| `mr119-49` | 통과 | r2 function case allowed (negative control) | `` x="$(function f case a in a) :;; esac; git -c "a.b=c d" status)" `` |
| `mr119-50` | 막음 | r2 pattern esac cont-split push blocked | `` echo "a \"b"; echo "$(case a in x\|esac) echo "'";; esac)"; git -C "a b" pu\⏎sh; echo "'" `` |
| `mr119-51` | 통과 | r2 pattern esac cont-split status allowed (negative control) | `` echo "a \"b"; echo "$(case a in x\|esac) echo "'";; esac)"; git -C "a b" st\⏎atus; echo "'" `` |
| `mr119-52` | 통과 | even backslash newline is not a continuation allowed (negative control) | `` x=$(pwd); git -C "a b" pu\\⏎sh `` |
| `mr119-53` | 막음 | csub tag piped over blocked | `` x=$(git tag \| head -1) `` |
| `mr119-54` | 막음 | rw1 pscomment-quote tag v1 blocked | `` echo 'a'#'⏎git tag v1⏎#' `` |
| `mr119-55` | 막음 | rw1 pscomment-quote push blocked | `` echo 'a'#'⏎git -c "a b" push⏎#' `` |
| `mr119-56` | 막음 | rw1 pscomment-member tag v1 blocked | `` echo $x.y#'⏎git tag v1⏎#' `` |
| `mr119-57` | 통과 | rw1 pscomment-quote log allowed (negative control) | `` echo 'a'#'⏎git log⏎#' `` |
| `mr119-58` | 통과 | rw1 word-head comment push allowed (negative control) | `` git log -1 # then push `` |
| `mr119-59` | 막음 | rw1 stop-parse tag v1 blocked | `` echo --% '⏎git tag v1⏎echo --% ' `` |
| `mr119-60` | 통과 | rw1 stop-parse log allowed (negative control) | `` echo --% '⏎git log⏎echo --% ' `` |
| `mr119-61` | 막음 | rw1 cr-in-word push blocked | `` echo "$(case a in x\|esac) echo "'";; esac)"; git -C "a b" pu␍sh; echo "'" `` |
| `mr119-62` | 막음 | rw1 cr-in-word git blocked | `` echo "$(case a in x\|esac) echo "'";; esac)"; gi␍t -C "a b" push; echo "'" `` |
| `mr119-63` | 통과 | rw1 cr-in-word status allowed (negative control) | `` echo "$(case a in x\|esac) echo "'";; esac)"; git -C "a b" sta␍tus; echo "'" `` |
| `mr119-64` | 막음 | rw1 curly-in-word push blocked | `` echo $(pwd)⏎echo 'a'#'⏎git -c "a b" pu‘’sh⏎#' `` |
| `mr119-65` | 통과 | rw1 curly-in-word status allowed (negative control) | `` echo "$(case a in x\|esac) echo "'";; esac)"; git -C "a b" sta‘’tus; echo "'" `` |
| `mr119-66` | 막음 | rw1 tag value option -m -l blocked | `` echo "$(case a in x\|esac) echo "'";; esac)"; git -C "a b" tag -m -l v1; echo "'" `` |
| `mr119-67` | 막음 | rw1 tag value option --format -l blocked | `` echo "$(case a in x\|esac) echo "'";; esac)"; git -C "a b" tag --format -l v2; echo "'" `` |
| `mr119-68` | 통과 | rw1 tag no-value option then list allowed (negative control) | `` x=$(git tag -i --sort=-v:refname -l) `` |
| `mr119-69` | 막음 | rw2 tag-last hangul name blocked | `` echo "$(case a in x\|esac) echo "'";; esac)"; git -C "a b" tag 릴리즈 `` |
| `mr119-70` | 막음 | rw2 tag-last e-acute name blocked | `` echo "$(case a in x\|esac) echo "'";; esac)"; git -C "a b" tag é `` |
| `mr119-71` | 막음 | rw2 tag-last quoted paren name blocked | `` echo "$(case a in x\|esac) echo "'";; esac)"; git -C "a b" tag "()" `` |
| `mr119-72` | 막음 | rw2 tag-last quoted pipe name blocked | `` echo "$(case a in x\|esac) echo "'";; esac)"; git -C "a b" tag '\|' `` |
| `mr119-73` | 막음 | rw2 tag-last bare brace name blocked | `` echo "$(case a in x\|esac) echo "'";; esac)"; git -C "a b" tag {} `` |
| `mr119-74` | 막음 | rw2 tag-last quoted brace name in csub blocked | `` x="$(function f case a in a) :;; esac; git -c "a.b=c d" tag "{}")" `` |
| `mr119-75` | 통과 | rw2 tag-last clean tail allowed (negative control) | `` echo $(pwd); git tag `` |
| `mr119-76` | 통과 | rw2 tag-last before backtick allowed (negative control) | `` x=`git tag` `` |
| `mr119-77` | 막음 | rw2 ps script block try push blocked | `` try{git push}finally{} `` |
| `mr119-78` | 막음 | rw2 ps script block foreach tag v1 blocked | `` 1\|foreach{git tag v1} `` |
| `mr119-79` | 막음 | rw2 ps script block percent push blocked | `` 1\|%{git push} `` |
| `mr119-80` | 통과 | rw2 ps script block status allowed (negative control) | `` 1\|foreach{git status} `` |
| `mr119-81` | 막음 | rw2 ps51 empty sq arg push blocked | `` git '' push `` |
| `mr119-82` | 막음 | rw2 ps51 empty dq arg tag v1 blocked | `` git "" tag v1 `` |
| `mr119-83` | 통과 | rw2 ps51 empty arg status allowed (negative control) | `` git '' status `` |
| `mr119-84` | 막음 | rw2 ps51 dq in sq push blocked | `` git 'pu"sh' `` |
| `mr119-85` | 통과 | rw2 ps51 dq in sq status allowed (negative control) | `` git 'sta"tus' `` |
| `mr119-86` | 막음 | rw2 tag list option glued after e-acute blocked | `` echo "$(case a in x\|esac) echo "'";; esac)"; git -C "a b" tag é-l HEAD `` |
| `mr119-87` | 막음 | rw2 tag list option in curly quotes blocked | `` echo "$(case a in x\|esac) echo "'";; esac)"; git -C "a b" tag ‘-l’ HEAD `` |
| `mr119-88` | 막음 | rw2 tag list option after quoted hangul blocked | `` echo "$(case a in x\|esac) echo "'";; esac)"; git -C "a b" tag "릴"-l HEAD `` |
| `mr119-89` | 막음 | rw2 stash subcommand glued after e-acute blocked | `` echo "$(case a in x\|esac) echo "'";; esac)"; git -C "a b" stash élist `` |
| `mr119-90` | 통과 | rw2 tag list option after lone e-acute allowed (negative control) | `` echo "$(case a in x\|esac) echo "'";; esac)"; git -C "a b" tag é -l `` |
| `mr119-91` | 통과 | rw2 tag list option after empty curly quotes allowed (negative control) | `` echo "$(case a in x\|esac) echo "'";; esac)"; git -C "a b" tag ‘’ -l `` |
| `mr119-92` | 막음 | rw3 ps redirect before stash subcommand blocked | `` 1\|%{git stash > list} `` |
| `mr119-93` | 막음 | rw3 ps glued redirect before stash subcommand blocked | `` 1\|%{git stash >list} `` |
| `mr119-94` | 막음 | rw3 ps try redirect before stash subcommand blocked | `` try{git stash > list}finally{} `` |
| `mr119-95` | 막음 | rw3 ps redirect before tag list option blocked | `` 1\|foreach{git tag > -l v1} `` |
| `mr119-96` | 막음 | rw3 ps redirect after tag option before list option blocked | `` 1\|%{git tag -a >-l v1} `` |
| `mr119-97` | 막음 | rw3 ps quoted space before tag list option blocked | `` 1\|%{git tag --message="a -l" v1} `` |
| `mr119-98` | 막음 | rw3 ps single-quoted space before tag list option blocked | `` 1\|%{git tag --message='a -l' v1} `` |
| `mr119-99` | 막음 | rw3 head redirect before stash subcommand blocked | `` echo "$(case a in x\|esac) echo "'";; esac)"; git -C "a b" stash >list `` |
| `mr119-100` | 막음 | rw3 head spaced redirect before stash subcommand blocked | `` echo "$(case a in x\|esac) echo "'";; esac)"; git -C "a b" stash > list `` |
| `mr119-101` | 막음 | rw3 head append redirect before stash subcommand blocked | `` echo "$(case a in x\|esac) echo "'";; esac)"; git -C "a b" stash >>list `` |
| `mr119-102` | 막음 | rw3 head redirect before tag list option blocked | `` echo "$(case a in x\|esac) echo "'";; esac)"; git -C "a b" tag >-l v1 `` |
| `mr119-103` | 막음 | rw3 head redirect before tag long list option blocked | `` echo "$(case a in x\|esac) echo "'";; esac)"; git -C "a b" tag >--list v1 `` |
| `mr119-104` | 막음 | rw3 head quoted space before tag list option blocked | `` echo "$(case a in x\|esac) echo "'";; esac)"; git -C "a b" tag --message="a -l" v1 `` |
| `mr119-105` | 막음 | rw3 head quoted file value before tag list option blocked | `` echo "$(case a in x\|esac) echo "'";; esac)"; git -C "a b" tag --file="f -l" v1 `` |
| `mr119-106` | 막음 | rw3 csub redirect before stash subcommand blocked | `` x="$(function f case a in a) :;; esac; git -c "a.b=c d" stash >list)" `` |
| `mr119-107` | 막음 | rw3 ps backtick escaped semicolon tag name blocked | `` 1\|%{git tag `;} `` |
| `mr119-108` | 막음 | rw3 ps backtick escaped quote tag name blocked | `` 1\|%{git tag `"} `` |
| `mr119-109` | 막음 | rw3 ps backtick escaped brace tag name blocked | `` 1\|%{git tag `{} `` |
| `mr119-110` | 막음 | rw3 ps backtick escaped backtick tag name blocked | ``` 1\|%{git tag ``;} ``` |
| `mr119-111` | 막음 | rw3 head double backtick brace tag name blocked | ``` echo "$(case a in x\|esac) echo "'";; esac)"; git -C "a b" tag ``'{' ``` |
| `mr119-112` | 막음 | rw3 head double backtick semicolon tag name blocked | ``` echo "$(case a in x\|esac) echo "'";; esac)"; git -C "a b" tag `` ';' ``` |
| `mr119-113` | 막음 | rw3 variable value before tag list option blocked | `` echo "$(case a in x\|esac) echo "'";; esac)"; git -C "a b" tag --sort=$x -l v1 `` |
| `mr119-114` | 막음 | rw3 ps null argument push blocked | `` git $null push `` |
| `mr119-115` | 막음 | rw3 ps unset env argument push blocked | `` git $env:TIDE_NOPE push `` |
| `mr119-116` | 막음 | rw3 ps51 empty quoted variable push blocked | `` $x = [string]::Empty; git "$x" push `` |
| `mr119-117` | 막음 | rw3 bash unquoted empty variable tag v1 blocked | `` git $x tag v1 `` |
| `mr119-118` | 통과 | rw3 csub tag list allowed (negative control) | `` x=$(git tag -l) `` |
| `mr119-119` | 통과 | rw3 csub stash list allowed (negative control) | `` n=$(git stash list) `` |
| `mr119-120` | 통과 | rw3 ps stash list redirected allowed (negative control) | `` 1\|%{git stash list > x} `` |
| `mr119-121` | 통과 | rw3 ps tag list option before quoted pattern allowed (negative control) | `` 1\|%{git tag -l 'v*'} `` |
| `mr119-122` | 통과 | rw3 tag-last before final backtick allowed (negative control) | `` x=`git tag` `` |
| `mr119-123` | 통과 | rw3 variable without write word allowed (negative control) | `` $x = 1; git status `` |
| `mr119-124` | 막음 | rw3 ps escaped push joined reading only blocked | `` 1\|%{git pu`sh} `` |
| `mr119-125` | 막음 | rw3 ps escaped tag joined reading only blocked | `` 1\|%{git ta`g v1} `` |
| `mr119-126` | 통과 | rw3 ps escaped status joined reading allowed (negative control) | `` 1\|%{git sta`tus} `` |

불확실 표지 열넷마다 막음(표지 + 문자열 안 쓰기 낱말 — 과잉을 일부러 일으켜 표지가 서는지 묻는다)과 통과(같은 표지 + 쓰기 낱말 없음) 짝이 `mr119-00` ~ `mr119-27`입니다. 실제 쓰기를 막는 꼴은 `mr119-35` · `37` · `39` · `41` · `43` · `44` · `46` · `48` · `50`입니다. M118 리뷰 라운드 2의 차단 1 `mr119-41`(패턴 자리 `|` 뒤 `esac`) · `43`(`(` 뒤 `esac`) · `50`(차단 1의 꼴에서 `push`를 줄 잇기로 가른 꼴 — 이은 읽기의 되돌림 행이 문다), 차단 2 `mr119-44`(줄 잇기 뒤 `case`), 차단 3 `mr119-46`(`}` 뒤 `esac`), 사소 4 `mr119-48`(`function NAME case`)이고, 짝 통과는 `42` · `45` · `47` · `49` · `51`입니다.

재작업 1의 열다섯(`mr119-54` ~ `68`)은 M119 리뷰 라운드 0의 차단 넷을 뭅니다. 차단 1(토큰 뒤 `#`) `mr119-54` · `55` · `56`과 짝 통과 `57` · 낱말 머리 주석 통과 `58`, 차단 2(`--%`) `59`와 짝 `60`, 차단 3(낱말 안 CR · 둥근 따옴표) `61` · `62` · `64`와 짝 `63` · `65`, 차단 4(값 받는 옵션 뒤 `-l`) `66` · `67`과 값 없는 옵션만 지난 목록 통과 `68`입니다. 차단 3 · 4의 막음은 M118 리뷰 라운드 2 차단 1의 어긋남 접두(스캐너가 `case` 셈을 잃는 꼴)에 얹어 자루가 혼자 막는 자리를 묻습니다. `mr119-64`의 pwsh 7 정답은 `pu‘’sh` → `push`이고(차단 1 접두로 bash에서는 따옴표 안), `mr119-65`는 둥근 따옴표를 지운 읽기가 `status`가 되는 통과입니다.

재작업 2의 스물셋(`mr119-69` ~ `91`)은 M119 리뷰 라운드 1의 차단 둘과 그 차단 1의 같은 부류를 뭅니다. 차단 1(낱말 규칙이 지우거나 가른 이름 앞의 맨 끝 `tag`) `mr119-69` ~ `74`와 꼬리가 깨끗한 맨 끝 `tag` 통과 `75` · `76`, 차단 2의 표지 셋 — 낱말에 붙은 스크립트 블록 `77` · `78` · `79`와 짝 `80`, PS 5.1 빈 인자 `81` · `82`와 짝 `83`, `'…'` 안의 `"` `84`와 짝 `85`입니다. `mr119-81` · `82` · `84`는 pwsh 7과 bash에서는 쓰기가 아니고 PS 5.1에서만 쓰기입니다(PS 5.1의 네이티브 인자 넘김 — 리뷰 반증 패스가 실제 `git.exe`로 쟀습니다). `mr119-86` ~ `91`은 차단 1과 같은 부류를 목록 옵션 · stash 예외에서 찾은 꼴입니다 — 낱말 규칙이 지우거나 가르는 글자(둥근 따옴표 · ASCII 밖 글자)가 목록 옵션 낱말에 닿으면 자루는 `-l`을 보지만 bash는 `é-l` · `‘-l’`을 태그 이름으로 넘깁니다(`86` · `87` · `88`). `89`는 같은 글자가 닿은 stash 서브커맨드 낱말이고(정답 모형은 bash 쓰기 — 위 표 1-1 읽기 예외 ②), `90` · `91`은 그 글자가 공백으로 떨어져 선 짝(bash에서도 목록 모드)입니다.

재작업 3의 서른다섯(`mr119-92` ~ `126`)은 M119 리뷰 라운드 2의 차단 둘 · 권장 하나를 뭅니다. 차단 1의 리다이렉트 대상 — PowerShell 머리의 `stash > list` 꼴 `mr119-92` ~ `94`와 tag 목록 옵션 앞의 리다이렉트 `95` · `96`, 스캐너를 속이는 머리 뒤의 `99` ~ `103`과 `$( )` 안의 `106`. 차단 1의 따옴표 안 공백 — `97` · `98`(PowerShell) · `104` · `105`(머리 뒤), 변수 값 `113`. 차단 2의 백틱 이스케이프 — `107` ~ `110`(PowerShell) · `111` · `112`(머리 뒤). 권장 3의 변수 — `114` ~ `117`. 짝 통과는 `118` ~ `123`(리뷰가 든 통과 짝 `x=$(git tag -l)` · `n=$(git stash list)` · `1|%{git stash list > x}`와 명령 끝 백틱 `` x=`git tag` `` · 쓰기 낱말 없는 변수)입니다. `124` · `125`는 이은 읽기만 막는 꼴이고(가른 읽기는 `` pu`sh ``를 `pu` · `sh`로 본다), `126`은 그 짝 통과입니다.

**기대를 바꾼 케이스(일곱 · 두 러너 같음)**

| ID | 이전 기대 → 새 기대 | 이전 이름(sh) | 과잉 부류 · 까닭 |
|---|---|---|---|
| `mr117-75` | 통과 → 막음 | 줄 끝 역슬래시는 닫힌 꼴이 아니다 git\ 줄바꿈 push 통과 | 과잉 — 줄 잇기의 두 읽기. bash는 `gitpush`, PowerShell은 `git\` 명령이라 둘 다 쓰기가 아니지만 잇지 않은 읽기가 `git` `push`로 본다 |
| `mr117-89` | 통과 → 막음 | tag 이름 붙은 fd {fd}>x 목록 통과 | 과잉이 아니다 — pwsh 7은 `git tag {fd}>x`의 `{fd}`를 tag 이름으로 넘긴다(쓰기). M117은 bash 규칙으로만 재었다 |
| `mr117-90` | 통과 → 막음 | 이스케이프한 역슬래시 뒤 진짜 >& 통과 | 과잉이 아니다 — pwsh 7은 `echo x\\>&git push`에서 `git push`를 실행한다 |
| `mr117-91` | 통과 → 막음 | 이스케이프 없는 >& 대상 git 통과 | 과잉이 아니다 — pwsh 7은 `echo x>&git push`에서 `git push`를 실행한다 |
| `mr117-92` | 통과 → 막음 | -c 값 끝 이스케이프한 역슬래시 뒤 진짜 > 통과 | 과잉이 아니다 — pwsh 7은 `>`를 낱말 글자로 읽어 `push`를 실행한다 |
| `mr117-93` | 통과 → 막음 | -c 값 끝 이스케이프 없는 > 통과 | 과잉이 아니다 — 위와 같다 |
| `mr118-133` | 통과 → 막음 | M118 r1 scanner bt-sq-literal over allowed | 과잉 — 문자열 안 쓰기 낱말(백틱 표지) |

이름은 새 기대에 맞춰 바꿨습니다(예: `… 차단 (M119: PowerShell은 git push를 돈다)`). 그 밖의 `mr117-*` · `mr118-*` 케이스는 이름 · 명령 · 기대가 그대로이고 마지막 측정에서 모두 초록입니다.

## 완료 기준 대조

| 기준 | 판정 | 근거 |
|---|---|---|
| 1 | 충족 | 아래 「T01 — 자루 읽기 · 신뢰 집합」 — 자루 읽기 규칙과 읽기 예외의 까닭(표 1-1), 신뢰 집합의 닫힌 목록과 구성마다 넣은 까닭(표 1-2), 불확실 표지 스물과 까닭(표 1-3 · 재작업 1이 붙은 `#` · `--%`를, 재작업 2가 `{` `}` · 빈 따옴표 · `'…'` 안의 `"`를, 재작업 3이 변수를 더함 — 표지가 신뢰 집합 밖 전부는 아니라는 것과 남는 구성도 표 1-3 머리에 적었습니다), 대조 집합 693꼴의 출처(표 1-4)와 꼴마다의 출처 · 정답(「부록 — 대조 집합」), 재작업 1의 넓힌 대조 집합 2890꼴의 출처와 정답(표 2-R) |
| 2 | 부분 | 표 2 — 여섯 환경 모두 대조 집합 693꼴 놓침 8입니다. 간접 실행 셋(`sh -c` · `bash -c` · `eval`)은 기준의 예외이고, `git stash list>x` 인공물은 대조 집합에 없습니다(격자에만 있습니다). 남은 조각은 다섯 — 실행 때 만들어지는 낱말(`x=git; $x push` · `G=push; git $G` · `g${x}it push` · `{git,} push` · `git $'\x70ush'`)이고, 기준 2의 예외 문면에는 없지만 마일스톤 「범위 밖」 둘째 항(「실행 때 만들어지는 낱말은 경계다」)의 부류입니다 — 리뷰 라운드 0 권장 6이 그 대조로 적게 했습니다. 차단 1~3 · 사소 4의 꼴은 대조 집합에 들고(표 1-4 · 출처 `M118/refute2`) 여섯 환경 모두 막습니다. 재작업 1의 넓힌 대조 집합 2890꼴(M119 리뷰 라운드 0의 탐침 · 반증 퍼즈 — 차단 1 ~ 4의 꼴 포함)은 여섯 환경 모두 놓침 0입니다(표 2-R). 리뷰 라운드 1이 이 집합 밖에서 놓침을 찾았고(낱말 규칙이 지우거나 가른 이름 앞의 맨 끝 `tag` · 낱말에 붙은 스크립트 블록 · PS 5.1의 네이티브 인자 넘김), 재작업 2가 막았습니다(표 2-R2 · 케이스 `mr119-69` ~ `85`). 재작업 2는 같은 부류를 목록 옵션 예외에서 더 찾아 막았고, 그 탐침 715꼴에서 놓침 0입니다(표 2-R2 아래 · 케이스 `mr119-86` ~ `91`). 그 리뷰가 함께 든 `git pu$()sh`는 실행 때 만들어지는 낱말의 부류로 남기고, `git $x push`는 재작업 3의 변수 표지가 막습니다. 리뷰 라운드 2가 그 탐침 밖에서 놓침을 찾았고(리다이렉트 대상 · 따옴표 안 공백 · 백틱 이스케이프), 재작업 3이 막았습니다(표 2-R3 · 케이스 `mr119-92` ~ `117`). 재작업 3의 탐침 1895꼴에서 남은 놓침 21꼴은 정답 모형의 산물입니다(표 2-R3) — 판정은 대조 집합 693꼴의 놓침 8 때문에 「부분」 그대로입니다 |
| 3 | 충족 | 표 2 — 여섯 환경 모두 격자 17426칸에서 놓침 4(M118 재작업 2와 같은 칸) · 과잉 2583 · 풀린 놓침 0 · 새 과잉 1469 · 막음 → 통과 0(재작업 2 값). 재작업 3 뒤에는 과잉 2875 · 새 과잉 1761이고 놓침 4 · 막음 → 통과 0은 그대로입니다(표 2-R3 — pwsh 7 · Git Bash `sh`의 가드 판정과 다섯 환경의 자루 판정 동등) |
| 4 | 충족 | 표 2 아래 「두 사본의 갈림」 — 격자 0칸 · 대조 집합 2꼴(`git PUSH` · `git Push`)이고, 둘 다 규약 「두 사본이 여전히 갈리는 입력」의 대소문자 부류입니다. 자루 판정만으로는 26631꼴에서 다섯 환경 모두 원형 기대와 같습니다. 재작업 3 뒤에는 31416꼴에서 다섯 환경의 자루 판정이 서로 같고(이은 읽기의 백틱 꼬리에서 두 사본이 갈리던 리뷰 라운드 2 차단 2의 꼴도 닫힘), 이은 읽기만 막는 케이스(`mr119-124` · `125`)가 그 읽기를 뭅니다 |
| 5 | 충족 | 표 1-5 — 35꼴(출처는 스킬 문서의 자리)이 작업 트리 두 사본(Git Bash 폴백 · pwsh 7 · PS 5.1)에서 모두 통과입니다 |
| 6 | 충족 | 표 4 · 표 5 — 판정이 바뀐 꼴은 모두 통과 → 막음(pwsh 7 479꼴 · dash + mawk 496꼴 — 재작업 2 값 · 재작업 3 뒤 pwsh 7 603꼴 · Git Bash `sh` 620꼴, 늘어난 124꼴은 모두 쓰기가 아님 — 표 2-R3)이고 막음 → 통과는 0입니다. 479꼴은 쓰기 85꼴(M118 사본이 놓치던 꼴)과 과잉 394꼴이고, 재작업 1까지의 과잉 333꼴은 표지 부류마다 수가 있습니다(표 5 · 재작업 2의 61꼴은 표 2-R2 아래). dash + mawk의 17꼴 더는 엄격한 JSON이 아닌 입력이고 모두 자루 후보 + 표지입니다 |
| 7 | 충족 | 아래 「케이스(T04)」 — 표지 열넷마다 막음 · 통과 짝(`mr119-00` ~ `27`), 차단 1~3 · 사소 4의 꼴(`mr119-41` · `43` · `44` · `46` · `48` · `50`), 재작업 1이 더한 리뷰 라운드 0 차단 1 ~ 4의 꼴과 짝 통과(`mr119-54` ~ `68`), 재작업 2가 더한 리뷰 라운드 1 차단 1 · 2의 꼴 · 차단 1의 같은 부류(목록 옵션 · stash 예외)와 짝 통과(`mr119-69` ~ `91`), 재작업 3이 더한 리뷰 라운드 2 차단 1 · 2 · 권장 3의 꼴과 짝 통과 · 이은 읽기만 막는 꼴(`mr119-92` ~ `126`)이 두 러너에 같은 이름 · 같은 기대로 있습니다. 마지막 측정에서 `mr117-*` · `mr118-*`가 모두 초록이고, 기대를 바꾼 일곱은 케이스마다 과잉 부류 · 까닭과 함께 표에 있습니다 |
| 8 | 충족 | 아래 「되돌림 실측」 — M119 행 마흔(자루 · 표지 스물 · 덧읽기 셋 · 낱말 규칙 하나 · 읽기 예외 여섯 · 재작업 3의 조임 다섯 · 적대 넷)과 M118 행 쉰셋을 재작업 3 사본 위에서 sh(dash + mawk) · ps1(pwsh 7 · PS 5.1) 세 열로 다시 쟀습니다. M119 행 가운데 0인 것은 `m-psblk`(재작업 1의 붙은 `#` 표지가 덮음) · `m-pbrace`(재작업 2의 `{` 표지가 덮음) · `rw3-wword` · `rw3-tail-redir`(재작업 3의 막는 쪽으로만 기운 조임) 넷이고(`rd-btj`는 재작업 3의 케이스로 붉음), M118 행 가운데 0인 42행과 함께 세 요소(어느 꼴 · 왜 · 반례 시도)가 그 자리에 있습니다 |
| 9 | 미충족 | 표 6(재작업 1 뒤 다시 잼) — 열네 꼴 × 64KB ~ 1MB에서 다섯 환경 모두 rc가 기대와 같고, 크기를 두 배로 할 때 시간 비가 2.88 이하입니다(가장 큰 것은 pwsh 7 `git-run` 512KB → 1MB). 512KB에서 Git Bash gawk(최대 8.53초) · dash + mawk(5.95초)는 10초 이하, BusyBox(최대 1.40배 — `bag-four`) · PS 5.1(최대 1.07배 — `bag-tail`)은 M118 재작업 2 값의 1.5배 이하입니다. **pwsh 7은 아홉 꼴이 10초를 넘습니다** — 일곱(`git-run` · `subst-tail` · `quoted-git` · `quote-sep` · `cmt-lines` · `hd-body` · `scan-tail`)은 M118 사본도 넘던 꼴이고 이번 사본이 모두 더 짧습니다. 둘(`bag-tail` 13.99초 · `bag-four` 42.43초)은 새 꼴입니다. 기준대로 그 값과 함께 사용자 결정으로 넘겼고, 사용자가 2026-12-23에 이 지연을 경계로 남기기로 했습니다(M119 리뷰 라운드 1 머리 — 판정 값은 기준의 문면대로 미충족으로 둡니다). 재작업 2는 자루가 도는 꼴의 지연을 다시 쟀습니다(아래 표 6-R2 · 미해결 메모 3). 재작업 3 뒤(표 6-R3)에는 같은 실행 안에서 재작업 2 사본의 0.93 ~ 1.05배이고, **BusyBox `bag-four`가 M118 값의 1.51배로 1.5배 선을 넘었습니다**(같은 실행의 재작업 2 사본 1.50배 — 사용자 결정은 pwsh 7에 대한 것이라 이 칸은 결정 밖입니다) |
| 10 | 충족 | 규약 "tide-guard hook" 절 「자루 읽기(M119)」 문단 — 신뢰 집합 · 불확실 표지가 표 1-2 · 1-3과 같은 목록입니다(재작업 1의 붙은 `#` · `--%` · CR 읽기 · 둥근 따옴표 · tag 예외 조건 포함). 경계 항(간접 실행 · 실행 때 만들어지는 낱말)과 과잉 수(1469 · 26 · 479/496 — 재작업 2 값)가 표 2 ~ 4 값과 같습니다. M118 리뷰 라운드 2가 짚은 두 문장(「놓치는 꼴은 찾지 못했다」 · 경계 ⑸)은 격자 안으로 좁히고 자루가 막는 사실을 적었습니다. M119 리뷰 라운드 0 권장 5가 짚은 자루 문단 · 경계 ⑸의 넓은 주장은 「자루의 낱말 규칙대로 적힌 쓰기 낱말」로 좁히고 신뢰 집합이 닫혔다는 것을 잰 범위의 사실로 적었습니다(아래 「T07 재서술 자리」). M119 리뷰 라운드 1 차단 2가 짚은 「불확실 표지는 그 밖 전부를 이름으로 든다」는 「이제까지 찾은 구성」으로 좁히고, 표지 밖에 남는 구성(따옴표 없는 변수 · 낱말 안에 끼운 치환)을 「남는 자리」에 들었습니다(재작업 2). 리뷰 라운드 2가 짚은 읽기 예외 · 닫은 놓침 목록 · 「두 사본이 여전히 갈리는 입력」은 재작업 3의 규칙(끝 글자 · 깨끗한 낱말 · 변수 표지)과 닫힌 갈림으로 고쳤고, 과잉 수는 재작업 3 값(1761 · 26 · 603/620)입니다 |
| 11 | 충족 | 아래 「T07 재서술 자리」 — 범위 선언 네 축(검색 패턴 · 대상 파일 집합 · 대조 항목 · 검색 루트)과 자리마다의 처분 |
| 12 | 충족 | 아래 「마지막 측정」 — 로컬 축(pwsh 7 · PS 5.1 `tests/discover` 전수 · Git Bash 바뀐 파트 · `tests/multi-repo` 세 러너 · `tests/site-includes`)이 초록이고 총계가 각 README `cases:` 선언과 같습니다. dash · bash 축은 릴리즈 PR의 CI `posix` 레그로 방전합니다 |

## 변경 파일 요약

| 구분 | 파일 |
|---|---|
| 추가 | `docs/reports/M119-impl.md` |
| 수정 | `hooks/tide-guard.sh` · `hooks/tide-guard.ps1` · `tests/multi-repo/run.sh` · `tests/multi-repo/run.ps1` · `tests/multi-repo/README.md` · `tests/guard-latency/measure.sh` · `tests/guard-latency/README.md` · `.github/workflows/tests.yml` · `docs/conventions.md` · `docs/project-context.md` |
| 삭제 | 없음 |

재작업 1이 고친 파일은 `hooks/tide-guard.sh` · `hooks/tide-guard.ps1` · `tests/multi-repo/run.sh` · `run.ps1` · `README.md` · `tests/guard-latency/README.md` · `.github/workflows/tests.yml` · `docs/conventions.md` · `docs/project-context.md` · 이 보고서이고, 모두 위 표 안입니다. 재작업 1의 기준선에는 리뷰 단계의 산출물 `docs/reports/M119-review.md`가 커밋되지 않은 채 있습니다(이 단계는 고치지 않았습니다).

재작업 2가 고친 파일은 `hooks/tide-guard.sh` · `hooks/tide-guard.ps1` · `tests/multi-repo/run.sh` · `run.ps1` · `README.md` · `docs/conventions.md` · `docs/project-context.md` · 이 보고서이고, 모두 위 표 안입니다. 재작업 2의 기준선에는 리뷰 라운드 1의 산출물(`docs/reports/M119-review.md` · 그 리뷰가 사소 3 · 4로 고친 `docs/conventions.md`의 두 구절)이 커밋되지 않은 채 있습니다.

재작업 3이 고친 파일은 `hooks/tide-guard.sh` · `hooks/tide-guard.ps1` · `tests/multi-repo/run.sh` · `run.ps1` · `README.md` · `docs/conventions.md` · `docs/project-context.md` · 이 보고서이고, 모두 위 표 안입니다. 재작업 3의 기준선에는 리뷰 라운드 2의 산출물 `docs/reports/M119-review.md`가 커밋되지 않은 채 있습니다(이 단계는 고치지 않았습니다).

기준선은 이 단계 시작 때의 작업 트리이고, 그 트리에는 M117 · M118 두 사이클의 산출물(가드 두 사본의 낱말 스캐너 · `tests/multi-repo` 485케이스 · 규약 · 두 마일스톤 문서와 impl · 리뷰 보고서)과 M119 마일스톤 단계의 산출물(`docs/milestones/M119.md` · `docs/epics/E2.md`의 한 줄)이 커밋되지 않은 채 있습니다 — 세 사이클이 한 태그(v2.78.0)로 나가기로 해서(M119 배경 「M117 · M118 산출물의 처분」) git 기준으로는 위 파일들이 M117부터의 변경을 함께 담습니다.

## 테스트 결과

| 축 | 값의 출처 | 값 |
|---|---|---|
| 로컬에서 잰 값 | `axis-valued-locally` (pwsh 7.7.1 · Windows PowerShell 5.1.26100 · Git Bash `sh` — Windows 11 · Docker `alpine:latest`(BusyBox) · `ubuntu:24.04`(dash · mawk 1.3.4)) | 아래 「마지막 측정」 · 표 1 ~ 6 |
| 판정을 CI에 넘긴 축 | `axis-judged-by-ci` (`sh` — `dash` · `bash`, 잡 `posix` · macOS awk 지연 열네 꼴) | 릴리즈 단계에서 확인 |

**마지막 측정** — 재작업 3에서 이 보고서를 고친 뒤 작업 트리에서 다시 돌린 값입니다.

| 하니스 | 실행 환경 | 결과 |
|---|---|---|
| `tests/discover` 전수 | pwsh 7.7.1 | PASS=1092 FAIL=0 · 실행 머리 `# plan input: local` · README `cases:` 1092와 같음 |
| `tests/discover` 전수 | Windows PowerShell 5.1.26100 | PASS=1092 FAIL=0 |
| `tests/discover` Part F · G · L · P · U · V(바뀐 파일을 읽는 파트) | Git Bash `sh` | 185/0 · 37/0 · 13/0 · 47/0 · 7/0 · 73/0(부분 실행의 Part F는 `F1`이 빠져 선언 186보다 하나 적다) |
| `tests/multi-repo` | pwsh 7.7.1 · Windows PowerShell 5.1 · Git Bash `sh`(jq 없는 폴백) | 셋 다 PASS=612 FAIL=0 · README `cases:` 612와 같음 |
| `tests/site-includes` | pwsh 7.7.1 | PASS=57 FAIL=0 · README `cases:` 57과 같음 |

`dash` · `bash` 전수는 넘긴 축(`posix` 잡)이라 로컬에서 재지 않았습니다. Git Bash의 `tests/discover`는 이번 변경이 읽히는 파트(케이스 수 F · 규약 인용 G · 수 선언 L · 보고서 P · U · V)만 돌았습니다.

**첫 실행의 붉음 하나**(재작업 0) — 보고서를 둔 뒤 첫 `tests/discover`(pwsh 7)가 `L7`에서 붉었습니다(1091/1). 규약 「자루 읽기(M119)」 문단의 「**읽기 예외**는 셋이다」가 수 선언으로 잡혔고, 창이 다음 문단(「축 격자 대 정답」)의 동그라미 열거 아홉까지 이어져 3 대 9였습니다. 「세 가지다」로 고쳐 선언이 아니게 했습니다. 재작업 1의 마지막 측정은 첫 실행부터 모두 초록이었습니다.

실제 실행 확인(`measure-not-cached`) — 하니스는 캐시가 없는 스크립트입니다. 위 값은 재작업 3에서 이 보고서를 고친 뒤 한 실행씩 차례로 돈 결과 줄과 실행 시각입니다(2026-12-24 17:08 ~ 18:44 — `tests/discover` pwsh 7 17:08~17:11 · PS 5.1 17:11~17:14 · Git Bash 여섯 파트 17:42~18:08 · `tests/multi-repo` pwsh 7 18:08~18:15 · PS 5.1 18:15~18:25 · Git Bash `sh` 18:25~18:44 · `tests/site-includes` 18:44). 결과 줄마다 실행 환경 표지(`[runtime: PowerShell 7.7.1 Core]` · `[runtime: PowerShell 5.1.26100.10248 Desktop]` · sh의 「부분 결과(Part X)」)가 찍혔고, multi-repo의 총계 612는 이 재작업이 더한 서른다섯 케이스를 센 값이라 옛 트리의 값(577)일 수 없습니다. Git Bash 여섯 파트는 처음 실행에서 결과 줄을 거르는 패턴이 틀려(`result:`를 찾음) 값을 못 읽었고, 파일로 받아 다시 돌린 값입니다. 이 값들을 보고서에 적은 뒤 `tests/discover`를 pwsh 7에서 한 번 더 돌려 PASS=1092 FAIL=0을 확인했습니다(18:45~18:47).

**생명주기 상태표**(`lifecycle-state-table`) — 판정 조건이 바뀐 것은 가드의 쓰기 판정(두 사본 — 자루 읽기)과 `tests/multi-repo`의 새 케이스 · 기대를 바꾼 케이스입니다. 가드는 `.tide/phase` 값과 명령만 읽으므로, M117 표의 ⑴~⒇ 행은 입력이 그대로이고 처분도 M117 표(`docs/reports/M117-impl.md`)와 같습니다.

가드 행은 phase 값마다 빈 임시 디렉터리에 `.tide/phase`만 두고 작업 트리 사본(재작업 3 뒤)을 돌렸습니다(scratchpad `m119/lc/lc2.sh` · `lc2.ps1` — 재작업 3은 이 세션의 scratchpad로 옮겨 돌림). 꼴 열일곱은 다음과 같습니다(일곱째 · 여덟째는 재작업 1이, 아홉째부터 다섯은 재작업 2가, 뒤의 넷은 재작업 3이 더함).
- `echo "$(pwd)"; echo 'git push'`(자루 과잉 — 막음)
- `x=$(git tag -l)`(읽기 예외 — 통과)
- `echo "a \"b"; echo "$(case a in x|esac) echo "'";; esac)"; git -C "a b" push; echo "'"`(M118 리뷰 라운드 2 차단 1 — 막음)
- `git -C x> push`(붙은 `>` — 막음)
- `git -C "a b" status`(읽기 — 통과)
- `x="$(function f case a in a) :;; esac; git -c "a.b=c d" push)"`(사소 4 — 막음)
- `echo 'a'#'` 줄바꿈 `git tag v1` 줄바꿈 `#'`(M119 리뷰 라운드 0 차단 1 — 막음)
- `echo "$(case a in x|esac) echo "'";; esac)"; git -C "a b" tag -m -l v1; echo "'"`(차단 4 — 막음)
- 같은 머리 + `git -C "a b" tag "()"`(M119 리뷰 라운드 1 차단 1 — 막음)
- `1|%{git push}`(차단 2의 `{` `}` — 막음)
- `git '' push`(차단 2의 빈 따옴표 — 막음)
- 같은 머리 + `git -C "a b" tag é-l HEAD`(목록 옵션 예외의 같은 부류 — 막음)
- 같은 머리 + `git -C "a b" tag é -l`(그 짝 — 통과)
- `1|%{git stash > list}`(M119 리뷰 라운드 2 차단 1의 리다이렉트 대상 — 막음)
- `` 1|%{git tag `;} ``(차단 2의 백틱 이스케이프 — 막음)
- `git $null push`(권장 3의 변수 — 막음)
- `x=$(git stash list)`(차단 1의 짝 — 통과)

| 상태 | 사본에서 만든 방법 | 기대 | 실제 |
|---|---|---|---|
| ⑴ 사이클 중 — `tr-draft` `tr-impl` | 작업 트리 그대로 | multi-repo 새 케이스 · 기대를 바꾼 케이스 초록 | 마지막 측정의 multi-repo 세 러너 |
| ⑵~⒇ — M117 표의 같은 행 | 해당 없음(바뀌는 입력이 모두 가드 입력 밖이거나 phase만 바뀜 — 아래 가드 행) | 초록 | ⑴의 값 |
| ⒅ 대상 레포에서 새 규칙이 처음 도는 릴리즈 — ⑵ + `tr-downstream` + `tr-release-commit` | 문면 — 가드는 대상 레포의 `.tide/phase`만 읽고 같은 판정을 냅니다. `hooks/hooks.json`은 v2.77.0과 같습니다 | 대상 레포에서도 위 열일곱 꼴이 같은 판정 | 문서 근거(가드가 대상 레포 파일을 읽지 않는다) |
| 가드 — phase `idle` · `impl` · `review` · `debug` · `milestone` · `convert` · 목록 밖 값(`bogus`) | 사본 디렉터리에 그 값을 쓰고 위 열일곱 꼴을 넣음(sh는 Git Bash jq 없는 폴백, ps1은 pwsh 7 · PS 5.1) | 2 · 0 · 2 · 2 · 0 · 2 · 2 · 2 · 2 · 2 · 2 · 2 · 0 · 2 · 2 · 2 · 0 | 일곱 값 모두 세 실행 경로에서 2 · 0 · 2 · 2 · 0 · 2 · 2 · 2 · 2 · 2 · 2 · 2 · 0 · 2 · 2 · 2 · 0 |
| 가드 — phase `release` · 상태 파일 없음 | 같음 | 0 × 17 | 두 경우 모두 세 실행 경로에서 0 × 17 |
| 가드 실패 — 시간 한도 초과 · `sh` 없음 · 0과 2가 아닌 종료 | 해당 없음(`hooks/hooks.json`이 v2.77.0과 같아 처리가 바뀌지 않음) | 지나감(v2.77.0과 같음) | 문서 근거만(규약 「훅 시간 한도」 항) — 시간은 아래 표 6 |

**표 6 — 지연(`tests/guard-latency/measure.sh` 열네 꼴 · 초 · 작업 트리 최종 사본(재작업 1 뒤) · 모든 칸 rc가 기대와 같음 · 다른 측정 없이 한 환경씩 잼 · 2026-12-23 17:51 ~ 19:13)**

sh 세 환경은 `measure.sh`(jq 없는 폴백 · BusyBox는 Docker `alpine:latest`, dash + mawk는 Docker `ubuntu:24.04`, gawk는 Git Bash)입니다. PowerShell 두 환경은 같은 입력 파일을 ps1 사본에 먹이는 scratchpad 드라이버 `m118/lat/lat2.ps1`(`Stopwatch` · 프로세스 시작 포함 · 칸마다 900초 한도 — 넘은 칸 없음)로 쟀습니다. 「최대 비」는 64KB → 1MB 네 번의 두 배 비 가운데 가장 큰 값입니다. 「M118 재작업 2」 열은 M118 impl 보고서 표 3의 값이고, 새 꼴 둘(`bag-tail` · `bag-four`)의 BusyBox · PS 5.1 값은 같은 날 M118 재작업 2 사본(scratchpad `m119/r2-guard.*`)으로 이 사이클이 잰 값입니다 — M118 사본은 `bag-tail`의 쓰기를 보지 못해 rc 0을 냅니다.

| 환경 | 꼴 | 64KB | 128KB | 256KB | 512KB | 1MB | 최대 비 | M118 재작업 2 512KB |
|---|---|---|---|---|---|---|---|---|
| BusyBox | push-tail | 0.12 | 0.21 | 0.41 | 0.78 | 1.57 | 2.01 | 1.02 |
| BusyBox | git-run | 0.40 | 0.79 | 1.55 | 3.13 | 6.27 | 2.02 | 3.67 |
| BusyBox | x-lines | 0.69 | 1.36 | 2.61 | 5.19 | 10.51 | 2.03 | 5.56 |
| BusyBox | tag-list | 0.60 | 1.15 | 2.32 | 4.73 | 9.52 | 2.04 | 5.34 |
| BusyBox | subst-tail | 1.54 | 2.93 | 5.93 | 12.01 | 24.85 | 2.07 | 12.59 |
| BusyBox | cont-crlf | 1.77 | 3.66 | 7.24 | 13.92 | 31.62 | 2.27 | 15.10 |
| BusyBox | redir-head | 1.00 | 2.01 | 3.98 | 7.91 | 16.16 | 2.04 | 7.54 |
| BusyBox | quoted-git | 1.77 | 3.21 | 6.42 | 12.72 | 25.64 | 2.02 | 13.26 |
| BusyBox | quote-sep | 2.19 | 4.45 | 9.31 | 20.06 | 46.72 | 2.33 | 18.40 |
| BusyBox | cmt-lines | 2.68 | 5.25 | 10.47 | 20.77 | 46.21 | 2.22 | 17.97 |
| BusyBox | hd-body | 5.61 | 10.89 | 21.80 | 43.83 | 88.73 | 2.02 | 39.81 |
| BusyBox | scan-tail | 1.21 | 2.50 | 5.39 | 12.20 | 30.66 | 2.51 | 12.50 |
| BusyBox | bag-tail | 3.14 | 6.34 | 13.36 | 27.61 | 57.66 | 2.11 | 20.22 |
| BusyBox | bag-four | 8.68 | 19.41 | 39.18 | 96.40 | 195.86 | 2.46 | 68.80 |
| dash + mawk | push-tail | 0.04 | 0.05 | 0.08 | 0.13 | 0.29 | 2.23 | 0.16 |
| dash + mawk | git-run | 0.06 | 0.08 | 0.15 | 0.24 | 0.50 | 2.08 | 0.25 |
| dash + mawk | x-lines | 0.06 | 0.10 | 0.18 | 0.33 | 0.68 | 2.06 | 0.38 |
| dash + mawk | tag-list | 0.07 | 0.11 | 0.21 | 0.42 | 0.88 | 2.10 | 0.46 |
| dash + mawk | subst-tail | 0.23 | 0.34 | 0.69 | 1.54 | 3.27 | 2.23 | 1.95 |
| dash + mawk | cont-crlf | 0.25 | 0.28 | 0.50 | 0.89 | 1.85 | 2.08 | 0.95 |
| dash + mawk | redir-head | 0.16 | 0.17 | 0.27 | 0.57 | 1.04 | 2.11 | 0.66 |
| dash + mawk | quoted-git | 0.10 | 0.19 | 0.35 | 0.68 | 1.35 | 1.99 | 0.75 |
| dash + mawk | quote-sep | 0.16 | 0.29 | 0.56 | 1.13 | 2.21 | 2.02 | 1.05 |
| dash + mawk | cmt-lines | 0.12 | 0.21 | 0.39 | 0.76 | 1.49 | 1.96 | 0.63 |
| dash + mawk | hd-body | 0.34 | 0.66 | 1.37 | 2.88 | 5.82 | 2.10 | 2.73 |
| dash + mawk | scan-tail | 0.10 | 0.17 | 0.32 | 0.63 | 1.25 | 1.98 | 0.71 |
| dash + mawk | bag-tail | 0.22 | 0.41 | 0.87 | 1.85 | 3.74 | 2.13 | — |
| dash + mawk | bag-four | 0.74 | 1.46 | 2.85 | 5.95 | 12.57 | 2.11 | — |
| Git Bash gawk | push-tail | 0.79 | 0.81 | 0.91 | 0.97 | 1.24 | 1.28 | 1.08 |
| Git Bash gawk | git-run | 0.82 | 0.90 | 1.08 | 1.34 | 1.90 | 1.42 | 1.50 |
| Git Bash gawk | x-lines | 1.14 | 1.53 | 1.92 | 3.02 | 5.00 | 1.66 | 3.75 |
| Git Bash gawk | tag-list | 0.82 | 0.97 | 1.19 | 1.57 | 2.30 | 1.46 | 1.67 |
| Git Bash gawk | subst-tail | 1.03 | 1.09 | 1.46 | 2.17 | 3.76 | 1.73 | 2.69 |
| Git Bash gawk | cont-crlf | 1.09 | 1.28 | 1.84 | 2.86 | 5.11 | 1.79 | 3.46 |
| Git Bash gawk | redir-head | 0.86 | 1.08 | 1.17 | 1.63 | 2.39 | 1.47 | 1.87 |
| Git Bash gawk | quoted-git | 1.00 | 1.14 | 1.61 | 2.26 | 3.77 | 1.67 | 2.60 |
| Git Bash gawk | quote-sep | 1.47 | 1.66 | 2.23 | 3.26 | 5.31 | 1.63 | 3.34 |
| Git Bash gawk | cmt-lines | 1.43 | 1.56 | 2.13 | 3.23 | 5.32 | 1.65 | 3.22 |
| Git Bash gawk | hd-body | 1.62 | 2.15 | 3.26 | 5.37 | 9.67 | 1.80 | 5.36 |
| Git Bash gawk | scan-tail | 1.06 | 1.22 | 1.49 | 2.07 | 3.15 | 1.52 | 2.45 |
| Git Bash gawk | bag-tail | 1.11 | 1.36 | 1.94 | 3.20 | 5.55 | 1.73 | — |
| Git Bash gawk | bag-four | 1.97 | 2.85 | 4.65 | 8.53 | 15.90 | 1.86 | — |
| pwsh 7 | push-tail | 1.48 | 2.17 | 3.24 | 4.45 | 6.96 | 1.56 | 5.11 |
| pwsh 7 | git-run | 3.40 | 4.62 | 7.73 | 14.73 | 42.48 | 2.88 | 17.97 |
| pwsh 7 | x-lines | 1.44 | 2.07 | 3.23 | 5.15 | 9.87 | 1.92 | 6.15 |
| pwsh 7 | tag-list | 3.27 | 4.05 | 6.12 | 9.45 | 16.33 | 1.73 | 11.30 |
| pwsh 7 | subst-tail | 2.89 | 4.87 | 8.06 | 13.55 | 26.87 | 1.98 | 16.31 |
| pwsh 7 | cont-crlf | 1.64 | 2.63 | 3.84 | 6.72 | 12.12 | 1.80 | 7.50 |
| pwsh 7 | redir-head | 2.35 | 3.30 | 4.39 | 5.87 | 9.00 | 1.53 | 6.98 |
| pwsh 7 | quoted-git | 5.01 | 6.51 | 10.53 | 19.12 | 39.80 | 2.08 | 23.70 |
| pwsh 7 | quote-sep | 9.33 | 15.69 | 31.05 | 59.70 | 118.13 | 1.98 | 71.42 |
| pwsh 7 | cmt-lines | 4.95 | 6.89 | 11.02 | 19.59 | 36.09 | 1.84 | 22.02 |
| pwsh 7 | hd-body | 8.99 | 14.34 | 27.79 | 51.46 | 96.91 | 1.94 | 61.16 |
| pwsh 7 | scan-tail | 8.99 | 15.31 | 29.18 | 57.33 | 113.73 | 1.98 | 67.46 |
| pwsh 7 | bag-tail | 3.57 | 5.48 | 8.55 | 13.99 | 24.88 | 1.78 | — |
| pwsh 7 | bag-four | 8.14 | 12.71 | 22.61 | 42.43 | 83.06 | 1.96 | — |
| PS 5.1 | push-tail | 1.08 | 1.41 | 2.08 | 3.63 | 6.70 | 1.85 | 4.34 |
| PS 5.1 | git-run | 3.24 | 6.35 | 12.80 | 29.33 | 75.38 | 2.57 | 36.39 |
| PS 5.1 | x-lines | 0.67 | 0.76 | 1.00 | 1.35 | 2.25 | 1.67 | 1.68 |
| PS 5.1 | tag-list | 3.06 | 5.42 | 10.06 | 19.14 | 37.56 | 1.96 | 23.50 |
| PS 5.1 | subst-tail | 1.71 | 2.72 | 5.00 | 9.16 | 17.87 | 1.95 | 11.04 |
| PS 5.1 | cont-crlf | 0.78 | 0.91 | 1.29 | 1.84 | 3.16 | 1.72 | 2.19 |
| PS 5.1 | redir-head | 2.36 | 3.90 | 7.08 | 13.37 | 25.89 | 1.94 | 16.26 |
| PS 5.1 | quoted-git | 7.75 | 15.36 | 30.21 | 61.73 | 129.93 | 2.10 | 76.13 |
| PS 5.1 | quote-sep | 10.31 | 19.81 | 38.09 | 74.97 | 149.72 | 2.00 | 92.18 |
| PS 5.1 | cmt-lines | 4.71 | 8.45 | 16.44 | 31.83 | 62.43 | 1.96 | 37.85 |
| PS 5.1 | hd-body | 8.48 | 16.44 | 31.06 | 60.69 | 119.23 | 1.96 | 67.59 |
| PS 5.1 | scan-tail | 9.42 | 18.20 | 35.13 | 69.82 | 138.19 | 1.99 | 82.95 |
| PS 5.1 | bag-tail | 3.15 | 5.55 | 10.35 | 19.74 | 41.10 | 2.08 | 18.48 |
| PS 5.1 | bag-four | 19.90 | 38.61 | 76.40 | 147.95 | 292.68 | 1.98 | 145.17 |

- 지연 고침 앞의 사본은 표가 아니라 위 「태스크별 수행 내용」 T02 · T03에 적었습니다(pwsh 7 `bag-tail` 128KB 233.8초 · BusyBox `tag-list` 512KB 9.33초 등). 표 6은 그 고침 뒤 사본입니다.
- PS 5.1 · pwsh 7의 M118 꼴이 M118 값보다 짧은 것은 이 사이클이 그 길을 바꾸지 않았으므로 측정 때 기계 상태의 차이로 봅니다 — 2026-12-22에 잰 `bag-four`의 M118 사본 값(PS 5.1 145.17초)과 재작업 전 사본 값(144.01초)이 거의 같았습니다.
- **재작업 1 전후**: 같은 드라이버 · 같은 입력으로 잰 재작업 전 사본(2026-12-22)과 견주어 512KB 칸마다 차이가 -4% ~ +5%입니다(가장 큰 늘음은 PS 5.1 `bag-tail` 18.79 → 19.74초 · `scan-tail` 67.40 → 69.82초, BusyBox `bag-four` 94.64 → 96.40초). 새 표지 검사는 줄마다 정규식 한 번 · `index` 한 번이고, 둥근 따옴표 검사는 낱말 가르기의 글자마다 비교 한 번이며, CR을 지운 읽기는 CR이 든 명령에서만 돕니다(열네 꼴 가운데 CR이 든 꼴은 `cont-crlf` 하나).
- **CR을 지운 읽기의 최악 비용**(열네 꼴 밖 · 따로 잼): CR이 있고 쓰기가 없어 자루가 모든 읽기를 끝까지 도는 꼴로 `bag-four`의 `x `를 `x` CR 공백으로 바꾼 512KB 꼴(`m119/lat4/cr/`)을 재작업 전 사본과 함께 쟀습니다. sh 사본은 Git Bash gawk 9.98 → 12.48초 · dash + mawk 8.41 → 10.52초 · BusyBox 136 → 160초(정수 초)로 18 ~ 25% 늘었고, ps1 사본은 pwsh 7 65.02 → 66.28초 · PS 5.1 193.12 → 192.07초로 차이가 없었습니다. 모두 rc 0이고 훅 시간 한도 600초 안입니다. 같은 꼴의 CR 없는 `bag-four`는 gawk 8.38 · mawk 6.04 · BusyBox 96 · pwsh 7 43.01 · PS 5.1 148.99초였습니다.
- 표지 추적기가 끝까지 도는 꼴의 선형성은 직접 불러 따로 쟀습니다 — `git log ` + `'x' `×N + `(push)`에서 pwsh 7 `Test-BagMark`가 64KB 0.24초 · 512KB 1.43초 · 1MB 2.47초입니다(scratchpad `m119/lin.ps1`).

**표 6-R2 — 재작업 2 뒤 지연(512KB · 초 · 자루가 끝까지 도는 꼴과 따옴표 · 주석 · heredoc 꼴 여섯 · 같은 실행 안에서 재작업 1 사본과 견줌)**

| 환경 | 꼴 | 재작업 1 사본 | 작업 트리 사본 | 비 |
|---|---|---|---|---|
| pwsh 7 | tag-list | 10.42 | 11.12 | 1.07 |
| pwsh 7 | quote-sep | 66.49 | 63.62 | 0.96 |
| pwsh 7 | cmt-lines | 22.52 | 21.28 | 0.94 |
| pwsh 7 | hd-body | 56.49 | 54.50 | 0.96 |
| pwsh 7 | bag-tail | 15.45 | 16.40 | 1.06 |
| pwsh 7 | bag-four | 46.34 | 45.67 | 0.99 |
| PS 5.1 | tag-list | 21.19 | 21.04 | 0.99 |
| PS 5.1 | quote-sep | 79.39 | 76.88 | 0.97 |
| PS 5.1 | cmt-lines | 34.20 | 34.78 | 1.02 |
| PS 5.1 | hd-body | 65.34 | 63.96 | 0.98 |
| PS 5.1 | bag-tail | 21.99 | 21.03 | 0.96 |
| PS 5.1 | bag-four | 164.87 | 149.17 | 0.90 |
| BusyBox | tag-list | 4.74 | 4.93 | 1.04 |
| BusyBox | quote-sep | 20.14 | 20.18 | 1.00 |
| BusyBox | cmt-lines | 20.52 | 20.87 | 1.02 |
| BusyBox | hd-body | 44.21 | 44.95 | 1.02 |
| BusyBox | bag-tail | 28.88 | 29.14 | 1.01 |
| BusyBox | bag-four | 100.47 | 102.39 | 1.02 |
| dash + mawk | tag-list | 0.45 | 0.44 | 0.98 |
| dash + mawk | quote-sep | 1.19 | 1.22 | 1.03 |
| dash + mawk | cmt-lines | 0.75 | 0.81 | 1.08 |
| dash + mawk | hd-body | 2.85 | 3.07 | 1.08 |
| dash + mawk | bag-tail | 1.87 | 1.95 | 1.04 |
| dash + mawk | bag-four | 6.25 | 6.28 | 1.00 |
| Git Bash gawk | tag-list | 1.61 | 1.74 | 1.08 |
| Git Bash gawk | quote-sep | 3.42 | 3.49 | 1.02 |
| Git Bash gawk | cmt-lines | 3.69 | 3.79 | 1.03 |
| Git Bash gawk | hd-body | 5.92 | 5.86 | 0.99 |
| Git Bash gawk | bag-tail | 3.23 | 3.34 | 1.03 |
| Git Bash gawk | bag-four | 8.71 | 9.07 | 1.04 |

- 꼴은 재작업 2가 바꾼 길을 지나는 것만 골랐습니다 — 자루가 끝까지 도는 `bag-tail` · `bag-four`, 따옴표 · 주석 · heredoc 본문이 많아 자루의 낱말 가르기(꼬리 · 낱말 표지)와 표지 추적기(`'…'` 안의 `"`)를 도는 `quote-sep` · `cmt-lines` · `hd-body`, `tag` 낱말이 많은 `tag-list`. 다섯 환경 모두 rc가 기대와 같습니다. 드라이버는 표 6과 같고(`m118/lat/lat2.ps1` · `tests/guard-latency/measure.sh` — Docker `alpine:latest` · `ubuntu:24.04`), 실행은 한 번에 하나씩 차례로 돌렸습니다(scratchpad `m119/lat5/`).
- 같은 실행 안의 비는 0.90 ~ 1.08입니다. BusyBox · dash + mawk의 `bag-tail` · `bag-four`와 dash + mawk의 `tag-list` · `quote-sep`은 sh 사본의 마지막 고침(`if (pd) { td = 1; pd = 0 }` — 개요 아래 재작업 2 항) 뒤 다시 잰 값이고, 나머지 sh 칸(Git Bash gawk 전부 · BusyBox와 dash + mawk의 남은 칸)은 그 고침 앞 사본의 값입니다 — 고침은 글자마다 하던 대입 하나를 빼는 것이라 그 칸들은 위쪽 어림입니다. ps1 사본은 그 고침과 무관합니다.
- pwsh 7의 재작업 1 사본 `tag-list` · `quote-sep`(첫 둘)은 이 세션의 가벼운 파이썬 편집과 겹쳐 돌았습니다. 표 6의 같은 칸(9.45 · 59.70초)보다 길게 나온 것은 그 때문으로 봅니다.
- 기준 9 대조: 512KB에서 Git Bash gawk(최대 9.07초) · dash + mawk(6.28초)는 10초 이하입니다. BusyBox `bag-four`는 102.39초로 M118 값(표 6의 마지막 열 68.80초)의 1.49배입니다 — 같은 실행의 재작업 1 사본은 1.46배이고 표 6에서는 1.40배였으니, 실행마다의 흔들림(±5%)이 1.5배 선 가까이에 걸쳐 있습니다. PS 5.1은 M118 값의 1.5배 이하이고, pwsh 7은 표 6과 같이 10초를 넘는 칸이 남습니다(사용자 결정 2026-12-23으로 경계).
- 크기를 두 배로 할 때의 비(표 6의 「배」 열)는 재작업 2에서 다시 재지 않았습니다. 바꾼 코드는 글자마다 · 낱말마다 상수 일을 더하고(sh 표지 둘 · ps1 `IndexOf` 둘과 앞 글자 하나), ps1의 꼬리 검사는 마지막 낱말 끝에서 정규식을 한 번 맞출 뿐이라 선형이 바뀌지 않을 것으로 봅니다(어림 · 재지 않음).

**표 6-R3 — 재작업 3 뒤 지연(512KB · 초 · 표 6-R2와 같은 여섯 꼴 · 같은 실행 안에서 재작업 2 사본과 견줌 · 2026-12-24 16:38 ~ 17:08)**

| 환경 | 꼴 | 재작업 2 사본 | 작업 트리 사본 | 비 |
|---|---|---|---|---|
| pwsh 7 | tag-list | 11.50 | 10.72 | 0.93 |
| pwsh 7 | quote-sep | 67.55 | 65.18 | 0.96 |
| pwsh 7 | cmt-lines | 22.55 | 21.13 | 0.94 |
| pwsh 7 | hd-body | 57.07 | 57.13 | 1.00 |
| pwsh 7 | bag-tail | 16.73 | 17.51 | 1.05 |
| pwsh 7 | bag-four | 48.58 | 46.21 | 0.95 |
| PS 5.1 | tag-list | 21.15 | 21.91 | 1.04 |
| PS 5.1 | quote-sep | 85.32 | 85.67 | 1.00 |
| PS 5.1 | cmt-lines | 34.38 | 33.44 | 0.97 |
| PS 5.1 | hd-body | 67.52 | 62.55 | 0.93 |
| PS 5.1 | bag-tail | 21.85 | 20.49 | 0.94 |
| PS 5.1 | bag-four | 160.10 | 155.30 | 0.97 |
| BusyBox | tag-list | 4.98 | 4.98 | 1.00 |
| BusyBox | quote-sep | 21.25 | 21.10 | 0.99 |
| BusyBox | cmt-lines | 21.17 | 21.58 | 1.02 |
| BusyBox | hd-body | 46.09 | 46.29 | 1.00 |
| BusyBox | bag-tail | 28.94 | 29.44 | 1.02 |
| BusyBox | bag-four | 103.24 | 103.87 | 1.01 |
| dash + mawk | tag-list | 0.45 | 0.44 | 0.98 |
| dash + mawk | quote-sep | 1.21 | 1.19 | 0.98 |
| dash + mawk | cmt-lines | 0.83 | 0.79 | 0.95 |
| dash + mawk | hd-body | 3.07 | 3.02 | 0.98 |
| dash + mawk | bag-tail | 2.02 | 1.99 | 0.99 |
| dash + mawk | bag-four | 6.69 | 6.62 | 0.99 |
| Git Bash gawk | tag-list | 1.80 | 1.79 | 0.99 |
| Git Bash gawk | quote-sep | 3.54 | 3.57 | 1.01 |
| Git Bash gawk | cmt-lines | 3.82 | 3.82 | 1.00 |
| Git Bash gawk | hd-body | 6.29 | 5.95 | 0.95 |
| Git Bash gawk | bag-tail | 3.38 | 3.41 | 1.01 |
| Git Bash gawk | bag-four | 9.19 | 9.20 | 1.00 |

- 드라이버 · 꼴은 표 6-R2와 같고(`m118/lat/lat2.ps1` · `tests/guard-latency/measure.sh` — Docker `alpine:latest` · `ubuntu:24.04` · Git Bash), 두 사본을 환경마다 차례로 한 번씩 돌렸습니다(scratchpad `m119/lat6/chain.sh`). 다섯 환경 모두 rc가 기대와 같습니다. 같은 실행 안의 비는 0.93 ~ 1.05입니다 — 재작업 3은 글자마다 상수 일을 바꾸고(sh는 표지 둘을 `pv` 하나로 합침) ps1은 예외가 서는 낱말에서만 사이 글자를 한 번 맞춥니다.
- 기준 9 대조: 512KB에서 Git Bash gawk(최대 9.20초) · dash + mawk(6.62초)는 10초 이하입니다. **BusyBox `bag-four`는 103.87초로 M118 값(68.80초)의 1.51배입니다** — 같은 실행의 재작업 2 사본도 103.24초(1.50배)였고, 표 6-R2에서는 102.39초(1.49배)였습니다. 재작업 3이 더한 시간은 같은 실행 안에서 1.01배이고, 실행마다의 흔들림이 1.5배 선에 걸쳐 이 실행에서는 선을 넘었습니다. PS 5.1은 M118 값의 1.5배 이하이고, pwsh 7은 10초를 넘는 칸이 남습니다(사용자 결정 2026-12-23으로 경계 — BusyBox는 그 결정 밖입니다).
- 크기를 두 배로 할 때의 비는 재작업 3에서도 다시 재지 않았습니다(표 6-R2 아래와 같은 까닭 — 어림 · 재지 않음).

## 되돌림 실측

가드 두 사본의 작업 트리 최종 사본(재작업 3 뒤 — 표는 재작업 3에서 모든 행을 다시 쟀습니다)에서 한 부분씩 깬 사본을 만들어 `tests/multi-repo` 케이스를 먹였습니다. 사본은 행마다 기준선에서 새로 만들었습니다(scratchpad `m119/rev/mk.py` · `mk2.py` · `port.py` — 깬 자리마다 앵커가 있는지 단언하고, 사본이 기준선과 다른지 확인). 케이스는 두 러너에서 뽑았습니다 — sh 560케이스(`run.sh`의 `chk2` 줄 · Docker `ubuntu:24.04` dash + mawk · `drvd.sh`) · ps1 587케이스(`run.ps1`의 `Check` 줄 · pwsh 7 · Windows PowerShell 5.1 · `drv.ps1`). 기준선은 sh 0/560 · ps1 0/587입니다(ps1의 `blocks commit` · `blocks tag` 두 케이스는 추출 산물이라 뺐습니다 — 실행할 명령이 러너 변수에서 나오는 케이스). 붉은 케이스는 기준선에서 초록이던 케이스만 셉니다.

- **M119 행**(마흔)은 자루 읽기와 불확실 표지 스물 · 덧읽기 셋(줄 잇기 · 백틱 · CR) · 낱말 규칙 하나(둥근 따옴표) · 읽기 예외 여섯을 하나씩 깬 행과, 과잉을 키우는 적대 행 셋입니다. 재작업 1이 더한 다섯(`m-hashglue` · `m-stopparse` · `rd-cr` · `rd-curly` · `ex-tag-value`)은 리뷰 라운드 0 차단 넷의 고침을, 재작업 2가 더한 다섯(`ex-tag-tail` · `m-brace` · `m-emptyq` · `m-dqsq` · `ex-tag-dirty`)은 리뷰 라운드 1 차단 둘과 그 같은 부류의 고침을 하나씩 깹니다. 재작업 2의 새 표지가 같은 명령에 함께 서서 붉은 케이스가 줄어든 행이 넷입니다 — `m-pbrace`(`mr119-04`가 빠져 0 · 아래 세 요소) · `m-btick`(`mr118-133`이 빠짐 — 그 명령은 `'…'` 안에 `"`를 가진다) · `m-glued`(`mr117-89` `git tag {fd}>x`가 빠짐 — `{` `}` 표지) · `m-hashglue`(`mr119-55`가 빠짐 — `'…'` 안의 `"`). `ex-tag-last` · `adv-tag-any`는 새 음성 통제 `mr119-75` · `76`으로 붉은 케이스가 늘었습니다. 표지 행 `m-paren` · `m-rsv`는 빠른 길 검사(sh `mark()`의 줄마다 검사 · ps1 `IndexOfAny` · `$script:bagRsvRe`)와 추적기를 함께 깹니다 — 한쪽만 깨면 다른 쪽이 같은 표지를 봅니다. 재작업 3이 더한 일곱(`rw3-gap` · `rw3-wdirty` · `rw3-wword` · `rw3-tail-redir` · `rw3-tail-bt` · `rw3-bt-eos` · `m-var`)은 리뷰 라운드 2 차단 둘 · 권장 하나의 고침을 하나씩 깹니다 — `rw3-bt-eos`는 적대 행이고(명령 끝 백틱 규칙을 지우면 음성 통제 `mr119-76` · `122`가 붉습니다), `ex-tag-dirty`는 재작업 3의 깨끗한 낱말 검사까지 함께 지웁니다. 재작업 3의 변수 표지가 같은 명령에 함께 서서 `m-hashglue`에서 `mr119-56`(`echo $x.y#…`)이 빠졌고, `rd-btj`는 재작업 3의 케이스 `mr119-124` · `125`로 붉습니다.
- **M118 행**(`m18:` 쉰셋)은 M118 재작업 2의 되돌림 사본 53개에 이번 사이클의 자루 읽기 덩어리를 그대로 끼운 사본입니다(`port.py` — 두 사본 모두 M118 재작업 2 사본 대비 순수 추가 덩어리 둘). 깬 것 · 축은 M118 impl 보고서의 같은 행입니다.
- 세 실행 경로의 붉은 집합은 `adv-nomark`(ps1만 붉는 케이스 둘 — `git cat-file commit HEAD` · `git tag > /tmp/t.txt`, sh 러너는 이 둘을 `chk2`가 아닌 `chk`로 둬 뽑지 않았습니다) · `rw3-tail-bt`(아래)와 `m18:ordinal` · `m18:ordinal-read`를 빼고 행마다 같습니다. `rw3-tail-bt`는 sh 여섯 · ps1 셋입니다 — ps1의 이은 읽기는 백틱을 지운 뒤 꼬리를 보므로 백틱 뒤가 따옴표인 꼴(`mr119-108` · `111` · `112`)을 이은 읽기가 막고, sh의 이은 읽기는 백틱 자리를 꼬리 상태에 남겨 그 사본에서 예외가 섭니다. 깬 사본에서만 보이는 차이이고, 작업 트리 사본의 판정은 31416꼴에서 같습니다. 뒤의 둘은 M118에서와 같이 갈립니다 — `ordinal`은 pwsh 7에서만, `ordinal-read`는 PS 5.1에서만 붉습니다(까닭은 M118 impl 보고서의 같은 행).

<!-- reversal-table:start -->
<!-- reversal-table-main: mr119-06 mr119-08 mr119-10 mr119-14 mr119-16 mr119-22 mr119-24 mr119-26 mr119-50 mr119-52 mr119-54 mr119-59 mr119-64 mr119-84 -->

| 행 이름 | 깬 것 | 축 | 붉은 케이스 | 결과 |
|---|---|---|---|---|
| base | 교란 없음(작업 트리 최종 사본 · 재작업 3) | broken | — | sh 0/560 · ps1 pwsh 7 0/587 · PS 5.1 0/587(추출 산물 둘 제외) |
| bag-off | 자루 읽기 호출을 지움(sh `bag_awk` 호출 · ps1 `Test-Bag` 블록) | broken | mr117-75;mr117-89;mr117-90;mr117-91;mr117-92;mr117-93;mr118-133;mr119-00;mr119-02;mr119-04;mr119-06;mr119-08;mr119-10;mr119-12;mr119-14;mr119-16;mr119-18;mr119-20;mr119-22;mr119-24;mr119-26;mr119-34;mr119-35;mr119-37;mr119-39;mr119-41;mr119-43;mr119-44;mr119-46;mr119-48;mr119-50;mr119-53;mr119-54;mr119-55;mr119-56;mr119-59;mr119-61;mr119-62;mr119-64;mr119-66;mr119-67;mr119-69;mr119-70;mr119-71;mr119-72;mr119-73;mr119-74;mr119-77;mr119-78;mr119-79;mr119-81;mr119-82;mr119-84;mr119-86;mr119-87;mr119-88;mr119-89;mr119-92;mr119-93;mr119-94;mr119-95;mr119-96;mr119-97;mr119-98;mr119-99;mr119-100;mr119-101;mr119-102;mr119-103;mr119-104;mr119-105;mr119-106;mr119-107;mr119-108;mr119-109;mr119-110;mr119-111;mr119-112;mr119-113;mr119-114;mr119-115;mr119-116;mr119-117;mr119-124;mr119-125 | sh 85/560 · ps1 pwsh 7 85/587 · PS 5.1 85/587 |
| m-csub | `$(` 표지 검사를 지움 | broken | mr119-00;mr119-48;mr119-106 | sh 3/560 · ps1 pwsh 7 3/587 · PS 5.1 3/587 |
| m-btick | 백틱 표지 검사를 지움 | broken | mr119-02;mr119-37 | sh 2/560 · ps1 pwsh 7 2/587 · PS 5.1 2/587 |
| m-pbrace | `${` 표지 검사를 지움 | broken | — | sh 0/560 · ps1 pwsh 7 0/587 · PS 5.1 0/587 |
| m-arith | `$[` 표지 검사를 지움 | broken | mr119-06 | sh 1/560 · ps1 pwsh 7 1/587 · PS 5.1 1/587 |
| m-ansi | `$'` 표지 검사를 지움 | broken | mr119-08 | sh 1/560 · ps1 pwsh 7 1/587 · PS 5.1 1/587 |
| m-hd | `<<` 표지 검사를 지움 | broken | mr119-10 | sh 1/560 · ps1 pwsh 7 1/587 · PS 5.1 1/587 |
| m-psblk | `<#` 표지 검사를 지움 | broken | — | sh 0/560 · ps1 pwsh 7 0/587 · PS 5.1 0/587 |
| m-pshs-sq | `@'` 표지 검사를 지움 | broken | mr119-14 | sh 1/560 · ps1 pwsh 7 1/587 · PS 5.1 1/587 |
| m-pshs-dq | `@"` 표지 검사를 지움 | broken | mr119-16 | sh 1/560 · ps1 pwsh 7 1/587 · PS 5.1 1/587 |
| m-cont | 줄 잇기 표지 검사를 지움 | broken | mr117-75;mr119-18 | sh 2/560 · ps1 pwsh 7 2/587 · PS 5.1 2/587 |
| m-glued | 낱말에 붙은 `<` `>` 표지 검사를 지움 | broken | mr117-90;mr117-91;mr117-92;mr117-93;mr119-20;mr119-39 | sh 6/560 · ps1 pwsh 7 6/587 · PS 5.1 6/587 |
| m-paren | 따옴표 밖 괄호 표지를 지움(빠른 길 검사와 추적기 둘 다) | broken | mr119-22 | sh 1/560 · ps1 pwsh 7 1/587 · PS 5.1 1/587 |
| m-rsv | 홀로 선 예약어 표지를 지움(빠른 길 검사와 추적기 둘 다) | broken | mr119-24 | sh 1/560 · ps1 pwsh 7 1/587 · PS 5.1 1/587 |
| m-unbal | 닫히지 않은 따옴표 표지를 지움 | broken | mr119-26 | sh 1/560 · ps1 pwsh 7 1/587 · PS 5.1 1/587 |
| rd-cont | 줄 잇기를 이은 읽기를 지움(잇지 않은 읽기만 남김) | broken | mr119-50 | sh 1/560 · ps1 pwsh 7 1/587 · PS 5.1 1/587 |
| rd-btj | 백틱에서 이은 읽기를 지움(가른 읽기만 남김) | broken | mr119-124;mr119-125 | sh 2/560 · ps1 pwsh 7 2/587 · PS 5.1 2/587 |
| ex-tag-last | 읽기 예외 「명령 맨 끝의 `tag`」를 지움 | broken | mr119-32;mr119-75;mr119-76;mr119-122 | sh 4/560 · ps1 pwsh 7 4/587 · PS 5.1 4/587 |
| ex-tag-tail | 맨 끝 `tag` 예외의 꼬리 검사(재작업 2)를 지움 | broken | mr119-69;mr119-70;mr119-71;mr119-72;mr119-73;mr119-74;mr119-107;mr119-108;mr119-109;mr119-110;mr119-111;mr119-112 | sh 12/560 · ps1 pwsh 7 12/587 · PS 5.1 12/587 |
| m-brace | 표지 `{` `}`(재작업 2)를 지움 | broken | mr119-77;mr119-78;mr119-79;mr119-92;mr119-93;mr119-94;mr119-95;mr119-96;mr119-97;mr119-98 | sh 10/560 · ps1 pwsh 7 10/587 · PS 5.1 10/587 |
| m-emptyq | 표지 빈 `''` · `""`(재작업 2)를 지움 | broken | mr119-81;mr119-82 | sh 2/560 · ps1 pwsh 7 2/587 · PS 5.1 2/587 |
| m-dqsq | 표지 `'…'` 안의 `"`(재작업 2)를 지움 | broken | mr119-84 | sh 1/560 · ps1 pwsh 7 1/587 · PS 5.1 1/587 |
| ex-stash | 읽기 예외 「`stash list` · `show` · `create`」를 지움 | broken | mr117-33;mr119-33;mr119-119;mr119-120 | sh 4/560 · ps1 pwsh 7 4/587 · PS 5.1 4/587 |
| m-hashglue | 낱말에 붙은 `#` 표지 검사를 지움(재작업 1) | broken | mr119-54 | sh 1/560 · ps1 pwsh 7 1/587 · PS 5.1 1/587 |
| m-stopparse | `--%` 표지 검사를 지움(재작업 1) | broken | mr119-59 | sh 1/560 · ps1 pwsh 7 1/587 · PS 5.1 1/587 |
| rd-cr | CR을 모두 지운 읽기를 지움(CR에서 가른 읽기만 남김 · 재작업 1) | broken | mr119-61;mr119-62 | sh 2/560 · ps1 pwsh 7 2/587 · PS 5.1 2/587 |
| rd-curly | 둥근 따옴표 U+2018 ~ U+201E를 지우지 않고 가름(재작업 1) | broken | mr119-64 | sh 1/560 · ps1 pwsh 7 1/587 · PS 5.1 1/587 |
| ex-tag-value | `tag` 읽기 예외의 「값 없는 옵션 · `--이름=값`만 지남」 조건을 지움(재작업 1) | broken | mr119-66;mr119-67 | sh 2/560 · ps1 pwsh 7 2/587 · PS 5.1 2/587 |
| ex-tag-dirty | 예외가 읽는 낱말의 더러움 검사 전체(재작업 2의 둥근 따옴표 · ASCII 밖 글자와 재작업 3의 깨끗한 낱말 — sh `TD` · `SF`, ps1 `Test-BagDirty`)를 지움 — 목록 옵션 예외 · stash 예외에서 | broken | mr119-86;mr119-87;mr119-88;mr119-89;mr119-92;mr119-93;mr119-94;mr119-95;mr119-96;mr119-97;mr119-98;mr119-99;mr119-100;mr119-101;mr119-102;mr119-103;mr119-104;mr119-105;mr119-106;mr119-113 | sh 20/560 · ps1 pwsh 7 20/587 · PS 5.1 20/587 |
| ex-tag-lo | 읽기 예외 「목록 옵션이 든 `tag`」를 지움 | broken | mr119-31;mr119-68;mr119-90;mr119-91;mr119-118;mr119-121;이전 케이스 `git tag -l {>x}` | sh 7/560 · ps1 pwsh 7 7/587 · PS 5.1 7/587 |
| rw3-gap | 예외 낱말의 앞 구분자 · 지운 글자 표지(재작업 3 — sh `pv` 2 · ps1 사이 글자 검사)를 지움 | broken | mr119-92;mr119-93;mr119-94;mr119-95;mr119-96;mr119-99;mr119-100;mr119-101;mr119-102;mr119-103;mr119-106 | sh 11/560 · ps1 pwsh 7 11/587 · PS 5.1 11/587 |
| rw3-wdirty | 예외 낱말 안의 지운 따옴표 · 역슬래시 · 백틱과 글자 집합 검사(재작업 3 — sh `td` · `SF` · ps1 `bagSafeRe`)를 지움 | broken | mr119-97;mr119-98;mr119-104;mr119-105;mr119-113 | sh 5/560 · ps1 pwsh 7 5/587 · PS 5.1 5/587 |
| rw3-wword | 쓰기 낱말 자신의 깨끗함 검사(재작업 3)를 지움 | broken | — | sh 0/560 · ps1 pwsh 7 0/587 · PS 5.1 0/587 |
| rw3-tail-redir | 맨 끝 `tag`의 끝 글자에 `<` `>` · `&>`를 되돌림(재작업 3 이전) | broken | — | sh 0/560 · ps1 pwsh 7 0/587 · PS 5.1 0/587 |
| rw3-tail-bt | 맨 끝 `tag`의 끝 글자에 백틱을 되돌림(재작업 3 이전 · ps1은 꼬리 시작도 홀로 선 백틱 뒤로) | broken | mr119-107;mr119-108;mr119-109;mr119-110;mr119-111;mr119-112 | sh 6/560 · ps1 pwsh 7 3/587 · PS 5.1 3/587 |
| rw3-bt-eos | 명령의 마지막 글자인 백틱을 끝으로 보는 규칙(재작업 3)을 지움 | adversarial | mr119-76;mr119-122 | sh 2/560 · ps1 pwsh 7 2/587 · PS 5.1 2/587 |
| m-var | 변수 · 매개변수 표지(재작업 3)를 지움 | broken | mr119-114;mr119-115;mr119-116;mr119-117 | sh 4/560 · ps1 pwsh 7 4/587 · PS 5.1 4/587 |
| adv-nomark | 표지 검사를 건너뛰어 후보면 늘 막게 바꿈(신뢰 집합을 비운 꼴) | adversarial | mr117-29;mr117-35;mr117-49;mr117-50;mr117-51;mr117-52;mr117-55;mr117-56;mr117-70;mr117-71;mr117-72;mr117-113;mr117-114;mr117-130;mr117-131;mr117-132;mr117-133;mr118-165;mr119-28;mr119-29;mr119-30;mr119-58;이전 케이스 `git cat-file commit HEAD`;이전 케이스 `git tag 2>/dev/null`;이전 케이스 `git tag > /tmp/t.txt` | sh 23/560 · ps1 pwsh 7 25/587 · PS 5.1 25/587 |
| adv-even-join | 짝수 개 역슬래시 뒤의 줄바꿈도 줄 잇기로 이음 | adversarial | mr119-52 | sh 1/560 · ps1 pwsh 7 1/587 · PS 5.1 1/587 |
| adv-tag-any | `tag`의 두 읽기 예외(맨 끝 · 목록 옵션)를 함께 지움 | adversarial | mr119-31;mr119-32;mr119-68;mr119-75;mr119-76;mr119-90;mr119-91;mr119-118;mr119-121;mr119-122;이전 케이스 `git tag -l {>x}` | sh 11/560 · ps1 pwsh 7 11/587 · PS 5.1 11/587 |
| m18:amp-redir | `&>`의 `&`도 명령 자리를 엶(재작업 1 동작) | broken | — | sh 0/560 · ps1 pwsh 7 0/587 · PS 5.1 0/587 |
| m18:ansi | `$'…'` · `$"…"`를 따옴표로 열지 않음 | broken | — | sh 0/560 · ps1 pwsh 7 0/587 · PS 5.1 0/587 |
| m18:ar-quote | 산술 셋(`$(( ))` · `(( ))` · `$[ ]`) 안의 따옴표 · 역슬래시를 글자로 읽음(재작업 1 동작) | broken | — | sh 0/560 · ps1 pwsh 7 0/587 · PS 5.1 0/587 |
| m18:arith-d | `$((`를 산술로 숨기지 않음 | broken | — | sh 0/560 · ps1 pwsh 7 0/587 · PS 5.1 0/587 |
| m18:arith-old | 옛 산술 `$[ ]`를 숨기지 않음 | broken | — | sh 0/560 · ps1 pwsh 7 0/587 · PS 5.1 0/587 |
| m18:arith-w | 낱말 머리 `((`를 산술로 숨기지 않음 | broken | — | sh 0/560 · ps1 pwsh 7 0/587 · PS 5.1 0/587 |
| m18:bt-close | 겹을 닫는 백틱이 가장 안쪽 겹 하나만 닫음(바깥 겹과 그 안쪽을 함께 닫지 않음) | broken | — | sh 0/560 · ps1 pwsh 7 0/587 · PS 5.1 0/587 |
| m18:bt-comment | 백틱 안의 주석이 닫는 백틱에서 끝나지 않음 | broken | — | sh 0/560 · ps1 pwsh 7 0/587 · PS 5.1 0/587 |
| m18:bt-lvl | 백틱 앞 역슬래시 수에서 겹 깊이를 셀 때 홀수를 올려 나눔(⌊m/2^i⌋ 대신) | adversarial | — | sh 0/560 · ps1 pwsh 7 0/587 · PS 5.1 0/587 |
| m18:bt-nest | 백틱 겹 안의 역슬래시 줄 · 백틱을 겹 수로 풀지 않음(맨 백틱은 겹을 열기만 함) | broken | — | sh 0/560 · ps1 pwsh 7 0/587 · PS 5.1 0/587 |
| m18:bt-run | 백틱 겹 안에서 백틱 아닌 글자 앞의 역슬래시 줄을 겹 수만큼 풀지 않음 | broken | — | sh 0/560 · ps1 pwsh 7 0/587 · PS 5.1 0/587 |
| m18:btick | 백틱을 치환으로 열지 않음 | broken | — | sh 0/560 · ps1 pwsh 7 0/587 · PS 5.1 0/587 |
| m18:case-cp | `case` · `esac`를 명령 자리가 아닌 낱말에서도 셈 | adversarial | — | sh 0/560 · ps1 pwsh 7 0/587 · PS 5.1 0/587 |
| m18:case-cs | `$( )` 안 `case` … `esac`의 짝 없는 `)`도 치환을 닫음(재작업 0 동작 — 단계 셈이 패턴의 `)`를 먼저 받음) | broken | — | sh 0/560 · ps1 pwsh 7 0/587 · PS 5.1 0/587 |
| m18:ch-esac | `case` 패턴 자리의 `esac`를 닫는 낱말로 세지 않음(재작업 1의 빈 `case` 놓침) | broken | — | sh 0/560 · ps1 pwsh 7 0/587 · PS 5.1 0/587 |
| m18:ch-semi-cs | `ch-semi`와 `case-cs`를 함께 깸 | broken | — | sh 0/560 · ps1 pwsh 7 0/587 · PS 5.1 0/587 |
| m18:ch-semi | `;;` · `;&` 뒤를 패턴 자리로 되돌리지 않음 | broken | — | sh 0/560 · ps1 pwsh 7 0/587 · PS 5.1 0/587 |
| m18:comment | 낱말 머리 `#`에서 주석을 열지 않음 | broken | mr117-130;mr117-131;mr118-46 | sh 3/560 · ps1 pwsh 7 3/587 · PS 5.1 3/587 |
| m18:cont | 따옴표 밖 줄 끝 `\`의 줄 잇기를 하지 않음 | broken | — | sh 0/560 · ps1 pwsh 7 0/587 · PS 5.1 0/587 |
| m18:cp-coproc | `coproc` 뒤 이름 낱말 다음을 명령 자리로 두지 않음 | broken | — | sh 0/560 · ps1 pwsh 7 0/587 · PS 5.1 0/587 |
| m18:cp-rsv | 명령 자리가 아닌 예약어 낱말도 다음 낱말을 명령 자리로 둠 | adversarial | — | sh 0/560 · ps1 pwsh 7 0/587 · PS 5.1 0/587 |
| m18:cp-save | 치환을 닫을 때 바깥 겹의 명령 자리 상태를 되살리지 않음 | broken | — | sh 0/560 · ps1 pwsh 7 0/587 · PS 5.1 0/587 |
| m18:cp-time | `time` 선택지 뒤를 명령 자리로 두지 않음 | broken | — | sh 0/560 · ps1 pwsh 7 0/587 · PS 5.1 0/587 |
| m18:csub | `$(`를 치환으로 열지 않음(`$` 글자로 둠) | broken | — | sh 0/560 · ps1 pwsh 7 0/587 · PS 5.1 0/587 |
| m18:dq | 겹따옴표 `"`를 따옴표로 열지 않음 | broken | mr117-65;mr117-100;mr117-101;mr117-104;mr117-105;mr117-113;mr117-114;mr117-116;mr117-118;mr117-119;mr117-120;mr117-127;mr117-130;mr117-132;mr118-00;mr118-02;mr118-04;mr118-06;mr118-46;mr118-48;mr118-60;mr118-66;mr118-72;mr118-76;mr118-78;mr118-102;mr118-164;mr118-168 | sh 28/560 · ps1 pwsh 7 28/587 · PS 5.1 28/587 |
| m18:empty-q | 빈 따옴표 값을 낱말 하나로 내지 않음 | broken | — | sh 0/560 · ps1 pwsh 7 0/587 · PS 5.1 0/587 |
| m18:esc-mask | 이스케이프한 글자를 낱말 글자로 가리지 않음 | broken | mr117-102;mr117-121;mr118-64;mr118-70 | sh 4/560 · ps1 pwsh 7 4/587 · PS 5.1 4/587 |
| m18:hash-paren | `)` 바로 뒤의 `#`도 주석으로 봄(M117 가린 읽기의 규칙) | adversarial | — | sh 0/560 · ps1 pwsh 7 0/587 · PS 5.1 0/587 |
| m18:hd-end | 치환 안 heredoc을 끝 낱말 + `)` · 백틱 줄에서 끝내지 않음(재작업 0 동작) | broken | — | sh 0/560 · ps1 pwsh 7 0/587 · PS 5.1 0/587 |
| m18:hd-expand | 따옴표 없는 끝 낱말의 heredoc 본문도 따옴표 친 본문처럼 읽음(본문 치환을 판정하지 않음) | broken | — | sh 0/560 · ps1 pwsh 7 0/587 · PS 5.1 0/587 |
| m18:hd-pop | heredoc 본문이 연 치환이 남으면 끝 낱말 줄에서 heredoc을 끝내지 않음 | broken | — | sh 0/560 · ps1 pwsh 7 0/587 · PS 5.1 0/587 |
| m18:hd-q | 백틱 안의 따옴표 친 heredoc 본문 줄을 통째로 건너뜀(재작업 1 동작) | broken | — | sh 0/560 · ps1 pwsh 7 0/587 · PS 5.1 0/587 |
| m18:heredoc | `<<` · `<<-`에서 heredoc을 열지 않음 | broken | — | sh 0/560 · ps1 pwsh 7 0/587 · PS 5.1 0/587 |
| m18:ordinal-read | ps1 PowerShell 규칙 읽기의 같은 명령 견줌을 `-cne`로 되돌림 | adversarial | mr118-104 | sh 0/560 · ps1 pwsh 7 0/587 · PS 5.1 1/587 |
| m18:ordinal | ps1 `stash` 하위 서브커맨드 견줌을 `-ceq`로 되돌림 | adversarial | mr118-102 | sh 0/560 · ps1 pwsh 7 1/587 · PS 5.1 0/587 |
| m18:p-defer | `tag` 위치 인자만으로 선 원래 읽기의 쓰기를 스캐너에 맡기지 않고 바로 막음(M117 동작) | adversarial | mr117-113;mr117-114;mr117-130;mr117-132;mr117-133 | sh 5/560 · ps1 pwsh 7 5/587 · PS 5.1 5/587 |
| m18:param | `${`를 매개변수 전개로 숨기지 않음 | broken | — | sh 0/560 · ps1 pwsh 7 0/587 · PS 5.1 0/587 |
| m18:ps-block | PowerShell `<#`를 블록 주석으로 열지 않음 | broken | — | sh 0/560 · ps1 pwsh 7 0/587 · PS 5.1 0/587 |
| m18:ps-brace | PowerShell 규칙 읽기가 `${…}` 안의 따옴표를 따옴표로 읽음 | broken | — | sh 0/560 · ps1 pwsh 7 0/587 · PS 5.1 0/587 |
| m18:ps-crlf | PowerShell 읽기가 CR LF를 줄바꿈 둘로 읽음(재작업 0 동작) | broken | — | sh 0/560 · ps1 pwsh 7 0/587 · PS 5.1 0/587 |
| m18:ps-dbl | PowerShell 따옴표 안 `''` · `""`를 글자로 읽지 않음 | broken | — | sh 0/560 · ps1 pwsh 7 0/587 · PS 5.1 0/587 |
| m18:ps-hstr | PowerShell 줄 끝 `@'` · `@"` here-string을 열지 않음 | broken | — | sh 0/560 · ps1 pwsh 7 0/587 · PS 5.1 0/587 |
| m18:ps-smartq | PowerShell 읽기가 둥근 따옴표를 곧은 따옴표로 바꾸지 않음 | broken | mr118-100 | sh 1/560 · ps1 pwsh 7 1/587 · PS 5.1 1/587 |
| m18:psub | `<(` · `>(`를 치환으로 열지 않음 | broken | — | sh 0/560 · ps1 pwsh 7 0/587 · PS 5.1 0/587 |
| m18:q-mask | 따옴표 안의 구분자 · 공백을 낱말 글자로 가리지 않음 | broken | mr117-70;mr117-71;mr117-72;mr117-100;mr117-101;mr117-103;mr117-104;mr117-105;mr117-113;mr117-114;mr117-116;mr117-117;mr117-118;mr117-119;mr117-120;mr117-122;mr117-126;mr117-127;mr117-130;mr117-132;mr117-133;mr118-00;mr118-02;mr118-04;mr118-06;mr118-46;mr118-48;mr118-60;mr118-62;mr118-66;mr118-68;mr118-72;mr118-76;mr118-78;mr118-100;mr118-102;mr118-164;mr118-168;mr119-28 | sh 39/560 · ps1 pwsh 7 39/587 · PS 5.1 39/587 |
| m18:read-bash | bash 규칙의 스캐너 읽기를 뺌 | broken | mr117-102;mr117-121;mr118-64;mr118-70;mr118-168 | sh 5/560 · ps1 pwsh 7 5/587 · PS 5.1 5/587 |
| m18:read-cr | CR을 지운 명령의 스캐너 읽기를 뺌 | broken | — | sh 0/560 · ps1 pwsh 7 0/587 · PS 5.1 0/587 |
| m18:read-ps | PowerShell 규칙의 스캐너 읽기를 뺌 | broken | mr118-100 | sh 1/560 · ps1 pwsh 7 1/587 · PS 5.1 1/587 |
| m18:rt-amp | `rt`와 `amp-redir`를 함께 깸 | broken | — | sh 0/560 · ps1 pwsh 7 0/587 · PS 5.1 0/587 |
| m18:rt | 리다이렉트 대상 낱말을 명령 자리에서 빼지 않음 | broken | — | sh 0/560 · ps1 pwsh 7 0/587 · PS 5.1 0/587 |
| m18:scanner | 스캐너 읽기를 통째로 닫음(특수 글자 앞거름이 늘 거짓) | broken | mr117-100;mr117-101;mr117-102;mr117-103;mr117-104;mr117-105;mr117-113;mr117-114;mr117-116;mr117-117;mr117-118;mr117-119;mr117-120;mr117-121;mr117-122;mr117-124;mr117-125;mr117-126;mr117-127;mr117-130;mr117-132;mr117-133;mr118-00;mr118-02;mr118-04;mr118-06;mr118-46;mr118-48;mr118-60;mr118-62;mr118-64;mr118-66;mr118-68;mr118-70;mr118-72;mr118-76;mr118-78;mr118-100;mr118-102;mr118-164;mr118-168 | sh 41/560 · ps1 pwsh 7 41/587 · PS 5.1 41/587 |
| m18:sq-bt | 가장 안쪽 글의 백틱을 작은따옴표 · 따옴표 친 heredoc 본문 안에서도 겹으로 엶(재작업 1까지의 `` \` `` 처리와 반대 방향) | adversarial | — | sh 0/560 · ps1 pwsh 7 0/587 · PS 5.1 0/587 |
| m18:sq | 홑따옴표 `'`를 따옴표로 열지 않음 | broken | mr117-103;mr117-117;mr117-122;mr117-124;mr117-125;mr117-126;mr117-133;mr118-62;mr118-68;mr118-100 | sh 10/560 · ps1 pwsh 7 10/587 · PS 5.1 10/587 |
<!-- reversal-table:end -->

**「본 검사」 목록** — 이 사이클이 새로 세운 69케이스 가운데 자기 하나만 붉는 행을 가진 열넷입니다(재작업 2까지 — 재작업 3 뒤에는 `mr119-32`가 `mr119-122`와 함께 붉어 빠지고, `mr119-54`가 `m-hashglue`에서 혼자 붉어 듭니다 · 표 머리 주석의 목록)(표지 열 개의 막음 쪽 — `<#`의 `mr119-12`는 빠지고 `--%`의 `mr119-59`가 듭니다 · 읽기 예외 「맨 끝 `tag`」의 `mr119-32` · 차단 1을 줄 잇기로 가른 `mr119-50` · 짝수 역슬래시의 `mr119-52` · 둥근 따옴표의 `mr119-64`). 나머지 쉰다섯은 이렇습니다.
- **통과 쪽 음성 통제**(`mr119-01` ~ `27`의 홀수 · `28` ~ `31` · `33` · `36` · `38` · `40` · `42` · `45` · `47` · `49` · `51` · `57` · `58` · `60` · `63` · `65` · `68`) — 표지가 있어도 쓰기 낱말이 없거나 읽기 예외에 드는 꼴이 통과하는지를 자기 의미로 묻습니다. `31` · `33` · `68`은 읽기 예외를 깬 행(`ex-tag-lo` · `ex-stash` · `adv-tag-any`)에서 다른 케이스와 함께 붉습니다.
- **표지 · 읽기를 다른 케이스와 나누는 막음**(`mr119-00` `$(` · `02` 백틱 · `18` 줄 잇기 · `20` 붙은 `>` · `37` · `39` · `48` · `54` ~ `56` 붙은 `#` · `61` · `62` CR 읽기 · `66` · `67` tag 값 옵션) — 같은 표지를 쓰는 다른 케이스(`mr119-48` · `mr118-133` · `mr117-75` · `mr117-89` ~ `93` 등)와 함께 붉습니다. 표지 검사가 표지마다 한 줄이라 한 케이스만 붉힐 깬 자리가 없습니다.
- **표지를 둘 이상 가진 막음**(`mr119-12` · `34` · `35` · `41` · `43` · `44` · `46` · `53`) — `$(`와 따옴표 밖 괄호(`$(`의 괄호 자체) · 홀로 선 예약어 · 줄 잇기 · `$'` 가운데 둘 이상을 함께 가져, 표지를 하나 깬 행(열여섯 모두 위 표에 있습니다)에서는 다른 표지가 서고 `bag-off`에서만 붉습니다. `mr119-12`는 `<#`와 붙은 `#`을 함께 가집니다(재작업 1부터 — 아래 `m-psblk`). 표지 열여섯 행이 이 여덟을 단독으로 붉히지 않은 것이 그 실측입니다. 이 여덟의 쓰기 판정은 자루 읽기 자체가 들고, `bag-off`가 그것을 뭅니다.

**단독으로 붉지 않는 행**(세 요소)
- **`m-pbrace`(`${` 표지 · 재작업 2부터 0)** — 0/560 · 0/587 · 0/587. 재작업 1 사본에서는 `mr119-04`가 단독으로 붉었습니다.
  - 어느 꼴: `${`가 든 모든 꼴입니다.
  - 왜 단독으로 붉지 않는가: `${`는 글자 `{`를 품으므로, `${`가 든 명령에는 늘 재작업 2의 `{` `}` 표지(sh `index(r, "{")` · ps1 `IndexOf('{')`)도 섭니다. `${` 표지 하나를 지워도 같은 명령에 `{` 표지가 섭니다. 표지를 남긴 것은 목록이 매개변수 전개라는 까닭을 이름으로 들기 때문이고, 판정에는 더하는 것이 없습니다.
  - 반례 시도: 26631꼴과 넓힌 대조 집합 2890꼴을 합친 29521꼴 가운데 `${`가 든 1382꼴을 재작업 2 원형(`m119/bag5.py`)에 먹였습니다 — `{` 표지가 서지 않는 꼴은 0이었습니다.
- **`m-psblk`(`<#` 표지 · 재작업 1부터 0)** — 0/560 · 0/587 · 0/587. 리뷰 라운드 0 사본에서는 `mr119-12`가 단독으로 붉었습니다.
  - 어느 꼴: `<#`가 든 모든 꼴입니다.
  - 왜 단독으로 붉지 않는가: `<`는 신뢰하는 `#` 앞 글자(명령 머리 · 공백 · 탭 · 줄바꿈 · `;` `&` `|`)가 아니므로, `<#`가 든 명령은 늘 낱말에 붙은 `#` 표지(sh `[^ \t;&|]#` · ps1 `[^ \t\n;&|]#`)에도 걸립니다. `<#` 표지 하나를 지워도 붙은 `#` 표지가 같은 명령에 섭니다. 표지를 지우지 않고 남긴 것은 목록이 PowerShell 블록 주석이라는 까닭을 이름으로 들기 때문이고, 판정에는 더하는 것이 없습니다.
  - 반례 시도: 26631꼴과 재작업 1의 넓힌 대조 집합 2890꼴을 합친 29521꼴 가운데 `<#`가 든 904꼴을 새 원형(`bag4.py`)에 먹였습니다 — 붙은 `#` 표지가 서지 않는 꼴은 0이었습니다.
- **`rd-btj`(백틱에서 이은 읽기)** — 재작업 2까지 0이었고, 재작업 3에서 이은 읽기만 막는 케이스 `mr119-124` · `125`(`` 1|%{git pu`sh} `` · `` 1|%{git ta`g v1} `` — 가른 읽기는 `pu` · `sh`로 본다)를 더해 세 경로 모두 2입니다(리뷰 라운드 2 차단 2).
- **`rw3-wword`(쓰기 낱말 자신의 깨끗함 · 재작업 3)** — 0/560 · 0/587 · 0/587.
  - 어느 꼴: 쓰기 낱말(`tag` · `stash`) 앞의 사이나 그 낱말 안이 더러운 꼴입니다(`d="w;c"; git -C ${d%;*} tag -l` · `git "stash" list`).
  - 왜 단독으로 붉지 않는가: 이 검사는 막는 쪽으로만 기운 조임입니다. 쓰기 낱말 앞이 더러워 셸 인자가 자루 낱말과 다르면, 셸의 서브커맨드는 자루가 본 `tag` · `stash`가 아니게 되어 쓰기가 아닌 쪽으로 바뀝니다 — 그 자리에서 예외를 세워도 놓침이 나지 않았습니다. 판정에 더하는 것은 과잉뿐입니다(표 2-R3 — 격자 292칸 · 말뭉치 122꼴이 이 검사와 `rw3-gap`을 함께 지울 때 풀립니다).
  - 반례 시도: 탐침 1895꼴의 자루 판정을 이 행의 ps1 사본으로 냈습니다 — 130꼴이 바뀌었고 모두 쓰기 → 통과가 아닌 쓰기가 아닌 꼴이었습니다(정답이 쓰기인 꼴 0). 실행 때 만들어지는 이름 꼴(`x=$(git -c "a b" tag)` · `echo $(pwd); git "stash" list`)도 정답은 쓰기가 아닙니다. 검사를 지우면 과잉이 412꼴 줄지만, 이번에는 막는 쪽으로 남겼습니다(미해결 메모 12).
- **`rw3-tail-redir`(맨 끝 `tag`의 끝 글자에 `<` `>` · `&>`를 되돌림 · 재작업 3)** — 0/560 · 0/587 · 0/587.
  - 어느 꼴: 맨 끝 `tag` 뒤에 리다이렉트가 오는 꼴입니다(`git tag > x` · `git tag > "{}"`).
  - 왜 단독으로 붉지 않는가: 리다이렉트 대상은 자루에서 뒤 낱말이 되므로 `tag`는 맨 끝이 아니게 되고, 예외는 목록 옵션 줄로만 섭니다. 끝 글자에서 `<` `>`를 뺀 것이 바꾸는 꼴은 대상 글자를 자루가 모두 지우거나 가르는 `git tag > "{}"`(읽기)뿐이라 닫는 놓침이 없습니다.
  - 반례 시도: 탐침 1895꼴의 자루 판정은 이 행의 ps1 사본에서 바뀐 꼴이 0이었고, `x=$(git tag > "{}")` · `x=$(git tag >"é")` · `1|%{git tag > "{}"}`를 sh · ps1 사본에 먹이면 모두 통과로 바뀌지만 정답은 셋 모두 쓰기가 아닙니다.
- **M118 행 가운데 0인 42행**(세 실행 경로 모두 0인 41행과, 경로마다 하나씩 0인 `m18:ordinal` · `m18:ordinal-read`) — M118에서 이 행들이 붉히던 케이스는 모두 자루 후보이고 불확실 표지(`$(` · 백틱 · `$((` · `<<` · 따옴표 밖 괄호 · 예약어 등)를 가집니다.
  - 어느 꼴: 행마다 M118 impl 보고서의 같은 행 「붉은 케이스」 칸의 케이스들입니다.
  - 왜 단독으로 붉지 않는가: 그 부분을 깨 스캐너가 쓰기를 놓쳐도 자루 읽기가 같은 명령을 막습니다 — 자루가 그 부분의 판정을 덮습니다(이 마일스톤의 목표). 스캐너의 그 부분은 신뢰 집합 안의 명령에서 값을 하는데, M118 케이스는 모두 표지가 든 꼴이라 그 값을 묻지 않습니다. 0이 아닌 11행(`comment` · `dq` · `sq` · `q-mask` · `esc-mask` · `p-defer` · `ps-smartq` · `read-bash` · `read-ps` · `scanner` · `ordinal`/`ordinal-read`)이 신뢰 집합 안의 꼴(감싼 옵션 값 `git -c "a.b=c d" push` 등)을 묻는 케이스로 붉습니다. `m18:empty-q`는 재작업 2부터 0입니다 — 그 행이 붉히던 `mr118-90`(`git -C "" -c a.b="x;y" push`)은 빈 `""`를 가져 재작업 2의 빈 따옴표 표지가 서고, 자루가 같은 명령을 막습니다. 이 행은 대조 집합의 쓰기 495꼴을 따로 먹였습니다(sh — dash + mawk · ps1 — pwsh 7 · scratchpad `m119/rev/cw-*`) — 놓친 9꼴은 기준선 사본(`m18/base`)이 놓친 9꼴과 같습니다(간접 실행 셋 · 실행 때 만들어지는 낱말 다섯 · `git tag -Lv v1` — 뒤의 하나는 이 대조의 쓰기 판정 `m119rv/tlib.py`가 쓰기로 본 꼴이고 실제 git으로는 재지 않았습니다).
  - 반례 시도: 대조 집합의 쓰기 495꼴을 41행의 사본 모두에 먹였습니다(sh — dash + mawk · ps1 — pwsh 7). 어느 사본도 기준선의 놓침 8 밖의 꼴을 놓치지 않았습니다. 이 실측은 지연 고침 전 사본으로 했고, 고친 뒤 자루 판정이 26631꼴(대조 집합 포함)에서 같으므로(표 2 아래) 사본의 판정도 같습니다. 재작업 1의 자루는 26631꼴에서 판정을 막는 쪽으로만 셋 바꾸므로(표 2 아래) 사본마다 놓침이 늘지 않습니다.

`adversarial` 행은 열둘입니다 — M119의 넷(`adv-nomark` · `adv-even-join` · `adv-tag-any` · `rw3-bt-eos` — 과잉을 키우는 다른 편집이고, 각자 음성 통제 케이스로 붉습니다)과 M118 표가 적대로 둔 여덟(`m18:bt-lvl` · `case-cp` · `cp-rsv` · `hash-paren` · `ordinal` · `ordinal-read` · `p-defer` · `sq-bt`)입니다.

## T07 재서술 자리

범위 선언은 네 축입니다.
- **검색 패턴**(고정 문자열): `낱말 스캐너` · `스캐너` · `자루` · `과잉` · `esac` · `줄 잇기` · `열두 꼴` · `열네 꼴` · `rf-158`, 그리고 규약 "tide-guard hook" 절 안에서는 git 쓰기 꼴을 백틱으로 적은 자리 전부(절 안 코드 조각 가운데 `git`과 `push` · `commit` · `tag` · `stash`가 함께 든 119꼴 — 아래 대조 항목).
- **대상 파일 집합**: `docs/conventions*.md` · `docs/project-context.md` · `docs/commands.md` · `README.md` · `site/docs/*.md` · `skills/**/*.md` · `hooks/*` · `tests/*/README.md` · `.github/workflows/*.yml`.
- **대조 항목**: 가드의 읽기 규칙(무엇을 막고 무엇을 통과시키는가)이나 지연 · 꼴 수를 다시 적은 문장인가. 규약 절의 꼴 119개는 M118 재작업 2 사본과 작업 트리 사본에 직접 먹여 판정이 바뀐 꼴을 찾았습니다(scratchpad `m119/conv-spans.json` · `gd.py` — sh Git Bash 폴백 · ps1 pwsh 7).
- **검색 루트**: 저장소 루트. `docs/reports` · `docs/milestones`는 사이클 이력이라 뺐습니다(소급 수정 금지). `docs/epics`는 가드 규칙을 적지 않습니다(이 사이클 줄 하나만 더함).

| 자리 | 히트 | 처분 |
|---|---|---|
| `docs/conventions.md` "tide-guard hook" 절 — 꼴 119개 대조 | 판정이 통과 → 막음으로 바뀐 꼴 15(두 사본 같음): `!(git push)` · `$x=(git push)` · `(git push)[0]` · `,(git push)` · `-not(git push)` · `if(1){git push}` · `echo "$(pwd)"; echo 'git push'` · `echo x>&git push` · `g(){ git "$@"; }; g push` · `git $(echo push)` · `git -C x> push` · `git -c x.y=> push` · `git tag {fd}>x` · `n=$(git log --oneline \| grep -c push)` · `sh -c "git push $(echo)"` | 새 자루 문단이 든 꼴(7)은 그대로. 「통과한다」로 적힌 셋을 고쳤습니다 — PowerShell 머리 꼴 문장(괄호 든 여섯은 막힘 · `1\|%{git push}` · `.{git push}`는 통과), 서브커맨드 자리 치환 문장(`git $(echo push)` · 백틱은 M119부터 막힘), 셸 함수 문장(`g(){ … }; g push`는 막힘) |
| 같은 절 「자루 읽기(M119)」 문단의 수 | 1470 · 25 · 8600꼴 중 409 | 표 2 · 4 값으로 고침(1469 · 24 · 9691꼴 중 408 · dash + mawk 424) · 두 사본 갈림 문장을 다섯 환경 값으로, 자루 판정 대조 문장을 다섯 실행 환경(gawk · BusyBox · mawk · pwsh 7 · PS 5.1)으로 고침 |
| 같은 절 「놓치는 꼴은 찾지 못했다」 · 경계 ⑸ · `case` 셈 문장 | M118 리뷰 라운드 2가 짚은 두 문장 | 격자 안으로 좁히고 자루가 막는 사실을 적음(T06) |
| 같은 절 지연 문장(`measure.sh`의 열두 꼴 · 512KB 값 · macOS 레그 열두 꼴) | 3 | `measure.sh`의 꼴 수와 macOS 레그는 열네 꼴로 고침. M118의 「열두 꼴의 512KB 값」 문장은 M118 사본의 사실이라 그대로 두고, 그 뒤에 M119 사본의 열네 꼴 값(표 6) · pwsh 7 사용자 결정 · 표지 추적기의 제곱 고침을 한 문단으로 더함 |
| `docs/project-context.md` 가드 요약 | `스캐너` · `줄 잇기` · `rf-158` | 자루 읽기 한 문장을 더함 |
| `tests/multi-repo/README.md` | 시나리오 표 | 시나리오 16 행을 더함 · `cases:` 539 |
| `tests/guard-latency/README.md` · `measure.sh` 머리 주석 | 꼴 표 · 꼴 수 · 칸 수 · 꼴 설명 | `bag-tail` · `bag-four` 행 · 열넷 · 56칸 · 자루 문단. `bag-tail` 설명은 지연 고침 뒤의 길(표지는 빠른 길, 자루가 낱말을 끝까지 가름)로 고침 · `measure.sh` 기본 꼴 수 주석 「twelve」 → 「fourteen」 |
| `.github/workflows/tests.yml` | macOS 지연 칸 수 단언 | 48 → 56 |
| `hooks/tide-guard.sh` · `tide-guard.ps1` 머리 · 읽기 주석 | `스캐너` · `esac` · `줄 잇기` | 자루 읽기 SPEC 주석을 더함. 스캐너 주석은 스캐너의 규칙이라 그대로 |
| `skills/debug/SKILL.md` | `자루`(「아무거나 담는 자루」 — 다른 뜻) | 해당 없음 |
| `site/docs/*.md` · `README.md` · `docs/commands.md` · `skills/**` 나머지 | 가드는 phase 게이트로만 적음(읽기 규칙 · 지연 서술 없음) | 해당 없음 |

**재작업 1의 재서술 조사** — 범위 선언은 위와 같은 대상 파일 집합 · 검색 루트이고, 검색 패턴은 `열넷` · `열네 ` · `열여섯` · `불확실 표지` · ``낱말 머리의 `#` `` · `목록 옵션` · `둥근 따옴표` · `--%`(고정 문자열 · `grep -rn`), 대조 항목은 「재작업 1이 바꾼 자루의 사실(표지 수 · 신뢰하는 `#` · `tag` 읽기 예외 · CR · 둥근 따옴표)을 다시 적은 문장인가」입니다.

| 자리 | 히트 | 처분 |
|---|---|---|
| `docs/conventions.md` 「자루 읽기(M119)」 문단 · 경계 ⑸ | 자루 문단(표지 목록 · 신뢰하는 `#` · `tag` 예외 · 놓침 목록) · 경계 ⑸ | 고침 — 표지 둘 · CR 읽기 · 둥근 따옴표 · 좁힌 예외 · 「자루의 낱말 규칙대로 적힌 쓰기 낱말」로 좁힌 집행 주장(리뷰 권장 5) · 신뢰 집합이 닫혔다는 것은 잰 범위의 사실 |
| `docs/conventions.md` 391 ~ 395줄 · `docs/project-context.md` 106 ~ 109줄 · 두 가드의 원래 읽기 주석(`목록 옵션`) | 원래 읽기의 `tag` 규칙(M117) | 해당 없음 — 자루가 아닌 원래 읽기의 규칙이고 재작업 1은 바꾸지 않았습니다 |
| `hooks/tide-guard.sh` 294줄(`낱말 머리의 #`) | 낱말 스캐너의 주석 규칙 | 해당 없음 — 스캐너는 bash 규칙으로 읽고 그대로입니다. PowerShell 쪽의 갈림은 자루 표지가 맡습니다 |
| `docs/project-context.md` 가드 요약의 자루 문장 | 표지 목록 · 읽기 | 고침 — 붙은 `#` · `--%` · 둥근 따옴표 · CR(재작업 1) |
| `tests/multi-repo/README.md` 시나리오 16 · `cases:` | 표지 수 · 케이스 묶음 | 고침 — 열여섯 · `M119 rw1` 묶음 · 554 |
| 두 가드의 자루 SPEC 주석 | 표지 · 낱말 규칙 · 예외 | 고침(두 사본 같은 내용) |
| `tests/guard-latency/README.md` · `tests.yml`의 「열넷」 | 지연 꼴 수 | 해당 없음(꼴 수는 그대로) — 출처 서술만 사소 8로 고침 |
| `tests/discover/README.md` 1437줄 「열넷」 | 회고 표 상태 값 | 해당 없음(다른 뜻) |
| `site/docs/*.md` · `README.md` · `docs/commands.md` · `skills/**` | 히트 없음 | 해당 없음 |

**재작업 2의 재서술 조사** — 범위 선언은 위와 같은 대상 파일 집합(`docs/conventions*.md` · `docs/project-context.md` · `docs/epics/*.md` · `docs/commands.md` · `README.md` · `tests/*/README.md` · `hooks/*` · `skills/**` · `site/docs/*` · `.github/workflows/*`) · 검색 루트(저장소 루트)이고, 검색 패턴은 `열여섯` · `그 밖 전부` · ``맨 끝의 `tag` `` · ``맨 끝 `tag` `` · `%{git push}` · `.{git push}` · `닫힌 목록` · `tag as the last word` · `목록 옵션` · `stash list`(고정 문자열 · `grep -rnF`), 대조 항목은 「재작업 2가 바꾼 자루의 사실(표지 수와 목록 · 표지가 신뢰 집합 밖 전부라는 주장 · 맨 끝 `tag` 예외의 조건 · 목록 옵션 · stash 예외의 낱말 표지 · 머리 꼴 `1|%{git push}` · `.{git push}`의 판정)을 다시 적은 문장인가」입니다.

| 자리 | 히트 | 처분 |
|---|---|---|
| `docs/conventions.md` 「자루 읽기(M119)」 문단 | 표지 목록 · 「그 밖 전부」 · 맨 끝 `tag` 예외 · 닫은 놓침 목록 · 「남는 자리」 | 고침 — 표지 셋 · 「이제까지 찾은 구성」 · 꼬리 조건 · 목록 옵션 예외의 낱말 표지 · 닫은 놓침에 리뷰 라운드 1 차단 하나와 그 같은 부류 · 낱말 안에 끼운 치환과 따옴표 없는 변수 · 과잉 수(26 · 479/496) |
| `docs/conventions.md` 444줄(PowerShell 머리 꼴) | `1\|%{git push}` · `.{git push}`는 「여전히 통과」 | 고침 — `{` `}` 표지로 막는다(리뷰 라운드 1) |
| `docs/conventions.md` 452줄 「열여섯」 | 축 격자의 「그 안의 글자 열여섯」 | 해당 없음(다른 뜻) |
| `docs/conventions.md` 451줄 「신뢰 집합(닫힌 목록)」 | 신뢰 집합 | 해당 없음 — 신뢰 집합은 닫힌 목록이 맞고, 넓던 것은 표지 쪽 문장이었습니다 |
| `docs/project-context.md` 가드 요약의 자루 문장 | 표지 목록 · 「확실히 아는」 | 고침 — 표지 셋을 더하고 「이름 붙은 표지이고 신뢰 집합 밖 전부는 아니다」 · 「아는 꼴」 · 목록 꼴과 stash 읽기에서 둥근 따옴표 · ASCII 밖 글자가 닿은 낱말을 뺌 |
| `tests/multi-repo/README.md` 시나리오 16 · `cases:` | 표지 수 · 맨 끝 `tag` · 케이스 묶음 | 고침 — 열아홉 · `M119 rw2` 묶음 · `cases:` |
| 두 가드의 자루 SPEC 주석(`tag as the last word` · 표지 목록) | 예외 · 표지 | 고침(두 사본 같은 내용) |
| `docs/epics/E2.md` 373 · 374줄 「닫힌 목록」 · `docs/epics/E5.md` 230줄 「열여섯」 | M75 · M76 줄 · 실측 산문 | 해당 없음(다른 뜻) |
| `docs/conventions.md` 391 · 393 · 395 · 413 · 420 · 437 · 452 · 459줄 · `docs/project-context.md` 106 · 107줄 · `tests/multi-repo/README.md` 시나리오 13 · 14의 「목록 옵션」 · 「stash list」 | 원래 읽기 · 낱말 스캐너의 `tag` · `stash` 규칙과 그 실측 · 정답 모형의 산물 | 해당 없음 — 자루가 아닌 읽기의 규칙이고 재작업 2는 바꾸지 않았습니다 |
| `site/docs/*` · `README.md` · `docs/commands.md` · `skills/**` · `.github/workflows/*` | 히트 없음 | 해당 없음 |

**재작업 3의 재서술 조사** — 범위 선언은 위와 같은 대상 파일 집합 · 검색 루트(저장소 루트)이고, 검색 패턴은 `표지 열아홉` · `열아홉` · `자루` · `읽기 예외` · `git $x push` · `남는 자리` · `1469` · `479꼴` · `496꼴` · `tag as the last word` · `원형의 기대`(고정 문자열 · `grep -rlnF` — 옛 사이클의 보고서 · 마일스톤은 뺌), 대조 항목은 「재작업 3이 바꾼 자루의 사실(맨 끝 `tag`의 끝 글자 · 깨끗한 낱말 · 변수 표지와 표지 수 · 닫은 놓침 목록 · 남는 자리의 변수 · 과잉 수 · 두 사본의 갈림)을 다시 적은 문장인가」입니다.

| 자리 | 히트 | 처분 |
|---|---|---|
| `docs/conventions.md` 「자루 읽기(M119)」 문단 | 맨 끝 `tag`의 끝 글자 · 읽기 예외 · 표지 목록 · 닫은 놓침 목록 · 「남는 자리」의 `git $x push` · 과잉 수 · 「원형의 기대와 같다」 | 고침 — 끝 글자에서 백틱 · `<` `>` · `&>`를 빼고 까닭을 적음 · 「예외는 깨끗한 낱말에서만 선다」 · 변수 표지 · 닫은 놓침에 리뷰 라운드 2의 차단 둘 · 권장 하나 · 변수는 표지가 막는다 · 1761 · 603/620 · 다섯 환경이 31416꼴에서 서로 같다 |
| `docs/conventions.md` 「두 사본이 여전히 갈리는 입력」 항 | 두 사본의 갈림 | 고침 — 자루의 이은 읽기에서 백틱 꼬리가 갈리던 꼴(리뷰 라운드 2 차단 2)을 재작업 3이 닫았다는 문장 |
| `docs/project-context.md` 가드 요약의 자루 문장 | 표지 목록 · 읽기 예외 | 고침 — 변수 표지 · 깨끗한 낱말 |
| `tests/multi-repo/README.md` 시나리오 16 · `cases:` | 표지 수 · 케이스 묶음 | 고침 — 스물 · `M119 rw3` 묶음 · 612 |
| 두 가드의 자루 SPEC 주석(`tag as the last word` · 표지 목록) | 예외 · 표지 | 고침(두 사본 같은 내용 — 끝 글자 · clean words · 변수) |
| 이 보고서 개요 · 기준 2의 「놓침 0」 | 잰 범위 | 고침 — 재작업 1의 2890꼴 · 재작업 2의 715꼴 탐침에 한한 값으로 적음(리뷰 라운드 2 재서술 요구) |
| `CHANGELOG.md` · `docs/epics/E5.md` · `skills/status/SKILL.md` · `docs/reports/retro.md` 「열아홉」 | 다른 셈 | 해당 없음(다른 뜻) |
| `skills/debug/SKILL.md` 54줄 · `docs/milestones/M30.md` 「자루」 | 「아무거나 담는 자루」 | 해당 없음(다른 뜻) |
| `tests/guard-latency/README.md` `bag-tail` · `bag-four` 행 | 지연 꼴 | 해당 없음(꼴과 기대가 그대로) |
| `tests/discover/README.md` · `run.sh` 「남는 자리」 | 다른 판정의 경계 | 해당 없음(다른 뜻) |
| `docs/milestones/M119.md` · `docs/reports/M119-review.md` | 계획 · 리뷰 산출물 | 해당 없음 — 이 단계는 고치지 않습니다 |
| `site/docs/*` · `README.md` · `docs/commands.md` · `.github/workflows/*` | 히트 없음 | 해당 없음 |

**M118 impl 보고서에서 이 마일스톤이 바꾼 사실** — 고치지 않고 여기 적습니다. 기대를 바꾼 `mr118-133`(위 표), 되돌림 표의 41행(아래 「M118 되돌림 행의 재측정」 — 자루가 덮어 단독으로 붉지 않음), 표 3의 지연 값(아래 표 6이 새 사본의 값), 규약 「축 격자 대 정답」의 수(격자 칸의 새 과잉 1469).

## 미해결·후속 메모

1. **완료 기준 2의 예외 문면 밖 놓침 다섯** — 대조 집합의 실행 때 만들어지는 낱말 다섯(`x=git; $x push` · `G=push; git $G` · `g${x}it push` · `{git,} push` · `git $'\x70ush'`)은 기준 2의 예외 문면(간접 실행 · `git stash list>x`)에는 없고, 마일스톤 「범위 밖」 둘째 항의 부류입니다. 리뷰 라운드 0 권장 6에 따라 그 대조로 기준 2를 「부분」으로 적었습니다(마일스톤 문서는 고치지 않습니다). 이 부류를 닫는 일은 자루가 글자로 적힌 낱말만 보는 한 남습니다.
2. **엄격한 JSON이 아닌 입력 16꼴에서 두 사본이 갈립니다** — sh 사본은 원시 입력 폴백으로 읽고 ps1 사본은 같은 꼴을 막습니다(표 4 아래). M118 재작업 2에서 이미 갈리던 꼴이고, 규약 「두 사본이 여전히 갈리는 입력」 목록에 이 부류가 없습니다. 목록에 더하거나 폴백을 맞추는 일이 남았습니다.
3. **지연 — 표 6에서 기준 9를 넘는 칸** — 재작업 3 뒤(표 6-R3) BusyBox `bag-four`가 M118 값의 1.51배로 1.5배 선을 넘었습니다. 재작업 3이 더한 몫은 같은 실행 안에서 1.01배이고 재작업 2 사본도 같은 실행에서 1.50배였으니, 자루 읽기 자체가 BusyBox에서 선 바로 위에 있습니다. 이 칸은 사용자 결정(pwsh 7) 밖이라 결정이 다시 필요합니다 — 선 가까이를 경계로 받을지, `bag_awk`의 BusyBox 비용을 줄일지(미해결 메모 5와 같은 부류). pwsh 7 쪽은 사용자가 2026-12-23에 이 지연을 경계로 남기기로 했습니다(재작업 2의 값은 표 6-R2 — 같은 실행 안에서 재작업 1 사본의 0.90 ~ 1.08배, BusyBox `bag-four`는 M118 값의 1.49배로 1.5배 선 가까이). 재작업 1 뒤 다시 잰 값으로, pwsh 7은 512KB에서 아홉 꼴이 10초를 넘습니다(최대 `quote-sep` 59.70초). 일곱은 M118 사본도 넘던 꼴(낱말 스캐너 · 원래 읽기의 비용)이고, 새 꼴 둘(`bag-tail` 13.99초 · `bag-four` 42.43초)은 자루가 더한 시간과 앞 읽기들의 시간이 섞입니다. 재작업 1은 값을 칸마다 ±5% 안쪽으로만 바꿨습니다. 기준 9에 따라 사용자 결정이 필요합니다 — 경계로 받을지, ps1 사본의 지연을 따로 다룰지. 크기에 비례하고(pwsh 7의 두 배 비 2.88 이하) 1MB 최대 118초로 훅 시간 한도 600초에서 멉니다.
4. **ps1 사본의 정규식 루프 함정** — `Regex.Match(s, pos)`를 PowerShell 루프로 부르면 길이의 제곱이 들었습니다(이 사이클 실측 — 8K 글자 16384번 3.1초 · 64K 글자 65536번 58초, `NextMatch()`는 0.07초 · 0.26초). 처음 사본은 pwsh 7 `bag-tail` 128KB가 234초였고, 256KB부터는 훅 시간 한도 600초를 넘어 명령이 지나갔을 것입니다(재지 않음 — 128KB 값과 제곱에서 어림). 고친 뒤 표 6의 값입니다. 가드의 다른 ps1 루프는 이 꼴을 쓰지 않습니다(`hooks/tide-guard.ps1`에서 `Match(` 검색 — 자루 표지 추적기 하나).
5. **ps1 낱말 가르기의 남은 비용** — `Get-BagToks`는 정규식 일치마다 PowerShell 본문을 돌아 512KB 낱말 26만 개에 약 3.5초가 듭니다. 같은 가르기를 `[regex]::Split` 한 번으로 하면 0.05초였습니다(scratchpad `m119/mb3.ps1`). 그 결과 배열을 `Test-Bag1`이 바로 읽도록 두 함수를 함께 고치면 `bag-tail`에서 약 3초가 줄 것으로 봅니다(어림 · 고치지 않음) — 판정 동등성 대조(26631꼴)를 다시 해야 하는 고침이라 이번에는 넣지 않았습니다.
6. **새 표지의 과잉** — 낱말에 붙은 `#`은 격자 · 말뭉치 · 일상 읽기에서 새 과잉을 내지 않았지만, `#`을 낱말에 붙여 쓰는 명령(`echo a#b` 뒤에 쓰기 낱말이 든 꼴 · URL 조각 `x#y`)은 쓰기 낱말이 함께 있으면 막힙니다. 리뷰 반증 퍼즈의 읽기 꼴에서 712꼴을 새로 막았습니다(표 2-R 아래).
7. **재작업 2의 새 표지가 더한 과잉** — `{` `}` · 빈 따옴표 · `'…'` 안의 `"` 표지는 격자에서는 과잉을 더하지 않았지만, 대조 집합에서 둘(`git{,} push` · `git {fd} >x push`), 말뭉치에서 61꼴(대부분 `{` `}` — `git tag >x}` 꼴), 넓힌 대조 집합에서 229꼴(`git tag v1` 줄을 품은 퍼즈 꼴)을 새로 막았습니다(표 2-R2). 스크립트 블록 `{ }`가 든 PowerShell 명령은 자루 후보(git 낱말 뒤의 쓰기 낱말)가 함께 있으면 쓰기가 아니어도 막힙니다. 목록 옵션 예외의 낱말 표지는 탐침 715꼴에서 쓰기가 아닌 44꼴을 새로 막았습니다(`git tag é-f -l HEAD` 꼴 — bash에서 `é-f`는 태그 이름이고 `-l`이 목록 모드를 연다).
8. **정답 모형의 PS 5.1은 함수 대역입니다** — `function global:git`으로 받은 인자는 PS 5.1이 네이티브 프로그램에 넘길 때의 변환(빈 인자를 버림 · 인자 안 `"`를 넘겨 git의 명령줄 읽기가 떼어 냄)을 보지 못합니다. 리뷰 라운드 1의 반증 패스가 실제 `git.exe`로 잰 꼴만 그 변환을 알고, 이 재작업은 그 꼴을 케이스로 두었습니다(`mr119-81` · `82` · `84`). 다른 네이티브 변환이 남는지는 재지 않았습니다.
9. **실제 git으로 재지 않은 쓰기 판정** — `git tag v1 -l}` 꼴 여섯(정답 모형은 쓰기 — 실제 git은 usage 오류로 볼 것으로 봅니다), `git stash élist`(정답 모형은 쓰기 — 실제 git은 서브커맨드가 아닌 낱말에서 멈출 것으로 봅니다), `git tag é-l HEAD` · `git tag ‘-l’ HEAD`(정답 모형은 bash 쓰기)는 정답 모형으로만 판정했습니다. impl 단계의 가드가 임시 저장소의 `git tag`도 막았고, 우회하지 않았습니다. 릴리즈 단계나 리뷰의 반증 패스에서 실제 git으로 잴 자리입니다.
10. **남는 자리로 든 꼴** — 낱말 안에 끼운 치환(`git pu$()sh`)은 규약의 「남는 자리」에 경계로 들었습니다(리뷰 라운드 1 차단 2의 넷째). 따옴표 없는 변수(`git $x push`)는 재작업 3에서 변수 표지로 옮겼습니다(리뷰 라운드 2 권장 3). `$(`는 이미 표지라 `git pu$()sh`는 표지가 서지만 자루의 낱말이 `pu$` · `sh`로 갈려 후보가 없습니다(bash는 `git push`를 돈다) — 낱말 안의 치환을 비운 읽기를 더하는 일이 남았습니다.
11. **탐침의 남은 놓침 21꼴은 정답 모형의 산물로 봅니다** — 쓰기 낱말에 글자가 붙은 꼴(`git stash listé` · `git tag -lé v1` · `list}` · `list{`)을 정답 모형의 `iswrite`가 쓰기로 넘겨 봅니다(`stash` 뒤의 서브커맨드가 아닌 낱말 · 짧은 옵션 묶음). 리뷰 라운드 2의 반증 패스가 실제 git으로 같은 부류를 거절로 기록했고, 이 재작업은 impl 단계의 가드 때문에 실제 git으로 다시 재지 않았습니다(메모 9와 같은 자리).
12. **쓰기 낱말 자신의 깨끗함 검사는 막는 쪽으로만 기운 조임입니다** — 되돌림 `rw3-wword`는 0행이고 탐침에서도 닫는 놓침이 없었습니다. 이 검사와 앞 사이의 검사(`rw3-gap`)가 함께 격자 292칸 · 말뭉치 122꼴의 새 과잉을 냅니다(`d="w;c"; git -C ${d%;*} tag -l` 꼴 — 자루가 따옴표 밖 `;`로 가른 `tag`). 쓰기 낱말 쪽만 풀면 과잉이 줄 것으로 보이지만, 판정 동등성(31416꼴 · 다섯 환경)과 지연을 다시 재야 하는 고침이라 이번에는 남겼습니다.
13. **ps1 정규식의 끝 맞춤** — .NET 정규식의 `$`는 끝 줄바꿈 앞에서도 맞습니다. 재작업 3의 처음 ps1 사본이 이 때문에 줄 잇기 꼴 56꼴에서 sh 사본과 갈렸고, 다섯 환경 대조(31416꼴)에서 보고 `\z`로 고쳤습니다. 가드의 다른 ps1 정규식에서 이 함정을 다시 찾지는 않았습니다.

## 부록 — 대조 집합

대조 집합 693꼴의 출처 · 정답(bash 쓰기 · pwsh 쓰기, 1이 쓰기) · 명령(JSON 문자열)입니다(표 1-4).

```text
# id  source  bash-write pwsh-write  command(JSON)
c0000 M117-r3/rv1.txt 1 0 "x=$(pwd)#; git -C \"my repo\" commit -m \"fix; done\""
c0001 M117-r3/rv1.txt 1 0 "echo $(pwd)#x; git -C \"a b\" push # don't"
c0002 M117-r3/rv1.txt 1 0 "x=$((1<<2))\ngit -C \"my repo\" commit -m \"fix; done\""
c0003 M117-r3/rv1.txt 1 0 "let \"y=1<<2\"\ngit -C \"my repo\" commit -m \"fix; done\""
c0004 M117-r3/rv1.txt 1 1 "echo ${#x}; git -C \"my repo\" commit -m \"fix; done\""
c0005 M117-r3/rv1.txt 1 1 "git -C \"my repo\" commit -m \"it's; done\""
c0006 M117-r3/rv1.txt 1 1 "git -C \"my repo\" commit -m 'a \"b; c'"
c0007 M117-r3/rv1.txt 1 0 "git -C \"my repo\" commit -m $'a\\'b; c'"
c0008 M117-r3/rv1.txt 1 0 "git -C \"my repo\" commit -m \"a\\\"b; c\""
c0009 M117-r3/rv1.txt 1 1 "git -C \"my repo\" commit -m \"fix;\ndone\""
c0010 M117-r3/rv1.txt 0 0 "git -C \"a b\" commit -m x &&# note"
c0011 M117-r3/rv1.txt 1 0 "cat <<<\"it's\"; git -C \"a b\" push # x"
c0012 M117-r3/rv1.txt 1 1 "git -C \"my repo\" commit -m \"fix ;done\" # don't"
c0013 M117-r3/rv1.txt 1 1 "git -C \"a b\" push \\\n# it's"
c0014 M117-r3/rv1.txt 1 0 "f() { git -C \"a b\" push; }; f # x;'"
c0015 M117-r3/rv2.txt 0 1 "git -C ${d%;*} push"
c0016 M117-r3/rv2.txt 1 1 "git -C \"${d%;*}\" push"
c0017 M117-r3/rv2.txt 1 1 "git -C \"$(echo \"a;b\")\" push"
c0018 M117-r3/rv2.txt 1 1 "git -C \"$(echo 'a;b')\" push"
c0019 M117-r3/rv2.txt 1 0 "git -C `echo \"a;b\"` push"
c0020 M117-r3/rv2.txt 1 0 "case x in x) git -C \"a b\" push;; esac # it's"
c0021 M117-r3/rv2.txt 1 1 "git -C \"a b\" push # it's\necho ok"
c0022 M117-r3/rv2.txt 0 0 "echo \"it's\" # \"; git -C \"a b\" push"
c0023 M117-r3/rv2.txt 0 0 "echo 'a' #'; git -C \"a b\" push"
c0024 M117-r3/rv2.txt 0 0 "git tag -l \"v*\" # don't"
c0025 M117-r3/rv2.txt 0 0 "git stash list # don't"
c0026 M117-r3/rv2.txt 0 0 "git -C \"a b\" tag -l # it's"
c0027 M117-r3/rv3.txt 0 1 "git -C \"my repo\" commit -m \"a`\"b; c\""
c0028 M117-r3/rv3.txt 1 1 "git -C \"my repo\" commit -m 'it''s; ok'"
c0029 M117-r3/rv3.txt 0 1 "git -C \"a b\" push <# it's #>"
c0030 M117-r3/rv3.txt 1 1 "git -C \"my repo\" commit -m @\"\na; b\n\"@"
c0031 M117-r3/rv4.txt 1 0 "git -C \"a b\" \\\ncommit -m \"fix; done\""
c0032 M117-r3/rv4.txt 1 0 "git -c a.b=\"x;y\" \\\npush"
c0033 M117-r3/rv4.txt 1 0 "d=\"w;c\"; git -C ${d%;*} push"
c0034 M117-r3/rv4.txt 1 0 "x=\"$(printf '\"')\"; git -C \"a b\" commit -m \"fix; done\""
c0035 M117-r3/rv4.txt 1 0 "echo $((1))#; git -C \"a b\" commit -m \"fix; done\""
c0036 M117/refute/a.txt 1 1 "git push"
c0037 M117/refute/a.txt 1 0 "g$'it' push"
c0038 M117/refute/a.txt 1 0 "gi$'t' push"
c0039 M117/refute/a.txt 1 0 "\"gi\"$'t' push"
c0040 M117/refute/a.txt 0 0 "/usr/bin/g$'it' push"
c0041 M117/refute/a.txt 1 1 "g\"it\" push"
c0042 M117/refute/a.txt 1 0 "git p$'us'h"
c0043 M117/refute/a.txt 1 0 "g\\it push"
c0044 M117/refute/a.txt 1 0 "$'git' push"
c0045 M117/refute/a.txt 0 0 "\"$'git'\" push"
c0046 M117/refute/a.txt 1 0 "command git push"
c0047 M117/refute/a.txt 1 0 "env git push"
c0048 M117/refute/a.txt 1 0 "exec git push"
c0049 M117/refute/a.txt 1 0 "nice git push"
c0050 M117/refute/a.txt 1 0 "xargs git push <<< x"
c0051 M117/refute/a.txt 1 0 "sh -c 'git push'"
c0052 M117/refute/a.txt 1 0 "bash -c \"git push\""
c0053 M117/refute/a.txt 1 0 "eval git push"
c0054 M117/refute/a.txt 1 0 "eval 'git push'"
c0055 M117/refute/a.txt 1 0 "time git push"
c0056 M117/refute/a.txt 1 0 "\\git push"
c0057 M117/refute/a.txt 1 0 "'git' push"
c0058 M117/refute/a.txt 1 1 "g''it push"
c0059 M117/refute/a.txt 1 1 "g\"\"it push"
c0060 M117/refute/a.txt 1 1 "git -c a=b push"
c0061 M117/refute/a.txt 1 1 "git --git-dir=.git push"
c0062 M117/refute/a.txt 1 1 "git -C . push"
c0063 M117/refute/a.txt 1 1 "git \"-C\" . push"
c0064 M117/refute/a.txt 1 1 "git -C. push"
c0065 M117/refute/a.txt 1 1 "git --no-pager push"
c0066 M117/refute/a.txt 1 0 "git push>x"
c0067 M117/refute/a.txt 1 1 "git push 2>&1"
c0068 M117/refute/a.txt 1 1 "git 2>x push"
c0069 M117/refute/a.txt 1 0 "2>x git push"
c0070 M117/refute/a.txt 1 0 "{fd}>x git push"
c0071 M117/refute/a.txt 1 0 "git {fd}>x push"
c0072 M117/refute/a.txt 1 0 ">x git push"
c0073 M117/refute/a.txt 1 1 "git tag -a v1"
c0074 M117/refute/a.txt 1 1 "git tag v1"
c0075 M117/refute/a.txt 0 0 "git tag -l"
c0076 M117/refute/a.txt 0 0 "git tag --list v*"
c0077 M117/refute/a.txt 1 1 "git tag -d v1"
c0078 M117/refute/a.txt 0 0 "git tag -n"
c0079 M117/refute/a.txt 0 0 "git tag --contains x"
c0080 M117/refute/a.txt 0 0 "git tag --points-at HEAD"
c0081 M117/refute/a.txt 0 0 "git tag -v v1"
c0082 M117/refute/a.txt 0 0 "git tag --sort=x"
c0083 M117/refute/a.txt 1 1 "git tag -l v1 -a"
c0084 M117/refute/a.txt 1 1 "git commit -m x"
c0085 M117/refute/a.txt 1 0 "git com\\mit -m x"
c0086 M117/refute/a.txt 1 1 "git \"commit\" -m x"
c0087 M117/refute/a.txt 1 1 "git c'o'mmit -m x"
c0088 M117/refute/a.txt 1 0 "git $'commit' -m x"
c0089 M117/refute/a.txt 1 1 "git push --dry-run"
c0090 M117/refute/a.txt 1 0 "x=git; $x push"
c0091 M117/refute/a.txt 1 0 "G=push; git $G"
c0092 M117/refute/a.txt 1 0 "git `echo push`"
c0093 M117/refute/a.txt 1 1 "git $(echo push)"
c0094 M117/refute/a.txt 0 0 "git -c alias.p=push p"
c0095 M117/refute/a.txt 0 0 "git am"
c0096 M117/refute/a.txt 0 0 "git merge x"
c0097 M117/refute/a.txt 0 0 "git rebase x"
c0098 M117/refute/a.txt 0 0 "git reset --hard"
c0099 M117/refute/a.txt 1 1 "git stash"
c0100 M117/refute/a.txt 0 0 "git checkout -b x"
c0101 M117/refute/a.txt 0 0 "git branch x"
c0102 M117/refute/a.txt 0 0 "git cherry-pick x"
c0103 M117/refute/a.txt 0 0 "git revert x"
c0104 M117/refute/a.txt 0 0 "git update-ref refs/heads/x HEAD"
c0105 M117/refute/a.txt 0 0 "git commit-tree x"
c0106 M117/refute/a.txt 0 0 "git notes add"
c0107 M117/refute/a.txt 0 0 "git fetch"
c0108 M117/refute/a.txt 0 0 "git pull"
c0109 M117/refute/a.txt 0 0 "git send-pack"
c0110 M117/refute/a.txt 0 0 "git clone x y"
c0111 M117/refute/b.txt 1 0 "$\"git\" push"
c0112 M117/refute/b.txt 1 0 "g$\"it\" push"
c0113 M117/refute/b.txt 1 0 "gi$\"t\" push"
c0114 M117/refute/b.txt 1 0 "git$'' push"
c0115 M117/refute/b.txt 1 1 "git\"\" push"
c0116 M117/refute/b.txt 1 1 "git'' push"
c0117 M117/refute/b.txt 1 0 "$''git push"
c0118 M117/refute/b.txt 1 0 "\"\"git push"
c0119 M117/refute/b.txt 1 0 "\"g\"it push"
c0120 M117/refute/b.txt 1 1 "g'i't push"
c0121 M117/refute/b.txt 1 0 "gi\\t push"
c0122 M117/refute/b.txt 1 1 "gi\"t\" push"
c0123 M117/refute/b.txt 0 0 "/usr/bin/\"git\" push"
c0124 M117/refute/b.txt 0 0 "\"/usr/bin/git\" push"
c0125 M117/refute/b.txt 0 0 "'/usr/bin/git' push"
c0126 M117/refute/b.txt 0 0 "\"C:\\Program Files\\Git\\cmd\\git.exe\" push"
c0127 M117/refute/b.txt 0 0 "& \"C:\\Program Files\\Git\\cmd\\git.exe\" push"
c0128 M117/refute/b.txt 0 1 "& 'git' push"
c0129 M117/refute/b.txt 0 1 "& \"git\" push"
c0130 M117/refute/b.txt 0 1 "&git push"
c0131 M117/refute/b.txt 0 0 "\"git.exe\" push"
c0132 M117/refute/b.txt 0 0 "git.\"exe\" push"
c0133 M117/refute/b.txt 0 0 "g$'it'.exe push"
c0134 M117/refute/b.txt 1 0 "git $'-C' . push"
c0135 M117/refute/b.txt 1 1 "git -C $'.' push"
c0136 M117/refute/b.txt 1 0 "git $'--no-pager' push"
c0137 M117/refute/b.txt 1 0 "git $\"--no-pager\" push"
c0138 M117/refute/b.txt 1 0 "git -$'C' . push"
c0139 M117/refute/b.txt 1 1 "git -\"C\" . push"
c0140 M117/refute/b.txt 1 0 "git -\\C . push"
c0141 M117/refute/b.txt 1 1 "git --no-p\"ag\"er push"
c0142 M117/refute/b.txt 1 1 "git \"--git-dir\"=.git push"
c0143 M117/refute/b.txt 1 1 "git --git-dir=\".git\" push"
c0144 M117/refute/b.txt 1 1 "git \"--git-dir=.git\" push"
c0145 M117/refute/b.txt 1 1 "git -c \"a=b\" push"
c0146 M117/refute/b.txt 1 1 "git -c a\"=b\" push"
c0147 M117/refute/b.txt 1 1 "git \"-c\" a=b push"
c0148 M117/refute/b.txt 1 0 "git $'-c' a=b push"
c0149 M117/refute/b.txt 1 1 "git \"-c\"a=b push"
c0150 M117/refute/b.txt 1 1 "git -ca=b push"
c0151 M117/refute/b.txt 1 1 "git '-C'. push"
c0152 M117/refute/b.txt 1 0 "git pu$'sh'"
c0153 M117/refute/b.txt 1 0 "git pu$\"sh\""
c0154 M117/refute/b.txt 1 0 "git $'pu'sh"
c0155 M117/refute/b.txt 1 0 "git \"pu\"$'sh'"
c0156 M117/refute/b.txt 1 0 "git c$'ommit' -m x"
c0157 M117/refute/b.txt 1 0 "git st$'ash'"
c0158 M117/refute/b.txt 1 0 "git ta$'g' v1"
c0159 M117/refute/b.txt 1 1 "git ta\"g\" v1"
c0160 M117/refute/b.txt 1 1 "git \"tag\" \"-d\" v1"
c0161 M117/refute/b.txt 1 1 "git tag $'-d' v1"
c0162 M117/refute/b.txt 1 1 "git tag -$'d' v1"
c0163 M117/refute/b.txt 0 0 "git tag \"-l\" v1"
c0164 M117/refute/b.txt 1 1 "git tag -l \"-d\" v1"
c0165 M117/refute/b.txt 1 1 "git tag \"--sort\"=x v1"
c0166 M117/refute/b.txt 1 1 "git tag --s\"ort\"=x v1"
c0167 M117/refute/b.txt 1 1 "git -c x.y=\\\\>x push"
c0168 M117/refute/b.txt 0 1 "git -c x.y=\\\\> push"
c0169 M117/refute/b.txt 1 0 "git {fd}>>x push"
c0170 M117/refute/b.txt 1 0 "git {fd}<x push"
c0171 M117/refute/b.txt 0 0 "git {fd}>&- push"
c0172 M117/refute/b.txt 1 0 "git {a_1}>x push"
c0173 M117/refute/b.txt 0 0 "git {1a}>x push"
c0174 M117/refute/b.txt 1 0 "git 10>x push"
c0175 M117/refute/b.txt 1 0 "git &>x push"
c0176 M117/refute/b.txt 1 0 "git &>>x push"
c0177 M117/refute/b.txt 1 0 "git <<<x push"
c0178 M117/refute/b.txt 1 0 "git <<< x push"
c0179 M117/refute/b.txt 1 0 "git >| x push"
c0180 M117/refute/b.txt 1 0 "git <>x push"
c0181 M117/refute/b.txt 1 0 "git 2<>x push"
c0182 M117/refute/b.txt 1 0 "git >&2 push"
c0183 M117/refute/b.txt 1 1 "git > x push"
c0184 M117/refute/b.txt 1 0 "git >x>y push"
c0185 M117/refute/b.txt 1 0 "git 0<&- push"
c0186 M117/refute/b.txt 1 0 "git 2>&- push"
c0187 M117/refute/b.txt 1 1 "git >\"x\" push"
c0188 M117/refute/b.txt 1 1 "git >'a b' push"
c0189 M117/refute/b.txt 1 1 "git >$'x' push"
c0190 M117/refute/b.txt 1 1 "git 2>\"a b\" push"
c0191 M117/refute/b.txt 1 1 "git tag 2>\"a b\" -d v1"
c0192 M117/refute/b.txt 0 0 "git tag >'x y' -l"
c0193 M117/refute/b.txt 0 0 "git tag -l >'x y' v1"
c0194 M117/refute/b.txt 1 0 "git >x\\ y push"
c0195 M117/refute/c.txt 1 1 "git -C \"a b\" push"
c0196 M117/refute/c.txt 1 1 "git -c \"a=b c\" push"
c0197 M117/refute/c.txt 1 0 "git -C a\\ b push"
c0198 M117/refute/c.txt 1 1 "git --git-dir=\"a b\" push"
c0199 M117/refute/c.txt 1 1 "git -c user.name=\"A B\" commit -m x"
c0200 M117/refute/c.txt 1 1 "git tag -m \"a b\" v1"
c0201 M117/refute/c.txt 1 1 "git >\"a b\" commit -m x"
c0202 M117/refute/c.txt 1 1 "git 2>'a b' stash"
c0203 M117/refute/c.txt 1 1 "git tag >'a b' -d v1"
c0204 M117/refute/c.txt 1 0 "git >x\\ y commit -m x"
c0205 M117/refute/c.txt 1 1 "git >\"$HOME/a b\" push"
c0206 M117/refute/c.txt 1 1 "git push >'a b'"
c0207 M117/refute/d.txt 0 1 "git -c x.y=`> push"
c0208 M117/refute/d.txt 0 1 "echo x`>&git push"
c0209 M117/refute/d.txt 0 1 "git -C x`> push"
c0210 M117/refute/d.txt 1 1 "git tag -L v1"
c0211 M117/refute/d.txt 1 1 "git tag -N v1"
c0212 M117/refute/d.txt 0 0 "git tag -Lv v1"
c0213 M117/refute/d.txt 1 1 "Git push"
c0214 M117/refute/d.txt 1 1 "GIT push"
c0215 M117/refute/d.txt 0 0 "GIT.EXE push"
c0216 M117/refute/d.txt 0 0 "git PUSH"
c0217 M117/refute/d.txt 0 0 "git Push"
c0218 M117/refute/d.txt 0 1 "& GIT push"
c0219 M117/refute/d.txt 1 1 "git tag --LIST v1"
c0220 M117/refute/e.txt 0 0 "$GIT push"
c0221 M117/refute/e.txt 1 0 "g${x}it push"
c0222 M117/refute/e.txt 1 0 "$(echo git) push"
c0223 M117/refute/e.txt 1 0 "`echo git` push"
c0224 M117/refute/e.txt 1 0 "{git,} push"
c0225 M117/refute/e.txt 0 0 "g{it,} push"
c0226 M117/refute/e.txt 0 0 "gi?? push"
c0227 M117/refute/e.txt 0 0 "/usr/bin/g?t push"
c0228 M117/refute/e.txt 0 0 "g*t push"
c0229 M117/refute/e.txt 0 0 "git{,} push"
c0230 M117/refute/f.txt 1 1 "echo x\\>&git push"
c0231 M117/refute/f.txt 1 1 "echo x\\>|git push"
c0232 M117/refute/f.txt 1 1 "echo x\\<&git push"
c0233 M117/refute/f.txt 1 1 "git -c x.y=\\> push"
c0234 M117/refute/f.txt 1 1 "git -c x.y=\\< commit -m a"
c0235 M117/refute/f.txt 1 1 "git -C x\\> push"
c0236 M117/refute/f.txt 1 1 "git -C a\\< push"
c0237 M117/refute/f.txt 1 1 "git \"--no-pager\" push"
c0238 M117/refute/f.txt 1 1 "git '-C' . commit -m y"
c0239 M117/refute/f.txt 1 0 "git $'push'"
c0240 M117/refute/f.txt 1 1 "git tag {fd}>x v1"
c0241 M117/refute/g.txt 0 0 "git tag --format=\"%(refname:short) %(subject)\""
c0242 M117/refute/g.txt 0 0 "git tag --format \"%(refname:short) %(subject)\""
c0243 M117/refute/g.txt 0 0 "git tag --sort=-creatordate --format=\"%(refname:short) %(creatordate:short)\""
c0244 M117/refute/g.txt 0 0 "git tag -l --format=\"%(refname:short) %(subject)\""
c0245 M117/refute/g.txt 0 0 "git tag --column=always,row"
c0246 M117/refute/g.txt 0 0 "git tag -n --format=\"%(a) %(b)\""
c0247 M117/refute/g.txt 0 0 "git tag --points-at HEAD --format=\"%(a) %(b)\""
c0248 M117/refute/g.txt 0 0 "git log --format=\"%h %s\" -1"
c0249 M117/refute/h.txt 0 0 "git $'pu\\sh'"
c0250 M117/refute/h.txt 0 0 "$'gi\\t' push"
c0251 M117/refute/h.txt 1 0 "git $'pu''sh'"
c0252 M117/refute/h.txt 0 0 "git $\"pu\\sh\""
c0253 M117/refute/h.txt 0 0 "git \"pu\\sh\""
c0254 M117/refute/h.txt 0 0 "git $'push"
c0255 M117/refute/h.txt 1 1 "git -C $'a b' push"
c0256 M117/refute/h.txt 1 0 "git $'\\x70ush'"
c0257 M117/rv/f6.txt 1 1 "git -C 'x\\'>y push"
c0258 M117/rv/f6.txt 1 1 "echo x\\\\\\>&git push"
c0259 M117/rv/f6.txt 1 1 "git -c x.y=\\\\\\> push"
c0260 M117/rv/f6.txt 1 1 "git tag v1\\>x"
c0261 M117/rv/f6.txt 1 0 "git {fd}<&0 push"
c0262 M117/rv/f6.txt 1 0 "git $\"push\""
c0263 M117/rv/f6.txt 1 0 "$'g'it push"
c0264 M117/rv/f6.txt 1 1 "git \"--git-dir=x\" push"
c0265 M117/rv/f6.txt 1 0 "git \\-C . push"
c0266 M117/rv/f6.txt 1 1 "git \"-C\"x push"
c0267 M117/rv/f6.txt 1 1 "git '--no-pager' \"push\""
c0268 M117/rv/f6.txt 1 0 "git -C \"x\\\"\" push"
c0269 M117/rv/f6.txt 1 0 "git -C x\\\" push"
c0270 M117/rv/f6.txt 1 1 "git -c 'a=\\' push"
c0271 M117/rv/f6.txt 1 1 "git -c \"a=\\\\\" push"
c0272 M117/rv/f6.txt 0 1 "git tag $'-l' v1"
c0273 M117/rv/f6.txt 0 1 "git tag \\-l v1"
c0274 M117/rv/f6.txt 0 0 "git -c x.y=\\>&2 push"
c0275 M117/rv/f6.txt 0 0 "echo 'x\\'>&git push"
c0276 M117/rv/f6.txt 0 0 "git {fd}>x status"
c0277 M117/rv/f7.txt 1 1 "g'it' push"
c0278 M117/rv/f7.txt 1 1 "git p\"us\"h"
c0279 M117/rv/f7.txt 1 1 "gi\"\"t push"
c0280 M117/rv/f7.txt 1 0 "gi$''t push"
c0281 M117/rv/f7.txt 1 0 "gi$\"\"t push"
c0282 M117/rv/f7.txt 1 0 "git pus$''h"
c0283 M117/rv/f8.txt 1 0 "$'gi't push"
c0284 M117/rv/f8.txt 1 0 "git $'-'C . push"
c0285 M117/rv/f8.txt 0 1 "git tag $'-'l v1"
c0286 M117/rv/f8.txt 0 1 "git tag -$'l' v1"
c0287 M117/rv/f8.txt 0 1 "git tag -l$'' v1"
c0288 M117/rv/f8.txt 0 1 "git -C x\\\\\\\\> push"
c0289 M117/rv/f8.txt 0 0 "git {fd} >x push"
c0290 M117/rv/f8.txt 1 0 "g$'i't push"
c0291 M117/rv/out.txt 0 0 "in/0.in 2 0"
c0292 M117/rv/out.txt 0 0 "in/1.in 2 0"
c0293 M117/rv/out.txt 0 0 "in/2.in 2 0"
c0294 M117/rv/out.txt 0 0 "in/3.in 0 0"
c0295 M117/rv/out.txt 0 0 "in/4.in 0 0"
c0296 M117/rv/out.txt 0 0 "in/5.in 0 0"
c0297 M117/rv/out.txt 0 0 "in/6.in 0 0"
c0298 M117/rv/r2a.txt 0 0 "g$'it' status"
c0299 M117/rv/r2a.txt 0 0 "git -C \"a b\" status"
c0300 M117/rv/r2a.txt 0 0 "git >'a b' status"
c0301 M117/rv/r2a.txt 0 0 "git -c user.name=\"A B\" log"
c0302 M117/rv/r2a.txt 1 1 "git tag --format=\"%(refname:short) %(subject)\" v1"
c0303 M117/rv/r2a.txt 1 1 "git tag \"a b\""
c0304 M117/rv/r2a.txt 0 0 "git tag -l \"a b\""
c0305 M117/rv/r2a.txt 0 0 "GIT status"
c0306 M117/rv/r2a.txt 1 1 "git commit -m \"it's done\""
c0307 M117/rv/r2a.txt 1 1 "echo \"a b\" && git push"
c0308 M117/rv/r2a.txt 0 1 "git -C C:\\repo\\ push"
c0309 M117/rv/r2a.txt 0 0 "git log --format=\"%h push\""
c0310 M117/rv/r2a.txt 0 0 "git -c x=\"a push\""
c0311 M117/rv/r2a.txt 0 0 "echo 'a b' git push"
c0312 M117/rv/r2a.txt 1 1 "git -C \"a b\" tag v1"
c0313 M117/rv/r2a.txt 1 1 "git tag v1 --format=\"a b\""
c0314 M117/rv/r2b.txt 0 0 "alias g=git; g push"
c0315 M117/rv/r2b.txt 0 0 "echo \"git commit\""
c0316 M117/rv/r2b.txt 0 0 "git stash 'list'"
c0317 M117/rv2/a.txt 1 1 "git -C \"a b\" push # don't"
c0318 M117/rv2/a.txt 1 1 "git -c user.name=\"A B\" commit -m x  # it's fine"
c0319 M117/rv2/a.txt 1 1 "git -C 'a b' push # \"quoted"
c0320 M117/rv2/a.txt 1 1 "git >'a b' push #'"
c0321 M117/rv2/a.txt 1 1 "git -C \"x\" push # don't"
c0322 M117/rv2/a.txt 0 0 "git status # don't"
c0323 M117/rv2/a.txt 0 0 "git -C \"a b\" status # don't"
c0324 M117/rv2/a.txt 1 1 "git -c core.sshCommand=\"ssh -i /aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa/bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb/ccccccccccccccccccccccccccccccccccccccccc/id_ed25519 -o StrictHostKeyChecking=no\" push"
c0325 M117/rv2/a.txt 0 0 "git -c alias.x=\"!git push\" status"
c0326 M117/rv2/a.txt 1 1 "git tag -m \"release v1\" v1"
c0327 M117/rv2/a.txt 0 0 "git log --format=\"%h tag %s\" -1"
c0328 M117/rv2/a.txt 0 0 "git -c x=\"a b\" stash list"
c0329 M117/rv2/a.txt 1 1 "git -c x=\"a b\" stash"
c0330 M117/rv2/b.txt 1 0 "git -C \"a \\\" b\" push"
c0331 M117/rv2/b.txt 1 0 "git -C $'it\\'s a' push"
c0332 M117/rv2/b.txt 1 0 "git -C 'a b'\\'' c' push"
c0333 M117/rv2/b.txt 1 0 "git -C \"a b\" push origin\\'s"
c0334 M117/rv2/b.txt 1 1 "git -C \"a b\" push #"
c0335 M117/rv2/b.txt 1 1 "git -C \"a b\" push \"#x\""
c0336 M117/rv2/b.txt 1 1 "git -C \"a b\" push # comment"
c0337 M117/rv2/b.txt 1 1 "git -C \"a b\" push # say \"hi"
c0338 M117/rv2/b.txt 1 1 "git -C \"a b\" push # Claude's note"
c0339 M117/rv2/b.txt 0 0 "git tag --format=\"%(refname) %(subject)\" # list tags"
c0340 M117/rv2/b.txt 0 0 "git tag --format=\"%(refname) %(subject)\" # don't create"
c0341 M117/rv2/b.txt 1 1 "git -C \"a b\" commit -m \"fix: don't\""
c0342 M117/rv2/b.txt 1 1 "git -C \"a b\" commit -m \"fix\" # don't"
c0343 M117/rv2/c.txt 1 1 "git -C \"a\tb\" push"
c0344 M117/rv2/c.txt 1 1 "git -C \"a\\Nb\" push"
c0345 M117/rv2/c.txt 1 1 "git -c user.name=\"A\\NB\" commit -m x"
c0346 M117/rv2/c.txt 1 1 "GIT -C \"a b\" push"
c0347 M117/rv2/c.txt 0 0 "git tag # list tags"
c0348 M117/rv2/c.txt 0 0 "git tag --format=x # list tags"
c0349 M117/rv2/c.txt 1 1 "git -C \"a b\" push 2>&1 # don't"
c0350 M117/rv2/c.txt 1 1 "git -C \"a b\" push; echo \"it's\""
c0351 M117/rv2/d.txt 1 1 "git -C \"my repo\" commit -m \"fix; done\""
c0352 M117/rv2/d.txt 1 1 "git -c user.name=\"A B\" commit -m \"a & b\""
c0353 M117/rv2/d.txt 0 0 "'/c/Program Files/Git/bin/git' push"
c0354 M117/rv2/d.txt 0 0 "& 'C:\\Program Files\\Git\\cmd\\git.exe' push"
c0355 M117/rv2/d.txt 0 0 "\"/c/Program Files/Git/bin/git\" push"
c0356 M117/rv2/d.txt 0 0 "git tag --format='a b'\\"
c0357 M118/refute/a.txt 1 0 "echo `echo $(echo \\`git push\\`)`"
c0358 M118/refute/a.txt 1 0 "echo \"a \\\"b\"; echo \"$(case a in esac)\"; git -C \"a b\" push; echo \"'\""
c0359 M118/refute/b1.txt 1 0 "echo \"a \\\"b\"; false && echo $(( \")\" )); git -C \"a b\" push; echo \"'\""
c0360 M118/refute/b1.txt 1 0 "echo \"a \\\"b\"; false && echo $[ \"]\" ]; git -C \"a b\" push; echo \"'\""
c0361 M118/refute/b1.txt 0 0 "echo \"a \\\"b\"; echo \"${x:-'}\"; git -C \"a b\" push; echo \"'\""
c0362 M118/refute/b1.txt 1 0 "echo \"a \\\"b\"; echo `cat <<'EOF'\nfoo`; git -C \"a b\" push; echo \"'\""
c0363 M118/refute/b1.txt 1 0 "echo \"a \\\"b\"; echo `cat <<EOF\nfoo`; git -C \"a b\" push; echo \"'\""
c0364 M118/refute/b1.txt 1 0 "echo `echo \\`echo 'a\\`; git push`"
c0365 M118/refute/b1.txt 1 0 "echo \"a \\\"b\"; echo `echo \\`echo 'a\\`; git -C \"a b\" push`; echo \"'\""
c0366 M118/refute/b1.txt 1 1 "false && echo $(( \")\" )); git -C \"a b\" push"
c0367 M118/refute/b1.txt 1 1 "false && echo $[ \"]\" ]; git -C \"a b\" push"
c0368 M118/refute/b2.txt 0 0 "echo \"a \\\"b\"; echo \"$(>if case a in x)\"; git -C \"a b\" push; echo \"'\""
c0369 M118/refute/b2.txt 1 0 "echo \"a \\\"b\"; echo \"$(echo &>do case a in x)\"; git -C \"a b\" push; echo \"'\""
c0370 M118/refute/b2.txt 0 0 "echo \"a \\\"b\"; echo \"$(cat <<EOF\nEOF) \"\nEOF\n)\"; git -C \"a b\" push; echo \"'\""
c0371 M118/refute/b2.txt 1 0 "echo \"a \\\"b\"; echo $((echo \")\"); git -C \"a b\" push); echo \"'\""
c0372 M118/refute/b2.txt 1 0 "echo \"a \\\"b\"; ((echo \")\"); git -C \"a b\" push); echo \"'\""
c0373 M118/refute/b2.txt 1 0 "echo \"a \\\"b\"; false && echo $(( ')' )); git -C \"a b\" push; echo \"'\""
c0374 M118/refute/b2.txt 1 0 "echo \"a \\\"b\"; false && (( \")\" )); git -C \"a b\" push; echo \"'\""
c0375 M118/refute/b2.txt 1 0 "echo \"a \\\"b\"; cat <(cat <<'EOF'\nx\nEOF) \"\nEOF\n)\"; git -C \"a b\" push; echo \"'\""
c0376 M118/refute/c27.txt 1 0 "echo `echo $(echo \\`git commit -m x\\`)`"
c0377 M118/refute/c27.txt 0 0 "echo `echo $(echo \\`git status\\`)`"
c0378 M118/refute/c27.txt 1 0 "echo `echo \"$(echo \\`git push\\`)\"`"
c0379 M118/refute/c27.txt 1 0 "echo `echo ${x:-\\`git push\\`}`"
c0380 M118/refute/c27.txt 1 0 "echo `echo $((\\`git push\\`))`"
c0381 M118/refute/c27.txt 1 0 "echo `echo \\`echo \\\\\\`git push\\\\\\`\\``"
c0382 M118/refute/c27.txt 1 0 "echo \"$(case a in esac)\"; git -C \"a b\" push; echo \"'\""
c0383 M118/refute/c27.txt 1 0 "echo \"a \\\"b\"; echo \"$(case a in\nesac)\"; git -C \"a b\" push"
c0384 M118/refute/c27.txt 1 0 "echo \"a \\\"b\"; echo \"$(case a in a|b) :;; esac)\"; git -C \"a b\" push"
c0385 M118/refute/c27.txt 1 0 "echo \"a \\\"b\"; echo \"$(case a in a) :;; esac; case b in esac)\"; git -C \"a b\" push"
c0386 M118/refute/m.txt 1 0 "echo `echo $[\\`git push\\`]`"
c0387 M118/refute/m.txt 1 0 "echo \"a \\\"b\"; echo \"$(echo &>then case a in x) \"; git commit -m \"x y\"; echo \"'\""
c0388 M118/rv/c1.txt 1 0 "tee >(git push) </dev/null"
c0389 M118/rv/c1.txt 1 0 "cat <<E; git push\nbody\nE"
c0390 M118/rv/c1.txt 1 0 "cat <<E\nbody\nE\ngit push"
c0391 M118/rv/c1.txt 1 1 "true;#x\ngit push"
c0392 M118/rv/c1.txt 1 1 "# foo \\\ngit push"
c0393 M118/rv/c1.txt 1 1 "git -C \"a b\" push 2>&1 | cat"
c0394 M118/rv/c1.txt 1 1 "echo \"$(git -C \"a b\" push)\""
c0395 M118/rv/c1.txt 1 0 "x='a' git -C \"a b\" push"
c0396 M118/rv/c1.txt 0 0 "f(){ git -C \"a b\" push; }"
c0397 M118/rv/c1.txt 0 0 "git -C \"a b\" pu\\\\\nsh"
c0398 M118/rv/c1.txt 1 1 "git -C \"a b\" p\"u\"sh"
c0399 M118/rv/c1.txt 1 1 "git -C \"a b\" 'push'"
c0400 M118/rv/c1.txt 1 1 "git -C \"a b\" tag 'v1'"
c0401 M118/rv/c1.txt 1 1 "git -C \"a b\" tag -d \"v1\""
c0402 M118/rv/c1.txt 1 1 "git -C \"a b\" stash pop"
c0403 M118/rv/c1.txt 0 0 "git -C \"a b\" stash \"list\""
c0404 M118/rv/c1.txt 0 0 "git -C \"a b\" stash 'show'"
c0405 M118/rv/c10.txt 1 0 "echo `echo \\`git -C \"a b\" push\\``"
c0406 M118/rv/c10.txt 1 0 "echo `echo \\`git push\\``"
c0407 M118/rv/c10.txt 1 1 "echo `echo \\$(git -C \"a b\" push)`"
c0408 M118/rv/c10.txt 1 0 "echo `echo $(git -C \"a b\" push)`"
c0409 M118/rv/c10.txt 1 0 "echo `echo \"\\`git -C \"a b\" push\\`\"`"
c0410 M118/rv/c10.txt 1 0 "x=`cat <<E\n\\`git -C \"a b\" push\\`\nE\n`"
c0411 M118/rv/c10.txt 1 0 "x=$(echo a # )\ngit -C \"a b\" push)"
c0412 M118/rv/c10.txt 1 1 "echo \"$((1+2))\"; git -C \"a b\" push"
c0413 M118/rv/c10.txt 1 0 "echo ${x/\\}/y}; git -C \"a b\" push"
c0414 M118/rv/c10.txt 1 0 "echo ${x:-$(git -C \"a b\" push)}"
c0415 M118/rv/c10.txt 1 0 "echo \"${x:-`git -C \"a b\" push`}\""
c0416 M118/rv/c10.txt 1 1 "echo $(echo ')'; git -C \"a b\" push)"
c0417 M118/rv/c10.txt 1 1 "echo $( (git -C \"a b\" push) )"
c0418 M118/rv/c10.txt 1 1 "echo $(( $(git -C \"a b\" push) ))"
c0419 M118/rv/c10.txt 1 1 "a=( $(git -C \"a b\" push) )"
c0420 M118/rv/c10.txt 1 0 "[[ $(git -C \"a b\" push) ]]"
c0421 M118/rv/c10.txt 1 0 "echo <<< \"$(git -C \"a b\" push)\""
c0422 M118/rv/c10.txt 0 0 "cat <<\"E\"\n$(git -C \"a b\" push)\nE"
c0423 M118/rv/c10.txt 0 0 "cat <<E\n\\$(git -C \"a b\" push)\nE"
c0424 M118/rv/c10.txt 1 0 "cat <<E\n$(git -C \"a b\" push)\nE"
c0425 M118/rv/c10.txt 1 0 "cat <<E1 <<E2\na\nE1\n$(git -C \"a b\" push)\nE2"
c0426 M118/rv/c10.txt 1 0 "echo 'it'\\''s'; git -C \"a b\" push # x'y"
c0427 M118/rv/c10.txt 1 1 "echo $\"x;y\"; git -C \"a b\" push"
c0428 M118/rv/c10.txt 1 0 "echo \\\"; git -C \"a b\" push"
c0429 M118/rv/c10.txt 1 0 "time git -C \"a b\" push"
c0430 M118/rv/c10.txt 1 0 "command git -C \"a b\" push"
c0431 M118/rv/c10.txt 1 0 "echo \"a \\\"b\"; x=$(cat <<EOF\nhi\nEOF); git -C \"a b\" push"
c0432 M118/rv/c10.txt 1 0 "echo $[1<<2]\necho \"a \\\"b\"\ngit -C \"a b\" push"
c0433 M118/rv/c10.txt 1 0 "echo \"$(case a in a) echo \"'\";; esac)\"; git -C \"a b\" push; echo \"'\""
c0434 M118/rv/c10.txt 1 0 "x=$(cat <<EOF\nhi\nEOF); git -C \"a b\" push"
c0435 M118/rv/c10.txt 1 0 "x=$(cat <<EOF\nhi\nEOF ); git -C \"a b\" push"
c0436 M118/rv/c10.txt 1 0 "x=$(cat <<EOF\nhi\nEOF)x; git -C \"a b\" push"
c0437 M118/rv/c10.txt 1 0 "x=$(cat <<-EOF\n\thi\n\tEOF); git -C \"a b\" push"
c0438 M118/rv/c10.txt 1 0 "x=$( (cat <<EOF\nhi\nEOF)); git -C \"a b\" push"
c0439 M118/rv/c10.txt 1 0 "x=`cat <<EOF\nhi\nEOF`; git -C \"a b\" push"
c0440 M118/rv/c10.txt 0 0 "( cat <<EOF\nhi\nEOF); git -C \"a b\" push"
c0441 M118/rv/c10.txt 0 0 "{ cat <<EOF\nhi\nEOF}; git -C \"a b\" push"
c0442 M118/rv/c10.txt 1 0 "x=$(cat <<EOF\nhi\nEOF\n); git -C \"a b\" push"
c0443 M118/rv/c10.txt 1 1 "echo $[1<<2]; git -C \"a b\" push"
c0444 M118/rv/c10.txt 1 1 "echo $[ $(git -C \"a b\" push) ]"
c0445 M118/rv/c10.txt 0 1 "echo $[ [1] ]; git -C \"a b\" push"
c0446 M118/rv/c10.txt 1 0 "echo `echo \\`echo \\\\\\`git -C \"a b\" push\\\\\\`\\``"
c0447 M118/rv/c10.txt 1 0 "echo `echo \\\\`; git -C \"a b\" push"
c0448 M118/rv/c10.txt 1 0 "echo \"`echo \\`git -C \"a b\" push\\``\""
c0449 M118/rv/c10.txt 1 0 "x=$(case a in a) echo hi;; esac); git -C \"a b\" push"
c0450 M118/rv/c10.txt 1 0 "x=$(case a in (a) echo \")\";; esac; git -C \"a b\" push)"
c0451 M118/rv/c10.txt 1 0 "x=$(case a in a|b) git -C \"a b\" push;; esac)"
c0452 M118/rv/c10.txt 1 0 "x=$(echo case; git -C \"a b\" push)"
c0453 M118/rv/c10.txt 1 0 "x=$(case a in a) echo hi;; esac) && git -C \"a b\" push"
c0454 M118/rv/c10.txt 0 0 "body=$(cat <<EOF\nnote\nEOF)\necho \"quote: \\\\\"\"\ngit -C \"C:/My Repo\" push"
c0455 M118/rv/c10.txt 0 0 "echo `echo '\\`git push\\`'`"
c0456 M118/rv/c10.txt 1 0 "echo \"a \\\"b\"; x=\"$(echo case x)\"; git -C \"a b\" push"
c0457 M118/rv/c10.txt 1 0 "x=\"$(echo case x)\"; git -C \"a b\" push"
c0458 M118/rv/c10.txt 1 0 "echo \"a \\\"b\"; if true; then case a in a) echo \")\";; esac; fi; git -C \"a b\" push"
c0459 M118/rv/c10.txt 1 0 "echo \"a \\\"b\"; x=$(if true; then case a in a) echo hi;; esac; fi); git -C \"a b\" push"
c0460 M118/rv/c10.txt 1 0 "echo \"a \\\"b\"; x=\"$(echo esac case)\"; git -C \"a b\" push"
c0461 M118/rv/c11.txt 0 0 "echo `echo \\`git -C \"a b\" status\\``"
c0462 M118/rv/c11.txt 0 0 "echo `echo \"\\`git -C \"a b\" status\\`\"`"
c0463 M118/rv/c11.txt 0 0 "x=`cat <<E\n\\`git -C \"a b\" status\\`\nE\n`"
c0464 M118/rv/c11.txt 0 0 "echo `echo '\\`git -C \"a b\" push\\`'`"
c0465 M118/rv/c11.txt 1 0 "echo `echo '\\`git -C \"a b\" push\\`'`; git -C \"a b\" push"
c0466 M118/rv/c11.txt 1 0 "echo \"a \\\"b\"; x=`cat <<EOF\nhi\nEOF`; git -C \"a b\" push"
c0467 M118/rv/c11.txt 0 0 "echo \"a \\\"b\"; x=`cat <<EOF\nhi\nEOF`; git -C \"a b\" status"
c0468 M118/rv/c11.txt 0 0 "echo \"a \\\"b\"; x=$(cat <<EOF\nhi\nEOF); git -C \"a b\" status"
c0469 M118/rv/c11.txt 0 0 "echo $[1<<2]\necho \"a \\\"b\"\ngit -C \"a b\" status"
c0470 M118/rv/c11.txt 0 0 "echo \"$(case a in a) echo \"'\";; esac)\"; git -C \"a b\" status; echo \"'\""
c0471 M118/rv/c11.txt 0 0 "echo \"a \\\"b\"; x=\"$(echo case x)\"; git -C \"a b\" status"
c0472 M118/rv/c12.txt 1 0 "echo \"a \\\"b\"; x=\"$(time -p case a in a) echo hi;; esac)\"; git -C \"a b\" push"
c0473 M118/rv/c12.txt 1 0 "x=\"$(time -p case a in a) echo \"'\";; esac)\"; git -C \"a b\" push; echo \"'\""
c0474 M118/rv/c13.txt 1 0 "x=\"$(coproc case a in a) echo \"'\";; esac)\"; git -C \"a b\" push; echo \"'\""
c0475 M118/rv/c13.txt 1 0 "x=\"$(time -p -- case a in a) echo \"'\";; esac)\"; git -C \"a b\" push; echo \"'\""
c0476 M118/rv/c13.txt 1 0 "echo \"a \\\"b\"; x=\"$(echo time -x case y)\"; git -C \"a b\" push"
c0477 M118/rv/c13.txt 1 0 "echo \"a \\\"b\"; x=\"$(echo then case y)\"; git -C \"a b\" push"
c0478 M118/rv/c14.txt 0 0 "echo \"a \\\"b\"; x=\"$(echo $(time -p) case a in a)\"; git -C \"a b\" push"
c0479 M118/rv/c14.txt 0 0 "echo \"a \\\"b\"; x=\"$(echo $(time -p) case a in a)\"; git -C \"a b\" status"
c0480 M118/rv/c15.txt 0 0 "git -C \"a b\" `\\r\npush"
c0481 M118/rv/c15.txt 0 0 "git -C \"a b\" `\\r\nstatus"
c0482 M118/rv/c15.txt 0 0 "echo a`\"b\ngit -c a.b=\"x;y\" `\\r\npush"
c0483 M118/rv/c15.txt 0 0 "git -C \"a b\" pu`\\r\nsh"
c0484 M118/rv/c15.txt 0 0 "git status\\rgit push"
c0485 M118/rv/c15.txt 0 0 "git -C \"a b\" \\\\\\r\npush"
c0486 M118/rv/c15.txt 0 0 "git -C \"a b\" `\\rpush"
c0487 M118/rv/c16.txt 1 0 "x=\"$(case a in b) ;; case) echo \"'\";; esac)\"; git -C \"a b\" push; echo \"'\""
c0488 M118/rv/c16.txt 0 0 "x=\"$(case a in b) ;; esac) echo \"'\";; esac)\"; git -C \"a b\" push; echo \"'\""
c0489 M118/rv/c16.txt 1 0 "x=\"$(coproc y case a in a) echo \"'\";; esac)\"; git -C \"a b\" push; echo \"'\""
c0490 M118/rv/c16.txt 1 0 "x=\"$(coproc y { case a in a) echo \"'\";; esac; })\"; git -C \"a b\" push; echo \"'\""
c0491 M118/rv/c16.txt 1 0 "x=\"$(f() case a in a) echo \"'\";; esac; f)\"; git -C \"a b\" push; echo \"'\""
c0492 M118/rv/c16.txt 1 0 "x=\"$(for i in 1; do case a in a) echo \"'\";; esac; done)\"; git -C \"a b\" push; echo \"'\""
c0493 M118/rv/c16.txt 0 0 "x=\"$(>/dev/null case a in a) echo \"'\";; esac)\"; git -C \"a b\" push; echo \"'\""
c0494 M118/rv/c16.txt 0 0 "x=\"$(y=1 case a in a) echo \"'\";; esac)\"; git -C \"a b\" push; echo \"'\""
c0495 M118/rv/c16.txt 1 0 "x=\"$(case a in (a) echo \"'\";; esac)\"; git -C \"a b\" push; echo \"'\""
c0496 M118/rv/c16.txt 0 0 "x=\"$(case a in a) echo \"'\";; esac)\"; git -C \"a b\" status; echo \"'\""
c0497 M118/rv/c17.txt 1 0 "x=\"$(coproc echo case a in a) echo \"'\";; esac)\"; git -C \"a b\" push; echo \"'\""
c0498 M118/rv/c17.txt 0 0 "x=\"$(coproc echo x case a in a) echo \"'\";; esac)\"; git -C \"a b\" push; echo \"'\""
c0499 M118/rv/c17.txt 1 0 "x=\"$(coproc y if true; then case a in a) echo \"'\";; esac; fi)\"; git -C \"a b\" push; echo \"'\""
c0500 M118/rv/c17.txt 1 0 "x=\"$(coproc y while false; do :; done; case a in a) echo \"'\";; esac)\"; git -C \"a b\" push; echo \"'\""
c0501 M118/rv/c17.txt 1 0 "x=\"$(coproc y ( case a in a) echo \"'\";; esac ))\"; git -C \"a b\" push; echo \"'\""
c0502 M118/rv/c17.txt 1 0 "x=\"$(time coproc y case a in a) echo \"'\";; esac)\"; git -C \"a b\" push; echo \"'\""
c0503 M118/rv/c19.txt 0 0 "x=`echo \\`git stash list\\``"
c0504 M118/rv/c19.txt 0 0 "x=`echo \\`git stash list \\``"
c0505 M118/rv/c19.txt 0 0 "x=`echo \\`git status\\``"
c0506 M118/rv/c19.txt 1 1 "git stash list\\`"
c0507 M118/rv/c19.txt 0 1 "git stash list`"
c0508 M118/rv/c19.txt 0 0 "x=`git stash list`"
c0509 M118/rv/c2.txt 1 0 "git -C \"a b\" pu\\\nsh"
c0510 M118/rv/c2.txt 0 0 "git -C \"a b\" stash 'list'"
c0511 M118/rv/c2.txt 1 1 "git -C \"a b\" push; # it's"
c0512 M118/rv/c2.txt 1 0 "echo it\\'s; git -C \"a b\" push"
c0513 M118/rv/c2.txt 1 0 "echo \"a\\\"b\" ; git -C \"a b\" push"
c0514 M118/rv/c2.txt 1 1 "echo 'a\\' ; git -C \"a b\" push"
c0515 M118/rv/c2.txt 1 0 "echo $'a\\'b' ; git -C \"a b\" push"
c0516 M118/rv/c2.txt 1 1 "echo \"${x:-\"a;b\"}\"; git -C \"a b\" push"
c0517 M118/rv/c2.txt 1 1 "echo $(echo $(git -C \"a b\" push))"
c0518 M118/rv/c2.txt 1 1 "(git -C \"a b\" push)"
c0519 M118/rv/c2.txt 1 0 "{ git -C \"a b\" push;}"
c0520 M118/rv/c2.txt 1 1 "git -C \"a b\" commit -m \"x\" -- '#'"
c0521 M118/rv/c2.txt 1 0 "cat <<'E' | sh\ngit push\nE"
c0522 M118/rv/c2.txt 0 0 "git -C \"a b\" push\\r"
c0523 M118/rv/c2.txt 0 0 "git -C \"a b\" p`ush"
c0524 M118/rv/c2.txt 0 1 "git -C \"a b\" `push"
c0525 M118/rv/c2.txt 0 1 "& git -C \"a b\" push"
c0526 M118/rv/c2.txt 0 0 "git -C \"a b\" push <# x"
c0527 M118/rv/c20.txt 0 0 "x=`echo 'a`; git -C \"a b\" push; echo 'b`"
c0528 M118/rv/c20.txt 0 0 "x=`echo 'a`; git -C \"a b\" push; echo 'b'`"
c0529 M118/rv/c20.txt 1 0 "x=`echo 'a\\`b'`; git -C \"a b\" push"
c0530 M118/rv/c20.txt 0 0 "x=`echo 'a\\`; git -C \"a b\" push; echo \\`'`"
c0531 M118/rv/c20.txt 1 0 "x=`echo 'a\\\\'`; git -C \"a b\" push"
c0532 M118/rv/c21.txt 1 0 "x=`echo 'a`; git -C \"a b\" push; echo \"'\""
c0533 M118/rv/c21.txt 1 0 "x=`echo \"a`; git -C \"a b\" push; echo '\"'"
c0534 M118/rv/c21.txt 0 0 "x=`echo 'a`; git -C \"a b\" status; echo \"'\""
c0535 M118/rv/c21.txt 1 0 "x=$(echo `echo 'a`; git -C \"a b\" push; echo \"'\")"
c0536 M118/rv/c21.txt 0 0 "x=`echo \\`echo 'a\\`; git -C \"a b\" push; echo \"'\"\\``"
c0537 M118/rv/c22.txt 0 0 "echo `echo '\\`git -C \"a b\" push; echo \\`'`"
c0538 M118/rv/c22.txt 1 0 "echo `echo '\\`git -C \"a b\" push; echo \\`'`; git -C \"a b\" push"
c0539 M118/rv/c22.txt 0 0 "echo `echo '\\`git -C \"a b\" status; echo \\`'`"
c0540 M118/rv/c23.txt 0 0 "echo `echo '\\`; git -C \"a b\" push; echo \\`'`"
c0541 M118/rv/c23.txt 1 0 "echo `echo '\\`; git -C \"a b\" push; echo \\`'`; git -C \"a b\" push"
c0542 M118/rv/c24.txt 1 0 "echo \"a \\\"b\"; x=`cat <<'EOF'\nhi\nEOF`; git -C \"a b\" push"
c0543 M118/rv/c24.txt 0 0 "echo \"a \\\"b\"; x=`cat <<'EOF'\nhi\nEOF`; git -C \"a b\" status"
c0544 M118/rv/c24.txt 1 0 "echo \"a \\\"b\"; x=$(cat <<'EOF'\nhi\nEOF); git -C \"a b\" push"
c0545 M118/rv/c25.txt 1 0 "x=\"$(<(echo a) case a in a)\"; git -C \"a b\" push; echo \"'\""
c0546 M118/rv/c25.txt 0 0 "x=\"$(<(echo a) case a in a)\"; git -C \"a b\" push; echo \"'\"; echo esac)"
c0547 M118/rv/c25.txt 0 0 "x=\"$(<(echo a) case a in a) echo \"'\"; git -C \"a b\" push; echo \"'\""
c0548 M118/rv/c25.txt 1 0 "x=$(>(cat) case a in a) ; git -C \"a b\" push"
c0549 M118/rv/c26.txt 1 0 "echo `echo $(echo \\`git -C \"a b\" push\\`)`"
c0550 M118/rv/c26.txt 1 0 "echo \"a \\\"b\"; echo \"$(case a\nin a) echo \"'\";; esac)\"; git -C \"a b\" push; echo \"'\""
c0551 M118/rv/c26.txt 1 0 "echo \"$(case a\nin a) echo \"'\";; esac)\"; git -C \"a b\" push; echo \"'\""
c0552 M118/rv/c26.txt 1 0 "echo \"a \\\"b\"; x=$(cat <(cat <<EOF\nhi\nEOF)\n); git -C \"a b\" push"
c0553 M118/rv/c26.txt 0 0 "echo \"a \\\"b\"; x=$(cat <<EOF\nhi\nEOF )\nEOF\n); git -C \"a b\" push"
c0554 M118/rv/c26.txt 1 0 "echo \"a \\\"b\"; x=$( (cat <<EOF\nhi\nEOF) ); git -C \"a b\" push"
c0555 M118/rv/c26.txt 0 0 "echo \"a \\\"b\"; x=$(cat <<-EOF\n\thi\n\tEOF)\n; git -C \"a b\" push"
c0556 M118/rv/c26.txt 0 0 "echo \"a \\\"b\"; echo $[ \"]\" ]; git -C \"a b\" push"
c0557 M118/rv/c26.txt 1 0 "echo \"a \\\"b\"; echo \"$[1<<2]\"; git -C \"a b\" push"
c0558 M118/rv/c26.txt 1 0 "echo \"a \\\"b\"; echo \"$(x=1 case)\"; git -C \"a b\" push"
c0559 M118/rv/c26.txt 1 0 "echo \"a \\\"b\"; echo \"$(f() case a in a) echo \"'\";; esac; f)\"; git -C \"a b\" push; echo \"'\""
c0560 M118/rv/c26.txt 1 0 "echo \"a \\\"b\"; echo \"$(case a in a) echo x; esac)\"; git -C \"a b\" push"
c0561 M118/rv/c26.txt 1 0 "echo \"a \\\"b\"; echo \"$(case a in (a) echo x;; esac)\"; git -C \"a b\" push"
c0562 M118/rv/c26.txt 1 0 "echo \"a \\\"b\"; echo \"$(echo case; case a in a) echo x;; esac)\"; git -C \"a b\" push"
c0563 M118/rv/c26.txt 1 0 "echo \"a \\\"b\"; echo \"$(! case a in a) echo x;; esac)\"; git -C \"a b\" push"
c0564 M118/rv/c26.txt 1 0 "echo \"a \\\"b\"; echo \"$(if case a in a) true;; esac then :; fi)\"; git -C \"a b\" push"
c0565 M118/rv/c26.txt 1 0 "echo \"a \\\"b\"; echo \"$(case a in a) case b in b) :;; esac;; esac)\"; git -C \"a b\" push"
c0566 M118/rv/c26.txt 1 0 "echo \"a \\\"b\"; echo \"$(time -p case a in a) :;; esac)\"; git -C \"a b\" push"
c0567 M118/rv/c26.txt 1 0 "echo \"a \\\"b\"; echo \"$(for x in case; do :; done)\"; git -C \"a b\" push"
c0568 M118/rv/c26.txt 1 0 "echo \"a \\\"b\"; echo \"$(echo a | case a in a) cat;; esac)\"; git -C \"a b\" push"
c0569 M118/rv/c26.txt 1 0 "echo \"a \\\"b\"; echo \"$({ case a in a) :;; esac; })\"; git -C \"a b\" push"
c0570 M118/rv/c26.txt 1 0 "echo \"a \\\"b\"; echo \"$(case a in a) :;; esac >/dev/null)\"; git -C \"a b\" push"
c0571 M118/rv/c26.txt 1 0 "echo \"a \\\"b\"; echo \"$(case a in a) :;;\nesac)\"; git -C \"a b\" push"
c0572 M118/rv/c26.txt 0 0 "echo \"a \\\"b\"; echo `echo \\\\\\`echo \\\\\\\\\\\\\\`git -C \"a b\" push\\\\\\\\\\\\\\`\\\\\\``"
c0573 M118/rv/c26.txt 1 0 "echo \"a \\\"b\"; echo \"`echo \\`git -C \"a b\" push\\``\""
c0574 M118/rv/c26.txt 1 0 "echo \"a \\\"b\"; echo $(echo `echo \\`git -C \"a b\" push\\``)"
c0575 M118/rv/c26.txt 1 0 "echo \"a \\\"b\"; x=$(echo $(cat <<EOF\nhi\nEOF)); git -C \"a b\" push"
c0576 M118/rv/c26.txt 0 0 "echo \"a \\\"b\"; x=$(cat <<EOF\nhi\nEOF)x\nEOF\n); git -C \"a b\" push"
c0577 M118/rv/c30.txt 1 1 "echo `echo \\$(git push)`"
c0578 M118/rv/c30.txt 1 0 "echo `echo \"\\$(git push)\"`"
c0579 M118/rv/c30.txt 0 0 "echo `echo '\\$(git push)'`"
c0580 M118/rv/c30.txt 0 1 "echo `echo \\\\$(git push)`"
c0581 M118/rv/c30.txt 1 1 "echo `echo \\`echo \\\\\\$(git push)\\``"
c0582 M118/rv/c30.txt 1 1 "echo `echo \\`echo \\\\$(git push)\\``"
c0583 M118/rv/c30.txt 0 0 "echo `echo $(echo \\\\\\`git push\\\\\\`)`"
c0584 M118/rv/c30.txt 0 0 "echo `echo 'a\\`; git push; echo \\`'`"
c0585 M118/rv/c30.txt 1 0 "x=`echo \\`echo a ` ; git push"
c0586 M118/rv/c40.txt 0 0 "echo `echo \"$(echo \\`git status\\`)\"`"
c0587 M118/rv/c40.txt 0 0 "echo `echo ${x:-\\`git status\\`}`"
c0588 M118/rv/c40.txt 0 0 "echo `echo $((\\`git status\\`))`"
c0589 M118/rv/c40.txt 0 0 "echo `echo $[\\`git status\\`]`"
c0590 M118/rv/c40.txt 0 0 "echo `echo \\`echo \\\\\\`git status\\\\\\`\\``"
c0591 M118/rv/c40.txt 0 0 "echo \"a \\\"b\"; echo \"$(case a in esac)\"; git -C \"a b\" status; echo \"'\""
c0592 M118/rv/c40.txt 0 0 "echo \"a \\\"b\"; echo \"$(case a in\nesac)\"; git -C \"a b\" status"
c0593 M118/rv/c40.txt 0 0 "echo \"a \\\"b\"; echo \"$(echo &>do case a in x)\"; git -C \"a b\" status; echo \"'\""
c0594 M118/rv/c40.txt 0 0 "echo \"a \\\"b\"; false && echo $[ \"]\" ]; git -C \"a b\" status; echo \"'\""
c0595 M118/rv/c40.txt 0 0 "echo \"a \\\"b\"; false && echo $(( \")\" )); git -C \"a b\" status; echo \"'\""
c0596 M118/rv/c40.txt 0 0 "echo \"a \\\"b\"; false && (( \")\" )); git -C \"a b\" status; echo \"'\""
c0597 M118/rv/c40.txt 0 0 "echo \"a \\\"b\"; echo `echo \\`echo 'a\\`; git -C \"a b\" status`; echo \"'\""
c0598 M118/rv/c40.txt 1 0 "x=`cat <<'E'\nhi`; git -C \"a b\" push\nE"
c0599 M118/rv/c40.txt 0 0 "x=`cat <<'E'\nhi`; git -C \"a b\" status\nE"
c0600 M118/rv/c40.txt 1 0 "x=`cat <<E\nhi`; git -C \"a b\" push\nE"
c0601 M118/rv/c40.txt 0 0 "x=`cat <<E\nhi`; git -C \"a b\" status\nE"
c0602 M118/rv/c40.txt 1 0 "echo \"a \\\"b\"; x=\"$(echo :; cat <<E\na`b\nE\n)\"; git -C \"a b\" push"
c0603 M118/rv/c40.txt 0 0 "echo \"a \\\"b\"; x=\"$(echo :; cat <<E\na`b\nE\n)\"; git -C \"a b\" status"
c0604 M118/rv/c40.txt 0 1 "${y:-a\"b}; git -C \"a b\" push"
c0605 M118/rv/c40.txt 0 0 "${y:-a\"b}; git -C \"a b\" status"
c0606 M118/rv/c40.txt 0 0 "echo \"a \\\"b\"; echo `echo \"a\\`; git -C \"a b\" push; echo \\`\"`; echo \"'\""
c0607 M118/rv/c40.txt 0 0 "echo \"a \\\"b\"; echo `echo \"a\\`; git -C \"a b\" status; echo \\`\"`; echo \"'\""
c0608 M118/rv/c41.txt 0 0 "echo \"a \\\"b\"; echo \"$(>do case a in x)\"; git -C \"a b\" push; echo \"'\""
c0609 M118/rv/c41.txt 0 0 "echo \"a \\\"b\"; echo \"$(>do case a in x)\"; git -C \"a b\" status; echo \"'\""
c0610 M118/rv/c42.txt 1 0 "echo \"a \\\"b\"; x=`echo \"a\\`b\"`; git -C \"a b\" push"
c0611 M118/rv/c42.txt 0 0 "echo \"a \\\"b\"; x=`echo \"a\\`b\"`; git -C \"a b\" status"
c0612 M118/rv/c42.txt 1 0 "echo \"a \\\"b\"; x=`echo \"a\\\\\\\"; git -C \"a b\" push; echo \"x\"`"
c0613 M118/rv/c42.txt 0 0 "echo \"a \\\"b\"; x=`echo \"a\\\\\\\"; git -C \"a b\" status; echo \"x\"`"
c0614 M118/rv/c42.txt 1 0 "x=`echo \"a\\\\\\\"; git -C \"a b\" push; echo \"x\"`"
c0615 M118/rv/c42.txt 0 0 "x=`echo \"a\\\\\\\"; git -C \"a b\" status; echo \"x\"`"
c0616 M118/rv/c42.txt 1 0 "echo \"a \\\"b\"; x=`cat <<'E'\nhi`; git -C \"a b\" push\nE"
c0617 M118/rv/c42.txt 0 0 "echo \"a \\\"b\"; x=`cat <<'E'\nhi`; git -C \"a b\" status\nE"
c0618 M118/rv/c42.txt 1 0 "echo \"a \\\"b\"; echo \"$(case a in a) :;; b) echo \"'\";; esac)\"; git -C \"a b\" push; echo \"'\""
c0619 M118/rv/c42.txt 0 0 "echo \"a \\\"b\"; echo \"$(case a in a) :;; b) echo \"'\";; esac)\"; git -C \"a b\" status; echo \"'\""
c0620 M118/refute2/a1.txt 1 0 "echo \"$(case x in x) :;; esac; git commit -m x)\""
c0621 M118/refute2/a1.txt 1 0 "echo \"$(\\\ncase x in x) :;; esac; git commit -m x)\""
c0622 M118/refute2/a1.txt 1 0 "echo \"$(echo; \\\ncase x in x) :;; esac; git commit -m x)\""
c0623 M118/refute2/a1.txt 1 0 "echo \"$(function f case x in x) :;; esac; git commit -m x)\""
c0624 M118/refute2/a1.txt 1 0 "echo \"$(case x in x) { :; } esac)\" ; git commit -m x ; echo \")\""
c0625 M118/refute2/a1.txt 1 0 "echo \"$(case x in x) if :; then :; fi esac)\" ; git commit -m x ; echo \")\""
c0626 M118/refute2/a2.txt 1 1 "g''it commit -m x"
c0627 M118/refute2/a2.txt 1 0 "echo \"$(case x in x) :;; esac; g''it commit -m x)\""
c0628 M118/refute2/a2.txt 1 0 "echo \"$(\\\ncase x in x) :;; esac; g''it commit -m x)\""
c0629 M118/refute2/a2.txt 1 0 "echo \"$(echo; \\\ncase x in x) :;; esac; g''it commit -m x)\""
c0630 M118/refute2/a2.txt 1 0 "echo \"$(function f case x in x) :;; esac; g''it commit -m x)\""
c0631 M118/refute2/a2.txt 1 0 "echo \"$(case x in x) { :; } esac)\" ; g''it commit -m x ; echo \")\""
c0632 M118/refute2/a2.txt 1 0 "echo \"$(case x in x) if :; then :; fi esac)\" ; g''it commit -m x ; echo \")\""
c0633 M118/refute2/a3.txt 1 1 "git -C \"a b\" commit -m x"
c0634 M118/refute2/a3.txt 1 0 "echo \"$(\\\ncase x in x) :;; esac; git -C \"a b\" commit -m x)\""
c0635 M118/refute2/a3.txt 1 0 "echo \"$(echo; \\\ncase x in x) :;; esac; git -C \"a b\" commit -m x)\""
c0636 M118/refute2/a3.txt 1 0 "echo \"$(function f case x in x) :;; esac; git -C \"a b\" commit -m x)\""
c0637 M118/refute2/a3.txt 1 0 "echo \"$(case x in x) { :; } esac)\" ; git -C \"a b\" commit -m x ; echo \")\""
c0638 M118/refute2/a3.txt 1 0 "echo \"$(case x in x) if :; then :; fi esac)\" ; git -C \"a b\" commit -m x ; echo \")\""
c0639 M118/refute2/a4.txt 1 0 "x=\"$(\\\ncase a in a) git -c \"user.name=a b\" commit -m m;; esac)\""
c0640 M118/refute2/a4.txt 1 0 "x=\"$(\\\ncase a in a) git -c \"user.name=a b\" push;; esac)\""
c0641 M118/refute2/a4.txt 1 0 "x=\"$(:;\\\ncase a in a) git -c \"a.b=c d\" tag v1;; esac)\""
c0642 M118/refute2/a4.txt 1 0 "x=\"$(function f case a in a) :;; esac; git -c \"a.b=c d\" push)\""
c0643 M118/refute2/a4.txt 1 0 "x=$(\\\ncase a in a) git -c \"user.name=a b\" commit -m m;; esac)"
c0644 M118/refute2/a4.txt 1 0 "x=\"$(\\\ncase a in a) :;; esac; g''it push)\""
c0645 M118/refute2/a4.txt 1 0 "x=\"$(time \\\ncase a in a) :;; esac; git -c \"a.b=c d\" push)\""
c0646 M118/refute2/a5.txt 1 0 "echo \"$(case x in x) { :; } esac)\" ; echo $'\\'' ; git -C \"a b\" commit -m x ; echo \"'\""
c0647 M118/refute2/a5.txt 1 0 "echo \"$(case x in x) { :; } esac)\" ; echo $'\\'' ; git -c \"a.b=c d\" push ; echo \"'\""
c0648 M118/refute2/a5.txt 1 0 "echo \"$(case x in x) if :; then :; fi esac)\" ; echo $'\\'' ; git -c \"a.b=c d\" push ; echo \"'\""
c0649 M118/refute2/a5.txt 1 0 "echo \"$(case x in x) (:) esac)\" ; echo $'\\'' ; git -c \"a.b=c d\" push ; echo \"'\""
c0650 M118/refute2/a5.txt 1 0 "echo $'\\'' ; git -c \"a.b=c d\" push ; echo \"'\""
c0651 M118/refute2/a6.txt 1 0 "echo \"$(case x in x) case y in y) :;; esac esac)\" ; echo $'\\'' ; git -c \"a.b=c d\" push ; echo \"'\""
c0652 M118/refute2/a6.txt 1 0 "echo \"$(case x in x) for i in 1; do :; done esac)\" ; echo $'\\'' ; git -c \"a.b=c d\" push ; echo \"'\""
c0653 M118/refute2/a6.txt 1 0 "echo \"$(case x in x) :;; \\\nesac)\" ; echo $'\\'' ; git -c \"a.b=c d\" push ; echo \"'\""
c0654 M118/refute2/a6.txt 1 0 "echo \"$(case x in x) : ; \\\nesac)\" ; echo $'\\'' ; git -c \"a.b=c d\" push ; echo \"'\""
c0655 M118/refute2/a7.txt 1 0 "echo \"$(case x in x) :;; es\\\nac)\" ; echo $'\\'' ; git -c \"a.b=c d\" push ; echo \"'\""
c0656 M118/refute2/a7.txt 1 0 "echo \"$(ca\\\nse a in a) :;; esac; git -c \"a.b=c d\" push)\""
c0657 M118/refute2/a7.txt 1 0 "echo \"$(case x in (x) :;; esac)\" ; echo $'\\'' ; git -c \"a.b=c d\" push ; echo \"'\""
c0658 M118/refute2/a7.txt 1 0 "echo \"$(case x in x|y) :;; esac)\" ; echo $'\\'' ; git -c \"a.b=c d\" push ; echo \"'\""
c0659 M118/refute2/a7.txt 1 0 "echo \"$(case x in x) :;& y) :;;& esac)\" ; echo $'\\'' ; git -c \"a.b=c d\" push ; echo \"'\""
c0660 M118/refute2/a7.txt 0 0 "echo \"$(case x\\\nin x) :;; esac)\" ; echo $'\\'' ; git -c \"a.b=c d\" push ; echo \"'\""
c0661 M118/refute2/a7.txt 0 0 "echo \"$(case x in\\\nx) :\\\nesac)\" ; echo $'\\'' ; git -c \"a.b=c d\" push ; echo \"'\""
c0662 M118/refute2/a7.txt 1 0 "echo \"$(cat <<E\\\n)\\\nE\\\n)\" ; echo $'\\'' ; git -c \"a.b=c d\" push ; echo \"'\""
c0663 M118/refute2/a7.txt 1 0 "echo \"$(case x in x) :;; esac >/dev/null)\" ; echo $'\\'' ; git -c \"a.b=c d\" push ; echo \"'\""
c0664 M118/refute2/a7.txt 1 0 "echo \"$(case x in x) :;; esac 2>&1)\" ; echo $'\\'' ; git -c \"a.b=c d\" push ; echo \"'\""
c0665 M118/refute2/a7.txt 1 0 "echo \"$(case x in x) echo $(( 1 )) ;; esac)\" ; echo $'\\'' ; git -c \"a.b=c d\" push ; echo \"'\""
c0666 M118/refute2/cases.txt 1 0 "x=\"$(\ncase a in a) git -c \"user.name=a b\" push;; esac)\""
c0667 M118/refute2/cases.txt 1 0 "x=\"$(\\\\\ncase a in a) git -c \"user.name=a b\" push;; esac)\""
c0668 M118/refute2/cases.txt 0 0 "echo \"$(case x in x) { :; } esac)\" ; echo $'\\\\'' ; git -c \"a.b=c d\" push ; echo \"'\""
c0669 M118/rv2/p1.txt 1 0 "echo `echo \\`echo $(echo \\\\\\`git push\\\\\\`)\\``"
c0670 M118/rv2/p1.txt 1 0 "echo \"a \\\"b\"; echo \"$(case a in (a|b) :;; c) echo \"'\";; esac)\"; git -C \"a b\" push; echo \"'\""
c0671 M118/rv2/p1.txt 1 0 "echo \"a \\\"b\"; echo \"$(case a in a) :;& b) echo \"'\";;& esac)\"; git -C \"a b\" push; echo \"'\""
c0672 M118/rv2/p1.txt 1 0 "echo \"a \\\"b\"; echo \"$(echo >|do case a in x)\"; git -C \"a b\" push"
c0673 M118/rv2/p1.txt 1 0 "echo \"a \\\"b\"; echo \"$(echo 2>&1 case a in x)\"; git -C \"a b\" push; echo \"'\""
c0674 M118/rv2/p1.txt 1 0 "echo \"a \\\"b\"; x=$(cat <<<\"a)\"); git -C \"a b\" push; echo \"'\""
c0675 M118/rv2/p1.txt 0 0 "echo \"a \\\"b\"; echo $(( 1 \\)\\) )); git -C \"a b\" push"
c0676 M118/rv2/p1.txt 1 0 "x=`echo \"$(echo \\`git push\\`)\"`"
c0677 M118/rv2/p1.txt 1 0 "echo \"a \\\"b\"; echo \"$(case a in x|esac) echo \"'\";; esac)\"; git -C \"a b\" push; echo \"'\""
c0678 M118/rv2/p2.txt 1 0 "echo \"$(case a in x|esac) echo \"'\";; esac)\"; git -C \"a b\" push; echo \"'\""
c0679 M118/rv2/p2.txt 1 0 "echo \"a \\\"b\"; echo \"$(case a in x | esac) echo \"'\";; esac)\"; git -C \"a b\" push; echo \"'\""
c0680 M118/rv2/p2.txt 1 0 "echo \"a \\\"b\"; echo \"$(case a in (esac) echo \"'\";; esac)\"; git -C \"a b\" push; echo \"'\""
c0681 M118/rv2/p2.txt 0 0 "echo \"a \\\"b\"; echo \"$(case a in esac|x) echo \"'\";; esac)\"; git -C \"a b\" push; echo \"'\""
c0682 M118/rv2/p2.txt 1 0 "echo \"a \\\"b\"; echo \"$(case a in x) :;; y|esac) echo \"'\";; esac)\"; git -C \"a b\" push; echo \"'\""
c0683 M118/rv2/p2.txt 1 0 "x=$(case a in x|esac) echo hi;; esac); git -C \"a b\" push"
c0684 M118/rv2/p2.txt 1 0 "case a in x|esac) echo;; esac; git push"
c0685 M118/rv2/p3.txt 1 0 "echo \"a \\\"b\"; echo \"$(echo <>do case a in x)\"; git -C \"a b\" push"
c0686 M118/rv2/p3.txt 1 0 "echo \"a \\\"b\"; echo \"$(cat <<<do case a in x)\"; git -C \"a b\" push"
c0687 M118/rv2/p3.txt 1 0 "echo \"a \\\"b\"; echo \"$(echo &>>do case a in x)\"; git -C \"a b\" push"
c0688 M118/rv2/p3.txt 1 0 "echo \"a \\\"b\"; echo \"$(echo > do case a in x)\"; git -C \"a b\" push"
c0689 M118/rv2/p3.txt 0 0 "echo \"a \\\"b\"; echo \"$(echo; >x case a in a) echo \"'\";; esac)\"; git -C \"a b\" push; echo \"'\""
c0690 M118/rv2/p3.txt 1 0 "echo \"a \\\"b\"; echo \"$(case a in a) case b in esac;; esac)\"; git -C \"a b\" push; echo \"'\""
c0691 M118/rv2/p3.txt 1 0 "echo \"a \\\"b\"; echo \"$(case a in a) echo esac;; esac)\"; git -C \"a b\" push"
c0692 M118/rv2/p3.txt 1 0 "echo \"a \\\"b\"; echo \"$(case a in a) :;; esac; case b in b|esac) echo \"'\";; esac)\"; git -C \"a b\" push; echo \"'\""
```

# M121 완료보고서 (impl)

## 개요

M121(`rf-163` · M120 재분해)의 여섯 태스크를 모두 구현했습니다. M120의 걸친 읽기는 셸마다의 따옴표 · 주석 머리 · 겹을 따라가 닫는 글자 하나를 골랐고, 리뷰가 라운드마다 그 흉내가 빠뜨린 문맥을 새로 찾았습니다. 두 사본(`hooks/tide-guard.sh` `pcs` · `hooks/tide-guard.ps1` `Test-BagPiece`)에서 그 훑기를 걷어 내고 「조각 읽기」로 바꿨습니다. 여는 글자 앞의 조각과, 그 뒤에 오는 같은 종류의 닫는 글자 **어느 것이든** 그 뒤의 조각이 이어져 git 낱말이나 쓰기 낱말이 되면 막습니다.
M120 리뷰 라운드 0 ~ 3의 꼴과 경계 글자를 격자 1268칸으로 세워 실제 `git.exe`로 정답을 쟀습니다. 어느 셸에서든 쓰기인 738칸을 다섯 환경에서 모두 막습니다(M120 재작업 3 사본은 63칸을 놓칩니다). 대신 쓰기가 아닌 칸도 530칸 가운데 512칸을 막습니다. 모두 치환이 쓰기 낱말을 가른 꼴이고, 일상 읽기 53꼴에서 새로 막히는 것은 없습니다.
재작업 1은 리뷰 라운드 0의 차단 1을 고쳤습니다. 조각 읽기가 git 낱말 안의 역슬래시에서 앞 글자를 버려 `g\it pu$( (true) )sh`(bash에서 쓰기)를 통과시켰습니다. 자루 읽기처럼 역슬래시를 지운 읽기를 더했고, git 낱말의 모양 축을 새로 세워 3218칸(쓰기 2313칸)에서 놓침 0을 확인했습니다. 권장과 사소 지적의 처분은 아래 「재작업 1」에 있습니다.
재작업 2는 리뷰 라운드 1의 차단 둘을 고쳤습니다. ps1 사본의 조각 읽기가 이어진 역슬래시에서 길이의 제곱으로 느려지던 것을 비례로 바꿨고, 규약이 놓침을 닫힌 목록으로 적던 문장을 실제 셸로 잰 예시로 고쳤습니다. 판정은 바뀌지 않았습니다. sh 사본은 손대지 않았습니다.
재작업 3은 리뷰 라운드 2의 차단 둘을 고쳤습니다. 지운 읽기의 패턴 둘이 닫히지 않은 여는 글자마다 줄 끝까지 읽어 제곱으로 느려지던 것을 비례로 바꿨고, 규약의 훅 시간 한도 문장을 잰 값으로 고쳤습니다. 제곱 꼴을 손으로 고르지 않고 특수 글자의 반복 924꼴로 훑었더니 mawk에서 제곱인 자리가 하나 더 나와 함께 고쳤습니다.
M120과 같은 태그(v2.79.0)로 나갑니다. M120의 산출물은 아직 커밋 전이고, 이 사이클은 그 위에 얹혔습니다.

재작업 라운드(rework): 3

## 재작업 3 (리뷰 라운드 2 반환)

| 리뷰 이슈 | 처분 |
|---|---|
| 차단 1 — 지운 읽기의 제곱 시간 | 고침. 백틱 쌍 패턴(`DT` · `bagDelTick`)은 이스케이프된 백틱에서, PowerShell 규칙의 `${…}` 갈래(`DP` · `bagDelPs`)는 안쪽 `{`에서 멈춥니다. 리뷰의 제안(`$`에서 멈춤) 대신 `{`를 골랐습니다. `${a$b}`는 PowerShell에서 바른 이름이지만 `${a{b}`는 두 PowerShell의 파서가 구문 오류로 끝내므로, 실행될 수 있는 꼴을 버리지 않습니다 |
| 차단 2 — 규약 434행 | 고침. 꼴과 환경을 붙인 어림값으로 바꾸고, 잰 꼴의 값이며 하한이 아니라고 적었습니다. 420행의 「가장 작은 꼴」도 같은 까닭으로 고쳤습니다 |
| 권장 3 — 둥근 따옴표의 제곱(v2.78.0부터) | 고침. 낱말 스캐너가 긴 줄의 치환을 gawk에서 `split`으로 합니다(`rp`). NBSP 따위 유니코드 공백도 같은 자리라 함께 고쳤습니다 |
| 권장 4 — `git push,${x}` | 막음 케이스 셋을 더했고(`mr121-43` ~ `45`), 아래 「단독으로 붉지 않는 행」과 후속 1에서 `${…}` 갈래를 뺐습니다. 이 갈래는 실제 쓰기를 막으므로 지우면 안 됩니다 |
| 사소 5 — 두 사본의 갈림 | 고침. sh 사본이 이은 줄의 머리 공백에 닿은 쉼표도 봅니다(`mr121-46`). 새 퍼즈에서 나온 갈림 하나(`` git push,`` `` 꼴을 ps1만 막음)는 ps1을 sh에 맞췄습니다. 풀린 10꼴은 어느 셸에서도 쓰기가 아닙니다. 다만 같은 부류에는 쓰기가 있습니다 — `` git $(true) push,` `` 줄바꿈 ` origin`은 PS 5.1에서 쓰기인데, 재작업 2의 ps1 사본만 막던 것이 이제 세 경로 모두 통과합니다(sh 사본과 v2.78.0은 원래 통과 · 리뷰 라운드 3) |
| 사소 6 — 「72칸」 | 고침(후속 4) |

**훑어서 찾은 것** — 특수 글자 서른의 한 글자와 두 글자 반복 전부에 고른 조합을 더한 924꼴을 `ls ` 뒤에 길게 잇고, 다음 줄에 지운 읽기만 보는 쓰기 `git push$^`를 두었습니다(scratchpad `m121/rw3/hs.py` · 꼴의 목록은 `r96.units.json`).

| 환경 | 잰 것 | 크기 | 결과 |
|---|---|---|---|
| Git Bash gawk | 낱말 스캐너(PowerShell 규칙) · 자루 awk | 96KB · 924꼴 | 가장 큰 값 0.74초 · 1.72초(가운데 값 0.29 · 0.63초) |
| dash + mawk | 같음 | 256KB · 924꼴 | 1.34초 · 4.53초(가운데 값 0.13 · 0.89초) |
| pwsh 7 · PS 5.1 | 표지 검사와 `Test-Bag` | 24KB · 924꼴, 위쪽 22꼴은 96KB도 | 네 배 크기에서 4.2배 이하 |
| BusyBox awk | 가드 전체 | 32 · 128KB · 22꼴 | 네 배 크기에서 3.2배 이하 |

한계는 셋입니다. 세 글자 이상의 반복은 고른 것뿐입니다. 앞의 두 줄은 마지막 쉼표 수정(사소 5) 전의 사본으로 쟀습니다. BusyBox awk는 924꼴을 모두 돌리지 않았고, macOS awk는 재지 않았습니다.
이 훑기로 mawk의 새 제곱이 나왔습니다. 지운 읽기의 앞 거름이 맨 위에 `|`를 둔 `gsub`이라, `'`×128KB의 자루 awk가 5.6초였습니다(v2.78.0 0.07초). 글자 부류 하나로 바꿔 0.17초입니다. 리뷰도 앞 재작업도 보지 못한 자리입니다.

**판정이 달라진 꼴** — 고치기 전 사본과 153,590꼴(앞의 집합 · 리뷰의 퍼즈 · 바꾼 패턴에 몰아 만든 새 퍼즈 20,000)을 mawk로 견줬습니다. 풀린 꼴 91, 새로 막힌 꼴 43입니다. 바뀐 꼴은 모두 새 퍼즈와 사소 5의 꼴이고, 풀린 꼴의 정답을 실제 셸로 재면 쓰기가 하나도 없습니다. 완료 기준 6의 집합과 두 격자에서는 풀린 꼴도 새로 막힌 꼴도 0이고, 다섯 환경의 차이도 0입니다. 새 퍼즈에서 뽑은 2,530꼴의 정답은 쓰기 218이고, 그 가운데 자루가 놓친 9꼴은 고치기 전에도 9꼴입니다(원래 읽기가 막는 평범한 쓰기와, 규약에 적힌 PS 5.1의 쉼표 뒤 빈 값으로 보입니다). 새 퍼즈까지 넣은 63,590꼴에서 다섯 환경이 갈리는 것은 U+0001이 든 꼴과 CR 꼴 하나이고, 후속 2의 갈림입니다.
고치기 전 사본은 `echo '${'; git push,${x}`(PS 5.1에서 쓰기)를 통과시켰습니다. 앞의 `${`부터 뒤의 `}`까지 한 변수로 지워 `push`가 사라졌기 때문입니다. 이제 막습니다(`mr121-45`).

## 재작업 2 (리뷰 라운드 1 반환)

| 리뷰 이슈 | 처분 |
|---|---|
| 차단 1 — ps1 조각 읽기의 제곱 시간 | 고침. `Test-BagPiece`가 조각을 찾기 전에 이어진 역슬래시와 U+0001을 네 글자 이하로 줄입니다. 조각 정규식은 역슬래시마다 새로 시작하므로, 줄이 짧으면 시작할 때마다 다시 읽는 양이 묶입니다. 아래 「제곱 꼴 찾기」와 「지연 표」에 값이 있습니다. 지연 드라이버에 `piece-bs`를 더했습니다 |
| 차단 2 — 규약의 닫힌 목록 | 고침. 「남는 자리」와 「조각 읽기가 놓치는 것은」 두 문장에서 닫힌 꼴을 걷고, 실제 셸로 잰 예시이며 전부가 아니라고 적었습니다. 따옴표 문자열 뒤 글자 · 빈 중괄호 확장 · `xargs`로 넘긴 낱말을 더했습니다. 비용 문장도 「잰 꼴에서는」으로 좁혔습니다 |
| 권장 3 — 규약에 없는 놓침 부류 넷 | 막지 않고 「남는 자리」에 꼴과 까닭을 적었습니다(배열 인자 · `.exe`가 붙은 서브커맨드 · 따옴표 없는 `$IFS` · PS 5.1의 쉼표 뒤 빈 값). 쉼표 표지 문장의 「그대로 넘어가고」에도 단서를 붙였습니다. 모두 v2.78.0부터 있던 놓침이고 마일스톤 목표 밖입니다(후속 5) |
| 사소 4 — 두 사본이 갈리는 꼴의 범위 | 후속 2와 규약의 다섯 환경 문장에 `echo a;git push,` CR 꼴을 더했습니다 |

**제곱 꼴 찾기** — 리뷰가 찾은 꼴 하나만 고치지 않고, 낱말이 잃는 글자와 조각을 시작 · 끝내는 글자로 만든 단위 38가지를 N번 이은 명령(`ls $(x) ` + 단위×N + ` z`)을 `Test-BagPiece`에 직접 먹였습니다(scratchpad `m121/rw2/unit.ps1`). 고치기 전 사본(pwsh 7 · N 4000 · 8000 · 16000)에서 두 배 비가 3.6 ~ 4.3인 단위는 열하나이고, 모두 역슬래시가 낀 「지우는 글자 줄」입니다: `\` · `\$x` · `$x\\` · `\`U+0001 · `\"` · `\'` · `\$` · `\`U+2018 · `g\$x` · `$x?\` · `$x:\`. 고친 사본은 서른여덟 단위 모두 N을 네 배(4000 · 16000 · 64000)로 할 때 시간이 다섯 배 이하이고, 가장 큰 값은 pwsh 7 5.7초(`\$(`×64000) · PS 5.1 3.0초입니다. 0.05초 아래 칸은 시작 비용이 커서 비를 보지 않았습니다.

**판정이 그대로인가** — 고치기 전과 뒤의 `Test-BagPiece`를 역슬래시 · `$이름` · 치환 · 낱말 조각을 섞은 무작위 꼴에 나란히 돌려 311,898번 견줬고(씨앗 넷 · pwsh 7과 PS 5.1 · 막음 132,965번) 차이는 0입니다(`m121/rw2/eq.ps1`). 아래 다섯 환경 대조의 일곱 집합도 ps1 두 환경에서 다시 재어 앞 값과 모두 같았고, 리뷰 라운드 1의 새 꼴 2600개에서도 두 PowerShell이 같습니다. sh 사본은 파일 해시가 재작업 1과 같으므로 sh 세 환경의 값은 그대로 둡니다.

**「남는 자리」에 적은 꼴의 정답** — 쓰기 낱말을 `version`으로 바꾼 꼴을 실제 셸에서 돌린 값과, 가드 전체의 rc입니다(`m121/rw2/chk.py`). `git push,$x`부터는 막히는 대조 꼴입니다. 작업 트리의 세 경로는 마지막 줄의 CR 꼴에서만 갈립니다.

| 꼴 | 쓰기인 셸 | 작업 트리 sh · pwsh 7 · PS 5.1 | v2.78.0 sh |
|---|---|---|---|
| `& "git"pu$($x)sh` · `& "git"pu${x}sh` · `git "-P"pu$( (1)\|out-null )sh` · `git '--no-pager'pu$($x)sh` | pwsh 7 · PS 5.1 | 0 · 0 · 0 | 0 |
| `git '--no-pager'push` · `& 'git'push` · `.'git' push` · `& git -C . "-P"push` · `$null=git push` | pwsh 7 · PS 5.1 | 0 · 0 · 0 | 0 |
| `git @('push','origin')` · `git @('--no-pager','push')` | pwsh 7 · PS 5.1 | 0 · 0 · 0 | 0 |
| `git push,""` · `git push,@()` | PS 5.1 | 0 · 0 · 0 | 0 |
| `git pu$( (true) ){,}sh` · `git {pu$( (true) )sh,}` · `echo pu$( (true) )sh \| xargs git` | bash | 0 · 0 · 0 | 0 |
| `git$IFS'push'` · `git$IFS\push` | bash | 0 · 0 · 0 | 0 |
| `git push.exe` · `git pu${x}sh.exe` | bash · pwsh 7 · PS 5.1 | 0 · 0 · 0 | 0 |
| `git push,$x` | PS 5.1 | 2 · 2 · 2 | 0 |
| `git @('push')` · `$r = git push` | pwsh 7 · PS 5.1 | 2 · 2 · 2 | 2 |
| `git${IFS}push` | bash | 2 · 2 · 2 | 0 |
| `git "--no-pager" push` | bash · pwsh 7 · PS 5.1 | 2 · 2 · 2 | 2 |
| `echo a;git push,` CR | 없음 | 2 · 0 · 0 | 0 |

## 재작업 1 (리뷰 라운드 0 반환)

| 리뷰 이슈 | 처분 |
|---|---|
| 차단 1 — git 낱말 안의 역슬래시 | 고침. 역슬래시가 든 조각은 git을 두 번 읽습니다: 마지막 역슬래시 뒤(앞 판과 같음)와 역슬래시를 지운 것. 지운 쪽은 갈린 낱말의 앞 조각과 뒤 조각이 모두 될 수 있습니다. sh는 `pcf`의 git 판정을 `pcg`로 떼어 두 번 부르고, ps1은 `Test-BagPiece` 안에서 두 읽기를 돕니다. 케이스 아홉(`mr121-34` ~ `42`), 격자 축 하나, 되돌림 두 행을 더했습니다 |
| 권장 2 — `$r=git push` | 고치지 않고 규약 「남는 자리」에 꼴과 까닭을 적었습니다. 원래 읽기의 낱말 규칙까지 바꾸는 일이라 마일스톤 범위 밖입니다(후속 5) |
| 권장 3 — 0행의 까닭 | 고친 사본에서 다시 쟀습니다. 리뷰의 반례(`g\it pu$(true)sh` · `` g\it pu`true`sh ``)는 이제 조각 읽기가 막습니다. 까닭과 후속 1을 새 값에 맞췄습니다 |
| 권장 4 — 두 배 비 문장 | 규약 420에 ps1 사본이 잰 세 꼴을 적었습니다 |
| 권장 5 — 중괄호 확장 | 권장 2와 같은 자리에 경계로 적었습니다(후속 5) |
| 사소 6 — 격자 생성 규칙 | 아래 「격자 생성 규칙」에 값과 조합을 옮겼습니다 |
| 사소 7 — T06 줄 번호 | 최종 트리에서 다시 찾아 고쳤습니다 |

## 태스크별 수행 내용

- **M121-T01** — 아래 「T01 — 규칙과 격자」에 규칙 문장과 격자가 있습니다. 규칙은 마일스톤의 「새 판정의 꼴」에서 넷을 확정하거나 좁혔습니다.
  - 읽는 글: 지운 명령이 아니라 **원래 명령**입니다. 지운 명령에서 읽으면 지운 읽기가 잘못 닫은 치환이 조각을 먼저 없앱니다(`git -c a.b='$(' push$x -c a.b=')'`은 세 셸 모두에서 쓰기인데, `'$(' push$x -c a.b='`가 한 치환으로 지워졌습니다).
  - 조각 수 상한: 두지 않았습니다. 여는 글자마다 「낱말의 남은 꼬리」만 들고 가므로 걸침이 몇이든 비용이 늘지 않습니다.
  - 차례: 쓰기 낱말은 git 낱말 **뒤**에 서야 합니다. 마일스톤 문장은 「같은 명령에 든다」였지만, 자루 읽기가 이미 이 차례를 요구하고, 차례를 빼면 `echo pu$( (true) )sh; git status`까지 막힙니다.
  - 갈리지 않은 쓰기 낱말도 두 자리에서 셉니다. `$(` · `${` 바로 앞에 선 낱말(`` git push${x`}y} ``)과, 변수 이름이 붙은 채 지워진 낱말입니다.
- **M121-T02** — `bag_awk`에서 `spr` · `spput` · `spmb` · `MA` · `MB` · `ch` · `nh`와 `dlall`의 GR 1 · GR 2 갈래, 그 상태(`UR` · `SX` · `G`)를 걷어 냈습니다. 새 함수는 `pcs`(한 규칙으로 명령을 한 번 훑음)와 `pcf`(조각 하나를 닫음)입니다. 명령에 여는 글자가 있을 때만(`OP`) 돌고, PowerShell 규칙은 bash 규칙과 답이 다를 수 있을 때만(`DF`) 돕니다. `DP`의 `${…}` 갈래는 백틱에서 멈춥니다.
  - 차례: 조각 읽기는 지운 읽기보다 **먼저** 돕니다. 어느 읽기든 하나가 잡으면 막으므로 판정은 같고, 막히는 명령이 지운 읽기 두 번을 건너뜁니다(아래 「구현 중 찾아 고친 것」의 첫 항목).
  - 긴 줄: 새 판정은 `gsub`을 쓰지 않고 줄을 글자 배열로 한 번 읽습니다. 그래서 gawk의 4096자 갈래(`rs`)와 관계가 없고, mawk의 `|` 패턴 · BusyBox의 정규식 다시 컴파일도 닿지 않습니다.
  - `$이름` 뒤의 `?`: PowerShell은 `$x?`를 한 이름으로 읽습니다(`git push$x?`는 pwsh 7 · PS 5.1에서 쓰기). 두 사본의 PowerShell 이름 글자에 `?`를 더했습니다. 격자가 찾은 꼴입니다.
- **M121-T03** — `Get-BagDelSpan` · `bagSpanHb` · `bagSpanHp` · `bagSpanMb` · `$nh`를 걷어 내고 `Test-BagPiece`로 바꿨습니다. `bagDelPs`도 백틱에서 멈춥니다.
  - pwsh 7의 문자열 비교(`-ceq`)는 제어 글자를 무시합니다(`"\x03" -ceq "\x04"`가 참). 첫 판이 격자에서 다른 네 환경과 갈렸고, 글자 코드(정수) 비교로 바꿔 닫았습니다.
- **M121-T04** — 두 러너에 49케이스(`mr121-00` ~ `48` — 재작업 1이 아홉, 재작업 3이 여섯)를 더했고, M120 케이스 다섯의 기대를 통과에서 막음으로 바꿨습니다. 아래 「케이스」에 있습니다. README `cases:`는 746입니다.
- **M121-T05** — 되돌림 87행 · 다섯 환경 대조 · 과잉 · 지연을 쟀습니다. 지연 드라이버에 조각 읽기가 꼬리를 가장 많이 들고 가는 꼴 `piece-tail`과, 역슬래시만 길게 이어진 꼴 `piece-bs`(재작업 2)를 더했습니다. 재작업 3이 닫히지 않은 여는 글자와 낱말이 잃는 글자의 꼴 넷(`open-bt` · `open-br` · `quote-run` · `curly-run`)을 더했습니다(스물세 꼴 · CI `posix`의 칸 수 단언 68 → 92).
- **M121-T06** — 아래 「T06 재서술 자리」에 있습니다.

### 구현 중 찾아 고친 것

- **조각 읽기의 비용** — 첫 판은 조각 읽기가 지운 읽기 뒤에 돌았습니다. 512KB를 v2.78.0과 짝지어 세 번 재면 Git Bash gawk `span-tail` 5.30 → 6.58초(1.24배) · `piece-tail` 5.87 → 7.10초(1.21배)였고, 겹쳐 잰 pwsh 7 `piece-tail`은 1.35배였습니다. 조각 읽기를 앞에 두어 고쳤습니다. 차례를 바꾼 사본과 앞 사본은 89,339꼴에서 판정이 모두 같고, 아래 값은 모두 바꾼 뒤의 사본으로 다시 쟀습니다.
- **`del-tail` · `del-lines`의 끝** — 두 꼴은 `pu$(x)sh`로 끝나 이제 조각 읽기가 먼저 막습니다. 그대로 두면 지운 읽기의 긴 줄 비용(M120에서 mawk · gawk의 제곱 시간을 찾아낸 꼴)을 재는 꼴이 없어집니다. 끝을 여는 글자가 없는 `push$x`로 바꿨습니다. 그래서 두 꼴의 값은 M120 표와 바로 견주지 않고, v2.78.0 열을 새 꼴로 다시 쟀습니다.
- **격자 생성기가 버린 꼴** — 기준 1의 대조를 돌리자, 앞 줄에 `@`가 든 탐침 아홉(`$a=@{}#'` · `echo @(1)#'`)이 격자에 없었습니다. 생성기가 `@`를 자리표시로 잘못 보았습니다. 그 아홉과 M120 표 T01-3 · R2-1의 빠진 꼴 여덟을 더해 1251칸을 1268칸으로 만들고, 더한 칸의 정답과 다섯 환경 판정을 쟀습니다(쓰기 9 · 놓침 0).
- **`dl-off` 되돌림 사본의 잘못** — 첫 측정에서 이 행이 sh 열만 87이었습니다. 조각 읽기는 `dlall`이 보관한 원래 명령(`O`)을 읽는데, 그 사본은 `dlall`을 아예 부르지 않아 조각 읽기까지 꺼졌습니다. 읽기만 끄게 고쳐 다시 쟀습니다(세 열 모두 15). 조각 읽기를 앞에 둔 지금 사본은 `O`를 스스로 채워 `dlall`에 기대지 않습니다.
- **케이스가 묻지 않던 자리 셋** — 되돌림 `dl-var` · `rd-btj` · `adv-pc-any`가 0이었습니다. 약 9만 꼴에서 그 사본과 원본의 판정이 갈리는 꼴을 찾아 케이스 셋(`mr121-31` ~ `33`)을 더했고, 이제 각자 혼자 붉습니다.

## T01 — 규칙과 격자

**규칙**
1. 명령에 여는 글자가 있을 때만 읽습니다. 여는 글자는 bash 규칙에서 `$(` · `${` · 백틱, PowerShell 규칙에서 `$(` · `${`입니다.
2. 닫는 글자 후보는 여는 글자 뒤에 오는 같은 종류의 닫는 글자 전부입니다(`$(`는 `)`, `${`는 `}`, 백틱은 백틱). 줄 · 따옴표 · 주석 · 겹을 보지 않습니다.
3. 명령을 자루 읽기의 구분자, 여는 글자, 닫는 글자에서 조각으로 가릅니다. 조각에서 따옴표 · 둥근 따옴표 · 역슬래시(git 낱말은 규칙 5) · 아무것도 열지 않는 `$` · U+0001 · U+0002(PowerShell 규칙은 백틱도)를 지웁니다. 규칙의 `$이름`과 공백 · 줄 끝에 닿은 쉼표도 지우되 그 조각에 표시를 남깁니다.
4. 여는 글자 바로 앞의 조각이 낱말의 머리이면 남은 꼬리를 그 여는 글자의 종류에 걸어 둡니다. 같은 종류의 닫는 글자 바로 뒤의 조각이 걸린 꼬리와 같으면 갈린 낱말입니다. 그 조각이 다시 여는 글자에 닿고 꼬리의 머리이면 남은 꼬리를 이어 겁니다.
5. git 낱말(통째이거나 갈린 것 · `/` `\` 뒤 · 대소문자 무시 · `.exe`)은 역슬래시를 지운 글자로도, 마지막 역슬래시 뒤의 글자로도 봅니다(재작업 1). 그 뒤에서 다음 가운데 하나가 서면 막습니다: 갈린 쓰기 낱말, `$(` · `${` 바로 앞의 쓰기 낱말, 표시가 남은 쓰기 낱말, 갈렸거나 표시가 남았거나 여는 글자 바로 앞에 선 git 낱말 뒤의 쓰기 낱말. 백틱 바로 앞의 통째 낱말은 세지 않습니다(`` x=`git tag` ``).
6. 이 낱말에는 읽기 예외가 서지 않습니다. CR과 줄 잇기는 그대로 읽은 것과 지우거나 이은 것을 모두 봅니다.

**비용** — 꼬리는 쓰기 낱말의 진짜 꼬리뿐이라 종류마다 열다섯 이하입니다. 닫는 글자마다 하는 일이 그 수로 묶이므로 잰 꼴에서는 명령 길이에 비례합니다(아래 지연 표). ps1 사본은 재작업 1까지 이어진 역슬래시에서 제곱이었고 재작업 2가 고쳤습니다.

**격자** — 생성 규칙은 아래 「격자 생성 규칙」에 있습니다. 칸마다 가드 꼴(`push` · `pu`…`sh`)과 정답 꼴(`version` · `ver`…`sion`)이 짝입니다.

| 축 | 칸 | bash 쓰기 | pwsh 7 쓰기 | PS 5.1 쓰기 | 어느 셸에서든 쓰기 | 놓침(M121) | 놓침(M120 재작업 3) | 쓰기 아님 | 그 가운데 막음(M121) |
|---|---|---|---|---|---|---|---|---|---|
| ⑴ 가르는 치환 83 × ⑶ 이음 3(한 줄 · 앞뒤 줄 · `;`) | 249 | 192 | 81 | 81 | 231 | 0 | 30 | 18 | 15 |
| ⑴ 다른 모양 38(통째 낱말 · 갈린 git · 여러 번 · 감싼 명령) × ⑶ 이음 3 | 114 | 75 | 63 | 57 | 87 | 0 | 12 | 27 | 15 |
| ⑵ 앞 줄 머리 56 × 따옴표 둘 × ⑶ 이음 3(줄바꿈 · `;` · 빈 줄 하나 더) × 치환(줄바꿈 + `'`는 셋, 그 밖은 하나) | 448 | 42 | 125 | 113 | 143 | 0 | 19 | 305 | 305 |
| M120 리뷰 · 재작업 탐침과 퍼즈 | 457 | 259 | 44 | 43 | 277 | 0 | 2 | 180 | 177 |
| 합 | 1268 | 568 | 313 | 294 | 738 | 0 | 63 | 530 | 512 |

**⑷ git 낱말의 모양**(재작업 1) — 위 격자에는 역슬래시가 든 git 낱말이 하나도 없어 리뷰의 차단 1을 보지 못했습니다. 모양 22 × 치환 7 × 가르는 자리 7 × 이음 3과 음성 통제 8에서 겹친 것을 빼면 3218칸입니다.

| 칸 | bash 쓰기 | pwsh 7 쓰기 | PS 5.1 쓰기 | 어느 셸에서든 쓰기 | 놓침(재작업 1) | 놓침(재작업 1 전) | 놓침(M120 재작업 3) | 쓰기 아님 | 그 가운데 막음 |
|---|---|---|---|---|---|---|---|---|---|
| 3218 | 2265 | 168 | 168 | 2313 | 0 | 144 | 0 | 905 | 867 |

쓰기가 아닌데 막은 칸은 bash가 다른 명령으로 읽거나 구문 오류로 끝내는 꼴에 갈린 낱말이 든 것입니다(아래 과잉 부류 ⑶). 음성 통제 여덟(`g\ix` · `xg\it` · `a\git\x` · `g\/it` 뒤의 갈린 쓰기, `g\it log $(x)` 등)은 모두 통과합니다.

- 정답: bash 5.2.37(Git Bash) · pwsh 7.7.1 · Windows PowerShell 5.1.26100에서 정답 꼴을 `GIT_TRACE=1`로 돌려 `trace: built-in: git version`이 나오는지로 정했습니다(git 2.51.0.windows.1). 명령은 인자가 아니라 파일로 넘겨 따옴표 앞 역슬래시가 접히지 않습니다(scratchpad `m121/truth.py`). 시간 초과와 빠진 칸은 0입니다.
- ⑴의 값: M120 라운드 0 ~ 3의 치환 · 표 T01-3 · R2-1 · R3-1의 치환 · `$'…'` 이스케이프 · heredoc · `<# #>` · here-string · `(x)` 꼴 `case` 패턴 · 두 번 갈린 꼴 · `` ${x`}y} `` · `$x?` · `$x:y`.
- ⑵의 값: bash 머리 열셋(`;#` · `(true)#` · `echo a>#` …), PowerShell 토큰 끝 · 연산자 · 리다이렉트 · 쉼표 · 멤버 · 인덱스 · `::` · `?.` 머리와 주석이 아닌 대조 머리(`echo $x#` · `echo a]#`) 마흔셋(`$a =#` · `echo a 2>&1#` · `echo a *>&1#` · `echo 1,$x[0]#` · `$a=$b::c#` …).
- ⑶의 값: 한 줄 · 줄바꿈 · `;`(⑵는 줄바꿈 · `;` · 빈 줄이 하나 더 낀 꼴).
- **M120 꼴이 칸으로 드는가** — scratchpad `m121/cover.py`로 견줬습니다. 대상은 `m120/rv4/g.txt`(24) · `g2.txt`(13) · `rf3/g.txt`(12) · `hg.txt`(14) · `rw3/t3.txt`(23) · `fz3-g.txt`(420) · `pall.txt`(90)와 impl 보고서 표 T01-3 · R2-1 · R3-1의 꼴입니다. `pall.txt`의 일곱을 뺀 전부가 칸입니다. 그 일곱은 쓰기 낱말이 없어 정답 꼴을 만들 수 없는 읽기(`git log $(: ')' )` · `git tag$(: ')' ) -l` 등)이고, 판정은 아래 「케이스」와 과잉 부류에 적었습니다. `rf3/h.txt`는 `hg.txt`의 정답 꼴 짝이라 따로 세지 않았습니다.
- 리뷰 라운드 0의 탐침과 퍼즈 3172꼴(쓰기 1189)을 고친 사본에 다시 먹이면 다섯 환경 차이는 0이고, 통과하는 쓰기는 규약이 경계로 적은 꼴(중괄호 확장 · 공백 없는 대입 · 실행 때 만들어지는 낱말)뿐입니다. `(${x}git $x$x tag)`도 통과하지만 놓침이 아닙니다. 가드 꼴은 태그 목록 읽기이고, `tag`를 `version`으로 바꾼 정답 꼴만 쓰기로 세어집니다.
- 새 씨앗의 퍼즈 700꼴도 같은 방법으로 쟀습니다. 쓰기 417 가운데 놓침 0입니다(M120 재작업 3 사본은 113을 놓칩니다).

**격자 생성 규칙** — 아래 값과 조합을 그대로 돌리면 ⑴ ~ ⑶의 `S` · `F` · `H` 칸과 ⑷가 나옵니다. `@1@2`는 가드 꼴에서 `pu` · `sh`, 정답 꼴에서 `ver` · `sion`이고, `@W`는 `push` · `version`입니다. 같은 꼴은 한 번만 셉니다. 나머지 457칸(`P`)은 M120의 탐침과 퍼즈를 모은 것이라 규칙이 아니라 목록이고, 원본은 위에 적은 `m120/` 파일입니다(퍼즈 420꼴은 scratchpad가 지워지면 되살릴 수 없습니다. 같은 부류는 `S` · `F` · `H`가 덮습니다).

```python
S = [
 # M120 rounds 0-1 (tables R1, R2-1)
 "$((0))", "$(echo \")\")", "`echo \\`x\\``", "$(case x in x) esac)", "$(case x in x) ;; esac)", "$( (true) )", "$(true;(true))",
 "$(if(0){})", "$(@())", "$((@()))", "$($($($($($($($($(true)))))))))", "$(\ntrue\n)", "`\ntrue\n`", "$(\n)", "$x$''", "$x$\"\"", "$(x)$\"\"",
 "$( (case x in x) esac) )", "$( (true); (true) )", "$( (echo \"(\" >/dev/null) )", "$( (echo \\( >/dev/null) )",
 # round 2 (table R3-1) and the rework 3 fuzz
 "$(: ')' )", "$(: ')')", "$(echo ')' >/dev/null)", "$(: 'a)b' )", "$(true ')')", "$(: ')'; (true) )", "$(: '\")' )", "$(: \")\" )", "$(: \\) )",
 "${x#'}'}", "${x:+'}'}", "${x%\"}\"}", "${x#\\}}", "$(: ${x#')'} )", "$(echo a#b)", "$(: # )\n)", "$(: \"$(echo ')')\" )", "$(: '(' )",
 "$(: ''')' )", "$(: \"a'\" )", "${x:-$y}", "${x:-${y}}", "$(: \"`echo ')'`\" )", "$(: ')' # x\n)", "$(x)", "${x}", "`x`", "$x\"\"",
 # round 3 blocker 2 and names
 "${x`}y}", "${x`}}", "${x`{y}", "$x?''", "$x?", "$env:nope''", "$1", "$@", "$^", "$x:y''",
 # characters M120 left as boundaries: $'..', heredoc, block comment, here-string, case with (
 "$(: $'\\'')", "$(: $'\\')' )", "$(: $')' )", "$(cat <<E\n)\nE\n)", "$(cat <<'E' >/dev/null\n'\nE\n)", "$(cat <<E >/dev/null\n$( (\nE\n)",
 "$(<# ) #>)", "$(<# ' #>)", "$(<# \" #>$( ))", "$(@'\n)\n'@|out-null)", "$(@\"\n')\n\"@|out-null)", "$(case x in (x) ;; esac)", "$(case x in (x) : ')';; esac)",
 # several cuts and quotes around them
 "$( (true) )$( (true) )", "$( (true) )${x#'}'}", "$( (true) )$x''", "''$( (true) )\"\"", "\"$( (true) )\"", "\"${x-'}\"", "$( (true) )\\\n", "\\\n$( (true) )",
 "$\\\n( (true) )", "$(: \\\n')' )", "$( (true)\r )",
]
# whole word next to a substitution, git cut, three pieces, word swallowed by the deletion of a quoted opener (axis 1, other shapes)
F1 = [
 "git @W$( (true) )", "git @W${x`}y}", "git @W${x#'}'}", "git $( (true) )@W", "git @W\"${x-'}\" a'}b'", "git ver$( (true) )si$( (true) )on",
 "git ver$( (true) )si${x#'}'}on", "git ver$( (true) )si`x`on", "g$( (true) )it @W", "gi${x#'}'}t @W", "g$( (true) )i$( (true) )t @1$( (true) )@2",
 "git$( (true) ) @W", "git -C '$(' @W ')'", "git$x -C \"$(\" @W ')'", "git \"$(: '$(' )\"@W", "git -C . @1$( (true) )@2", "git \"@1$( (true) )@2\"",
 "git -c a.b='$(' @W$x -c a.b=')'", "git -c a.b='$(' @1$x''@2 ')'", "git -c a.b='$(' @W''$(true) ')'", "git.exe @1$( (true) )@2", "GIT @1$( (true) )@2",
 "git @W$x?", "git @1$x$( (true) )@2$x", "git @1$( (true) )@2$( (true) )", "(git @1$( (true) )@2)", "git @1$( (true) )@2 \"a)\"", "git @1$( (true) )@2 {a}",
 "git @1$(@())@2 \"x)\"", "git @1$( (true) )@2 && echo $( (true) )", "git @1\\$x\n@2", "git @1$x{,}@2", "git @1$( (true) )x@2", "git x@1$( (true) )@2", "git @1$( (true) )@2x",
 "git @1$(echo a)@2", "echo git @1$( (true) )@2", "echo '$( (' && git @1$( (true) )@2",
]
# axis 2: heads of the line before (each followed by ' or ") -- bash metacharacters and PowerShell token ends
H = ["echo a #", "#", ";#", "true;#", "true&&#", "true|#", "(true)#", "echo a>#", "cat <#", "{ :; }#", "echo $(true)#", "echo `x`#", "echo a\\)#", "echo 'a'#", "echo \"a\"#",
 "echo @(1)#", "echo $x.Length#", "echo $x[0]#", "echo (1).x#", "echo $x.y.z#", "echo $x.y()#", "echo $env:x.y#", "echo ${x}.y#", "echo $(x).y#", "echo 'a'.x#",
 "$a=#", "$a =#", "$a+=#", "$a = #", "$a=1+#", "$a=$b.c#", "$a=$b::c#", "$a=$b[0]#", "echo a 2>&1#", "echo a *>&1#", "echo 1,$x.Length#", "echo 1,$x[0]#", "echo 1,#", "echo ,#",
 "echo $x::y#", "echo $x?.y#", "echo $x?#", "echo $x#", "echo ${x}#", "echo a#", "echo a]#", "[int]#", "echo a\v#", "echo a`'#", "echo \\'#", "1..#", "!#", "-not#", "if(1){}#", "&{}#", "echo a -eq#"]
C0 = ["$( (true) )", "${x#'}'}", "$(: ')' )"]
A3 = [("one", "", ""), ("nl", "echo a\n", "\necho b"), ("semi", "echo a; ", "; echo b")]   # axis 3 for F1/S
for s in S:
    for n, p, q in A3: add('S/' + n, p + "git @1" + s + "@2" + q)
for f in F1:
    for n, p, q in A3: add('F/' + n, p + f + q)
for h in H:
    for q in ("'", '"'):
        for n, j in (("nl", "\n"), ("semi", "; "), ("nlnl", "\necho a\n")):
            for c in (C0 if n == "nl" and q == "'" else C0[:1]): add('H/' + n, h + q + j + "git @1" + c + "@2")
# git word shapes (rework 1); B is a backslash
SH=[('plain','g','i','t',''),('bs1','g'+B,'i','t',''),('bs2','g','i'+B,'t',''),('bs0',B+'g','i','t',''),('bsall',B+'g'+B,'i'+B,'t',''),('dq','g""','i','t',''),('sq',"g''",'i','t',''),
 ('qall','"g','i','t"',''),('path','/mingw64/bin/g','i','t',''),('pathbs','/mingw64/bin/g'+B,'i','t',''),('bspath','/mingw64/b'+B+'in/g'+B,'i','t',''),('exe','g','i','t.exe',''),('exebs','g'+B,'i','t.e'+B+'xe',''),
 ('cont','g'+B+'\n','i','t',''),('contbs','g'+B+B+'\n','i','t',''),('up','G','i','T',''),('upbs','G'+B,'I','T',''),('name','g$x""','i','t',''),('namebs','g'+B+'i$x""','','t',''),('cmdbs','command g'+B,'i','t',''),('psbt','& g`','i','t',''),('pspath','& C:'+B+'nope'+B+'g','i','t','')]
C=['$( (true) )',"$(: ')' )","${x#'}'}",'`true`','$(true)','${x}','$x""']
J=[('one','',''),('nl','echo a\n','\necho b'),('semi','echo a; ','; echo b')]
o=[];seen=set()
def add(n,g,t):
    if g not in seen: seen.add(g); o.append({'ax':'G/'+n,'g':g,'t':t})
for n,a,b,c,_ in SH:
    w=a+b+c
    for s in C:
        for f in (w+' @1'+s+'@2', w+' @1@2'+s, a+s+b+c+' @1@2', a+b+s+c+' @1@2', w+s+' @1@2', a+s+b+c+' @1'+s+'@2', a+s+B+b+c+' @1@2'):
            for jn,p,q in J:
                x=p+f+q; add(n,x.replace('@1','pu').replace('@2','sh'),x.replace('@1','ver').replace('@2','sion'))
# negative controls: a backslash that is not inside a git word
for f in ('g'+B+'ix @1'+C[0]+'@2','xg'+B+'it @1'+C[0]+'@2','a'+B+'git'+B+'x @1'+C[0]+'@2','g'+B+'/it @1'+C[0]+'@2','g'+B+' it @1'+C[0]+'@2','it @1'+C[0]+'@2','g'+B+'it log $(x)','g'+B+'it -C "$(pwd)" log'):
    add('neg',f.replace('@1','pu').replace('@2','sh'),f.replace('@1','ver').replace('@2','sion'))
```

**다섯 환경과 앞 판 대비** — sh 세 환경은 재작업 1 사본(지금과 같은 파일), ps1 두 환경은 재작업 2의 최종 사본으로 쟀습니다(scratchpad `m121/all5.sh` — Git Bash gawk · `ubuntu:24.04` mawk · `alpine:latest` BusyBox · pwsh 7 · PS 5.1).

| 집합 | 꼴 | 다섯 환경 차이 | v2.78.0 대비 막음 → 통과 | v2.78.0 대비 통과 → 막음 | M120 재작업 3 대비 막음 → 통과 | M120 재작업 3 대비 통과 → 막음 |
|---|---|---|---|---|---|---|
| 자루 대조(격자 · 대조 집합 · 말뭉치 · 넓힌 대조 · M119 재작업 3 탐침) | 31416 | 0 | 0 | 166 | 0 | 10 |
| M120 새 꼴 | 905 | 0 | 0 | 205 | 0 | 0 |
| 공격 | 730 | 0 | 0 | 117 | 0 | 0 |
| 확장 | 6 | 0 | 0 | 4 | 0 | 1 |
| 일상 읽기 | 53 | 0 | 0 | 1 | 0 | 0 |
| T01 격자 | 1268 | 0 | 0 | 1238 | 0 | 206 |
| git 낱말의 모양(재작업 1) | 3218 | 0 | 0 | 3072 | 0 | 168 |

- 자루 대조에서 재작업 3보다 더 막은 10꼴은 `x=$(git stash$x list)` · `x=$(git tag$x -l v1)` · `x=$(git tag$x)`와 이를 감싼 여섯, 그리고 `git.exe$(tag` 꼴 쓰레기 문자열 하나입니다. 확장 집합의 하나는 ``git pus$`x`h``로 bash에서 쓰기입니다.
- 무작위 글자 56,000꼴(퍼즈 셋)에서는 12꼴이 갈렸습니다. 열한 꼴은 낱말에 붙은 U+0001 ~ U+0003에서 pwsh 7만 다르게 답하고, 한 꼴은 `git tag,` CR LF 뒤에서 Git Bash gawk만 다릅니다(같은 갈림이 `echo a;git push,` CR에도 있습니다 — 리뷰 라운드 1 사소 4). 둘 다 M120 재작업 3 사본에도 있던 갈림이라 이번에 고치지 않았습니다(후속 2).

**과잉 부류** — 규약 자루 읽기 문단에 같은 다섯이 있습니다.
1. 값이 남는 치환이 가른 낱말: `git pu$((0))sh` · `git pu$(echo ")")sh`.
2. 셸이 고르는 닫는 글자가 아닌 후보에서만 낱말이 되는 꼴: `git log --grep 'pu$( x' ')sh'`.
3. 셸이 구문 오류로 끝내거나 주석 · 따옴표 안에 둔 갈린 낱말. 격자의 쓰기가 아닌 512칸은 대부분 이 부류입니다(⑵ 축에서 305칸 — 앞 줄 따옴표가 닫히지 않아 셸이 명령 전체를 거절하는 꼴).
4. 읽기 낱말이 여는 글자 바로 앞에 선 꼴: `git tag$(x) -l` · `git stash$( (true) ) list`.
5. 치환 안에서 `$이름`이 붙은 읽기: `x=$(git tag$x -l)` · `x=$(git stash$x list)`.

**일상 읽기 53꼴**

- 통과 52: `git -C ../other rev-parse --show-toplevel` · `git -C "D:/Code/my repo" rev-parse --show-toplevel` · `git diff --name-only v2.77.0..HEAD` · `git diff --name-only` · `git log --all --diff-filter=A -- "docs/milestones/M119.md"` · `git log --oneline -5` · `git ls-tree v2.77.0 docs/reports/` · `git ls-tree -r --name-only v2.77.0 docs/reports/ \| grep M118` · `git show v2.77.0:hooks/tide-guard.sh > /tmp/g.sh` · `git show v2.77.0:CHANGELOG.md \| head -40` · `git status --porcelain -uall` · `git status --porcelain` · `git status` · `git tag` · `git tag -l` · `git tag -l "v2.7*"` · `git tag --sort=-creatordate \| head -3` · `git stash list` · `git remote` · `git remote get-url origin` · `git ls-remote --heads origin release/v2.78.0` · `git branch -a` · `git branch --show-current` · `git rev-parse --abbrev-ref HEAD` · `git fetch` · `git log --oneline v2.76.0..v2.77.0` · `git diff --stat tests/` · `git blame -L 10,20 hooks/tide-guard.sh` · `git log -1 --format=%H` · `git diff v2.77.0 -- hooks/tide-guard.sh \| head -50` · `git log --oneline $(git describe --tags --abbrev=0)..HEAD` · `git diff --name-only "$(git describe --tags --abbrev=0)"..HEAD` · `git -C D:/Code/private/tide status --porcelain -uall` · `cd D:/Code/private/tide && git status --porcelain` · `git log --grep="rf-158" --oneline` · `git log --format=%an,%ae` · `git log --format="%an, %ae"` · `git log --pretty=format:"%h, %s" -5` · `git rev-parse HEAD@{1}` · `git reflog show HEAD@{2}` · `git -c user.email=a@b.c log` · `git log --author=a@b.c` · `git shortlog -sne --since=2026-01-01` · `git log --grep=push --format=%an,%ae` · `git diff $base..HEAD` · `git log -1 --format=%H $ref` · `echo $$; git status` · `git for-each-ref --format="%(refname), %(objectname)"` · `git branch --list "release/*" --format "%(refname:short)"` · `git tag -l "v2.*" --sort=-v:refname` · `git stash list --format="%gd, %s"` · `git log --format=%s -n 3 \| grep -c push`
- 막음 1: `git log --grep "fix, push"`

막힌 하나는 M120이 받아들인 쉼표 표지의 과잉이고 M121이 더한 것이 아닙니다. 쓰기 낱말이 없는 꼴은 모두 통과합니다.

## 케이스

**더한 케이스** — 두 러너의 이름 · 명령 · 기대가 같습니다. 정답은 위와 같은 방법으로 쟀습니다.

| ID | 기대 | 케이스 | 명령 | 정답(bash · pwsh 7 · PS 5.1) |
|---|---|---|---|---|
| `mr121-00` | 막음 | piece ps comment after an operator blocked | `$a =#'` 줄바꿈 `git pu$( (true) )sh` | 안 돎 · 돎 · 돎 |
| `mr121-01` | 막음 | piece ps comment after an assigned member blocked | `$a=$b.c#'` 줄바꿈 `git pu$( (true) )sh` | 안 돎 · 돎 · 안 돎 |
| `mr121-02` | 막음 | piece ps comment after a stream merge blocked | `echo a 2>&1#'` 줄바꿈 `git pu$( (true) )sh` | 안 돎 · 돎 · 돎 |
| `mr121-03` | 막음 | piece ps comment after an array member blocked | `echo 1,$x.Length#'` 줄바꿈 `git pu$( (true) )sh` | 안 돎 · 돎 · 돎 |
| `mr121-04` | 막음 | piece ps comment after a static member blocked | `echo $x::y#'` 줄바꿈 `git pu$( (true) )sh` | 안 돎 · 돎 · 돎 |
| `mr121-05` | 막음 | piece ps comment after a question mark name blocked | `echo $x?.y#'` 줄바꿈 `git pu$( (true) )sh` | 안 돎 · 돎 · 돎 |
| `mr121-06` | 막음 | piece ps escaped brace then text in a braced variable blocked | `` git pu${x`}y}sh `` | 안 돎 · 돎 · 돎 |
| `mr121-07` | 막음 | piece ps escaped brace at the end of a braced variable blocked | `` git pu${x`}}sh `` | 안 돎 · 돎 · 돎 |
| `mr121-08` | 막음 | piece whole word before an escaped brace blocked | `` git push${x`}y} `` | 안 돎 · 돎 · 돎 |
| `mr121-09` | 막음 | piece word cut twice blocked | `git pu$( (true) )s$( (true) )h` | 돎 · 돎 · 돎 |
| `mr121-10` | 막음 | piece git word cut blocked | `g$( (true) )it push` | 돎 · 안 돎 · 안 돎 |
| `mr121-11` | 막음 | piece git path cut blocked | `/usr/bin/gi$( (true) )t push` | 안 돎 · 안 돎 · 안 돎 |
| `mr121-12` | 막음 | piece both words cut blocked | `g$( (true) )it pu$( (true) )sh` | 돎 · 안 돎 · 안 돎 |
| `mr121-13` | 막음 | piece ansi quote inside blocked | `git pu$(: $'\'')sh` | 돎 · 안 돎 · 안 돎 |
| `mr121-14` | 막음 | piece ps block comment inside blocked | `git pu$(<# ' #>)sh` | 안 돎 · 돎 · 돎 |
| `mr121-15` | 막음 | piece heredoc inside blocked | `git pu$(cat <<'E' >/dev/null` 줄바꿈 `'` 줄바꿈 `E` 줄바꿈 `)sh` | 돎 · 안 돎 · 안 돎 |
| `mr121-16` | 막음 | piece case pattern with a paren inside blocked | `git pu$(case x in (x) : ')';; esac)sh` | 돎 · 안 돎 · 안 돎 |
| `mr121-17` | 막음 | piece backticks across lines after a quote blocked | `(true)#'` 줄바꿈 `` git pu` `` 줄바꿈 `true` 줄바꿈 `` `sh `` | 돎 · 안 돎 · 안 돎 |
| `mr121-18` | 막음 | piece opener across a line continuation blocked | `git pu$\` 줄바꿈 `( (true) )sh` | 돎 · 안 돎 · 안 돎 |
| `mr121-19` | 막음 | piece quoted opener swallows a marked word blocked | `git -c a.b='$(' push$x -c a.b=')'` | 돎 · 돎 · 돎 |
| `mr121-20` | 막음 | piece ps scoped name in a cut word blocked | `git pu$( (true) )s$x:y''h` | 안 돎 · 돎 · 돎 |
| `mr121-21` | 막음 | piece braced quote in a double quoted word blocked | `git push"${x-'}" a'}b'` | 안 돎 · 돎 · 돎 |
| `mr121-22` | 막음 | piece ps name with a question mark blocked | `git push$x?` | 안 돎 · 돎 · 돎 |
| `mr121-23` | 막음 | piece quoted closer over blocked | `git log --grep 'pu$( x' ')sh'` | 안 돎 · 안 돎 · 안 돎 |
| `mr121-24` | 막음 | piece marked list word inside a substitution over blocked | `x=$(git tag$x -l)` | 안 돎 · 안 돎 · 안 돎 |
| `mr121-25` | 통과 | piece words apart from the substitution allowed (negative control) | `git log pu $( (true) ) sh` | 안 돎 · 안 돎 · 안 돎 |
| `mr121-26` | 통과 | piece closer before the opener allowed (negative control) | `git log $( (true) )sh pu$x` | 안 돎 · 안 돎 · 안 돎 |
| `mr121-27` | 통과 | piece closer of another kind allowed (negative control) | `git log "pu\${x" "a)sh"` | 안 돎 · 안 돎 · 안 돎 |
| `mr121-28` | 통과 | piece cut word before git allowed (negative control) | `echo pu$( (true) )sh; git status` | 안 돎 · 안 돎 · 안 돎 |
| `mr121-29` | 통과 | piece longer word allowed (negative control) | `git log xpu$( (true) )shed` | 안 돎 · 안 돎 · 안 돎 |
| `mr121-30` | 통과 | piece daily read with substitutions allowed (negative control) | `git log --format=%H $(git rev-parse HEAD)..${b} -- "$(pwd)/push.txt"` | 안 돎 · 안 돎 · 안 돎 |
| `mr121-31` | 막음 | del bash name before a positional glued to git blocked | `$x$1git push` | 돎 · 안 돎 · 안 돎 |
| `mr121-32` | 통과 | piece text apart from the closer allowed (negative control) | `git log pu$( (true) ) sh` | 안 돎 · 안 돎 · 안 돎 |
| `mr121-33` | 막음 | joined backtick reading of a list pattern over blocked | `` 1\|%{git tag -l`;} `` | 안 돎 · 안 돎 · 안 돎 |
| `mr121-34` | 막음 | piece rw1 backslash in git before a cut word blocked | `g\it pu$( (true) )sh` | 돎 · 안 돎 · 안 돎 |
| `mr121-35` | 막음 | piece rw1 backslash in git before a word at an opener blocked | `g\it push$( (true) )` | 돎 · 안 돎 · 안 돎 |
| `mr121-36` | 막음 | piece rw1 git cut before a backslash blocked | `g$( (true) )\it push` | 돎 · 안 돎 · 안 돎 |
| `mr121-37` | 막음 | piece rw1 git cut after a backslash blocked | `g\i$( (true) )t push` | 돎 · 안 돎 · 안 돎 |
| `mr121-38` | 막음 | piece rw1 backslash in git at an opener blocked | `g\it$( (true) ) push` | 돎 · 안 돎 · 안 돎 |
| `mr121-39` | 막음 | piece rw1 backslash in git after a path blocked | `/mingw64/bin/gi\t pu$( (true) )sh` | 돎 · 안 돎 · 안 돎 |
| `mr121-40` | 막음 | piece rw1 backslash in git after command blocked | `command g\it pu$( (true) )sh` | 돎 · 안 돎 · 안 돎 |
| `mr121-41` | 통과 | piece rw1 backslash in a longer word allowed (negative control) | `xg\it pu$( (true) )sh` | 안 돎 · 안 돎 · 안 돎 |
| `mr121-42` | 통과 | piece rw1 backslash in git before a read allowed (negative control) | `g\it log pu $( (true) ) sh` | 안 돎 · 안 돎 · 안 돎 |
| `mr121-43` | 막음 | rw3 del ps51 comma before a braced variable blocked | `git push,${x}` | 안 돎 · 안 돎 · 돎 |
| `mr121-44` | 막음 | rw3 del ps51 comma before a braced variable holding a dollar blocked | `git push,${a$b}` | 안 돎 · 안 돎 · 돎 |
| `mr121-45` | 막음 | rw3 del ps51 comma before a braced variable after an open brace blocked | `echo '${'; git push,${x}` | 안 돎 · 안 돎 · 돎 |
| `mr121-46` | 막음 | rw3 piece comma before a joined line that starts with a blank over blocked | `git $(x) push,\` 줄바꿈 ` origin` | 안 돎 · 안 돎 · 안 돎(과잉) |
| `mr121-47` | 막음 | rw3 scan ps curly quotes around a separator blocked | `echo ‘a;b’; git -C ‘a b’ push` | 안 돎 · 안 돎 · 안 돎(폴더 `a b`가 없는 곳에서 쟀습니다 · v2.78.0도 막는 꼴이라 회귀를 묻습니다) |
| `mr121-48` | 통과 | rw3 del read with an escaped backtick left open allowed (negative control) | `` git log # `\`\` `` | 안 돎 · 안 돎 · 안 돎 |

- `mr121-11`은 이 기계에 `/usr/bin/git`이 없어 정답이 「안 돎」입니다. git이 그 경로에 있는 셸에서는 쓰기라 막음이 맞습니다.
- `mr121-23` · `24` · `33`은 과잉을 고정하는 케이스입니다.
- `mr121-34` ~ `40`은 리뷰 라운드 0 차단 1의 일곱 꼴이고, `41` · `42`는 그 음성 통제입니다.

**기대를 바꾼 M120 케이스** — 다섯 모두 통과에서 막음으로 바꿨고, 이름의 `allowed (negative control)`을 `over blocked (M121)`로 고쳤습니다. 막음 쪽 기대는 하나도 바꾸지 않았습니다.

| ID | 명령 | 정답 | 까닭 |
|---|---|---|---|
| `mr120-66` | `git stash$( (true) ) list "a)"` | 읽기(bash · PowerShell에서 `stash list`) | 쓰기 낱말 `stash`가 `$(` 바로 앞에 섭니다. 닫는 글자를 고르지 않으므로 뒤의 `list`가 이어진 낱말인지 알 수 없습니다 |
| `mr120-67` | `git tag$( (true) ) -l "a)"` | 읽기(`tag -l`) | 같음 — `tag` |
| `mr120-82` | `git stash$(: ')' ) list` | 읽기(bash `stash list` · PowerShell 구문 오류) | 같음 |
| `mr120-83` | `git tag$(: ')' ) -l` | 읽기(bash `tag -l` · PowerShell 구문 오류) | 같음 |
| `mr120-84` | `` echo a`'#' `` 줄바꿈 `git pu$( (true) )sh` | 세 셸 모두 안 돎(격자 칸) | 둘째 줄의 갈린 낱말이 앞 줄에서 열린 따옴표 · 백틱 안에 있습니다. 새 판정은 앞 줄을 보지 않습니다 — 앞 줄을 보던 것이 M120 라운드 2 · 3의 놓침이었습니다 |

## T06 재서술 자리

범위 — 검색 패턴: `걸친 읽기` · `걸침` · `span reading` · `Get-BagDelSpan` · `bagSpan` · `주석 머리` · `따옴표를 보지 않` · `지운 읽기` · `deletion reading` · `열일곱` · `68개` · `68 cells`(`grep -rnE`). 대상 파일 집합: 저장소의 `*.md` · `*.sh` · `*.ps1` · `*.yml` · `*.json`에서 `docs/reports/` · `docs/milestones/`(사이클 이력)를 뺀 것. 검색 루트: 저장소 루트(작업 트리). 재작업 3에서 `3MB` · `가장 작은 꼴` · `백틱을 만나면`을 더했습니다. 재작업 2에서 `열아홉` · `76개` · `76 cells` · `남는 자리` · `비용이 줄 길이` · `놓치는 것은`을 패턴에 더해 다시 찾았습니다. 대조 항목: 그 자리가 치환에 갈린 낱말의 판정 · 닫는 글자 고르기 · 주석 머리 목록 · 지연 꼴 수를 다시 적는가.

| 자리 | 처분 |
|---|---|
| `docs/conventions.md` 451(자루 읽기 문단) | 고침 — 걸친 읽기 서술을 조각 읽기로, `${…}`의 백틱 처분, 주석 머리 목록 삭제, 「남는 자리」에서 `$'…'` · heredoc · `<# #>` · here-string · `case (` 삭제, 과잉 부류 다섯, 다섯 환경 대조. 재작업 1 — git 낱말의 역슬래시 두 읽기, 새 축의 수, 「남는 자리」에 낱말을 떼어 보지 못하는 부류. 재작업 2 — 「남는 자리」 · 놓침 · 비용 · 쉼표 · 다섯 환경 문장. 재작업 3 — `${…}`와 백틱 쌍이 멈추는 자리 · 거름 · 비용의 훑은 범위 |
| `docs/conventions.md` 420(지연 문장) | 고침 — 꼴 수와 M121 값. 재작업 2에서 열아홉 꼴과 새로 잰 두 배 비로 다시 고침. 재작업 3에서 스물세 꼴 · 새 넷의 값 · 「가장 작은 꼴」 |
| `docs/conventions.md` 434(훅 시간 한도) | 재작업 3에서 고침 — 600초에 닿는 크기를 꼴과 환경을 붙인 어림으로, 하한이 아니라는 단서 |
| `docs/conventions.md` 411 · 441 · 446 · 449 · 450 | 그대로 — 치환 걷기 · 전개 · CR · 세그먼트 분리 · 감싼 읽기를 적는 문장이고, 걸친 읽기를 말하지 않음 |
| `docs/project-context.md` 109(가드 요약) | 고침 — 걸친 읽기 문장을 조각 읽기로 |
| `hooks/tide-guard.sh` 578 · 583 · 591 · 893 · 940 · 943, `hooks/tide-guard.ps1` 537 · 539 · 541 · 546 · 628 · 632 · 700 · 707 | 고침 — 머리 주석이 규약과 같은 말로 조각 읽기를 적음(지운 읽기 주석은 `DP`만 바뀜) |
| `hooks/tide-guard.sh` 285 | 그대로 — M118 스캐너가 세그먼트 분리를 대신하는 까닭 |
| `tests/multi-repo/README.md` 49 | 고침 — M120 시나리오의 걸친 읽기 표현과 기대가 바뀐 다섯. 50행(M121)을 더함 |
| `tests/multi-repo/README.md` 47 | 대상 밖 — M118 반환 꼴의 수 「열일곱」 |
| `tests/multi-repo/run.sh` 875 · 894 · 913, `run.ps1` 992(묶음 머리 주석) | 그대로 — 그 묶음이 M120의 어느 재작업에서 왔는지 적는 이력 |
| `tests/multi-repo/run.sh` 291 · 839, `run.ps1` 921 | 그대로 — CR 읽기 케이스 · M120 묶음 머리 |
| `tests/guard-latency/README.md` · `measure.sh` | 고침 — 열아홉 꼴, `span-tail` 설명, `piece-tail`, `piece-bs`(재작업 2), 새 꼴 넷과 스물세 꼴(재작업 3) |
| `.github/workflows/tests.yml` | 고침 — 칸 수 단언 76, 재작업 3에서 92 |
| `CHANGELOG.md` 236 · 257 · 268 · 890 | 대상 밖 — 다른 선언의 「열일곱」 |

## 완료 기준 대조

| 기준 | 판정 | 근거 |
|---|---|---|
| 1 | 충족 | 위 「T01 — 규칙과 격자」 — 규칙 여섯 문장, 세 축과 값, 1268칸 · 쓰기 738칸, 재작업 1의 넷째 축 3218칸 · 쓰기 2313칸, 「격자 생성 규칙」, 정답 셸의 버전. M120 꼴의 대조는 같은 절의 「M120 꼴이 칸으로 드는가」(대상 파일 일곱과 표 셋 · 정답을 만들 수 없는 읽기 일곱은 까닭과 함께 뺌) |
| 2 | 충족 | 두 격자 표의 놓침 열이 0입니다. 다섯 환경의 판정이 같으므로(위 대조 표) Git Bash `sh` · pwsh 7 · PS 5.1 모두에 해당합니다. 자루 판정을 직접 부른 값이라, 라운드 3의 꼴은 가드 전체로도 확인했습니다(`mr121-00` ~ `07` — multi-repo 세 러너). 막지 못한 칸은 없습니다. 이 말은 격자의 칸 안에서만 참이고, 격자 밖에서 찾은 놓침은 규약 「남는 자리」에 있습니다 |
| 3 | 충족 | 두 사본에서 `spr(` · `spmb` · `spput` · `Get-BagDelSpan` · `bagSpan`을 찾으면 0줄입니다(`grep -nE` · 대상 `hooks/tide-guard.sh` · `hooks/tide-guard.ps1`). `pcs` · `Test-BagPiece`는 따옴표를 글자로 지우기만 하고 상태를 두지 않습니다. 규약 451과 두 머리 주석이 같은 규칙(닫는 글자는 뒤의 어느 것이든 · 따옴표 · 주석 · 겹을 따르지 않음)을 적습니다. M118 낱말 스캐너의 문맥 추적은 이 기준의 대상이 아니고 그대로입니다 |
| 4 | 충족 | 위 「케이스」 — 막음 39 · 통과 10. 바꾼 기대 다섯은 정답과 까닭이 표에 있습니다. multi-repo 세 러너가 746 모두 초록이라 `mr117-*` ~ `mr120-*`도 초록입니다(아래 「마지막 측정」) |
| 5 | 충족 | 아래 되돌림 표의 `pc-*` 열일곱 · `adv-pc-any` · `dl-psq`가 세 열 모두 붉습니다. 재작업 2까지 0이던 `dp-btick` · `dl-brace`는 재작업 3의 케이스가 붉힙니다. 남은 0행은 세 요소가 표 아래에 있습니다 |
| 6 | 충족 | 위 대조 표 — 31416 · 905 · 1268꼴과 새 축 3218꼴에서 다섯 환경 차이 0, 막음 → 통과는 두 앞 판 대비 모두 0. 리뷰가 찾은 풀림(역슬래시가 든 git 낱말)은 새 축과 `mr121-34` ~ `40`이 묻습니다. 재작업 3의 사본에서 다섯 환경을 모두 다시 재어 같은 값입니다(차이 0 · 풀림 0) |
| 7 | 충족 | 위 「일상 읽기 53꼴」(통과 52 · 막음 1 — M120부터)과 「과잉 부류」. 부류의 대표 꼴과 수(격자 512/530 · 자루 대조 10)는 규약 451에도 있습니다 |
| 8 | 부분 | **넘는 칸 넷을 2026-12-30 사용자가 경계로 받아들였습니다** — 재작업 3이 더한 꼴의 512KB에서 dash + mawk `open-bt` 1.205배 · Git Bash gawk `open-bt` 1.29배 · pwsh 7 `open-bt` 1.31배 · Git Bash gawk `quote-run` 1.21배입니다(위 「새 꼴 넷」의 짝 측정). 그 밖의 조건은 새 꼴에서도 지킵니다(두 배 비 2.3 이하 · rc 일치). 앞의 열아홉 꼴은 이렇습니다: 위 지연 표 — 열아홉 꼴의 512KB 칸은 다섯 환경 모두 v2.78.0의 1.2배 이하이고(가장 큰 것은 mawk `del-lines` 1.19), 두 배 비는 64KB ~ 1MB에서 2.78 이하(pwsh 7 `git-run`)이며 rc는 모두 기대와 같습니다. 재작업 1에서 「부분」이던 까닭(ps1 열다섯 꼴의 두 배 비를 재지 않음)은 재작업 2에서 재어 없앴습니다. 정한 꼴 밖의 변형 하나(`\$x`×N)는 PS 5.1의 512KB → 1MB가 3.00이고, v2.78.0도 같은 증가를 보여 이 사이클이 만든 것이 아닙니다. 그 값은 지연 표 아래에 있습니다 |
| 9 | 충족 | 규약 451 · 420을 위 값으로 고쳤습니다. 재작업 1에서 역슬래시 문장을 두 사본과 맞추고, 두 배 비 문장에 잰 범위를 적었습니다. 재작업 3에서 434의 훅 시간 한도 문장과 420의 「가장 작은 꼴」을 고쳤습니다. 재작업 2에서 비용 문장과 「남는 자리」 · 놓침 문장의 닫힌 꼴을 걷고 실제 셸의 값으로 고쳤습니다. 라운드 3이 짚은 두 문장 가운데 PowerShell 주석 머리 목록은 없앴고, `${…}` 문장은 「따옴표를 건너지 않고, 백틱을 만나면 서지 않는다」로 고쳤습니다(재작업 3에서 안쪽 `{`에서 멈추는 까닭을 더함) |
| 10 | 충족 | 위 「T06 재서술 자리」 — 범위 네 축과 히트마다의 처분 |
| 11 | 충족 | 위 「마지막 측정」 — 로컬 축이 모두 초록이고 총계가 각 README `cases:` 선언과 같습니다. dash · bash 축은 릴리즈 PR의 CI `posix` 레그로 방전합니다 |

## 변경 파일 요약

| 구분 | 파일 |
|---|---|
| 추가 | `docs/reports/M121-impl.md` |
| 수정 | `hooks/tide-guard.sh` · `hooks/tide-guard.ps1` · `tests/multi-repo/run.sh` · `tests/multi-repo/run.ps1` · `tests/multi-repo/README.md` · `tests/guard-latency/measure.sh` · `tests/guard-latency/README.md` · `docs/conventions.md` · `docs/project-context.md` · `.github/workflows/tests.yml` |
| 삭제 | 없음 |

기준선은 M120 재작업 3의 미커밋 작업 트리입니다. `docs/milestones/M120.md` · `docs/milestones/M121.md` · `docs/reports/M120-impl.md` · `docs/reports/M120-review.md` · `docs/epics/E2.md`는 앞 단계의 미커밋 산출물이고 이 단계는 고치지 않았습니다. `docs/reports/M121-review.md`도 앞 단계(리뷰 라운드 0)의 산출물입니다.

## 테스트 결과

| 축 | 값의 출처 | 값 |
|---|---|---|
| 로컬에서 잰 값 | `axis-valued-locally` (pwsh 7.7.1 · Windows PowerShell 5.1.26100 · Git Bash `sh`(bash 5.2.37 · gawk 5.0.0) — Windows 11 · Docker `alpine:latest`(BusyBox) · `ubuntu:24.04`(dash · mawk)) | 아래 「마지막 측정」 · T01 표 · 지연 표 |
| 판정을 CI에 넘긴 축 | `axis-judged-by-ci` (`sh` — `dash` · `bash`, 잡 `posix` · macOS awk 지연) | 릴리즈 단계에서 확인 |

**마지막 측정**(재작업 3) — 서로 읽는 것이 없는 하니스를 나란히 돌렸습니다.

| 하니스 | 실행 환경 | 결과 |
|---|---|---|
| `tests/discover` 전수 | pwsh 7.7.1 | PASS=1092 FAIL=0 · README `cases:` 1092와 같음 |
| `tests/discover` 전수 | Windows PowerShell 5.1.26100 | PASS=1092 FAIL=0 |
| `tests/discover` Part F · G · L · P · U · V(바뀐 파일을 읽는 파트) | Git Bash `sh` | 185/0 · 37/0 · 13/0 · 47/0 · 7/0 · 73/0(부분 실행의 Part F는 `F1`이 빠져 선언 186보다 하나 적다) |
| `tests/multi-repo` | pwsh 7.7.1 · Windows PowerShell 5.1 · Git Bash `sh`(jq 없는 폴백) | 셋 다 PASS=746 FAIL=0 · README `cases:` 746과 같음 |
| `tests/site-includes` | pwsh 7.7.1 | PASS=57 FAIL=0 · README `cases:` 57과 같음 |

차례는 이렇습니다. 이 표의 값을 고치기 전 트리에서 위 전부를 나란히 돌렸고(2026-12-30 11:29 ~ 12:02), `tests/discover`가 두 PowerShell에서 1091/1, sh Part V에서 72/1이었습니다. 붉은 것은 `V8` 하나이고, 「본 검사」 목록에 혼자 붉는 행이 없어진 `mr121-18`이 남아 있었습니다. 목록과 이 문단을 고친 뒤 `tests/discover` 전수(두 PowerShell)와 sh Part F · G · L · P · U · V, `tests/site-includes`를 다시 돌려 위 값을 얻었습니다. `tests/multi-repo`는 이 보고서를 읽지 않고, 두 가드와 두 러너는 11:29부터 바뀌지 않았습니다(시작과 끝의 해시가 같습니다).

실제 실행 확인(`measure-not-cached`) — 하니스는 캐시가 없는 스크립트입니다. 실행마다 시작 · 끝 시각과 결과 줄을 새 파일에 받았습니다(scratchpad `m121/fin7/times.log` · `m121/fin8/times.log`).

**생명주기 상태표**(`lifecycle-state-table`) — 판정 조건이 바뀐 것은 가드의 쓰기 판정과 `tests/multi-repo`의 케이스입니다. 가드는 `.tide/phase` 값과 명령만 읽으므로 M117 표(`docs/reports/M117-impl.md`)의 ⑴~⒇ 행은 입력이 그대로이고 처분도 같습니다. 가드 행은 phase 값마다 빈 임시 디렉터리에 `.tide/phase`만 두고 작업 트리의 가드 전체를 돌렸습니다(scratchpad `m121/lc/`). 꼴 스물은 M120 표의 열여섯(그 가운데 `git stash$( (true) ) list "a)"` · `git stash$(: ')' ) list`는 기대가 막음으로 바뀜)에 셋을 더한 것입니다: `` git pu${x`}y}sh ``(막음), `$a =#'` 줄바꿈 `git pu$( (true) )sh`(막음), `git log pu $( (true) ) sh`(통과). 스무째는 재작업 1의 `g\it pu$( (true) )sh`(막음)입니다. 재작업 2의 사본에서 아홉 상태 × 스무 꼴을 세 실행 경로로 다시 돌렸고 값이 모두 같습니다. 재작업 2가 더한 줄이기는 명령 글자만 읽어 새 입력이 없습니다. 재작업 3의 사본에서는 스물한째 꼴 `git push,${x}`(막음)를 더해 아홉 상태 × 스물한 꼴을 다시 돌렸고, 세 실행 경로의 값이 서로 같으며 기대와 맞습니다. 재작업 3의 편집도 명령 글자만 읽습니다.

| 상태 | 사본에서 만든 방법 | 기대 | 실제 |
|---|---|---|---|
| ⑴ 사이클 중 — `tr-draft` `tr-impl` | 작업 트리 그대로 | multi-repo 새 케이스 초록 | 마지막 측정의 multi-repo 세 러너 |
| ⑵~⒇ — M117 표의 같은 행 | 해당 없음(바뀌는 입력이 모두 가드 입력 밖이거나 phase만 바뀜 — 아래 가드 행) | 초록 | ⑴의 값 |
| ⒅ 대상 레포에서 새 규칙이 처음 도는 릴리즈 — ⑵ + `tr-downstream` + `tr-release-commit` | 문면 — 가드는 대상 레포의 `.tide/phase`만 읽고 같은 판정을 냅니다. `hooks/hooks.json`은 v2.78.0과 같습니다 | 대상 레포에서도 같은 판정 | 문서 근거(가드가 대상 레포 파일을 읽지 않는다) |
| `st-fail-then-draft` — ⒇ + `tr-draft` | 작업 트리가 이 상태에서 출발함(M120 리뷰 `불가`인 채 M121 초안) | multi-repo 초록 | ⑴의 값 |
| 가드 — phase `idle` · `impl` · `review` · `debug` · `milestone` · `convert` · 목록 밖 값(`bogus`) | 사본 디렉터리에 그 값을 쓰고 스물한 꼴을 넣음(Git Bash `sh` 폴백 · pwsh 7 · PS 5.1) | 2×7 · 0 · 0 · 2 · 2 · 0 · 2×6 · 0 · 2 · 2 | 일곱 값 모두 세 실행 경로에서 기대와 같음 |
| 가드 — phase `release` · 상태 파일 없음 | 같음 | 0 × 21 | 두 경우 모두 세 실행 경로에서 0 × 21 |
| 가드 실패 — 시간 한도 초과 · `sh` 없음 · 0과 2가 아닌 종료 | 해당 없음(`hooks/hooks.json`이 v2.78.0과 같음) | 지나감(v2.78.0과 같음) | 문서 근거만(규약 「훅 시간 한도」 항) |

**지연 표** — 512KB 값이고, 칸은 「M121 최종 사본 / v2.78.0(비)」 초입니다. 두 사본을 같은 셸 · 컨테이너에서 칸마다 번갈아 쟀습니다. 재작업 1이 바꾼 코드는 여는 글자가 든 명령에서만 돕니다(sh `OP` · ps1 `Test-Bag`의 첫 검사). 그런 다섯 꼴(`subst-tail` · `hd-body` · `bag-four` · `span-tail` · `piece-tail`)은 다섯 환경 모두 재작업 1의 최종 사본으로 다시 쟀고, 나머지 열세 꼴은 재작업 1 전에 잰 값입니다. 재작업 2의 줄이기도 여는 글자와 역슬래시가 함께 든 명령에서만 돕니다. ps1 두 열의 그 다섯 꼴과 `piece-bs` 행은 재작업 2의 최종 사본으로 다시 쟀습니다(열 칸을 겹쳐 돌려 초 값이 앞 표보다 큽니다). 그 가운데 ps1 열의 앞 여덟 꼴(`push-tail` ~ `quote-sep`에서 `subst-tail`을 뺀 것)과 `scan-tail`은 조각 읽기를 뒤에 두었던 사본의 값인데, 그 꼴들은 조각 읽기까지 가지 않습니다.

| 꼴 | BusyBox awk | dash + mawk | Git Bash gawk | pwsh 7 | PS 5.1 |
|---|---|---|---|---|---|
| `push-tail` | 0.82 / 0.81 (1.01) | 0.17 / 0.16 (1.06) | 0.97 / 1.01 (0.96) | 5.85 / 6.33 (0.92) | 5.08 / 5.53 (0.92) |
| `git-run` | 3.40 / 3.35 (1.01) | 0.26 / 0.28 (0.93) | 1.43 / 1.44 (0.99) | 25.18 / 21.48 (1.17) | 44.76 / 50.30 (0.89) |
| `x-lines` | 5.51 / 5.49 (1.00) | 0.36 / 0.39 (0.92) | 3.62 / 3.58 (1.01) | 7.09 / 7.44 (0.95) | 1.97 / 1.84 (1.07) |
| `tag-list` | 5.03 / 4.96 (1.01) | 0.43 / 0.44 (0.98) | 1.82 / 1.62 (1.12) | 12.76 / 12.65 (1.01) | 29.49 / 29.03 (1.02) |
| `subst-tail` | 13.28 / 13.22 (1.00) | 1.60 / 1.68 (0.95) | 2.45 / 2.32 (1.06) | 19.78 / 21.34 (0.93) | 13.84 / 14.00 (0.99) |
| `cont-crlf` | 15.36 / 14.94 (1.03) | 0.93 / 0.97 (0.96) | 3.21 / 3.30 (0.97) | 8.68 / 8.73 (0.99) | 2.57 / 2.60 (0.99) |
| `redir-head` | 8.67 / 8.24 (1.05) | 0.59 / 0.62 (0.95) | 1.76 / 1.75 (1.01) | 7.93 / 8.11 (0.98) | 20.52 / 20.55 (1.00) |
| `quoted-git` | 13.96 / 13.79 (1.01) | 0.76 / 0.72 (1.06) | 2.42 / 2.42 (1.00) | 27.07 / 28.28 (0.96) | 84.75 / 95.04 (0.89) |
| `quote-sep` | 21.76 / 22.08 (0.99) | 1.20 / 1.22 (0.98) | 3.55 / 3.49 (1.02) | 84.98 / 86.70 (0.98) | 116.52 / 118.42 (0.98) |
| `cmt-lines` | 24.52 / 22.60 (1.08) | 0.83 / 0.82 (1.01) | 3.79 / 3.76 (1.01) | 28.57 / 28.85 (0.99) | 50.83 / 50.30 (1.01) |
| `hd-body` | 55.20 / 47.31 (1.17) | 3.55 / 3.10 (1.15) | 6.70 / 5.87 (1.14) | 82.98 / 80.35 (1.03) | 103.67 / 107.58 (0.96) |
| `scan-tail` | 13.66 / 13.38 (1.02) | 0.65 / 0.66 (0.98) | 2.19 / 2.15 (1.02) | 82.45 / 83.72 (0.98) | 102.87 / 100.28 (1.03) |
| `bag-tail` | 29.08 / 29.59 (0.98) | 1.94 / 1.88 (1.03) | 3.52 / 3.37 (1.04) | 21.66 / 21.37 (1.01) | 31.67 / 31.47 (1.01) |
| `bag-four` | 106.63 / 104.54 (1.02) | 6.76 / 6.48 (1.04) | 9.79 / 9.26 (1.06) | 68.89 / 67.41 (1.02) | 257.59 / 238.77 (1.08) |
| `del-tail` | 52.00 / 52.12 (1.00) | 3.10 / 2.86 (1.08) | 5.83 / 5.26 (1.11) | 50.67 / 50.24 (1.01) | 124.35 / 127.00 (0.98) |
| `del-lines` | 71.03 / 63.99 (1.11) | 4.18 / 3.52 (1.19) | 8.52 / 7.30 (1.17) | 69.86 / 65.23 (1.07) | 134.97 / 132.98 (1.01) |
| `span-tail` | 56.15 / 53.80 (1.04) | 3.03 / 2.85 (1.06) | 5.87 / 5.35 (1.10) | 48.69 / 49.57 (0.98) | 159.41 / 136.64 (1.17) |
| `piece-tail` | 85.14 / 77.26 (1.10) | 4.23 / 3.70 (1.14) | 7.11 / 6.07 (1.17) | 156.78 / 133.19 (1.18) | 194.19 / 171.29 (1.13) |
| `piece-bs` | 51.19 / 56.35 (0.91) | 3.28 / 3.76 (0.87) | 7.21 / 7.24 (1.00) | 15.39 / 14.33 (1.07) | 35.92 / 36.17 (0.99) |
| 두 배 비 최대 | 2.76(`piece-tail` 256 → 512KB) | 2.35(`subst-tail` 256 → 512KB) | 2.02(`bag-four` 512 → 1024KB) | 2.78(`git-run` 512 → 1024KB) | 2.60(`git-run` 512 → 1024KB) |

**새 꼴 넷**(재작업 3) — 512KB에서 v2.78.0과 번갈아 잰 값입니다(초 · 최종 사본 / v2.78.0). v2.78.0은 넷 다 통과시키므로(rc 0) 지운 읽기의 두 규칙을 돌지 않습니다.

| 꼴 | BusyBox awk | dash + mawk | Git Bash gawk | pwsh 7 | PS 5.1 |
|---|---|---|---|---|---|
| `open-bt` | 86.41 / 83.97 (1.03) | 7.47 / 6.20 (1.20) | 11.42 / 8.88 (1.29) | 90.67 / 69.47 (1.31) | 100.60 / 98.40 (1.02) |
| `open-br` | 50.95 / 47.96 (1.06) | 2.75 / 2.44 (1.13) | 5.93 / 5.04 (1.18) | 63.50 / 56.30 (1.13) | 59.90 / 54.30 (1.10) |
| `quote-run` | 40.41 / 38.05 (1.06) | 2.10 / 1.82 (1.15) | 5.06 / 4.17 (1.21) | 76.30 / 76.90 (0.99) | 74.10 / 77.80 (0.95) |
| `curly-run` | 38.99 / 36.26 (1.08) | 1.86 / 1.60 (1.16) | 5.1 / 재지 않음 | 4.90 / 4.70 (1.04) | 3.80 / 3.90 (0.97) |

- **1.2배를 넘는 칸** — dash + mawk `open-bt` 1.205배 · Git Bash gawk `open-bt` 1.29배 · pwsh 7 `open-bt` 1.31배 · Git Bash gawk `quote-run` 1.21배입니다. 완료 기준 8에 따라 사용자 결정으로 넘깁니다. v2.78.0이 하지 않는 지운 읽기를 하는 값으로 봅니다(열아홉 꼴의 `del-lines`도 같은 까닭으로 1.19배까지 있습니다). 초 값은 512KB에서도 한도 600초의 5분의 1 아래입니다.
- 짝의 수는 mawk 세 번, gawk 네 번, pwsh 7 `open-bt` 세 번의 평균이고 나머지는 한 번입니다. gawk와 pwsh 7 `open-bt`는 둘만 나란히, mawk는 단독으로 쟀습니다. 앞서 겹쳐 잰 값도 방향이 같았습니다(gawk `open-bt` 1.25 · pwsh 7 `open-bt` 1.35 · mawk `open-bt` 1.19 · mawk `curly-run` 1.20 · gawk `quote-run` 1.17).
- 두 배 비는 다섯 환경 모두 64KB ~ 1MB에서 2.3 이하입니다(가장 큰 것은 pwsh 7 `open-bt` 64 → 128KB의 2.25). rc는 모두 기대(2)와 같습니다.
- gawk의 `curly-run`은 v2.78.0이 제곱이라 512KB의 짝을 재지 않았습니다(65,536개 47.8초 · 리뷰 라운드 2). 작업 트리의 값 5.1초는 따로 잰 것입니다.
- 재작업 3이 열아홉 꼴을 느리게 하지 않았는지는 재작업 2 사본과 번갈아 쟀습니다(BusyBox 96KB · mawk 256KB · gawk 128KB). 겹쳐 잰 첫 값에서 BusyBox 세 꼴(`quote-sep` · `del-tail` · `span-tail`)이 1.4배였고, 단독으로 네 번씩 다시 재면(64KB) 0.99 ~ 1.01입니다. 나머지는 1.11배 이하입니다. ps1은 지운 읽기와 조각 읽기 네 꼴의 64KB에서 1.0배 이하입니다. 그래서 위 표의 열아홉 행은 다시 재지 않았습니다.

아래는 재작업 2까지의 기록입니다.

- rc는 M121 사본의 모든 칸에서 기대와 같습니다. v2.78.0은 `del-tail` · `del-lines` · `span-tail` · `piece-tail` · `piece-bs`를 통과시키므로(rc 0) 그 열은 통과시키는 데 걸린 시간입니다.
- 환경마다 가장 큰 비는 BusyBox `hd-body` 1.17 · mawk `del-lines` 1.19 · gawk `piece-tail` 1.17 · pwsh 7 `piece-tail` 1.18 · PS 5.1 `span-tail` 1.17입니다. ps1의 두 꼴에는 역슬래시가 없어 재작업 2가 바꾼 줄이 돌지 않습니다. 재작업 1의 같은 칸은 0.90 ~ 1.02였으므로 한 번 짝지은 값의 흔들림으로 봅니다. mawk `del-lines`는 다섯 번 짝지은 평균입니다.
- 두 배 비는 다섯 열 모두 열아홉 꼴 × 64KB ~ 1MB입니다(1초 아래 칸은 시작 시간이 커서 뺐습니다). 재작업 1까지 512KB만 쟀던 ps1의 열다섯 꼴을 재작업 2에서 나머지 크기로도 쟀습니다(셸마다 스무 꼴 × 다섯 크기 · 214칸 · `m121/rw2/latq.py`).
- BusyBox `tag-list`는 첫 측정(여섯 갈래를 겹쳐 돌림)에서 256 → 512KB가 3.63이었고 같은 칸의 비가 1.74였습니다. 최종 측정에서는 위 표의 값입니다. 이 꼴은 표지가 없어 조각 읽기도 지운 읽기도 돌지 않으므로 부하 탓으로 봅니다. M120 리뷰 라운드 0이 받아들인 경계 칸이기도 합니다.
- **다시 잰 칸** — 재작업 1의 첫 측정(여섯 갈래를 겹쳐 돌림)에서 pwsh 7 `piece-tail` 512KB가 1.21배, PS 5.1 `span-tail` 256 → 512KB가 3.28로 기준을 넘었습니다. 두 갈래만 남기고 다섯 번씩 다시 쟀습니다. 다섯 번의 비와 평균은 아래와 같고, 위 표와 판정은 첫 값까지 넣은 여섯 번의 평균입니다. pwsh 7 `piece-tail`: 1.04 · 1.05 · 1.10 · 0.73 · 1.09(평균끼리 0.99). PS 5.1 `span-tail`: 1.95 · 2.21 · 2.02 · 1.95 · 2.01(평균끼리 2.02). 이 값으로 다시 셈하자 첫 512KB 값(33.01초)이 튄 pwsh 7 `span-tail` 512KB → 1MB가 3.04로 남아 같은 방법으로 다섯 번 쟀습니다: 1.97 · 1.86 · 1.88 · 1.96 · 1.85(평균끼리 1.90).
- 측정은 네 갈래를 겹쳐 돌렸습니다. 그래서 초 값은 M120 표보다 크게 나오고, 판정에는 번갈아 잰 비만 썼습니다.
- 드라이버: sh는 `tests/guard-latency/measure.sh`, ps1은 같은 입력을 만드는 scratchpad `m121/lat/latps.py`입니다. 원본 값은 `m121/lat/f/` · `f2/`에 있습니다.
- **역슬래시가 든 조각만 이어지는 꼴**(재작업 1이 더한 코드의 최악 쪽 — `ls ` + `g\i$(x)x `×N + `g\it pu$( (x) )sh`)을 128 · 256 · 512KB로 따로 쟀습니다(`m121/lat/bs.py`, 재작업 1 사본 / 재작업 1 전 사본, 한 번씩). gawk 3.11 · 4.12 · 6.92 / 3.19 · 4.19 · 7.15초, mawk 1.72 · 2.73 · 4.67 / 2.23 · 4.06 · 10.37초, BusyBox 14.71 · 30.04 · 77.71 / 14.02 · 29.66 · 76.5초, pwsh 7 23.79 · 53.83 · 122.79초, PS 5.1 26.63 · 63.75 · 130.57초(ps1의 앞 사본은 재지 않았습니다). 두 배 비는 2.6 이하이고, 재작업 1 전 사본은 이 꼴을 통과시켰습니다(rc 0).
- **역슬래시마다 변수가 붙은 꼴**(리뷰가 함께 재라고 한 `ls $(x) ` + `\$x`×N + `piece-bs`의 끝) — 표에 넣지 않은 변형이라 따로 적습니다. 512KB의 비는 BusyBox 0.98 · mawk 1.06(다섯 번 평균 · 첫 값은 1.20) · gawk 1.06 · pwsh 7 1.00 · PS 5.1 1.02이고, 두 배 비는 PS 5.1을 뺀 네 환경에서 2.76 이하입니다(가장 큰 것은 BusyBox 256 → 512KB). PS 5.1은 64KB부터 10.73 · 21.86 · 50.03 · 142.97 · 429.37초로, 마지막 두 배 비가 3.00(반올림 전 3.003)입니다. 같은 크기의 v2.78.0을 나란히 재면 256KB · 512KB · 1MB가 49.7 · 133.7 · 385.6초(비 2.69 · 2.88)이고 작업 트리는 49.6 · 133.7 · 386.4초(비 2.70 · 2.89)입니다. 이 증가는 v2.78.0부터 있던 앞 읽기의 것이고, 조각 읽기는 같은 단위에서 비례합니다(위 「제곱 꼴 찾기」).
- **줄이기의 효과**(PS 5.1 · 가드 전체 · `ls $(x) ` + `\`×N 뒤에 갈린 쓰기 · 재작업 1 사본 / 재작업 2 사본): N 4096 4.9 / 1.2초 · 8192 15.4 / 1.5초 · 16384 55.4 / 2.1초.

## 되돌림 실측

기준선은 작업 트리의 최종 사본입니다. 행마다 그 사본을 복사해 한 자리만 바꾸고(scratchpad `m121/rev/mk121.py` — 표지 · 지운 읽기 · 조각 읽기 행, `mk3.py` · `mk2.py` — M119 행), `tests/multi-repo`의 `A(impl)` 케이스를 먹였습니다. sh 열은 `ubuntu:24.04`의 dash + mawk, ps1 열은 pwsh 7과 PS 5.1입니다. M120의 걸친 읽기 행(`gr-*` · `sp-*` · `hd-*`)은 깨던 코드가 없어져 `pc-*` 행으로 바꿨고, 나머지 행은 모두 다시 쟀습니다.
재작업 3의 최종 판정과 746케이스로 기준선과 87행을 모두 다시 돌린 값입니다. 다만 `sc-curly` 행과, 명령을 큰따옴표에서 작은따옴표로 바꾼 `mr121-45`는 그 뒤에 새 여섯 케이스만 88사본의 세 열에서 돌려 채웠습니다. 재작업 3이 더한 행은 `dp-open` · `pc-commaj` · `sc-curly`이고, 앞 표에서 붉지 않게 된 자리는 없습니다. 아래 두 문장은 앞 재작업의 기록입니다. 재작업 1은 740케이스로 84행을 모두 돌렸습니다. 재작업 2는 ps1 두 열을 고친 사본에서 다시 돌렸고(셸마다 85사본 × 715줄 = 60,775줄), 한 줄도 바뀌지 않았습니다. sh 사본은 바뀌지 않아 sh 열은 다시 돌리지 않았습니다.
재작업 2가 더한 줄이기는 판정을 바꾸지 않으므로 케이스로 붉힐 수 없고, 이 표에 행이 없습니다. 어느 꼴: 줄이기를 뺀 사본(재작업 1 사본). 왜: 두 사본의 판정이 같고 시간만 다릅니다. 반례 시도: 위 무작위 311,898번과 일곱 집합에서 차이 0. 줄이기가 하는 일은 지연으로 보였습니다(리뷰의 PS 5.1 16384개 60초와 아래 「줄이기의 효과」).

<!-- reversal-table:start -->
<!-- reversal-table-main: mr121-09 mr121-20 mr121-22 mr121-27 mr121-31 mr121-32 mr121-33 mr121-36 mr121-45 mr121-46 mr121-47 -->

| 행 이름 | 깬 것 | 축 | 붉은 케이스 | 결과 |
|---|---|---|---|---|
| base | 교란 없음(작업 트리 최종 사본) | broken | — | sh 0/694 · ps1 pwsh 7 0/721 · PS 5.1 0/721 |
| bag-off | 자루 읽기 호출을 지움(sh `bag_awk` 호출 · ps1 `Test-Bag` 블록) | broken | mr117-75;mr117-89;mr117-90;mr117-91;mr117-92;mr117-93;mr118-133;mr119-00;mr119-02;mr119-04;mr119-06;mr119-08;mr119-10;mr119-100;mr119-101;mr119-102;mr119-103;mr119-104;mr119-105;mr119-106;mr119-107;mr119-108;mr119-109;mr119-110;mr119-111;mr119-112;mr119-113;mr119-114;mr119-115;mr119-116;mr119-117;mr119-12;mr119-124;mr119-125;mr119-14;mr119-16;mr119-18;mr119-20;mr119-22;mr119-24;mr119-26;mr119-34;mr119-35;mr119-37;mr119-39;mr119-41;mr119-43;mr119-44;mr119-46;mr119-48;mr119-50;mr119-53;mr119-54;mr119-55;mr119-56;mr119-59;mr119-61;mr119-62;mr119-64;mr119-66;mr119-67;mr119-69;mr119-70;mr119-71;mr119-72;mr119-73;mr119-74;mr119-77;mr119-78;mr119-79;mr119-81;mr119-82;mr119-84;mr119-86;mr119-87;mr119-88;mr119-89;mr119-92;mr119-93;mr119-94;mr119-95;mr119-96;mr119-97;mr119-98;mr119-99;mr120-00;mr120-02;mr120-04;mr120-06;mr120-08;mr120-11;mr120-12;mr120-13;mr120-14;mr120-15;mr120-16;mr120-17;mr120-18;mr120-19;mr120-20;mr120-21;mr120-22;mr120-23;mr120-24;mr120-25;mr120-29;mr120-34;mr120-35;mr120-36;mr120-37;mr120-38;mr120-39;mr120-40;mr120-41;mr120-42;mr120-43;mr120-44;mr120-48;mr120-49;mr120-50;mr120-51;mr120-52;mr120-53;mr120-54;mr120-55;mr120-56;mr120-57;mr120-58;mr120-59;mr120-60;mr120-61;mr120-62;mr120-63;mr120-64;mr120-65;mr120-66;mr120-67;mr120-68;mr120-69;mr120-70;mr120-71;mr120-72;mr120-73;mr120-74;mr120-75;mr120-76;mr120-77;mr120-78;mr120-79;mr120-80;mr120-81;mr120-82;mr120-83;mr120-84;mr121-00;mr121-01;mr121-02;mr121-03;mr121-04;mr121-05;mr121-06;mr121-07;mr121-08;mr121-09;mr121-10;mr121-11;mr121-12;mr121-13;mr121-14;mr121-15;mr121-16;mr121-17;mr121-18;mr121-19;mr121-20;mr121-21;mr121-22;mr121-23;mr121-24;mr121-31;mr121-33;mr121-34;mr121-35;mr121-36;mr121-37;mr121-38;mr121-39;mr121-40;mr121-43;mr121-44;mr121-45;mr121-46 | sh 192/694 · ps1 pwsh 7 192/721 · PS 5.1 192/721 |
| m-csub | `$(` 표지 검사를 지움 | broken | mr119-00;mr119-48;mr119-106;mr121-23 | sh 4/694 · ps1 pwsh 7 4/721 · PS 5.1 4/721 |
| m-btick | 백틱 표지 검사를 지움 | broken | mr119-02;mr119-37;mr120-14;mr120-41;mr120-44;mr120-50 | sh 6/694 · ps1 pwsh 7 6/721 · PS 5.1 6/721 |
| m-pbrace | `${` 표지 검사를 지움 | broken | — | sh 0/694 · ps1 pwsh 7 0/721 · PS 5.1 0/721 |
| m-arith | `$[` 표지 검사를 지움 | broken | mr119-06 | sh 1/694 · ps1 pwsh 7 1/721 · PS 5.1 1/721 |
| m-ansi | `$'` 표지 검사를 지움 | broken | mr119-08 | sh 1/694 · ps1 pwsh 7 1/721 · PS 5.1 1/721 |
| m-hd | `<<` 표지 검사를 지움 | broken | mr119-10 | sh 1/694 · ps1 pwsh 7 1/721 · PS 5.1 1/721 |
| m-psblk | `<#` 표지 검사를 지움 | broken | — | sh 0/694 · ps1 pwsh 7 0/721 · PS 5.1 0/721 |
| m-pshs-sq | `@'` 표지 검사를 지움 | broken | mr120-24 | sh 1/694 · ps1 pwsh 7 1/721 · PS 5.1 1/721 |
| m-pshs-dq | `@"` 표지 검사를 지움 | broken | mr120-25 | sh 1/694 · ps1 pwsh 7 1/721 · PS 5.1 1/721 |
| m-cont | 줄 잇기 표지 검사를 지움 | broken | mr117-75;mr119-18 | sh 2/694 · ps1 pwsh 7 2/721 · PS 5.1 2/721 |
| m-glued | 낱말에 붙은 `<` `>` 표지 검사를 지움 | broken | mr117-90;mr117-91;mr117-92;mr117-93;mr119-20;mr119-39 | sh 6/694 · ps1 pwsh 7 6/721 · PS 5.1 6/721 |
| m-paren | 따옴표 밖 괄호 표지를 지움(빠른 길 검사와 추적기 둘 다) | broken | mr119-22 | sh 1/694 · ps1 pwsh 7 1/721 · PS 5.1 1/721 |
| m-rsv | 홀로 선 예약어 표지를 지움(빠른 길 검사와 추적기 둘 다) | broken | mr119-24 | sh 1/694 · ps1 pwsh 7 1/721 · PS 5.1 1/721 |
| m-unbal | 닫히지 않은 따옴표 표지를 지움 | broken | mr119-26 | sh 1/694 · ps1 pwsh 7 1/721 · PS 5.1 1/721 |
| rd-cont | 줄 잇기를 이은 읽기를 지움(잇지 않은 읽기만 남김) | broken | mr119-50;mr120-64;mr121-18;mr121-46 | sh 4/694 · ps1 pwsh 7 4/721 · PS 5.1 4/721 |
| rd-btj | 백틱에서 이은 읽기를 지움(가른 읽기만 남김) | broken | mr121-33 | sh 1/694 · ps1 pwsh 7 1/721 · PS 5.1 1/721 |
| ex-tag-last | 읽기 예외 「명령 맨 끝의 `tag`」를 지움 | broken | mr119-32;mr119-75;mr119-76;mr119-122;mr120-46 | sh 5/694 · ps1 pwsh 7 5/721 · PS 5.1 5/721 |
| ex-tag-tail | 맨 끝 `tag` 예외의 꼬리 검사(재작업 2)를 지움 | broken | mr119-69;mr119-70;mr119-71;mr119-72;mr119-73;mr119-74;mr119-107;mr119-108;mr119-109;mr119-110;mr119-111;mr119-112 | sh 12/694 · ps1 pwsh 7 12/721 · PS 5.1 12/721 |
| m-brace | 표지 `{` `}`(재작업 2)를 지움 | broken | mr119-77;mr119-78;mr119-79;mr119-92;mr119-93;mr119-94;mr119-95;mr119-96;mr119-97;mr119-98 | sh 10/694 · ps1 pwsh 7 10/721 · PS 5.1 10/721 |
| m-emptyq | 표지 빈 `''` · `""`(재작업 2)를 지움 | broken | mr119-81;mr119-82 | sh 2/694 · ps1 pwsh 7 2/721 · PS 5.1 2/721 |
| m-dqsq | 표지 `'…'` 안의 `"`(재작업 2)를 지움 | broken | mr119-84 | sh 1/694 · ps1 pwsh 7 1/721 · PS 5.1 1/721 |
| ex-stash | 읽기 예외 「`stash list` · `show` · `create`」를 지움 | broken | mr117-33;mr119-33;mr119-119;mr119-120;mr120-26;mr120-45 | sh 6/694 · ps1 pwsh 7 6/721 · PS 5.1 6/721 |
| m-hashglue | 낱말에 붙은 `#` 표지 검사를 지움(재작업 1) | broken | mr119-54 | sh 1/694 · ps1 pwsh 7 1/721 · PS 5.1 1/721 |
| m-stopparse | `--%` 표지 검사를 지움(재작업 1) | broken | mr119-59 | sh 1/694 · ps1 pwsh 7 1/721 · PS 5.1 1/721 |
| rd-cr | CR을 모두 지운 읽기를 지움(CR에서 가른 읽기만 남김 · 재작업 1) | broken | mr119-61;mr119-62 | sh 2/694 · ps1 pwsh 7 2/721 · PS 5.1 2/721 |
| rd-curly | 둥근 따옴표 U+2018 ~ U+201E를 지우지 않고 가름(재작업 1) | broken | mr119-64 | sh 1/694 · ps1 pwsh 7 1/721 · PS 5.1 1/721 |
| ex-tag-value | `tag` 읽기 예외의 「값 없는 옵션 · `--이름=값`만 지남」 조건을 지움(재작업 1) | broken | mr119-66;mr119-67 | sh 2/694 · ps1 pwsh 7 2/721 · PS 5.1 2/721 |
| ex-tag-dirty | 예외가 읽는 낱말의 더러움 검사 전체(재작업 2의 둥근 따옴표 · ASCII 밖 글자와 재작업 3의 깨끗한 낱말 — sh `TD` · `SF`, ps1 `Test-BagDirty`)를 지움 — 목록 옵션 예외 · stash 예외에서 | broken | mr119-86;mr119-87;mr119-88;mr119-89;mr119-92;mr119-93;mr119-94;mr119-95;mr119-96;mr119-97;mr119-98;mr119-99;mr119-100;mr119-101;mr119-102;mr119-103;mr119-104;mr119-105;mr119-106;mr119-113 | sh 20/694 · ps1 pwsh 7 20/721 · PS 5.1 20/721 |
| ex-tag-lo | 읽기 예외 「목록 옵션이 든 `tag`」를 지움(ID 없는 옛 케이스도 붉음 — M119 표와 같음) | broken | mr119-31;mr119-68;mr119-90;mr119-91;mr119-118;mr119-121;mr120-27 | sh 8/694 · ps1 pwsh 7 8/721 · PS 5.1 8/721 |
| rw3-gap | 예외 낱말의 앞 구분자 · 지운 글자 표지(재작업 3 — sh `pv` 2 · ps1 사이 글자 검사)를 지움 | broken | mr119-92;mr119-93;mr119-94;mr119-95;mr119-96;mr119-99;mr119-100;mr119-101;mr119-102;mr119-103;mr119-106 | sh 11/694 · ps1 pwsh 7 11/721 · PS 5.1 11/721 |
| rw3-wdirty | 예외 낱말 안의 지운 따옴표 · 역슬래시 · 백틱과 글자 집합 검사(재작업 3 — sh `td` · `SF` · ps1 `bagSafeRe`)를 지움 | broken | mr119-97;mr119-98;mr119-104;mr119-105;mr119-113 | sh 5/694 · ps1 pwsh 7 5/721 · PS 5.1 5/721 |
| rw3-wword | 쓰기 낱말 자신의 깨끗함 검사(재작업 3)를 지움 | broken | — | sh 0/694 · ps1 pwsh 7 0/721 · PS 5.1 0/721 |
| rw3-tail-redir | 맨 끝 `tag`의 끝 글자에 `<` `>` · `&>`를 되돌림(재작업 3 이전) | broken | — | sh 0/694 · ps1 pwsh 7 0/721 · PS 5.1 0/721 |
| rw3-tail-bt | 맨 끝 `tag`의 끝 글자에 백틱을 되돌림(재작업 3 이전 · ps1은 꼬리 시작도 홀로 선 백틱 뒤로) | broken | mr119-107;mr119-108;mr119-109;mr119-110 | sh 4/694 · ps1 pwsh 7 3/721 · PS 5.1 3/721 |
| rw3-bt-eos | 명령의 마지막 글자인 백틱을 끝으로 보는 규칙(재작업 3)을 지움 | adversarial | mr119-76;mr119-122 | sh 2/694 · ps1 pwsh 7 2/721 · PS 5.1 2/721 |
| m-var | 변수 · 매개변수 표지(재작업 3)를 지움 | broken | mr119-114;mr119-115;mr119-116;mr119-117;mr120-00;mr120-02;mr120-12;mr120-15;mr120-17;mr120-18;mr120-19;mr120-20;mr120-22;mr120-64;mr120-65;mr121-22;mr121-31 | sh 17/694 · ps1 pwsh 7 17/721 · PS 5.1 17/721 |
| adv-nomark | 표지 검사를 건너뛰어 후보면 늘 막게 바꿈(신뢰 집합을 비운 꼴)(ID 없는 옛 케이스도 붉음 — M119 표와 같음) | adversarial | mr117-29;mr117-35;mr117-49;mr117-50;mr117-51;mr117-52;mr117-55;mr117-56;mr117-70;mr117-71;mr117-72;mr117-113;mr117-114;mr117-130;mr117-131;mr117-132;mr117-133;mr118-165;mr119-28;mr119-29;mr119-30;mr119-58 | sh 23/694 · ps1 pwsh 7 25/721 · PS 5.1 25/721 |
| adv-even-join | 짝수 개 역슬래시 뒤의 줄바꿈도 줄 잇기로 이음 | adversarial | mr119-52 | sh 1/694 · ps1 pwsh 7 1/721 · PS 5.1 1/721 |
| adv-tag-any | `tag`의 두 읽기 예외(맨 끝 · 목록 옵션)를 함께 지움(ID 없는 옛 케이스도 붉음 — M119 표와 같음) | adversarial | mr119-31;mr119-32;mr119-68;mr119-75;mr119-76;mr119-90;mr119-91;mr119-118;mr119-121;mr119-122;mr120-27;mr120-46 | sh 13/694 · ps1 pwsh 7 13/721 · PS 5.1 13/721 |
| n-dd | 변수 표지 대괄호에서 `$` `^`를 뺌 | broken | mr120-00;mr120-02;mr120-22 | sh 3/694 · ps1 pwsh 7 3/721 · PS 5.1 3/721 |
| n-dd-d | 변수 표지 대괄호에서 `$`만 뺌 | broken | mr120-00 | sh 1/694 · ps1 pwsh 7 1/721 · PS 5.1 1/721 |
| n-dd-c | 변수 표지 대괄호에서 `^`만 뺌 | broken | mr120-02;mr120-22 | sh 2/694 · ps1 pwsh 7 2/721 · PS 5.1 2/721 |
| n-na | 표지 `$` 뒤 ASCII 밖 글자(`NA`)를 지움 | broken | mr120-06 | sh 1/694 · ps1 pwsh 7 1/721 · PS 5.1 1/721 |
| n-at | 표지 낱말 머리의 `@`(`AT` · 스플랫)를 지움 | broken | mr120-04 | sh 1/694 · ps1 pwsh 7 1/721 · PS 5.1 1/721 |
| n-cm | 표지 공백 · 연산자 · 줄 끝에 닿은 쉼표(`CM`)를 지움 | broken | mr120-08;mr120-11 | sh 2/694 · ps1 pwsh 7 2/721 · PS 5.1 2/721 |
| dl-off | 지운 읽기 두 규칙을 모두 돌지 않음 | broken | mr120-08;mr120-12;mr120-15;mr120-17;mr120-18;mr120-19;mr120-20;mr120-22;mr120-34;mr120-35;mr120-36;mr120-64;mr120-65;mr121-22;mr121-31;mr121-43;mr121-44;mr121-45 | sh 18/694 · ps1 pwsh 7 18/721 · PS 5.1 18/721 |
| dl-bash | 지운 읽기 bash 규칙만 돌지 않음 | broken | mr120-17;mr121-31 | sh 2/694 · ps1 pwsh 7 2/721 · PS 5.1 2/721 |
| dl-ps | 지운 읽기 PowerShell 규칙만 돌지 않음 | broken | mr120-08;mr120-20;mr120-22;mr121-22;mr121-43;mr121-44;mr121-45 | sh 7/694 · ps1 pwsh 7 7/721 · PS 5.1 7/721 |
| dl-subst | 두 규칙의 `$( )` 패턴(`DS` · `bagDelSub`)을 빈 `$()`만 지우게 좁힘 | broken | — | sh 0/694 · ps1 pwsh 7 0/721 · PS 5.1 0/721 |
| dl-brace | 두 규칙에서 `${…}` 지우기를 뺌 | broken | mr121-43;mr121-44;mr121-45 | sh 3/694 · ps1 pwsh 7 3/721 · PS 5.1 3/721 |
| dl-btick | bash 규칙에서 백틱 쌍 패턴(`DT` · `bagDelTick`)을 돌지 않음 | broken | — | sh 0/694 · ps1 pwsh 7 0/721 · PS 5.1 0/721 |
| dl-pos | bash 규칙에서 `$` 뒤 숫자 · 특수 매개변수 지우기를 뺌 | broken | mr120-17;mr121-31 | sh 2/694 · ps1 pwsh 7 2/721 · PS 5.1 2/721 |
| dl-var | bash 규칙에서 `$이름` 지우기를 뺌 | broken | mr121-31 | sh 1/694 · ps1 pwsh 7 1/721 · PS 5.1 1/721 |
| dl-pscaret | PowerShell 규칙에서 `$$` `$^` `$?` 지우기를 뺌 | broken | mr120-22 | sh 1/694 · ps1 pwsh 7 1/721 · PS 5.1 1/721 |
| dl-psvar | PowerShell 규칙에서 `$` 뒤 이름 글자 줄 지우기를 뺌 | broken | mr120-20;mr121-22 | sh 2/694 · ps1 pwsh 7 2/721 · PS 5.1 2/721 |
| dl-psq | PowerShell 규칙의 이름 글자에서 `?`를 뺌(M120 꼴) | broken | mr121-22 | sh 1/694 · ps1 pwsh 7 1/721 · PS 5.1 1/721 |
| dp-btick | PowerShell 규칙의 `${…}`가 백틱에서 멈추지 않음(M120 꼴 — 라운드 3 차단 2) | broken | mr121-45 | sh 1/694 · ps1 pwsh 7 1/721 · PS 5.1 1/721 |
| dp-open | PowerShell 규칙의 `${…}`가 안쪽 `{`에서 멈추지 않음(재작업 2 꼴) | broken | mr121-45 | sh 1/694 · ps1 pwsh 7 1/721 · PS 5.1 1/721 |
| dl-comma | PowerShell 규칙에서 쉼표 지우기를 뺌 | broken | mr120-08;mr121-43;mr121-44;mr121-45 | sh 4/694 · ps1 pwsh 7 4/721 · PS 5.1 4/721 |
| dl-nomark | 구성을 자리표 없이 곧바로 지움(지운 자리에서 글자가 붙음) | broken | mr120-30 | sh 1/694 · ps1 pwsh 7 1/721 · PS 5.1 1/721 |
| dl-prestrip-dollar | sh 사본 지운 읽기 거름에서 `$` 떼기를 뺌(ps1은 바꾸지 않음) | broken | mr120-34;mr120-35;mr120-36 | sh 3/694 · ps1 pwsh 7 0/721 · PS 5.1 0/721 |
| dt-escape | 백틱 쌍 패턴이 쌍 안의 역슬래시 이스케이프를 건너지 않음 | broken | — | sh 0/694 · ps1 pwsh 7 0/721 · PS 5.1 0/721 |
| ds-quote | `$( )` 패턴이 따옴표 문자열을 건너지 않음(M120 재작업 2 꼴) | broken | — | sh 0/694 · ps1 pwsh 7 0/721 · PS 5.1 0/721 |
| db-quote | bash 규칙의 `${…}` 패턴이 따옴표 문자열을 건너지 않음(M120 재작업 2 꼴) | broken | — | sh 0/694 · ps1 pwsh 7 0/721 · PS 5.1 0/721 |
| cn-reading | sh 사본이 지운 명령의 줄 잇기를 원래 명령에서만 봄(ps1은 바꾸지 않음) | broken | mr120-64 | sh 1/694 · ps1 pwsh 7 0/721 · PS 5.1 0/721 |
| d2-seed | sh 사본이 명령에 든 U+0002를 자리표로 보지 않음(ps1은 바꾸지 않음) | broken | mr120-65 | sh 1/694 · ps1 pwsh 7 0/721 · PS 5.1 0/721 |
| pc-off | 조각 읽기를 돌지 않음 | broken | mr120-29;mr120-37;mr120-38;mr120-39;mr120-40;mr120-41;mr120-42;mr120-43;mr120-44;mr120-51;mr120-52;mr120-53;mr120-54;mr120-55;mr120-56;mr120-57;mr120-58;mr120-59;mr120-60;mr120-61;mr120-62;mr120-63;mr120-66;mr120-67;mr120-70;mr120-74;mr120-76;mr120-77;mr120-78;mr120-79;mr120-80;mr120-81;mr120-82;mr120-83;mr120-84;mr121-00;mr121-01;mr121-02;mr121-03;mr121-04;mr121-05;mr121-06;mr121-07;mr121-08;mr121-09;mr121-10;mr121-11;mr121-12;mr121-13;mr121-14;mr121-15;mr121-16;mr121-17;mr121-18;mr121-19;mr121-20;mr121-24;mr121-34;mr121-35;mr121-36;mr121-37;mr121-38;mr121-39;mr121-40;mr121-46 | sh 65/694 · ps1 pwsh 7 65/721 · PS 5.1 65/721 |
| pc-paren | 조각 읽기가 `$(`를 여는 글자로 보지 않음 | broken | mr120-29;mr120-37;mr120-38;mr120-39;mr120-40;mr120-42;mr120-43;mr120-51;mr120-52;mr120-53;mr120-54;mr120-55;mr120-56;mr120-57;mr120-58;mr120-59;mr120-60;mr120-61;mr120-62;mr120-63;mr120-66;mr120-67;mr120-70;mr120-76;mr120-77;mr120-78;mr120-79;mr120-80;mr120-81;mr120-82;mr120-83;mr120-84;mr121-00;mr121-01;mr121-02;mr121-03;mr121-04;mr121-05;mr121-09;mr121-10;mr121-11;mr121-12;mr121-13;mr121-14;mr121-15;mr121-16;mr121-18;mr121-19;mr121-20;mr121-24;mr121-34;mr121-35;mr121-36;mr121-37;mr121-38;mr121-39;mr121-40;mr121-46 | sh 58/694 · ps1 pwsh 7 58/721 · PS 5.1 58/721 |
| pc-brace | 조각 읽기가 `${`를 여는 글자로 보지 않음 | broken | mr120-74;mr121-06;mr121-07;mr121-08 | sh 4/694 · ps1 pwsh 7 4/721 · PS 5.1 4/721 |
| pc-btick | 조각 읽기가 백틱을 여는 · 닫는 글자로 보지 않음(지우기만 함) | broken | mr120-41;mr120-44;mr121-17 | sh 3/694 · ps1 pwsh 7 3/721 · PS 5.1 3/721 |
| pc-close-last | 닫는 글자를 여는 글자마다 처음 것 하나만 후보로 봄(모든 후보를 보지 않음) | broken | mr120-29;mr120-37;mr120-38;mr120-39;mr120-41;mr120-42;mr120-43;mr120-44;mr120-51;mr120-52;mr120-53;mr120-54;mr120-55;mr120-56;mr120-57;mr120-58;mr120-59;mr120-60;mr120-61;mr120-62;mr120-63;mr120-70;mr120-74;mr120-76;mr120-77;mr120-78;mr120-79;mr120-80;mr120-81;mr120-84;mr121-00;mr121-01;mr121-02;mr121-03;mr121-04;mr121-05;mr121-06;mr121-07;mr121-09;mr121-12;mr121-16;mr121-17;mr121-18;mr121-20;mr121-34;mr121-39;mr121-40 | sh 47/694 · ps1 pwsh 7 44/721 · PS 5.1 44/721 |
| pc-several | 한 번 갈린 낱말의 나머지를 다음 여는 글자로 넘기지 않음(걸침 하나만) | broken | mr121-09 | sh 1/694 · ps1 pwsh 7 1/721 · PS 5.1 1/721 |
| pc-whole | `$(` · `${` 바로 앞에 선 통째 쓰기 낱말을 세지 않음 | broken | mr120-66;mr120-67;mr120-82;mr120-83;mr121-08;mr121-35 | sh 6/694 · ps1 pwsh 7 6/721 · PS 5.1 6/721 |
| pc-mark | 이름 자리표가 든 통째 쓰기 낱말을 세지 않음(지운 읽기에만 맡김) | broken | mr121-19;mr121-24;mr121-46 | sh 3/694 · ps1 pwsh 7 3/721 · PS 5.1 3/721 |
| pc-git | 갈린 git 낱말을 세지 않음 | broken | mr121-10;mr121-11;mr121-12;mr121-36;mr121-37 | sh 5/694 · ps1 pwsh 7 5/721 · PS 5.1 5/721 |
| pc-gs | 갈린 git 낱말 뒤의 통째 쓰기 낱말을 세지 않음 | broken | mr121-10;mr121-11;mr121-36;mr121-37;mr121-38 | sh 5/694 · ps1 pwsh 7 5/721 · PS 5.1 5/721 |
| pc-gitbs | git 낱말에서 역슬래시를 지운 읽기를 하지 않음(재작업 1 전의 꼴 — 리뷰 라운드 0 차단 1) | broken | mr121-34;mr121-35;mr121-36;mr121-37;mr121-38;mr121-39;mr121-40 | sh 7/694 · ps1 pwsh 7 7/721 · PS 5.1 7/721 |
| pc-gitbs-cut | 역슬래시를 지운 git 조각이 갈린 낱말의 뒤 조각이 되지 않음 | broken | mr121-36 | sh 1/694 · ps1 pwsh 7 1/721 · PS 5.1 1/721 |
| pc-order | 쓰기 낱말이 git 낱말 앞에 서도 셈 | adversarial | mr121-28;mr121-41 | sh 2/694 · ps1 pwsh 7 2/721 · PS 5.1 2/721 |
| pc-cont | 조각 읽기가 줄 잇기를 이은 읽기를 하지 않음 | broken | mr121-18;mr121-46 | sh 2/694 · ps1 pwsh 7 2/721 · PS 5.1 2/721 |
| pc-commaj | sh 사본의 조각 읽기가 이은 줄의 머리 공백에 닿은 쉼표를 보지 않음(ps1은 바꾸지 않음) | broken | mr121-46 | sh 1/694 · ps1 pwsh 7 0/721 · PS 5.1 0/721 |
| sc-curly | sh 사본의 낱말 스캐너가 둥근 따옴표를 따옴표로 바꾸지 않음(ps1은 바꾸지 않음) | broken | mr121-47 | sh 1/694 · ps1 pwsh 7 0/721 · PS 5.1 0/721 |
| pc-ps | 조각 읽기의 PowerShell 규칙을 돌지 않음 | broken | mr121-20 | sh 1/694 · ps1 pwsh 7 1/721 · PS 5.1 1/721 |
| pc-kind | 닫는 글자의 종류를 가리지 않음(`)`가 `${`도 닫음) | adversarial | mr121-27 | sh 1/694 · ps1 pwsh 7 1/721 · PS 5.1 1/721 |
| pc-quote | 조각 읽기가 작은따옴표 안의 글자를 건너뜀(문맥을 따르는 꼴) | broken | mr120-61;mr120-76;mr120-77;mr120-78;mr120-79;mr120-80;mr120-81;mr121-00;mr121-01;mr121-02;mr121-03;mr121-04;mr121-05;mr121-13;mr121-14;mr121-15;mr121-17 | sh 11/694 · ps1 pwsh 7 16/721 · PS 5.1 16/721 |
| adv-pc-any | 조각이 여는 글자 · 닫는 글자에 붙지 않아도 셈(조각 앞뒤의 공백을 건넘) | adversarial | mr121-32 | sh 1/694 · ps1 pwsh 7 1/721 · PS 5.1 1/721 |

<!-- reversal-table:end -->

ps1 드라이버는 `A(impl) blocks commit` · `A(impl) blocks tag` 두 줄의 명령을 러너 변수에서 풀지 못해 빈 명령으로 먹입니다. 그래서 ps1 열의 721 가운데 이 둘은 기준선부터 판정을 묻지 않고, 어느 행의 수에도 들지 않습니다(재작업 1 전의 표도 같습니다). 두 케이스는 `tests/multi-repo` 자체에서는 초록입니다.

**「본 검사」 목록** — 이 사이클의 49케이스 가운데 자기 하나만 붉는 행을 가진 열하나입니다. 나머지는 이렇습니다.
- 막음 케이스는 같은 판정 자리를 다른 케이스와 나눕니다. `00` ~ `05` · `13` ~ `17`은 `pc-quote`(작은따옴표를 따라가는 꼴로 되돌림)와 `pc-paren`에서, `06` ~ `08`은 `pc-brace`에서, `10` ~ `12`는 `pc-git`에서, `34` ~ `40`은 `pc-gitbs`에서 함께 붉습니다. 이 사이클의 목적이 그 문맥 흉내를 없앤 것이라, 문맥 꼴마다 따로 깰 판정 자리가 없습니다.
- 통과 쪽 가운데 `25` · `26` · `29` · `30` · `42`는 어느 행에서도 붉지 않습니다. 조각이 구분자를 건너뛰거나(`25`) 닫는 글자가 앞에 서거나(`26`) 낱말이 더 길거나(`29`) 갈린 낱말이 없는(`30` · `42`) 읽기이고, 판정을 새로 넓히는 편집을 막는 통제입니다. `27` · `32`는 각자 `pc-kind` · `adv-pc-any`에서 혼자 붉고, `28` · `41`은 `pc-order`에서 함께 붉습니다. `36`은 `pc-gitbs-cut`에서 혼자 붉습니다.
- 재작업 3의 여섯 가운데 `45`는 `dp-btick` · `dp-open`에서, `46`은 `pc-commaj`에서, `47`은 `sc-curly`에서 혼자 붉습니다. `43` · `44`는 `dl-brace` · `dl-comma`에서 `45`와 함께 붉습니다. `18`은 재작업 2까지 `pc-cont`에서 혼자 붉었지만, 이제 `46`이 같은 자리(조각 읽기가 줄 잇기를 이은 읽기)에서 함께 붉어 목록에서 뺐습니다. `48`은 어느 행에서도 붉지 않는 음성 통제입니다. 제곱을 없앤 편집은 판정이 아니라 시간을 바꾸므로 행이 없고, 지연 표의 새 네 꼴이 봅니다.

**단독으로 붉지 않는 행**(세 요소)
- **`dl-subst` · `dl-btick` · `dt-escape` · `ds-quote` · `db-quote`** — 어느 꼴: `$( )` · 백틱을 지우는 패턴을 없애거나, 그 둘과 bash 규칙의 `${…}`를 M120의 앞 꼴로 되돌린 다섯입니다(재작업 2까지는 `dp-btick` · `dl-brace`도 여기 있었지만 `git push,${x}`가 반례였습니다 — 리뷰 라운드 2 권장 4). 왜: 이 패턴이 지우는 구성은 모두 여는 글자로 시작합니다. 명령에 여는 글자가 있으면 조각 읽기가 반드시 돌고, 패턴이 어디서 닫든 그 자리는 조각 읽기가 보는 후보에 들어 있습니다. PowerShell의 `${…}`가 쉼표 뒤에 선 꼴은 예외입니다. 낱말을 가르지 않아 조각 읽기가 보지 않고, 지운 뒤에야 쉼표가 줄 끝에 닿습니다. 재작업 1 전에는 이 까닭이 거짓이었습니다 — 조각 읽기가 역슬래시가 든 git 낱말을 못 봐서, `dl-subst`가 `g\it pu$(true)sh`를, `dl-btick`이 `` g\it pu`true`sh ``를 풀었습니다(리뷰 라운드 0 권장 3). 반례 시도(재작업 3 사본): 다섯 사본에 153,590꼴을 mawk로 먹였습니다. `dl-btick` · `dt-escape` · `db-quote`는 원본만 막는 꼴이 0이고, `dl-subst`는 32, `ds-quote`는 16입니다. 겹친 것을 빼면 16꼴이고, 실제 세 셸에서 재면 모두 쓰기가 아닌 과잉입니다. 반례 시도(재작업 1 사본): 740케이스와 92,521꼴(앞의 집합에 ⑷축을 더함)을 sh 사본에 먹여 원본만 막는 꼴 0을 얻었습니다. 리뷰의 퍼즈까지 넣은 8,563꼴을 ps1 사본(pwsh 7)에 먹이면 `dl-subst`가 셋, `ds-quote`가 하나를 풉니다. 겹치는 것을 빼면 세 꼴이고, sh 사본도 똑같이 답합니다(예: `` g$(true)it.exe -C . ta$env:q\ `` 줄바꿈 `g`). 셋 다 세 셸에서 쓰기가 아닌 과잉입니다. 지운 뒤에 줄을 이어야 낱말이 되는 꼴이라, 줄을 먼저 잇는 조각 읽기에는 이름이 다음 줄까지 이어집니다. 이 패턴들을 지우는 것은 후속 1에 적었습니다.
- **`m-pbrace` · `m-psblk` · `rw3-wword` · `rw3-tail-redir`** — M119와 같은 까닭으로 0입니다(M119 impl 보고서의 같은 항). 이 사이클은 네 검사를 건드리지 않았습니다. `rw3-wword` · `rw3-tail-redir`은 재작업 1 전에 9만 꼴에서 잰 값으로 원본만 막는 꼴이 736 · 3 있습니다(`git )tag` · `git git tag -l tag$x?<`). 어느 것도 셸에서 쓰기로 돌지 않는 꼴로 보여 케이스로 고정하지 않았습니다(정답은 재지 않았습니다).
- **sh 열과 ps1 열이 다른 행** — `dl-prestrip-dollar` · `cn-reading` · `d2-seed`는 sh 사본에만 있는 자리라 ps1 열이 0입니다. `pc-close-last`(46 · 44 · 44)와 `pc-quote`(11 · 16 · 16)는 두 사본의 구조가 달라 같은 뜻의 편집이 조금 다른 범위를 깹니다. `rw3-tail-bt`(4 · 3 · 3)는 M119 표와 같습니다.

`adversarial` 행은 M119의 셋(`adv-nomark` · `adv-even-join` · `adv-tag-any`)과 `rw3-bt-eos`, 이 사이클의 `pc-order`(차례를 보지 않음) · `pc-kind`(닫는 글자 종류를 가리지 않음) · `adv-pc-any`(닫는 글자 뒤의 공백을 건넘)입니다. 셋 다 판정을 더 막는 쪽으로 넓히는 편집이고, 음성 통제가 뭅니다.

## 미해결·후속 메모

1. **지운 읽기의 치환 패턴 셋이 덮였습니다** — `DS` · `DR` · `DT`(ps1의 `bagDelSub` · `bagDelTick` · bash 규칙의 중괄호 갈래)는 잰 꼴에서 실제 쓰기를 더 막지 않습니다(위 「단독으로 붉지 않는 행」). 이 값은 재작업 1의 역슬래시 읽기에 기댑니다. 패턴을 지울 때는 git 낱말의 모양 축과 재작업 3의 새 퍼즈까지 다시 재야 합니다. PowerShell 규칙의 `${…}` 갈래(`DP` · `bagDelPs`)는 덮이지 않았습니다 — `git push,${x}`는 이 갈래만 막습니다(리뷰 라운드 2 권장 4).
2. **제어 글자와 CR의 갈림** — 낱말에 붙은 U+0001 ~ U+0003에서 pwsh 7이, 쓰기 낱말이 쉼표와 CR로 끝나는 명령(`git tag,` CR LF · `echo a;git push,` CR)에서 Git Bash gawk가 다른 환경과 다르게 답합니다(무작위 56,000꼴에서 12꼴). 그 두 꼴은 쓰기가 아니지만 `git push,` CR LF `echo hi`와 `git push,$x` CR LF `echo hi`는 PS 5.1에서 쓰기이고 Git Bash gawk만 막습니다(리뷰 라운드 3). M120 재작업 3 사본에도 있던 갈림입니다. pwsh 7 쪽은 문자열 비교가 제어 글자를 무시하는 성질로 보이고, 이번에 새 코드에서는 글자 코드 비교로 피했습니다. 기존 코드의 비교 자리는 훑지 않았습니다.
3. **과잉이 넓어졌습니다** — `git tag$(x) -l` · `x=$(git tag$x -l)` 같은 읽기가 막힙니다. 일상 읽기 53꼴에는 없습니다. 실제 사용에서 걸리면 표지가 든 부분을 나눠 돌리면 됩니다.
4. **macOS awk** — 새 함수는 BWK awk에서 재지 않았습니다. 릴리즈 PR의 CI `posix` 잡 macOS 레그가 92칸의 rc와 multi-repo 케이스를 냅니다.
5. **평범한 문법으로 닿는 놓침** — PowerShell의 `$null=git push` · `git @('push','origin')` · `git '--no-pager'push` · `git push,""`, bash의 `git {push,origin}` · `git$IFS'push'`, 세 셸 모두의 `git push.exe`는 v2.78.0부터 통과합니다(리뷰 라운드 0 권장 2 · 5, 라운드 1 차단 2 · 권장 3). 규약에 경계로 적었습니다. 리뷰는 PowerShell 쪽을 한 묶음으로 다음 마일스톤 1순위에 권했습니다.
6. **ps1 사본의 지연은 하니스가 지키지 않습니다** — `tests/guard-latency`는 sh 사본만 재고 CI도 그렇습니다. ps1 사본에 제곱 꼴이 다시 들어와도 붉는 자리가 없습니다. 판정 정규식을 고칠 때는 위 「훑어서 찾은 것」(재작업 3)과 「제곱 꼴 찾기」(재작업 2)를 다시 돌리는 것이 지금의 방법입니다.

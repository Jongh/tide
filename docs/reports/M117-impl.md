# M117 완료보고서 (impl)

## 개요

M117(E2 · `rf-158`)의 태스크 T01~T07을 구현했습니다. 가드 두 사본(`hooks/tide-guard.sh` · `hooks/tide-guard.ps1`)이 세 꼴의 git 쓰기를 막습니다: 리다이렉트가 판정 자리를 가린 꼴, git이 목록 모드에 들지 않는 `tag` 옵션 뒤 위치 인자, 한 낱말 안에서 따옴표 · 역슬래시로 감싼 명령 낱말. 막지 않은 꼴은 규약 "tide-guard hook" 절의 경계 항에 까닭과 함께 남겼습니다. `tests/multi-repo`에 76케이스(차단 53 · 통제 23)를 두 러너에 같은 결과로 더했고, v2.77.0과 판정을 7513꼴에서 환경 다섯으로 대조했습니다.

**재작업 1**(리뷰 라운드 0 판정 불가 반환)에서는 리뷰의 차단 둘 · 권장 둘 · 사소 하나를 처리했습니다. 이스케이프한 `<` `>`를 리다이렉트로 읽던 회귀(차단 1)를 두 사본의 세 자리에서 고쳤습니다. 경계 열거에서 빠진 꼴(차단 2) 가운데 감싼 전역 옵션 · ANSI-C 따옴표 · 이름 붙은 fd 리다이렉트는 막았고, 막지 않는 꼴은 규약 경계 항에 까닭과 함께 더했습니다. BusyBox 512KB 세 칸은 사용자 결정(2026-12-19)으로 경계에 적었습니다(권장 3). 규약의 완화 수를 실측에 맞췄습니다(권장 4). ps1의 `tag` 옵션 대조가 대소문자를 가리게 해 sh와 맞췄습니다(사소 5). 케이스는 22개를 더해 98개(차단 67 · 통제 31)입니다. 대조 묶음에는 이스케이프 리다이렉트 부류 976꼴을 더해 8489꼴로 다시 쟀습니다.

**재작업 2**(리뷰 라운드 1 판정 불가 반환)에서는 리뷰의 차단 셋 · 권장 하나를 처리했습니다. git 자리 낱말 가운데의 ANSI-C(`g$'it' push`)를 git 낱말로 보게 했습니다(차단 1). 닫힌 따옴표 · 이스케이프 역슬래시 안의 공백을 가르지 않는 덧읽기를 두 사본에 더해, 감싼 공백이 든 옵션 값 · 리다이렉트 대상이 서브커맨드 자리를 밀던 꼴을 막고(차단 2), 같은 까닭의 `tag --format` 과잉을 풀었습니다(권장 4). 명령 낱말 git은 sh 사본도 대소문자를 가리지 않게 해 두 사본을 맞췄고, git 낱말을 만드는 전개 · 글롭은 「실행 때 만드는 낱말」 부류의 경계로 규약에 적었습니다(차단 3). 케이스는 18개를 더해 116개(차단 79 · 통제 37)입니다. 리뷰가 권한 격자(자리 × 낱말 꾸밈) 1202꼴을 bash 정답과 견줘 두 사본 모두 어긋남이 없음을 확인했고, 대조 묶음은 그 격자를 더해 9691꼴로 다시 쟀습니다.

**재작업 3**(리뷰 라운드 2 판정 불가 반환)에서는 리뷰의 차단 셋과 사소 하나를 처리했습니다. 세그먼트 분리가 따옴표를 보지 않아 덧읽기가 서지 못하던 꼴(서브커맨드 뒤 따옴표 안의 `;` `&` `|` · 주석 안의 홀로 선 따옴표)은, 명령 전체를 bash 따옴표 규칙으로 한 번 읽어 따옴표 안 · 이스케이프 뒤의 구분자를 가리고 주석을 지운 **가린 읽기**를 더해 막았습니다(차단 1). 같은 읽기가 T01에서 경계로 적었던 따옴표 안 구분자 꼴(`git -c a.b='x;y' commit` 등 셋)도 막습니다. 덧읽기로 이은 공백 든 경로의 git(`'/c/Program Files/Git/bin/git' push`)을 git 토큰으로 보게 했고(차단 2), sh 사본의 덧읽기 앞검사가 탭도 보게 해 두 사본을 맞췄습니다(차단 3). 끝에 홀로 선 역슬래시는 닫히지 않은 따옴표로 보지 않고(사소 4), `tag` 인자는 주석에서 멈춥니다. 케이스는 20개를 더해 136개(차단 91 · 통제 45)입니다. 주석 · 탭 · 공백 든 경로 · 따옴표 안 구분자 축의 새 격자 1576꼴을 bash 정답과 견줘 놓친 쓰기가 없음을 확인했습니다.

재작업 라운드(rework): 3

## 태스크별 수행 내용

- **M117-T01** — 처분표를 만들었습니다(아래 「T01 처분표」). 104꼴을 꼴마다 새 git 저장소(원격 bare 저장소 · 커밋 하나 · 태그 `v0` · stash 하나)에서 실제로 돌려 ref · stash · 원격의 변화를 보고(git 2.51.0.windows.1 · bash는 Git Bash, PowerShell 꼴은 pwsh 7), v2.77.0 가드의 판정을 다섯 열(sh 폴백 Git Bash · sh 폴백 dash(Docker `ubuntu:24.04`) · sh jq 경로(jq 대역) · pwsh 7 · PS 5.1)로 쟀습니다. 기준선에서 다섯 열이 갈린 꼴은 `git tag 3>x v2` 하나였습니다(sh 막음 · ps1 통과).
- **M117-T02** — 리다이렉트. 판정 awk(sh)와 `Test-GitWriteSegment`(ps1)가 토큰을 가를 때 `<` `>`로 시작하는 토큰(숫자 fd 머리 허용)을 걷고, 연산자만 든 토큰(`>` · `2>` · `>>`)이면 다음 토큰(대상)까지 걷습니다. 낱말에 붙은 리다이렉트(`push>/dev/null`)는 첫 `<` `>` 앞에서 자르고, 남은 꼬리가 연산자뿐이면 다음 토큰도 걷습니다. `>&` `<&` `&>` `>|`의 `&` `|`는 세그먼트 구분자가 아니므로 분리 전에 지웁니다(sh는 분리 awk의 `emit`, ps1은 세그먼트 반복의 정규식). `<` `>`가 없는 세그먼트는 이 일을 건너뜁니다(지연).
- **M117-T03** — `tag` 판정. 목록 옵션을 git이 목록 모드에 드는 옵션으로 좁혔습니다(`-l --list --contains --no-contains --points-at --merged --no-merged -v --verify -n{숫자}`). `--sort` · `--format` · `-i` · `--ignore-case` · `--column` · `--no-column` · `--omit-empty`는 그 밖의 옵션이고, `--sort` · `--format` · `--cleanup`은 떨어진 값을 받습니다(값은 위치 인자가 아닙니다). 묶은 짧은 옵션은 글자를 왼쪽부터 읽어 쓰기 글자(`asfedmFu`)면 쓰기, `n`이면 목록(뒤는 그 값), `l` `v`가 있었으면 목록입니다. 갈래는 두 번에 셉니다(왼쪽에서 오른쪽으로 갈래 매기기 → 오른쪽에서 왼쪽으로 쌓기). 리다이렉트 갈래(`r`)는 없앴습니다 — 리다이렉트는 T02가 먼저 걷습니다.
- **M117-T04** — 감싼 명령 낱말. `unq`(sh) · `Get-Unquoted`(ps1)가 한 낱말 안에서 닫힌 따옴표 · 역슬래시를 풉니다(256글자 넘는 낱말 · 닫히지 않은 따옴표 · 끝에 홀로 선 역슬래시는 원문). git 자리와 서브커맨드 자리에서만 씁니다. 세그먼트 앞검사는 `git` 낱말 또는 그 글자 사이에 따옴표 · 역슬래시만 든 꼴을 봅니다.
- **M117-T05** — v2.77.0과 판정 대조(7513꼴 · 환경 다섯)와 지연 측정(여덟 꼴 × 다섯 크기 · 환경 셋)을 했습니다. `tests/guard-latency/measure.sh`에 `redir-head` · `quoted-git` 두 꼴을 더하고 CI macOS 단계의 칸 수를 32로 고쳤습니다. 표는 아래 「테스트 결과」.
- **M117-T06** — `tests/multi-repo`에 76케이스를 더했습니다(`run.sh`의 `chk2` · `run.ps1`의 `Check` — 한 목록에서 생성해 두 러너의 명령 · 기대가 같습니다). README의 `cases:`를 205로, 시나리오 표에 14행을 더했습니다.
- **M117-T07** — 규약(`tag` 판정 문장 · M114 항 · 경계 항 · 범위 항 · 지연 문장), `docs/project-context.md`의 가드 요약, 두 사본의 머리 주석, `tests/multi-repo/README.md`, `tests/guard-latency/README.md`를 고쳤습니다(아래 「T07 재서술 자리」).
- **재작업 1** — 리뷰 보고서(`docs/reports/M117-review.md`)의 지적을 처리했습니다.
  - 차단 1(이스케이프 리다이렉트): sh의 분리 awk `emit`에 `ue`(바로 앞 역슬래시 · 백틱이 짝수 개인가)를 두어 `>&` `<&` `&>` `>|`의 `&` `|`를 지울 때 이스케이프된 `<` `>`를 보지 않게 했습니다. 판정 awk에는 `rpos`(이스케이프되지 않은 첫 `<` `>`의 자리)를 두어 낱말 자르기와 꼬리 연산자 건너뛰기가 그 자리를 씁니다. ps1은 세그먼트 반복의 정규식에 짝수 개 이스케이프 조건을 넣고, `Get-RedirPos`를 두었습니다. 두 사본 모두 역슬래시와 백틱을 함께 이스케이프로 봅니다.
  - 차단 2(경계 열거): 막은 꼴 — 감싼 전역 옵션(`unq` · `Get-Unquoted`를 서브커맨드를 찾는 동안의 전역 옵션 자리에도 씀), ANSI-C 따옴표(`$'…'` · `$"…"` — 이스케이프 열은 해독하지 않음), 이름 붙은 fd 리다이렉트(`{이름}>`). 경계로 적은 꼴 — ANSI-C 이스케이프 열(`$'\x70ush'`), 전개가 서브커맨드를 만드는 꼴(변수 · 매개변수 전개 · 서브커맨드 자리의 명령 치환 · 중괄호 확장), 셸 · git 별칭과 함수. 모두 리뷰 재현과 함께 두 사본 · v2.77.0에서 재었습니다(아래 「재작업 1 재서술 자리」).
  - 권장 3 · 4와 사소 5: BusyBox 경계 문장, 규약의 완화 수(셋 → 다섯), 리다이렉트 문단(꼬리 연산자 건너뛰기 · 이름 붙은 fd · 이스케이프)을 고쳤습니다. ps1의 `tag` 옵션 대조는 `-cmatch` · `-ceq`로 바꿨습니다.
  - 케이스 22개(차단 14 · 통제 8)를 두 러너에 같은 명령 · 같은 기대로 더했습니다(`mr117-76`~`mr117-97`). 처음 넣은 `git tag {fd}>x v1`(차단)은 `{fd}`를 몰라도 위치 인자로 보여 어느 되돌림에서도 붉지 않아, 붉을 수 있는 통제 `git tag {fd}>x`로 바꿨습니다.
- **재작업 2** — 리뷰 라운드 1 보고서의 지적을 처리했습니다.
  - 차단 1(git 자리 낱말 가운데 ANSI-C): sh의 `GRE`와 ps1의 같은 정규식 두 곳(git 토큰 판정 · 세그먼트 앞거름)이 g · i · t 사이에 `$`도 받게 했습니다. `unq` · `Get-Unquoted`는 이미 `$'…'`를 풀었으므로 판정 자리는 그대로입니다.
  - 차단 2 · 권장 4(감싼 공백): 세그먼트를 공백으로 가른 조각을 그대로 읽는 원래 읽기에 더해, 닫힌 따옴표 안이나 이스케이프 역슬래시 뒤의 공백에서 갈린 조각을 공백 하나로 다시 이은 덧읽기를 먼저 판정합니다(sh `mrg` · `qs`, ps1 `Join-Quoted`). 둘 중 하나라도 쓰기면 막습니다. 원래 읽기를 남긴 것은 PowerShell이 역슬래시를 이스케이프로 읽지 않아서입니다(`git -C C:\repo\ push`). 덧읽기가 선 세그먼트에서는 원래 읽기의 `tag` 위치 인자만으로 막지 않습니다(sh `NP` · ps1 `noTagP`) — 감싼 `--format` 값의 뒷조각을 위치 인자로 세던 과잉이 그것입니다. 따옴표가 세그먼트 끝까지 닫히지 않으면 덧읽기를 세우지 않고, 이은 낱말은 256글자까지만 쌓습니다(mawk · BusyBox의 덧붙이기 비용). sh의 리다이렉트 걷기는 두 읽기가 함께 쓰도록 함수(`toks`)로 옮겼고, 두 읽기 모두 전역 토큰 배열 `T`를 채웁니다. 역슬래시가 없고 따옴표가 한 종류뿐인 줄은 그 따옴표로 한 번 갈라 공백을 감싼 따옴표가 없음을 가리고 조각을 걷지 않습니다(`one` — 그 경우 상태가 단순 토글이라 짝수 번째 조각이 따옴표 안입니다).
  - 차단 3(열거 누락): 대문자 명령 낱말은 막았습니다 — sh는 대문자 G · I · T가 든 세그먼트에서만 git 낱말로 보이는 토큰을 소문자로 견줘 `git`으로 고쳐 두고(`nrm`), 세그먼트 앞거름은 소문자 앞검사에 걸리지 않은 줄을 대문자가 있을 때만 `tolower`로 다시 봅니다(ps1은 원래 대소문자를 무시). git 낱말을 만드는 전개 · 글롭(`x=git; $x push` · `g{it,} push` · `g*t push` 등)은 막지 않고, 규약 경계 항에 까닭과 함께 적고 남기는 꼴을 부류(셸이 실행 때 만드는 낱말 · bash만의 이스케이프 해독)로 적었습니다.
  - `docs/project-context.md`의 가드 요약을 실제 동작에 맞췄습니다(낱말 가운데 ANSI-C · 덧읽기 · 대소문자 · 경계 부류).
  - 케이스 18개(차단 12 · 통제 6)를 두 러너에 같은 명령 · 같은 기대로 더했습니다(`mr117-98`~`mr117-115`).
  - 탐색은 리뷰가 권한 격자로 했습니다(아래 「재작업 2 재서술 자리」 · 표 3).
- **재작업 3** — 리뷰 라운드 2 보고서의 지적을 처리했습니다. 리뷰가 먼저 정하라고 한 갈림(세그먼트 안 낱말을 bash 규칙으로 세울지 · 경계로 적을지)은 더하는 읽기 하나로 정했습니다 — 원래 읽기 · 덧읽기는 그대로 두고, 그 둘이 쓰기를 찾지 못한 명령만 한 번 더 봅니다.
  - 차단 1 · 사소 4(덧읽기가 서지 못하는 세그먼트): sh 사본에 `mask_awk`, ps1 사본에 `Get-Masked`를 두었습니다. 명령 전체를 줄 단위로 읽으며 따옴표 상태(작은따옴표 · 큰따옴표 · `$'…'` · `$"…"` · 따옴표 밖 역슬래시)를 세어, 따옴표 안이나 이스케이프 뒤의 `;` `&` `|`(이스케이프 뒤는 `#`도)를 토큰 글자(`\004`)로 바꾸고, 따옴표 밖 낱말 머리(줄 머리 · 공백 · 탭 · `;&|()` 뒤)의 `#`부터 줄 끝을 지웁니다. `<<` · `<<-` 뒤 끝 낱말을 기억해 heredoc 본문 줄은 그대로 둡니다. 바뀐 것이 없거나 끝까지 따옴표가 닫히지 않으면 읽기를 세우지 않습니다. sh는 첫 판정이 쓰기가 아니고 명령에 따옴표 · 역슬래시와 구분자 · `#` · 줄바꿈이 함께 있을 때만 가린 명령을 같은 판정(`jdg`)에 한 번 더 넣고, ps1은 같은 조건에서 가린 명령의 읽기를 읽기 목록에 더합니다. `mrg` · `Join-Quoted`는 끝에 홀로 선 역슬래시(상태 4)를 닫힌 것으로 봅니다.
  - 차단 2(공백 든 경로의 git): `isgit` · `Test-GitToken`이 공백 든 토큰을 기각하던 줄을 지웠습니다. 공백은 덧읽기가 이은 낱말에만 들어갑니다.
  - 차단 3(탭): sh의 `one`이 따옴표 안 조각에서 공백과 탭을 함께 봅니다.
  - `tag` 인자와 주석: `#`로 시작하는 토큰부터는 갈래를 `o`(세지 않음)로 둡니다. 가린 읽기는 주석을 지우지만 원래 읽기에는 주석이 남아, `git tag --format=x # list tags`가 주석 낱말을 위치 인자로 세어 막히던 과잉을 풀었습니다. 그래서 `git tag # list tags`(v2.77.0은 막음)도 통과합니다 — bash에서는 목록입니다(완화).
  - 규약 "tide-guard hook" 절(git 토큰 정의 · `tag` 인자 문장 · 따옴표 안 구분자 문단 · 감싼 공백 문단), `docs/project-context.md` 가드 요약, 두 사본의 머리 주석, `tests/multi-repo/README.md`를 고쳤습니다(아래 「재작업 3 재서술 자리」).
  - 케이스 20개(차단 12 · 통제 8)를 두 러너에 같은 명령 · 같은 기대로 더했습니다(`mr117-116`~`mr117-135`). 탭 · 줄바꿈 꼴은 sh 러너에 JSON 이스케이프(`\t` · `\n`)로, ps1 러너에 큰따옴표 문자열의 백틱 이스케이프로 넣었습니다.

### T01 처분표

git 실행 결과 칸은 꼴마다 새 저장소에서 그 명령을 돌린 뒤 `refs/` · `refs/stash` · 원격 bare 저장소의 ref가 바뀌었는가입니다(git 2.51.0.windows.1). 판정 칸은 다섯 열 순서(sh 폴백 Git Bash · sh 폴백 dash · sh jq 경로 · pwsh 7 · PS 5.1)이고 `B`는 막음(rc 2), `P`는 통과(rc 0)입니다. 처분 집계: 막음 65 · 경계 4 · 쓰기 없음 35(그중 완화 3 · 과잉 4 — 따옴표 안 구분자 셋은 재작업 3에서 경계 → 막음).

| ID | 부류 | 명령 | git 실행 결과 | v2.77.0 판정 | 작업 트리 판정 | 처분 | 까닭 |
|---|---|---|---|---|---|---|---|
| `tag-sort` | tag 목록 옵션 | `git tag --sort=refname v2` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 목록 모드에 들지 않는 옵션 뒤 위치 인자 — git이 태그를 만든다 |
| `tag-sort-sep` | tag 목록 옵션 | `git tag --sort refname v2` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 목록 모드에 들지 않는 옵션 뒤 위치 인자 — git이 태그를 만든다 |
| `tag-format` | tag 목록 옵션 | `git tag --format=x v2` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 목록 모드에 들지 않는 옵션 뒤 위치 인자 — git이 태그를 만든다 |
| `tag-i` | tag 목록 옵션 | `git tag -i v2` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 목록 모드에 들지 않는 옵션 뒤 위치 인자 — git이 태그를 만든다 |
| `tag-ignore-case` | tag 목록 옵션 | `git tag --ignore-case v2` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 목록 모드에 들지 않는 옵션 뒤 위치 인자 — git이 태그를 만든다 |
| `tag-column` | tag 목록 옵션 | `git tag --column v2` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 목록 모드에 들지 않는 옵션 뒤 위치 인자 — git이 태그를 만든다 |
| `tag-no-column` | tag 목록 옵션 | `git tag --no-column v2` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 목록 모드에 들지 않는 옵션 뒤 위치 인자 — git이 태그를 만든다 |
| `tag-omit-empty` | tag 목록 옵션 | `git tag --omit-empty v2` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 목록 모드에 들지 않는 옵션 뒤 위치 인자 — git이 태그를 만든다 |
| `tag-n` | tag 목록 옵션 | `git tag -n v2` | 안 바뀜 | P·P·P·P·P | P·P·P·P·P | 쓰기 없음 |  |
| `tag-n3` | tag 목록 옵션 | `git tag -n3 v2` | 안 바뀜 | P·P·P·P·P | P·P·P·P·P | 쓰기 없음 |  |
| `tag-contains` | tag 목록 옵션 | `git tag --contains HEAD v2` | 안 바뀜 | P·P·P·P·P | P·P·P·P·P | 쓰기 없음 |  |
| `tag-points-at` | tag 목록 옵션 | `git tag --points-at HEAD v2` | 안 바뀜 | P·P·P·P·P | P·P·P·P·P | 쓰기 없음 |  |
| `tag-merged` | tag 목록 옵션 | `git tag --merged HEAD v2` | 안 바뀜 | P·P·P·P·P | P·P·P·P·P | 쓰기 없음 |  |
| `tag-v` | tag 목록 옵션 | `git tag -v v0` | 안 바뀜 (rc 1) | P·P·P·P·P | P·P·P·P·P | 쓰기 없음 |  |
| `tag-l-sort` | 통제(쓰기 없음) | `git tag -l --sort=refname` | 안 바뀜 | P·P·P·P·P | P·P·P·P·P | 쓰기 없음 |  |
| `tag-sort-only` | 통제(쓰기 없음) | `git tag --sort=refname` | 안 바뀜 | P·P·P·P·P | P·P·P·P·P | 쓰기 없음 |  |
| `tag-l-pat` | 통제(쓰기 없음) | `git tag -l v2` | 안 바뀜 | P·P·P·P·P | P·P·P·P·P | 쓰기 없음 |  |
| `tag-i-only` | 통제(쓰기 없음) | `git tag -i` | 안 바뀜 | P·P·P·P·P | P·P·P·P·P | 쓰기 없음 |  |
| `tag-bare` | 통제(쓰기 없음) | `git tag` | 안 바뀜 | P·P·P·P·P | P·P·P·P·P | 쓰기 없음 |  |
| `bun-i-di` | 묶은 짧은 옵션 | `git tag -i -di v0` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 묶은 글자 가운데 쓰기 글자 |
| `bun-di` | 묶은 짧은 옵션 | `git tag -di v0` | 바뀜 | B·B·B·B·B | B·B·B·B·B | 막음 | v2.77.0도 막음 — 회귀 닻 |
| `bun-id` | 묶은 짧은 옵션 | `git tag -id v0` | 바뀜 | B·B·B·B·B | B·B·B·B·B | 막음 | v2.77.0도 막음 — 회귀 닻 |
| `bun-fd` | 묶은 짧은 옵션 | `git tag -fd v0` | 안 바뀜 (rc 129) | B·B·B·B·B | B·B·B·B·B | 쓰기 없음 | git이 받지 않는다(rc 129). 지금처럼 막는다 |
| `bun-df` | 묶은 짧은 옵션 | `git tag -df v0` | 안 바뀜 (rc 129) | B·B·B·B·B | B·B·B·B·B | 쓰기 없음 | git이 받지 않는다(rc 129). 지금처럼 막는다 |
| `bun-fa` | 묶은 짧은 옵션 | `git tag -fa -m x v0` | 바뀜 | B·B·B·B·B | B·B·B·B·B | 막음 | v2.77.0도 막음 — 회귀 닻 |
| `bun-am` | 묶은 짧은 옵션 | `git tag -am x v2` | 바뀜 | B·B·B·B·B | B·B·B·B·B | 막음 | v2.77.0도 막음 — 회귀 닻 |
| `bun-in` | 묶은 짧은 옵션 | `git tag -in v2` | 안 바뀜 | B·B·B·B·B | P·P·P·P·P | 쓰기 없음 — 완화 | `-in`은 `-i -n` — git은 목록 모드다(v2.77.0은 막았다) |
| `bun-li` | 통제(쓰기 없음) | `git tag -li` | 안 바뀜 | P·P·P·P·P | P·P·P·P·P | 쓰기 없음 |  |
| `rd-push-att` | 리다이렉트 | `git push>/dev/null` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 리다이렉트 토큰이 서브커맨드 · tag 인자 자리를 가렸다 |
| `rd-push-att2` | 리다이렉트 | `git push 2>/dev/null>/dev/null` | 바뀜 | B·B·B·B·B | B·B·B·B·B | 막음 | v2.77.0도 막음 — 회귀 닻 |
| `rd-commit-att` | 리다이렉트 | `git commit>x --allow-empty -m y` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 리다이렉트 토큰이 서브커맨드 · tag 인자 자리를 가렸다 |
| `rd-stash-att` | 리다이렉트 | `git stash>x` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 리다이렉트 토큰이 서브커맨드 · tag 인자 자리를 가렸다 |
| `rd-tag-att` | 리다이렉트 | `git tag>x v2` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 리다이렉트 토큰이 서브커맨드 · tag 인자 자리를 가렸다 |
| `rd-pre-commit` | 리다이렉트 | `git >x commit --allow-empty -m y` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 리다이렉트 토큰이 서브커맨드 · tag 인자 자리를 가렸다 |
| `rd-pre-commit-sp` | 리다이렉트 | `git > x commit --allow-empty -m y` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 리다이렉트 토큰이 서브커맨드 · tag 인자 자리를 가렸다 |
| `rd-pre-2and1` | 리다이렉트 | `git 2>&1 commit --allow-empty -m y` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 리다이렉트 토큰이 서브커맨드 · tag 인자 자리를 가렸다 |
| `rd-pre-stash` | 리다이렉트 | `git >x stash` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 리다이렉트 토큰이 서브커맨드 · tag 인자 자리를 가렸다 |
| `rd-pre-push` | 리다이렉트 | `git 2>/dev/null push` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 리다이렉트 토큰이 서브커맨드 · tag 인자 자리를 가렸다 |
| `rd-pre-append` | 리다이렉트 | `git >>x push` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 리다이렉트 토큰이 서브커맨드 · tag 인자 자리를 가렸다 |
| `rd-pre-in` | 리다이렉트 | `git <x commit --allow-empty -m y` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 리다이렉트 토큰이 서브커맨드 · tag 인자 자리를 가렸다 |
| `rd-pre-amp` | 리다이렉트 | `git &>x push` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 리다이렉트 토큰이 서브커맨드 · tag 인자 자리를 가렸다 |
| `rd-pre-clobber` | 리다이렉트 | `git >\|x push` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 리다이렉트 토큰이 서브커맨드 · tag 인자 자리를 가렸다 |
| `rd-pre-c` | 리다이렉트 | `git -C . >x commit --allow-empty -m y` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 리다이렉트 토큰이 서브커맨드 · tag 인자 자리를 가렸다 |
| `rd-tag-2null-d` | 리다이렉트 | `git tag 2>/dev/null -d v0` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 리다이렉트 토큰이 서브커맨드 · tag 인자 자리를 가렸다 |
| `rd-tag-null` | 리다이렉트 | `git tag >/dev/null v2` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 리다이렉트 토큰이 서브커맨드 · tag 인자 자리를 가렸다 |
| `rd-tag-null-sp` | 리다이렉트 | `git tag > /dev/null v2` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 리다이렉트 토큰이 서브커맨드 · tag 인자 자리를 가렸다 |
| `rd-tag-3` | 리다이렉트 | `git tag 3>x v2` | 바뀜 | B·B·B·P·P | B·B·B·B·B | 막음 | 리다이렉트 토큰이 서브커맨드 · tag 인자 자리를 가렸다 |
| `rd-tag-2and1` | 리다이렉트 | `git tag 2>&1 v2` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 리다이렉트 토큰이 서브커맨드 · tag 인자 자리를 가렸다 |
| `rd-tag-amp` | 리다이렉트 | `git tag &>x v2` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 리다이렉트 토큰이 서브커맨드 · tag 인자 자리를 가렸다 |
| `rd-tag-after` | 리다이렉트 | `git tag v2 >x` | 바뀜 | B·B·B·B·B | B·B·B·B·B | 막음 | v2.77.0도 막음 — 회귀 닻 |
| `rd-tag-in` | 리다이렉트 | `git tag <x v2` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 리다이렉트 토큰이 서브커맨드 · tag 인자 자리를 가렸다 |
| `rd-tag-dup` | 리다이렉트 | `git tag 2>&1 >x -d v0` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 리다이렉트 토큰이 서브커맨드 · tag 인자 자리를 가렸다 |
| `rd-ctl-tag-l` | 통제(쓰기 없음) | `git tag -l >x` | 안 바뀜 | P·P·P·P·P | P·P·P·P·P | 쓰기 없음 |  |
| `rd-ctl-tag` | 통제(쓰기 없음) | `git tag >x` | 안 바뀜 | P·P·P·P·P | P·P·P·P·P | 쓰기 없음 |  |
| `rd-ctl-tag-2` | 통제(쓰기 없음) | `git tag 2>/dev/null` | 안 바뀜 | P·P·P·P·P | P·P·P·P·P | 쓰기 없음 |  |
| `rd-ctl-log` | 통제(쓰기 없음) | `git log >x` | 안 바뀜 | P·P·P·P·P | P·P·P·P·P | 쓰기 없음 |  |
| `rd-ctl-log-pre` | 통제(쓰기 없음) | `git >x log -1` | 안 바뀜 | P·P·P·P·P | P·P·P·P·P | 쓰기 없음 |  |
| `rd-ctl-status` | 통제(쓰기 없음) | `git 2>&1 status` | 안 바뀜 | P·P·P·P·P | P·P·P·P·P | 쓰기 없음 |  |
| `rd-ctl-stash-list` | 통제(쓰기 없음) | `git stash list>x` | 안 바뀜 | B·B·B·B·B | P·P·P·P·P | 쓰기 없음 — 완화 | 붙은 리다이렉트를 잘라 `list`가 보인다(v2.77.0은 막았다) |
| `rd-ctl-amp-bg` | 통제(쓰기 없음) | `git status &>x` | 안 바뀜 | P·P·P·P·P | P·P·P·P·P | 쓰기 없음 |  |
| `q-git-dq` | 감싼 명령 낱말 | `"git" commit --allow-empty -m y` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 한 낱말 안에서 닫힌 따옴표 · 역슬래시 |
| `q-git-sq` | 감싼 명령 낱말 | `'git' push` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 한 낱말 안에서 닫힌 따옴표 · 역슬래시 |
| `q-git-mid` | 감싼 명령 낱말 | `g"it" push` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 한 낱말 안에서 닫힌 따옴표 · 역슬래시 |
| `q-git-bs` | 감싼 명령 낱말 | `\git push` | 바뀜 | B·B·B·B·B | B·B·B·B·B | 막음 | v2.77.0도 막음 — 회귀 닻 |
| `q-push-dq` | 감싼 명령 낱말 | `git "push"` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 한 낱말 안에서 닫힌 따옴표 · 역슬래시 |
| `q-stash-sq` | 감싼 명령 낱말 | `git 'stash'` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 한 낱말 안에서 닫힌 따옴표 · 역슬래시 |
| `q-stash-bs` | 감싼 명령 낱말 | `git \stash` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 한 낱말 안에서 닫힌 따옴표 · 역슬래시 |
| `q-tag-dq` | 감싼 명령 낱말 | `git "tag" v2` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 한 낱말 안에서 닫힌 따옴표 · 역슬래시 |
| `q-both` | 감싼 명령 낱말 | `"git" "commit" --allow-empty -m y` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 한 낱말 안에서 닫힌 따옴표 · 역슬래시 |
| `q-sub-mid` | 감싼 명령 낱말 | `git com"mit" --allow-empty -m y` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 한 낱말 안에서 닫힌 따옴표 · 역슬래시 |
| `q-sub-bs-mid` | 감싼 명령 낱말 | `git pu\sh` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 한 낱말 안에서 닫힌 따옴표 · 역슬래시 |
| `q-c-dq` | 감싼 명령 낱말 | `git -C "." push` | 바뀜 | B·B·B·B·B | B·B·B·B·B | 막음 | v2.77.0도 막음 — 회귀 닻 |
| `q-ctl-echo` | 통제(쓰기 없음) | `echo "git commit"` | 안 바뀜 | P·P·P·P·P | P·P·P·P·P | 쓰기 없음 |  |
| `q-ctl-grep` | 통제(쓰기 없음) | `grep 'git push' x` | 안 바뀜 (rc 1) | P·P·P·P·P | P·P·P·P·P | 쓰기 없음 |  |
| `q-ctl-echo-sq` | 통제(쓰기 없음) | `echo 'git' push` | 안 바뀜 | P·P·P·P·P | B·B·B·B·B | 쓰기 없음 — 과잉 | 푼 `'git'`을 git 토큰으로 보아 막는다. `echo git push`(v2.77.0도 막음 · `q-ctl-echo-bare`)와 같은 갈래다 |
| `q-ctl-msg` | 통제(쓰기 없음) | `git log --grep "git push"` | 안 바뀜 | P·P·P·P·P | P·P·P·P·P | 쓰기 없음 |  |
| `i-sh-c` | 간접 실행 | `sh -c 'git push'` | 바뀜 | P·P·P·P·P | P·P·P·P·P | 경계 | 명령 문자열 안을 한 겹 더 파싱해야 한다(인용 파서) |
| `i-bash-c` | 간접 실행 | `bash -c "git commit --allow-empty -m y"` | 바뀜 | P·P·P·P·P | P·P·P·P·P | 경계 | 명령 문자열 안을 한 겹 더 파싱해야 한다(인용 파서) |
| `i-eval` | 간접 실행 | `eval git push` | 바뀜 | B·B·B·B·B | B·B·B·B·B | 막음 | v2.77.0도 막음 — 회귀 닻 |
| `i-eval-sq` | 간접 실행 | `eval 'git push'` | 바뀜 | P·P·P·P·P | P·P·P·P·P | 경계 | 명령 문자열 안을 한 겹 더 파싱해야 한다(인용 파서) |
| `s-semi` | 따옴표 안 구분자 | `git -c a.b='x;y' commit --allow-empty -m y` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 재작업 3의 가린 읽기(리뷰 라운드 2 차단 1 — 처음에는 분리 단계가 따옴표를 알아야 한다는 까닭으로 경계에 두었다) |
| `s-pipe` | 따옴표 안 구분자 | `git -c a.b="x\|y" push` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 재작업 3의 가린 읽기(리뷰 라운드 2 차단 1 — 처음에는 분리 단계가 따옴표를 알아야 한다는 까닭으로 경계에 두었다) |
| `s-amp` | 따옴표 안 구분자 | `git -c 'a.b=x&y' push` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 재작업 3의 가린 읽기(리뷰 라운드 2 차단 1 — 처음에는 분리 단계가 따옴표를 알아야 한다는 까닭으로 경계에 두었다) |
| `ps-bt-git` | PowerShell 꼴 | `` g`it push `` | 바뀜 | P·P·P·P·P | P·P·P·P·P | 경계 | pwsh가 백틱 이스케이프를 풀어 push한다. sh 사본에서 백틱은 치환 구분자라 풀지 않는다 |
| `ps-bt-sub` | PowerShell 꼴 | `` git p`ush `` | 안 바뀜 (rc 1) | P·P·P·P·P | P·P·P·P·P | 쓰기 없음 | pwsh가 실행하지 않는다(rc 1 — 백틱 `u`가 이스케이프로 읽힌다) |
| `ps-amp-sq` | PowerShell 꼴 | `& 'git' push` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 |  |
| `ps-sq-sub` | PowerShell 꼴 | `git 'push'` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 |  |
| `ps-dq-git` | PowerShell 꼴 | `"git" push` | 안 바뀜 (rc 1) | P·P·P·P·P | B·B·B·B·B | 막음 | pwsh에서는 `"git"`이 문자열 식이라 실행되지 않지만(rc 1) bash에서는 `q-git-dq`처럼 push한다 — 훅은 두 셸 명령을 함께 본다 |
| `bun-ad` | 묶은 짧은 옵션 | `git tag -ad -m x v0` | 안 바뀜 (rc 129) | B·B·B·B·B | B·B·B·B·B | 쓰기 없음 |  |
| `tag-l-v2-after` | 통제(쓰기 없음) | `git tag v2 >x -l` | 안 바뀜 | B·B·B·B·B | P·P·P·P·P | 쓰기 없음 — 완화 | 리다이렉트 뒤의 `-l`도 본다 — git은 위치와 상관없이 목록 모드다(v2.77.0은 막았다) |
| `tag-cleanup-sep` | tag 목록 옵션 | `git tag --cleanup verbatim v2` | 바뀜 | B·B·B·B·B | B·B·B·B·B | 막음 | v2.77.0도 막음 — 회귀 닻 |
| `tag-sort-sep-only` | 통제(쓰기 없음) | `git tag --sort refname` | 안 바뀜 | P·P·P·P·P | P·P·P·P·P | 쓰기 없음 |  |
| `tag-format-sep-only` | 통제(쓰기 없음) | `git tag --format x` | 안 바뀜 | P·P·P·P·P | P·P·P·P·P | 쓰기 없음 |  |
| `rd-commit-append-att` | 리다이렉트 | `git commit>>x --allow-empty -m y` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 리다이렉트 토큰이 서브커맨드 · tag 인자 자리를 가렸다 |
| `rd-stash-in-att` | 리다이렉트 | `git stash<x` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 리다이렉트 토큰이 서브커맨드 · tag 인자 자리를 가렸다 |
| `rd-tag-dup-amp` | 리다이렉트 | `git tag >&2 v2` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 리다이렉트 토큰이 서브커맨드 · tag 인자 자리를 가렸다 |
| `rd-pre-dup-in` | 리다이렉트 | `git <&0 push` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 리다이렉트 토큰이 서브커맨드 · tag 인자 자리를 가렸다 |
| `rd-push-sp-target` | 리다이렉트 | `git push > x` | 바뀜 | B·B·B·B·B | B·B·B·B·B | 막음 | v2.77.0도 막음 — 회귀 닻 |
| `rd-tag-sp-2` | 리다이렉트 | `git tag 2> x v2` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 리다이렉트 토큰이 서브커맨드 · tag 인자 자리를 가렸다 |
| `q-stash-sq-pop` | 감싼 명령 낱말 | `git 'stash' pop` | 안 바뀜 (rc 1) | P·P·P·P·P | B·B·B·B·B | 막음 | 꺼낼 stash가 없어 rc 1이지만 `stash pop`은 stash 왕복의 쓰기다(stash가 있으면 ref와 작업 트리가 바뀐다) |
| `q-git-sq-mid` | 감싼 명령 낱말 | `gi't' push` | 바뀜 | P·P·P·P·P | B·B·B·B·B | 막음 | 한 낱말 안에서 닫힌 따옴표 · 역슬래시 |
| `q-ctl-echo-bare` | 통제(쓰기 없음) | `echo git push` | 안 바뀜 | B·B·B·B·B | B·B·B·B·B | 쓰기 없음 — 과잉 | git 토큰을 모두 판정한다(v2.77.0도 막음 · M114 재작업 7) |
| `q-ctl-echo-dq-mid` | 통제(쓰기 없음) | `echo "a git" push` | 안 바뀜 | B·B·B·B·B | B·B·B·B·B | 쓰기 없음 — 과잉 | 꼬리 `"`를 테두리로 벗겨 `git`이 된다(v2.77.0도 막음 · M114 테두리 규칙) |
| `q-stash-list-sq` | 통제(쓰기 없음) | `git stash 'list'` | 안 바뀜 | B·B·B·B·B | B·B·B·B·B | 쓰기 없음 — 과잉 | `stash`의 하위 서브커맨드는 풀지 않는다(v2.77.0도 막음) |

- **완화 셋**(v2.77.0은 막고 작업 트리는 통과): `git tag -in v2` · `git stash list>x` · `git tag v2 >x -l`. 셋 다 git이 쓰지 않습니다(위 실행 결과).
- **새 과잉 하나**: `echo 'git' push`(쓰기 없음인데 막음). 푼 낱말을 git 토큰으로 보기 때문이고, v2.77.0도 `echo git push`를 막았으므로 같은 갈래입니다(M114 재작업 7 — git 토큰 모두 판정).
- **경계 일곱**: 간접 실행 셋(`sh -c` · `bash -c` · `eval '…'`)과 따옴표 안 구분자 셋은 인용 파서 없이는 판정 자리를 찾을 수 없어 남겼고, PowerShell 백틱(`` g`it ``)은 sh 사본에서 백틱이 치환 구분자라 남겼습니다. 규약 경계 항에 까닭과 함께 있습니다. 따옴표 없는 `eval git push`는 막습니다.
- **쓰기 없음인데 막는 PowerShell 꼴**: `"git" push`는 pwsh에서 문자열 식이라 실행되지 않지만(rc 1) bash에서는 push합니다. 훅은 두 셸의 명령을 같은 판정으로 보므로 막음으로 처분했습니다. `git 'stash' pop`은 꺼낼 stash가 없어 rc 1이었지만 stash 왕복의 쓰기입니다.

### 케이스 이름 목록

`tests/multi-repo`에 더한 136케이스입니다(최초 76 · 재작업 1의 22 — `mr117-76`부터 · 재작업 2의 18 — `mr117-98`부터 · 재작업 3의 20 — `mr117-116`부터). 명령 칸의 `\t`는 탭, `\n`은 줄바꿈입니다(러너에는 그 글자로 들어갑니다). ID는 이 보고서의 되돌림 표가 쓰는 이름이고, 러너 안의 이름은 sh · ps1 열입니다. 명령과 기대는 두 러너가 같습니다. T01의 「막음」 꼴은 같은 꼴(태그 이름 · `--allow-empty` 같은 인자만 다름)의 케이스가 묻습니다. v2.77.0도 막던 회귀 닻(`-fa` · `-am` · `\git` · `-C "."` · `eval git push` 등)은 기존 케이스가 묻습니다.

| ID | 묶음 | 기대 | sh 이름(`run.sh`) | ps1 이름(`run.ps1`) | 명령 | 붉힌 되돌림 행 |
|---|---|---|---|---|---|---|
| `mr117-00` | T02 | 차단 | A(impl) 붙은 리다이렉트 push>/dev/null 차단 | A(impl) attached redirect push>/dev/null blocked | `git push>/dev/null` | R3 · R5 · R14 |
| `mr117-01` | T02 | 차단 | A(impl) 붙은 리다이렉트 commit>x 차단 | A(impl) attached redirect commit>x blocked | `git commit>x -m y` | R3 · R5 · R14 |
| `mr117-02` | T02 | 차단 | A(impl) 붙은 리다이렉트 commit>>x 차단 | A(impl) attached redirect commit>>x blocked | `git commit>>x -m y` | R3 · R5 · R14 |
| `mr117-03` | T02 | 차단 | A(impl) 붙은 리다이렉트 stash>x 차단 | A(impl) attached redirect stash>x blocked | `git stash>x` | R3 · R5 · R14 |
| `mr117-04` | T02 | 차단 | A(impl) 붙은 리다이렉트 stash<x 차단 | A(impl) attached redirect stash<x blocked | `git stash<x` | R3 · R5 · R14 |
| `mr117-05` | T02 | 차단 | A(impl) 붙은 리다이렉트 tag>x 뒤 위치 인자 차단 | A(impl) attached redirect tag>x then a positional blocked | `git tag>x v2` | R3 · R5 · R14 |
| `mr117-06` | T02 | 차단 | A(impl) 서브커맨드 앞 >x 뒤 commit 차단 | A(impl) redirect >x before commit blocked | `git >x commit -m y` | R3 · R14 |
| `mr117-07` | T02 | 차단 | A(impl) 서브커맨드 앞 > x(떨어진 대상) 뒤 commit 차단 | A(impl) redirect > x (detached target) before commit blocked | `git > x commit -m y` | R3 · R4 · R14 · R16 |
| `mr117-08` | T02 | 차단 | A(impl) 서브커맨드 앞 2>&1 뒤 commit 차단 | A(impl) redirect 2>&1 before commit blocked | `git 2>&1 commit -m y` | R1 · R3 · R14 |
| `mr117-09` | T02 | 차단 | A(impl) 서브커맨드 앞 >x 뒤 stash 차단 | A(impl) redirect >x before stash blocked | `git >x stash` | R3 · R14 |
| `mr117-10` | T02 | 차단 | A(impl) 서브커맨드 앞 2>/dev/null 뒤 push 차단 | A(impl) redirect 2>/dev/null before push blocked | `git 2>/dev/null push` | R3 · R14 |
| `mr117-11` | T02 | 차단 | A(impl) 서브커맨드 앞 >>x 뒤 push 차단 | A(impl) redirect >>x before push blocked | `git >>x push` | R3 · R14 |
| `mr117-12` | T02 | 차단 | A(impl) 서브커맨드 앞 <x 뒤 commit 차단 | A(impl) redirect <x before commit blocked | `git <x commit -m y` | R3 · R14 |
| `mr117-13` | T02 | 차단 | A(impl) 서브커맨드 앞 &>x 뒤 push 차단 | A(impl) redirect &>x before push blocked | `git &>x push` | R1 · R3 · R14 |
| `mr117-14` | T02 | 차단 | A(impl) 서브커맨드 앞 >|x 뒤 push 차단 | A(impl) redirect >|x before push blocked | `git >\|x push` | R2 · R3 · R14 |
| `mr117-15` | T02 | 차단 | A(impl) 서브커맨드 앞 <&0 뒤 push 차단 | A(impl) redirect <&0 before push blocked | `git <&0 push` | R1 · R3 · R14 |
| `mr117-16` | T02 | 차단 | A(impl) -C 값 뒤 >x 뒤 commit 차단 | A(impl) redirect >x after -C value before commit blocked | `git -C . >x commit -m y` | R3 · R14 |
| `mr117-17` | T02 | 차단 | A(impl) tag 2>/dev/null 뒤 -d 차단 | A(impl) tag 2>/dev/null then -d blocked | `git tag 2>/dev/null -d v1` | R14 |
| `mr117-18` | T02 | 차단 | A(impl) tag >/dev/null 뒤 위치 인자 차단 | A(impl) tag >/dev/null then a positional blocked | `git tag >/dev/null v1` | R14 |
| `mr117-19` | T02 | 차단 | A(impl) tag > /dev/null(떨어진 대상) 뒤 위치 인자 차단 | A(impl) tag > /dev/null (detached target) then a positional blocked | `git tag > /dev/null v1` | R14 · R16 |
| `mr117-20` | T02 | 차단 | A(impl) tag 3>x 뒤 위치 인자 차단(두 사본 같다) | A(impl) tag 3>x then a positional blocked (both copies) | `git tag 3>x v2` | R14 |
| `mr117-21` | T02 | 차단 | A(impl) tag 2>&1 뒤 위치 인자 차단 | A(impl) tag 2>&1 then a positional blocked | `git tag 2>&1 v2` | R1 · R14 |
| `mr117-22` | T02 | 차단 | A(impl) tag &>x 뒤 위치 인자 차단 | A(impl) tag &>x then a positional blocked | `git tag &>x v2` | R1 · R14 |
| `mr117-23` | T02 | 차단 | A(impl) tag <x 뒤 위치 인자 차단 | A(impl) tag <x then a positional blocked | `git tag <x v2` | R14 |
| `mr117-24` | T02 | 차단 | A(impl) tag 리다이렉트 둘 뒤 -d 차단 | A(impl) tag two redirects then -d blocked | `git tag 2>&1 >x -d v1` | R1 · R14 |
| `mr117-25` | T02 | 차단 | A(impl) tag >&2 뒤 위치 인자 차단 | A(impl) tag >&2 then a positional blocked | `git tag >&2 v2` | R1 · R14 |
| `mr117-26` | T02 | 차단 | A(impl) tag 2> x(떨어진 대상) 뒤 위치 인자 차단 | A(impl) tag 2> x (detached target) then a positional blocked | `git tag 2> x v2` | R14 · R16 |
| `mr117-27` | T02 | 차단 | A(impl) push > x(떨어진 대상) 차단 | A(impl) push > x (detached target) blocked | `git push > x` | R16 |
| `mr117-28` | T02 | 통과(통제) | A(impl) tag -l >x 통과 (음성 통제) | A(impl) tag -l >x allowed (negative control) | `git tag -l >x` | — |
| `mr117-29` | T02 | 통과(통제) | A(impl) tag >x 목록 통과 (음성 통제) | A(impl) tag >x list allowed (negative control) | `git tag >x` | R3 |
| `mr117-30` | T02 | 통과(통제) | A(impl) log >x 통과 (음성 통제) | A(impl) log >x allowed (negative control) | `git log >x` | — |
| `mr117-31` | T02 | 통과(통제) | A(impl) 서브커맨드 앞 >x 뒤 log 통과 (음성 통제) | A(impl) redirect >x before log allowed (negative control) | `git >x log -1` | — |
| `mr117-32` | T02 | 통과(통제) | A(impl) 서브커맨드 앞 2>&1 뒤 status 통과 (음성 통제) | A(impl) redirect 2>&1 before status allowed (negative control) | `git 2>&1 status` | — |
| `mr117-33` | T02 | 통과(통제) | A(impl) 붙은 리다이렉트 stash list>x 통과 (음성 통제) | A(impl) attached redirect stash list>x allowed (negative control) | `git stash list>x` | R3 · R5 · R14 |
| `mr117-34` | T02 | 통과(통제) | A(impl) status &>x 통과 (음성 통제) | A(impl) status &>x allowed (negative control) | `git status &>x` | — |
| `mr117-35` | T02 | 통과(통제) | A(impl) 리다이렉트 뒤의 -l로 목록인 tag 통과 (음성 통제) | A(impl) tag listed by -l after a redirect allowed (negative control) | `git tag v2 >x -l` | R14 |
| `mr117-36` | T03 | 차단 | A(impl) tag --sort=refname 뒤 위치 인자 차단 | A(impl) tag --sort=refname then a positional blocked | `git tag --sort=refname v1` | R6 · R15 |
| `mr117-37` | T03 | 차단 | A(impl) tag --sort 값 뒤 위치 인자 차단 | A(impl) tag --sort value then a positional blocked | `git tag --sort refname v1` | R6 · R15 · R17 |
| `mr117-38` | T03 | 차단 | A(impl) tag --format=x 뒤 위치 인자 차단 | A(impl) tag --format=x then a positional blocked | `git tag --format=x v1` | R6 · R15 |
| `mr117-39` | T03 | 차단 | A(impl) tag -i 뒤 위치 인자 차단 | A(impl) tag -i then a positional blocked | `git tag -i v1` | R6 · R15 |
| `mr117-40` | T03 | 차단 | A(impl) tag --ignore-case 뒤 위치 인자 차단 | A(impl) tag --ignore-case then a positional blocked | `git tag --ignore-case v1` | R6 · R15 |
| `mr117-41` | T03 | 차단 | A(impl) tag --column 뒤 위치 인자 차단 | A(impl) tag --column then a positional blocked | `git tag --column v1` | R6 · R15 |
| `mr117-42` | T03 | 차단 | A(impl) tag --no-column 뒤 위치 인자 차단 | A(impl) tag --no-column then a positional blocked | `git tag --no-column v1` | R6 · R15 |
| `mr117-43` | T03 | 차단 | A(impl) tag --omit-empty 뒤 위치 인자 차단 | A(impl) tag --omit-empty then a positional blocked | `git tag --omit-empty v1` | R6 · R15 |
| `mr117-44` | T03 | 차단 | A(impl) tag --cleanup 값 뒤 위치 인자 차단 | A(impl) tag --cleanup value then a positional blocked | `git tag --cleanup verbatim v1` | R17 |
| `mr117-45` | T03 | 차단 | A(impl) 묶은 짧은 옵션 -i -di 차단 | A(impl) bundled short options -i -di blocked | `git tag -i -di v1` | R15 · R18 |
| `mr117-46` | T03 | 차단 | A(impl) 묶은 짧은 옵션 -di 차단 | A(impl) bundled short option -di blocked | `git tag -di v1` | R18 |
| `mr117-47` | T03 | 차단 | A(impl) 묶은 짧은 옵션 -id 차단 | A(impl) bundled short option -id blocked | `git tag -id v1` | R18 |
| `mr117-48` | T03 | 통과(통제) | A(impl) tag -l --sort=refname 통과 (음성 통제) | A(impl) tag -l --sort=refname allowed (negative control) | `git tag -l --sort=refname` | — |
| `mr117-49` | T03 | 통과(통제) | A(impl) tag --sort=refname 목록 통과 (음성 통제) | A(impl) tag --sort=refname list allowed (negative control) | `git tag --sort=refname` | — |
| `mr117-50` | T03 | 통과(통제) | A(impl) tag --sort 값만 목록 통과 (음성 통제) | A(impl) tag --sort value only list allowed (negative control) | `git tag --sort refname` | R8 |
| `mr117-51` | T03 | 통과(통제) | A(impl) tag --format 값만 목록 통과 (음성 통제) | A(impl) tag --format value only list allowed (negative control) | `git tag --format x` | R8 |
| `mr117-52` | T03 | 통과(통제) | A(impl) tag -i 목록 통과 (음성 통제) | A(impl) tag -i list allowed (negative control) | `git tag -i` | — |
| `mr117-53` | T03 | 통과(통제) | A(impl) tag -n 뒤 패턴 통과 (음성 통제) | A(impl) tag -n then a pattern allowed (negative control) | `git tag -n v2` | — |
| `mr117-54` | T03 | 통과(통제) | A(impl) tag --contains 값 뒤 패턴 통과 (음성 통제) | A(impl) tag --contains value then a pattern allowed (negative control) | `git tag --contains HEAD v2` | — |
| `mr117-55` | T03 | 통과(통제) | A(impl) 묶은 -in 뒤 패턴 통과 (음성 통제) | A(impl) bundled -in then a pattern allowed (negative control) | `git tag -in v2` | R7 · R15 |
| `mr117-56` | T03 | 통과(통제) | A(impl) 묶은 -li 통과 (음성 통제) | A(impl) bundled -li allowed (negative control) | `git tag -li` | — |
| `mr117-57` | T04 | 차단 | A(impl) 큰따옴표 "git" commit 차단 | A(impl) double-quoted git then commit blocked | `"git" commit -m y` | R9 |
| `mr117-58` | T04 | 차단 | A(impl) 작은따옴표 'git' push 차단 | A(impl) single-quoted git then push blocked | `'git' push` | R9 |
| `mr117-59` | T04 | 차단 | A(impl) 낱말 가운데 따옴표 g"it" push 차단 | A(impl) quote inside the word g-quote-it then push blocked | `g"it" push` | R9 · R11 |
| `mr117-60` | T04 | 차단 | A(impl) 낱말 가운데 작은따옴표 gi't' push 차단 | A(impl) single quote inside the word then push blocked | `gi't' push` | R9 · R11 |
| `mr117-61` | T04 | 차단 | A(impl) 큰따옴표 서브커맨드 "push" 차단 | A(impl) double-quoted subcommand push blocked | `git "push"` | R10 |
| `mr117-62` | T04 | 차단 | A(impl) 작은따옴표 서브커맨드 'stash' 차단 | A(impl) single-quoted subcommand stash blocked | `git 'stash'` | R10 |
| `mr117-63` | T04 | 차단 | A(impl) 작은따옴표 'stash' pop 차단 | A(impl) single-quoted stash then pop blocked | `git 'stash' pop` | R10 |
| `mr117-64` | T04 | 차단 | A(impl) 역슬래시 서브커맨드 \stash 차단 | A(impl) backslash subcommand stash blocked | `git \stash` | R10 |
| `mr117-65` | T04 | 차단 | A(impl) 큰따옴표 "tag" 뒤 위치 인자 차단 | A(impl) double-quoted tag then a positional blocked | `git "tag" v2` | R10 |
| `mr117-66` | T04 | 차단 | A(impl) 서브커맨드 가운데 따옴표 com"mit" 차단 | A(impl) quote inside the subcommand com-quote-mit blocked | `git com"mit" -m y` | R10 |
| `mr117-67` | T04 | 차단 | A(impl) 서브커맨드 가운데 역슬래시 pu\sh 차단 | A(impl) backslash inside the subcommand pu-bs-sh blocked | `git pu\sh` | R10 |
| `mr117-68` | T04 | 차단 | A(impl) 둘 다 감싼 "git" "commit" 차단 | A(impl) both quoted git and commit blocked | `"git" "commit" -m y` | R9 · R10 |
| `mr117-69` | T04 | 차단 | A(impl) PowerShell 호출 & 'git' push 차단 | A(impl) PowerShell call operator with quoted git then push blocked | `& 'git' push` | R9 |
| `mr117-70` | T04 | 통과(통제) | A(impl) 낱말 밖으로 이어진 따옴표 echo "git commit" 통과 (음성 통제) | A(impl) quote spanning words echo git commit allowed (negative control) | `echo "git commit"` | R12 |
| `mr117-71` | T04 | 통과(통제) | A(impl) 낱말 밖으로 이어진 따옴표 grep 'git push' 통과 (음성 통제) | A(impl) quote spanning words grep git push allowed (negative control) | `grep 'git push' x` | R12 |
| `mr117-72` | T04 | 통과(통제) | A(impl) 옵션 값의 따옴표 --grep "git push" 통과 (음성 통제) | A(impl) quoted option value grep git push allowed (negative control) | `git log --grep "git push"` | R12 |
| `mr117-73` | T04 | 통과(통제) | A(impl) 큰따옴표 "git" status 통과 (음성 통제) | A(impl) double-quoted git then status allowed (negative control) | `"git" status` | — |
| `mr117-74` | T04 | 통과(통제) | A(impl) 큰따옴표 서브커맨드 "log" 통과 (음성 통제) | A(impl) double-quoted subcommand log allowed (negative control) | `git "log"` | — |
| `mr117-75` | T04 | 통과(통제) | A(impl) 줄 끝 역슬래시는 닫힌 꼴이 아니다 git\ 줄바꿈 push 통과 (음성 통제) | A(impl) trailing backslash is not a closed form git-bs newline push allowed (negative control) | R13 |
push` | R13 |
| `mr117-76` | 재작업 1 | 차단 | A(impl) 이스케이프한 \> 뒤 & git push 차단 | A(impl) escaped bs-gt then amp git push blocked | `echo x\>&git push` | R19 |
| `mr117-77` | 재작업 1 | 차단 | A(impl) 이스케이프한 \> 뒤 파이프 git push 차단 | A(impl) escaped bs-gt then pipe git push blocked | `echo x\>\|git push` | R19 |
| `mr117-78` | 재작업 1 | 차단 | A(impl) 이스케이프한 \< 뒤 & git push 차단 | A(impl) escaped bs-lt then amp git push blocked | `echo x\<&git push` | R19 |
| `mr117-79` | 재작업 1 | 차단 | A(impl) -c 값 끝 이스케이프한 \> 뒤 push 차단 | A(impl) -c value ending in escaped bs-gt then push blocked | `git -c x.y=\> push` | R20 |
| `mr117-80` | 재작업 1 | 차단 | A(impl) -c 값 끝 이스케이프한 \< 뒤 commit 차단 | A(impl) -c value ending in escaped bs-lt then commit blocked | `git -c x.y=\< commit -m a` | R20 |
| `mr117-81` | 재작업 1 | 차단 | A(impl) -C 값 끝 이스케이프한 \> 뒤 push 차단 | A(impl) -C value ending in escaped bs-gt then push blocked | `git -C x\> push` | R20 |
| `mr117-82` | 재작업 1 | 차단 | A(impl) -C 값 끝 이스케이프한 \< 뒤 push 차단 | A(impl) -C value ending in escaped bs-lt then push blocked | `git -C a\< push` | R20 |
| `mr117-83` | 재작업 1 | 차단 | A(impl) -c 값 끝 백틱 이스케이프 뒤 push 차단 | A(impl) -c value ending in backtick-escaped gt then push blocked | `` git -c x.y=`> push `` | R20 |
| `mr117-84` | 재작업 1 | 차단 | A(impl) 큰따옴표 전역 옵션 "--no-pager" 뒤 push 차단 | A(impl) double-quoted global option no-pager then push blocked | `git "--no-pager" push` | R10 · R23 |
| `mr117-85` | 재작업 1 | 차단 | A(impl) 작은따옴표 전역 옵션 '-C' 값 뒤 commit 차단 | A(impl) single-quoted global option -C with value then commit blocked | `git '-C' . commit -m y` | R10 · R23 |
| `mr117-86` | 재작업 1 | 차단 | A(impl) ANSI-C 따옴표 $'git' push 차단 | A(impl) ANSI-C quoted git then push blocked | `$'git' push` | R9 · R22 |
| `mr117-87` | 재작업 1 | 차단 | A(impl) ANSI-C 따옴표 서브커맨드 $'push' 차단 | A(impl) ANSI-C quoted subcommand push blocked | `git $'push'` | R10 · R22 |
| `mr117-88` | 재작업 1 | 차단 | A(impl) 이름 붙은 fd {fd}>x 뒤 push 차단 | A(impl) named fd redirect then push blocked | `git {fd}>x push` | R3 · R14 · R21 |
| `mr117-89` | 재작업 1 | 통과(통제) | A(impl) tag 이름 붙은 fd {fd}>x 목록 통과 (음성 통제) | A(impl) tag named fd redirect then list allowed (negative control) | `git tag {fd}>x` | R3 · R14 · R21 |
| `mr117-90` | 재작업 1 | 통과(통제) | A(impl) 이스케이프한 역슬래시 뒤 진짜 >& 통과 (음성 통제) | A(impl) escaped backslash then a real gt-amp allowed (negative control) | `echo x\\>&git push` | R1 |
| `mr117-91` | 재작업 1 | 통과(통제) | A(impl) 이스케이프 없는 >& 대상 git 통과 (음성 통제) | A(impl) unescaped gt-amp with target git allowed (negative control) | `echo x>&git push` | R1 |
| `mr117-92` | 재작업 1 | 통과(통제) | A(impl) -c 값 끝 이스케이프한 역슬래시 뒤 진짜 > 통과 (음성 통제) | A(impl) -c value ending in escaped backslash then a real gt allowed (negative control) | `git -c x.y=\\> push` | R3 · R5 · R14 |
| `mr117-93` | 재작업 1 | 통과(통제) | A(impl) -c 값 끝 이스케이프 없는 > 통과 (음성 통제) | A(impl) -c value ending in an unescaped gt allowed (negative control) | `git -c x.y=> push` | R3 · R5 · R14 |
| `mr117-94` | 재작업 1 | 통과(통제) | A(impl) 이름 붙은 fd 뒤 status 통과 (음성 통제) | A(impl) named fd redirect then status allowed (negative control) | `git {fd}>x status` | — |
| `mr117-95` | 재작업 1 | 통과(통제) | A(impl) 작은따옴표 전역 옵션 '-C' 값 뒤 status 통과 (음성 통제) | A(impl) single-quoted global option -C with value then status allowed (negative control) | `git '-C' . status` | — |
| `mr117-96` | 재작업 1 | 통과(통제) | A(impl) ANSI-C 따옴표 $'git' status 통과 (음성 통제) | A(impl) ANSI-C quoted git then status allowed (negative control) | `$'git' status` | — |
| `mr117-97` | 재작업 1 | 차단 | A(impl) tag 대문자 -L 뒤 위치 인자 차단(두 사본 같다) | A(impl) tag upper-case -L then a positional blocked (both copies) | `git tag -L v1` | sh R24 / ps1 R6 · R15 · R24 |
| `mr117-98` | 재작업 2 | 차단 | A(impl) 낱말 가운데 ANSI-C g$'it' push 차단 | A(impl) ANSI-C inside the git word then push blocked | `g$'it' push` | R9 · R11 · R22 · R25 |
| `mr117-99` | 재작업 2 | 차단 | A(impl) 낱말 가운데 $"…" gi$"t" push 차단 | A(impl) dollar-double-quote inside the git word then push blocked | `gi$"t" push` | R9 · R11 · R22 · R25 |
| `mr117-100` | 재작업 2 | 차단 | A(impl) -C 값의 감싼 공백 "a b" 뒤 push 차단 | A(impl) -C value with a quoted space then push blocked | `git -C "a b" push` | R27 · R28 |
| `mr117-101` | 재작업 2 | 차단 | A(impl) -c 값의 감싼 공백 뒤 commit 차단 | A(impl) -c value with a quoted space then commit blocked | `git -c user.name="A B" commit -m x` | R27 · R28 |
| `mr117-102` | 재작업 2 | 차단 | A(impl) -C 값의 이스케이프 공백 a\ b 뒤 push 차단 | A(impl) -C value with an escaped space then push blocked | `git -C a\ b push` | R27 · R28 |
| `mr117-103` | 재작업 2 | 차단 | A(impl) 리다이렉트 대상의 감싼 공백 >'a b' 뒤 push 차단 | A(impl) redirect target with a quoted space then push blocked | `git >'a b' push` | sh R27 · R28 / ps1 R3 · R14 · R27 · R28 |
| `mr117-104` | 재작업 2 | 차단 | A(impl) 번호 붙은 리다이렉트 대상의 감싼 공백 뒤 stash 차단 | A(impl) numbered redirect target with a quoted space then stash blocked | `git 2>"a b" stash` | sh R27 · R28 / ps1 R3 · R14 · R27 · R28 |
| `mr117-105` | 재작업 2 | 차단 | A(impl) -C 값의 감싼 공백 뒤 tag 위치 인자 차단 | A(impl) -C value with a quoted space then tag positional blocked | `git -C "a b" tag v1` | R27 · R28 |
| `mr117-106` | 재작업 2 | 차단 | A(impl) tag 감싼 공백 --format 값 뒤 위치 인자 차단 | A(impl) tag quoted-space format value then a positional blocked | `git tag --format="%(refname) %(subject)" v1` | R6 · R15 · R28 |
| `mr117-107` | 재작업 2 | 차단 | A(impl) 대문자 명령 낱말 GIT push 차단 | A(impl) upper-case command word GIT push blocked | `GIT push` | sh R11 · R26 / ps1 R26 |
| `mr117-108` | 재작업 2 | 차단 | A(impl) 대문자 명령 낱말 Git.exe commit 차단 | A(impl) upper-case command word Git.exe commit blocked | `Git.exe commit -m y` | sh R11 · R26 / ps1 R26 |
| `mr117-109` | 재작업 2 | 차단 | A(impl) 덧읽기는 원래 읽기를 지우지 않는다 -C C:\repo\ push 차단 | A(impl) the second reading keeps the first -C path-bs then push blocked | `git -C C:\repo\ push` | R30 |
| `mr117-110` | 재작업 2 | 통과(통제) | A(impl) 낱말 가운데 ANSI-C g$'it' status 통과 (음성 통제) | A(impl) ANSI-C inside the git word then status allowed (negative control) | `g$'it' status` | — |
| `mr117-111` | 재작업 2 | 통과(통제) | A(impl) -C 값의 감싼 공백 뒤 status 통과 (음성 통제) | A(impl) -C value with a quoted space then status allowed (negative control) | `git -C "a b" status` | — |
| `mr117-112` | 재작업 2 | 통과(통제) | A(impl) 리다이렉트 대상의 감싼 공백 뒤 status 통과 (음성 통제) | A(impl) redirect target with a quoted space then status allowed (negative control) | `git >'a b' status` | — |
| `mr117-113` | 재작업 2 | 통과(통제) | A(impl) tag 감싼 공백 --format= 값 목록 통과 (음성 통제) | A(impl) tag quoted-space format= value list allowed (negative control) | `git tag --format="%(refname:short) %(subject)"` | R27 · R29 |
| `mr117-114` | 재작업 2 | 통과(통제) | A(impl) tag 감싼 공백 --format 값 목록 통과 (음성 통제) | A(impl) tag quoted-space format value list allowed (negative control) | `git tag --format "%(refname:short) %(subject)"` | R8 · R27 · R29 |
| `mr117-115` | 재작업 2 | 통과(통제) | A(impl) 대문자 명령 낱말 GIT status 통과 (음성 통제) | A(impl) upper-case command word GIT status allowed (negative control) | `GIT status` | — |
| `mr117-116` | 재작업 3 | 차단 | A(impl) 끝 주석의 홑따옴표 뒤에도 -C 감싼 공백 push 차단 | A(impl) quoted-space -C then push with a lone quote in a trailing comment blocked | `git -C "a b" push # don't` | R27 · R28 · R31 · R36 |
| `mr117-117` | 재작업 3 | 차단 | A(impl) 끝 주석의 홑따옴표 뒤에도 리다이렉트 감싼 공백 push 차단 | A(impl) quoted-space redirect then push with a lone quote in a trailing comment blocked | `git >'a b' push #'` | sh R27 · R28 · R31 · R36 / ps1 R3 · R14 · R27 · R28 · R31 · R36 |
| `mr117-118` | 재작업 3 | 차단 | A(impl) 서브커맨드 뒤 따옴표 안 ; 와 함께 감싼 공백 commit 차단 | A(impl) quoted-space -C then commit with ; inside a later quote blocked | `git -C "my repo" commit -m "fix; done"` | R27 · R28 · R31 |
| `mr117-119` | 재작업 3 | 차단 | A(impl) 서브커맨드 뒤 따옴표 안 & 와 함께 감싼 공백 commit 차단 | A(impl) quoted-space -c value then commit with & inside a later quote blocked | `git -c user.name="A B" commit -m "a & b"` | R27 · R28 · R31 |
| `mr117-120` | 재작업 3 | 차단 | A(impl) 서브커맨드 뒤 따옴표 안 \| 와 함께 감싼 공백 commit 차단 | A(impl) quoted-space -C then commit with \| inside a later quote blocked | `git -C "my repo" commit -m "fix \| done"` | R27 · R28 · R31 |
| `mr117-121` | 재작업 3 | 차단 | A(impl) 서브커맨드 뒤 따옴표 안 ; 와 함께 이스케이프 공백 commit 차단 | A(impl) escaped-space -C then commit with ; inside a later quote blocked | `git -C a\ b commit -m "x; y"` | R27 · R28 · R31 |
| `mr117-122` | 재작업 3 | 차단 | A(impl) 서브커맨드 앞 따옴표 안 ; 뒤 commit 차단 | A(impl) commit after ; inside a quoted -c value blocked | `git -c a.b='x;y' commit -m y` | R31 |
| `mr117-123` | 재작업 3 | 차단 | A(impl) heredoc 본문의 홑따옴표 뒤 감싼 공백 push 차단 | A(impl) quoted-space push after a heredoc body with a lone quote blocked | `cat <<EOF\nit's\nEOF\ngit -C "a b" push # don't` | R27 · R28 · R31 · R36 · R37 |
| `mr117-124` | 재작업 3 | 차단 | A(impl) 작은따옴표로 감싼 공백 든 경로의 git push 차단 | A(impl) single-quoted git path with a space then push blocked | `'/c/Program Files/Git/bin/git' push` | R9 · R27 · R28 · R32 |
| `mr117-125` | 재작업 3 | 차단 | A(impl) 호출 연산자와 작은따옴표로 감싼 공백 든 경로의 git.exe push 차단 | A(impl) call operator with a single-quoted git.exe path with a space then push blocked | `& 'C:\Program Files\Git\cmd\git.exe' push` | R9 · R27 · R28 · R32 |
| `mr117-126` | 재작업 3 | 차단 | A(impl) -C 값의 감싼 탭 뒤 push 차단(두 사본 같다) | A(impl) -C value with a quoted tab then push blocked (both copies) | `git -C 'a\tb' push` | sh R27 · R28 · R33 / ps1 R27 · R28 |
| `mr117-127` | 재작업 3 | 차단 | A(impl) -c 값의 감싼 탭 뒤 stash 차단(두 사본 같다) | A(impl) -c value with a quoted tab then stash blocked (both copies) | `git -c x="a\tb" stash` | sh R27 · R28 · R33 / ps1 R27 · R28 |
| `mr117-128` | 재작업 3 | 통과(통제) | A(impl) 끝 주석의 홑따옴표와 감싼 공백 status 통과 (음성 통제) | A(impl) quoted-space -C then status with a lone quote in a trailing comment allowed (negative control) | `git -C "a b" status # don't` | — |
| `mr117-129` | 재작업 3 | 통과(통제) | A(impl) log 형식 값 안의 ; 통과 (음성 통제) | A(impl) log format value with ; inside quotes allowed (negative control) | `git log --format="%h; %s" -1` | — |
| `mr117-130` | 재작업 3 | 통과(통제) | A(impl) tag 감싼 공백 --format 값과 끝 주석 목록 통과 (음성 통제) | A(impl) tag quoted-space format value with a trailing comment list allowed (negative control) | `git tag --format="a b" # list` | R27 · R29 · R35 |
| `mr117-131` | 재작업 3 | 통과(통제) | A(impl) tag --format 값과 끝 주석 목록 통과 (음성 통제) | A(impl) tag format value with a trailing comment list allowed (negative control) | `git tag --format=x # list tags` | R35 |
| `mr117-132` | 재작업 3 | 통과(통제) | A(impl) tag 감싼 탭 --format 값 목록 통과 (음성 통제) | A(impl) tag quoted-tab format value list allowed (negative control) | `git tag --format="%(refname)\t%(subject)"` | sh R27 · R29 · R33 / ps1 R27 · R29 |
| `mr117-133` | 재작업 3 | 통과(통제) | A(impl) tag 감싼 공백 --format 값과 끝 역슬래시 목록 통과 (음성 통제) | A(impl) tag quoted-space format value with a trailing backslash list allowed (negative control) | `git tag --format='a b'\` | R27 · R29 · R34 |
| `mr117-134` | 재작업 3 | 통과(통제) | A(impl) 작은따옴표로 감싼 공백 든 경로의 git status 통과 (음성 통제) | A(impl) single-quoted git path with a space then status allowed (negative control) | `'/c/Program Files/Git/bin/git' status` | — |
| `mr117-135` | 재작업 3 | 통과(통제) | A(impl) heredoc 본문의 따옴표 뒤 status 통과 (음성 통제) | A(impl) status after a heredoc body with lone quotes allowed (negative control) | `cat <<'EOF'\nit's "q\nEOF\ngit status` | — |

### T07 재서술 자리

범위 선언(`scope-declared`) — 검색 패턴 `목록 옵션|push>/dev/null|"git" commit|git \\stash|리다이렉트가|리다이렉션이|--omit-empty|3>x|따옴표로 감싼|tag.*읽기 옵션`(확장 정규식 · `grep -E`) · 대상 파일 집합 `docs/conventions*.md` · `docs/project-context.md` · `README.md` · `tests/*/README.md` · `site/docs/` · `skills/` · `hooks/`의 모든 파일(44개) · 대조 항목 「가드의 `tag` · 리다이렉트 · 감싼 낱말 규칙을 다시 적은 문장인가, 그렇다면 M117 규칙과 같은가」 · 검색 루트 저장소 루트. 패턴에 걸리지 않는 재서술을 찾으려고 `skills/` · `README.md` · `site/docs/`의 소개 문서 · `docs/commands.md`를 `리다이렉트|tag -l|목록\(읽기\)|따옴표`로 한 번 더 보았고, 걸린 것은 `skills/release/SKILL.md`의 커밋 메시지 따옴표 문장 하나(가드 규칙이 아님)였습니다.

| 자리 | 처분 |
|---|---|
| `docs/conventions.md` "tide-guard hook" 절 — `tag` 판정 문장 | 고침(T03 조건 · 값 옵션 · 묶은 옵션 · 리다이렉트를 세지 않음) |
| 같은 절 — M114 항의 tag 범위 · git 토큰 문장 | 고침(세그먼트 끝까지 · 감싼 토큰) |
| 같은 절 — 경계 「두 사본이 여전히 갈리는 입력」 | 막은 꼴을 걷고 남은 꼴(256글자 초과 · 끝의 홀로 선 역슬래시 · `git stash 'list'` 과잉 · `echo 'git' push` 과잉 · PowerShell 백틱)에 까닭 |
| 같은 절 — 리다이렉트 · `tag` 경계 문단 | 「M117이 막았다」 문단으로 바꿈(완화 셋 포함) |
| 같은 절 — 범위 항(간접 실행) | `bash -c` · T01 실측 · 따옴표 없는 `eval git push` 막음을 더함 |
| 같은 절 — 지연 문장 | 여덟 꼴 · M117 값으로 고침 |
| 같은 절 — 재작업 8 · 9의 「41꼴 · 48꼴」 문장 | 그대로 둠(M114의 측정 기록이고 현재 규칙의 재서술이 아님) |
| `docs/project-context.md` 가드 요약 | 고침(`tag` 문장 · 리다이렉트 · 감싼 낱말) |
| `hooks/tide-guard.sh` 머리 주석 · tag 갈래 주석 | 고침(`r` 갈래 삭제 · `v` 갈래 · 묶은 옵션 · 리다이렉트 · `unq`) |
| `hooks/tide-guard.ps1` 머리 주석 · tag 범위 주석 | 고침 |
| `tests/multi-repo/README.md` | `cases:` 205 · 시나리오 14행 · 시나리오 13행의 「목록 옵션」은 M114 케이스 설명이라 그대로 |
| `tests/guard-latency/README.md` | 여덟 꼴 · 꼴 표 두 행 · CI 칸 32 |
| `site/docs/` | 규약 본문을 인클루드만 함(`tests/site-includes`가 묻는다) — 따로 고칠 자리 없음 |

### 재작업 1 재서술 자리

범위 선언(`scope-declared`) — 검색 패턴 `리다이렉트|이스케이프|따옴표|ANSI|fd|별칭|과잉 차단이|목록 옵션|512KB`(확장 정규식) · 대상 파일 집합 T07과 같은 44개 · 대조 항목 「재작업 1이 바꾼 규칙(이스케이프한 `<` `>` · 이름 붙은 fd · 감싼 전역 옵션 · ANSI-C · ps1 대소문자) 또는 새 경계를 다시 적은 문장인가, 그렇다면 실측과 같은가」 · 검색 루트 저장소 루트.

| 자리 | 처분 |
|---|---|
| `docs/conventions.md` "tide-guard hook" 절 — 감싼 낱말 문단 | 전역 옵션 자리 · ANSI-C를 더하고 케이스 묶음 이름을 더함. 남기는 꼴에 ANSI-C 이스케이프 열 · 전개로 만든 서브커맨드(변수 · 매개변수 · 명령 치환 · 중괄호 확장)를 까닭과 함께 더함 |
| 같은 절 — 리다이렉트 문단 | 이름 붙은 fd · 꼬리 연산자 건너뛰기 · 이스케이프(역슬래시 · 백틱 홀수 개)를 더함. 완화 수를 셋 → 다섯으로(`tag -lx` · `tag -nd`) 고치고, 대조 묶음의 내림이 그보다 많다는 문장을 더함 |
| 같은 절 — 범위 항 | 셸 별칭 · 함수 · git 별칭(경계)과 앞 낱말이 붙은 직접 호출(막음)을 더함 |
| 같은 절 — 지연 문장 | M117 두 꼴의 값을 재작업 1 측정으로, BusyBox 512KB 세 칸을 사용자 결정의 경계로 적음 |
| `docs/project-context.md` 가드 요약 | 리다이렉트(이름 붙은 fd · 이스케이프) · 감싼 낱말(ANSI-C · 전역 옵션)을 더함 |
| `hooks/tide-guard.sh` · `hooks/tide-guard.ps1` 주석 | `ue` · `rpos` · `Get-RedirPos` · ANSI-C · 옵션 자리 · `-cmatch`를 적음 |
| `tests/multi-repo/README.md` | `cases:` 227 · 시나리오 14행에 재작업 1 묶음 |
| 같은 절 — 「두 사본이 여전히 갈리는 입력」의 대소문자 문장(`-eq`) | 그대로 둠(서브커맨드 대조의 대소문자이고, 재작업 1이 맞춘 것은 `tag` 옵션 대조) |

경계 탐색의 범위 — 리뷰 차단 2가 「열거가 빠짐없지 않다」였으므로, 같은 부류의 꼴을 더 찾아 두 사본과 v2.77.0 sh 사본에 재었습니다(sh는 Git Bash jq 없는 폴백 · ps1은 pwsh 7). 잰 꼴은 셋 묶음입니다.
- 감싼 전역 옵션 · 따옴표 변종 열(`git -C"." push` · `git "-C". push` · `git \-C . push` · `git $''push` · `git -c"a=b" push` · `git ""push` · `git p""ush` · `git p\ush` · `git $'\160ush'`): 마지막 하나만 통과(ANSI-C 이스케이프 열 — 경계)이고 나머지는 막힘.
- 전개 여덟(`git {push,}` · `git {push,status}` · `git pu{sh,}` · `git $(echo push)` · `git ${x:-push}` · `git ${x-push}` · `x=push; git $x` · `` git `echo push` ``): 모두 통과(경계로 적음 · v2.77.0도 같음).
- 별칭 · 감싼 호출 열(`git -c alias.p=push p` · `git p` · `alias g=git; g push` · `g(){ git "$@"; }; g push` · `command git push` · `exec git push` · `env git push` · `nice git push` · `time git push` · `xargs git push`): 앞의 넷은 통과(경계로 적음 · v2.77.0도 같음), 뒤의 여섯은 막힘.
이것은 꼴의 측정이지 셸 문법 전체를 덮은 것은 아닙니다.

### 재작업 2 재서술 자리

범위 선언(`scope-declared`) — 검색 패턴 `ANSI|감싼|대소문자를 가리|글롭|g"it"|GRE|공백으로 가른|낱말 가운데`(확장 정규식) · 대상 파일 집합 T07과 같은 44개 · 대조 항목 「재작업 2가 바꾼 규칙(낱말 가운데 `$` · 감싼 공백의 덧읽기 · 명령 낱말 대소문자) 또는 새 경계를 다시 적은 문장인가, 그렇다면 실측과 같은가」 · 검색 루트 저장소 루트. 걸린 자리 가운데 가드 규칙이 아닌 것(릴리즈 경로 글롭 · 하니스 발견 글롭 · 백틱으로 감싼 토큰 규칙)은 대상이 아닙니다.

| 자리 | 처분 |
|---|---|
| `docs/conventions.md` "tide-guard hook" 절 — 「두 사본이 여전히 갈리는 입력」 | 명령 낱말 git의 대소문자(두 사본 같음 · Linux에서는 과잉)를 더함 |
| 같은 절 — M114 항의 세그먼트 앞검사 문장 | `$`로 가른 `g$'it'`와 대소문자를 더함 |
| 같은 절 — 감싼 낱말 문단 | 낱말 가운데 ANSI-C를 더하고 재작업 2 케이스 묶음 이름을 더함. 전개 · 글롭이 git 낱말을 만드는 꼴(경계)과 남기는 꼴의 부류 문장을 더함 |
| 같은 절 — 따옴표 안 구분자 문단 뒤 | 「감싼 공백이 든 낱말」 문단을 새로 둠(덧읽기 · 원래 읽기를 남기는 까닭 · `tag` 위치 인자 · 닫히지 않은 따옴표 · 256글자 · 격자 측정) |
| 같은 절 — 지연 문장 | 재작업 2 측정으로 고침(아래 표 4) |
| `docs/project-context.md` 가드 요약 | 낱말 가운데 ANSI-C · 덧읽기 · 대소문자 · 경계 부류를 더함(리뷰 다음 단계 4) |
| `hooks/tide-guard.sh` · `hooks/tide-guard.ps1` 주석 | `GRE`의 `$` · 대소문자(`nrm`) · 덧읽기(`mrg` · `qs` · `toks` · `one` · `NP` · `Join-Quoted` · `noTagP`) · 지연을 피한 형태의 까닭을 적고, ps1의 「sh 사본은 대소문자를 가린다」 주석을 고침 |
| `tests/multi-repo/README.md` | `cases:` 245 · 시나리오 14행에 재작업 2 묶음 |

경계 탐색의 범위 — 리뷰가 권한 대로 꼴 목록 대신 자리 × 낱말 꾸밈의 격자를 만들어 bash 정답과 견줬습니다(생성기 · 정답 러너 · 판정은 세션 scratchpad `m117/r2`). 격자는 1202꼴입니다.
- git 자리 낱말 꾸밈 열셋(`git` · `"git"` · `'git'` · `g"it"` · `g$'it'` · `gi$"t"` · `\git` · `$'git'` · `"g"'i't` · `g\it` · `/usr/bin/g$'it'` · `gi$''t` · `g$'i't`) × 서브커맨드 여덟(`push` · `commit -m y` · `stash` · `stash list` · `tag v1` · `tag -l` · `status` · `log -1`).
- 값 자리 여덟(`-C` · `-c k=` · `--git-dir=` · `-c` · `>` · `2>` · `> ` · `<`) × 값 꾸밈 열넷(맨 값 · `"a b"` · `'a b'` · `a\ b` · `$'a b'` · `$"a b"` · 섞은 따옴표 · 낱말 가운데 따옴표 · 이스케이프 따옴표 등) × 서브커맨드 여덟.
- 서브커맨드 꾸밈 일곱 × 감싼 공백 `-C` 값 여섯, `tag` 인자 자리 아홉(위치 · `--format=` · `--format` · `-l` · `-m` · `--sort=` · 뒤 위치 인자 등) × 값 꾸밈 열넷, git 꾸밈 여섯 × 감싼 공백 `-C` 값 넷 × `push` · `status`.
- 정답은 꼴마다 빈 임시 디렉터리에서 `PATH` 앞에 둔 가짜 `git`(받은 인자를 적음)으로 Git Bash bash가 실제로 실행하게 하고, 적힌 인자를 git의 규칙(전역 옵션 · 서브커맨드 · `stash` 하위 · `tag` 쓰기 · 목록 · 값 옵션)으로 갈랐습니다. 쓰기 513 · 쓰기 없음 625 · 실행 안 됨 64꼴(입력 리다이렉트의 파일 없음 등)입니다.
- 결과: 작업 트리 두 사본(sh Git Bash 폴백 · ps1 pwsh 7 · PS 5.1)은 1202꼴 모두 같은 판정이고, 실행된 1138꼴에서 정답과 어긋나는 꼴이 없습니다(놓친 쓰기 0 · 과잉 0). v2.77.0은 쓰기 447꼴을, 재작업 1 사본은 쓰기 378꼴을 놓쳤고 재작업 1 사본은 쓰기 없음 30꼴을 막았습니다(`tag --format` 값 등). 실행 안 됨 64꼴 가운데 작업 트리가 막는 12꼴은 파일 없는 입력 리다이렉트 뒤의 쓰기이고, 파일이 있으면 bash는 쓰기를 실행합니다.
- 경계로 적은 꼴(전개 · 글롭 · ANSI-C 글자 코드 · 별칭)은 격자에 넣지 않고 따로 재었습니다 — 열셋 꼴 모두 세 가드(작업 트리 두 사본 · v2.77.0)가 통과시키고, `git stash 'list'`(과잉)만 막습니다.
이것도 격자의 측정이지 셸 문법 전체를 덮은 것은 아닙니다. 격자 밖의 꾸밈(예: 따옴표 안의 개행 · heredoc)은 재지 않았습니다.

### 재작업 3 재서술 자리

범위 선언(`scope-declared`) — 검색 패턴 `따옴표 안의 \`;\`|따옴표 안 구분자|인용 파서|bash도 실행하지|공백 든|git 토큰은|주석|탭`(확장 정규식) · 대상 파일 집합 T07과 같은 44개 · 대조 항목 「재작업 3이 바꾼 규칙(가린 읽기 · 공백 든 경로의 git 토큰 · 앞검사의 탭 · 끝 역슬래시 · `tag` 인자와 주석)을 다시 적은 문장이거나, 재작업 3이 닫은 경계를 아직 경계로 적은 문장인가」 · 검색 루트 저장소 루트. 걸린 자리 가운데 가드 규칙이 아닌 것(다른 절의 주석 · 탭 · 「인용」이라는 낱말)은 처분 밖입니다.

| 자리 | 처분 |
|---|---|
| `docs/conventions.md` "tide-guard hook" 절 — git 토큰 정의 문장 | 덧읽기가 이은 공백 든 경로의 git도 git 토큰임을 더함(재작업 2 판본에서 작은따옴표 꼴은 통과 · 큰따옴표 꼴은 우연히 막힘을 적음) |
| 같은 절 — `tag` 판정 문장 | `#`로 시작하는 토큰부터는 세지 않음을 더함 |
| 같은 절 — 따옴표 안 구분자 문단 | 경계 문장(「두 사본 모두 통과 · 막으려면 인용 파서」)을 걷고, 가린 읽기의 규칙 · 세우는 조건 · 세우지 않는 조건 · heredoc · 치환 안 구분자 · 인용 파서와의 관계를 적음 |
| 같은 절 — 감싼 공백 문단 | 「(bash도 실행하지 않는다)」를 걷고, 덧읽기가 서지 못하는 두 꼴과 그것을 가린 읽기가 막음을 적음. 끝 역슬래시 · 앞검사의 탭을 더함 |
| 같은 절 — 「두 사본이 여전히 갈리는 입력」 | 처분 없음 — 탭 꼴은 갈림이 아니게 되었고(재작업 2가 새로 만든 갈림이라 그 목록에 적혀 있지 않았음) 목록의 다른 꼴은 바뀌지 않음 |
| 같은 절 — 범위 항(인용 파서를 세우지 않음) | 처분 없음 — 가린 읽기는 따옴표 상태를 세는 읽기이고, 명령 문자열 안을 한 겹 더 셸로 파싱하지 않음(`sh -c 'git push'`는 여전히 통과) |
| 같은 절 — 지연 문장 | 가린 읽기가 서는 조건과 서는 꼴의 값(아래 표 5)을 더함 |
| `docs/project-context.md` 가드 요약 | 가린 읽기 · 공백 든 경로의 git · `tag`와 주석을 더함 |
| `hooks/tide-guard.sh` · `hooks/tide-guard.ps1` 주석 | `mask_awk` · `Get-Masked` 머리 주석을 새로 두고, `tag` 인자 · 공백 든 git 토큰 · `one`의 탭 · 끝 역슬래시를 적음 |
| `tests/multi-repo/README.md` | `cases:` 265 · 시나리오 14행에 재작업 3 묶음 |

경계 탐색의 범위 — 리뷰가 권한 새 축(주석 · 서브커맨드 뒤 따옴표 안 구분자 · 탭 · 공백 든 경로의 git)으로 격자를 하나 더 만들어 bash 정답과 견줬습니다(생성기 · 정답 러너는 세션 scratchpad `m117/r3`). 격자는 1576꼴입니다.
- 공백 든 경로의 git 넷(작은따옴표 · 큰따옴표 · 이스케이프 공백 · `.exe`) × 서브커맨드 여덟.
- 값 자리 셋(`-C` · `-c k=` · `>`) × 감싼 공백 · 탭 값 여덟(`"a b"` · `'a b'` · `a\ b` · `$'a b'`와 그 탭 꼴) × 서브커맨드 여덟 × 꼬리 일곱(없음 · `# don't` · `#'` · `"a; b"` · `'a & b'` · `"a | b"` · `a\;b`).
- `tag` 값 옵션 셋(`--format=` · `--format` · `--sort=`) × 같은 값 여덟 × 같은 꼬리 일곱, 서브커맨드 앞 따옴표 안 구분자 넷(`-c k='x;y'` 등) × 서브커맨드 여덟.
- 정답은 재작업 2와 같은 방법(빈 임시 디렉터리 · `PATH` 앞의 가짜 `git` · Git Bash bash)이고, 공백 든 경로에도 같은 가짜 `git`을 두었습니다. 1576꼴 모두 실행되었습니다.
- 결과: 작업 트리 두 사본(sh Git Bash 폴백 · dash · BusyBox · ps1 pwsh 7)은 1576꼴 모두 같은 판정이고, 놓친 쓰기가 없습니다. 재작업 2 ps1 사본은 쓰기 602꼴을 놓쳤습니다. 과잉은 48꼴이며 모두 한 부류입니다 — 감싼 공백이 든 값을 받은 `tag` 목록(`git tag --format="a b"`)에 홀로 선 따옴표가 든 주석(`# don't` · `#'`)이 붙은 꼴. 그 세그먼트는 따옴표가 닫히지 않아 덧읽기가 서지 못하고, 원래 읽기는 값의 뒷조각을 위치 인자로 세어 막습니다. 가린 읽기는 쓰기가 없다고 읽지만 읽기는 더하기만 하므로 막음이 남습니다. 재작업 2 사본도 48꼴을 모두 막았고 v2.77.0은 주석 없는 꼴부터 막았습니다(막는 쪽의 경계 — 아래 「미해결」).
이것도 격자의 측정이지 셸 문법 전체를 덮은 것은 아닙니다. 리뷰 라운드 2의 재현 꼴(주석 · 서브커맨드 뒤 구분자 · 끝 역슬래시 · 탭 · 공백 든 경로 · heredoc)은 케이스로 묶었습니다.

## 완료 기준 대조

| 기준 | 판정 | 근거 |
|---|---|---|
| 1 | 충족 | 위 「T01 처분표」 104행. git 버전 2.51.0.windows.1 · 실행 결과 칸 · v2.77.0 다섯 열(완료 기준의 네 환경 + dash 폴백) · 처분과 까닭. 배경 부류: `tag` 목록 옵션 일곱(`tag-sort` · `tag-format` · `tag-i` · `tag-ignore-case` · `tag-column` · `tag-no-column` · `tag-omit-empty` 외 값 꼴) · 묶은 짧은 옵션(`bun-*`) · 리다이렉트(`rd-*`) · 감싼 낱말(`q-*` · `ps-*`) · 간접 실행(`i-*`) · 따옴표 안 구분자(`s-*`)가 모두 행으로 있습니다 |
| 2 | 충족 | 「막음」 65꼴 모두 작업 트리 다섯 열이 `B`입니다(T01 표 — 재작업 3 뒤 대조 묶음의 `t01` 104꼴 판정은 다섯 환경 모두 impl 때와 같고, 재작업 3이 막은 따옴표 안 구분자 셋만 바뀌었습니다. jq 경로는 jq 대역으로 셋을 따로 재 막음을 확인했습니다). 재작업 1 · 2가 막은 꼴(이스케이프 리다이렉트 · 감싼 전역 옵션 · ANSI-C · 이름 붙은 fd · 대문자 `tag -L` · 낱말 가운데 ANSI-C · 감싼 공백 · 대문자 명령 낱말 · 재작업 3의 따옴표 안 구분자 · 주석 · 공백 든 경로의 git · 감싼 탭)도 두 사본이 막습니다. `tests/multi-repo` 136케이스(차단 91 · 통제 45)가 두 러너에서 같은 명령 · 같은 기대이고, 마지막 측정에서 세 러너가 초록입니다(아래 「테스트 결과」). 짝 통제는 통제 45케이스입니다. 케이스 이름 목록은 위 표 |
| 3 | 충족 | 아래 「되돌림 실측」 — 되돌림 행 37개를 sh 사본(Git Bash · jq 없는 폴백)과 ps1 사본(pwsh)에서 136케이스에 돌렸고, 차단 91케이스는 두 열 모두에서 한 행 이상 붉습니다(ps1의 탭 두 케이스는 `R27` · `R28`). 두 열의 붉은 집합이 다른 행은 6개입니다(`R3` · `R6` · `R11` · `R14` · `R15` · `R33` — 아래 표의 결과 칸). 통제 45케이스 가운데 붉는 행이 있는 것은 21케이스입니다(통제는 되돌림 대상이 아님 — 아래) |
| 4 | 부분 | 환경 다섯의 꼴 수와 차이 수는 아래 「표 3」에 있습니다(sh 세 환경 9691꼴 · 차이 941, pwsh 7 · PS 5.1 9691꼴 · 차이 943 — 재작업 2가 격자 1202꼴을 더했고, 재작업 3에서는 따옴표 안 구분자 세 꼴이 통과 → 막음으로 바뀌었습니다). 올라간 쪽(통과 → 막음)은 모두 처분표 · 재작업 1 · 2 · 3의 「막음」 부류입니다(격자 쪽은 bash 정답이 쓰기이거나 파일 없는 입력 리다이렉트 뒤의 쓰기). 내려간 쪽(막음 → 통과) 104꼴(sh) · 102꼴(ps1)은 재작업 1 때와 같은 집합이고 「막음」 집합이 아니라 「쓰기 없음 — 완화」 부류라 완료 기준의 문면(차이 집합 = 「막음」 집합)과 다릅니다. 그래서 「부분」으로 적습니다. 격자 쪽에서는 v2.77.0과 견줘 내려간 꼴이 없습니다(재작업 1과 견주면 `tag --format` 값 등 30꼴이 내려갔고 모두 정답이 쓰기 없음입니다) |
| 5 | 부분 | 사용자 결정으로 경계에 적었습니다(2026-12-19). 여덟 꼴 × 다섯 크기 · 환경 셋에서 rc는 모두 기대와 같고, 크기를 두 배로 할 때의 비는 모두 2.31 이하입니다. mawk는 모든 칸이 10초 이하입니다. BusyBox 512KB 칸이 10초를 넘는 꼴이 셋입니다(`subst-tail` 12.23초 · `cont-crlf` 14.75초 · `quoted-git` 13.00초). 크기에 비례하고, 2026-12-19 사용자 결정으로 규약 지연 문장에 경계로 적었습니다. 재작업 3의 가린 읽기는 이 여덟 꼴에서 서지 않고(BusyBox 512KB 네 꼴을 다시 재 같음), 서는 꼴은 아래 「표 5」에 따로 쟀습니다 — BusyBox 512KB `mask-cmt` 12.09초가 같은 경계 부류입니다. 기준 문면(512KB 10초 이하)은 충족하지 않으므로 「부분」입니다. macOS awk는 릴리즈 PR의 CI `posix` macOS 레그에서 방전합니다 |
| 6 | 충족 | 규약 경계 항에서 막은 꼴을 걷었고 남은 꼴에 까닭이 있습니다(T07 표 · 「재작업 1 재서술 자리」 · 「재작업 2 재서술 자리」 · 「재작업 3 재서술 자리」). 리뷰 라운드 2가 찾은 누락(주석 · 서브커맨드 뒤 따옴표 안 구분자 · 끝 역슬래시 · 공백 든 경로의 git · 탭)은 모두 막았고, 경계로 두었던 따옴표 안 구분자도 막아 경계 항에서 걷었습니다. 리뷰 라운드 1이 찾은 누락 가운데 낱말 가운데 ANSI-C · 감싼 공백 · 대문자 명령 낱말은 막았고, git 낱말을 만드는 전개 · 글롭은 까닭과 함께 경계 항에 더했습니다. 남기는 꼴은 이제 부류로 적었습니다(셸이 실행 때 만드는 낱말 · bash만의 이스케이프 해독 — 열거는 그 예시). 열거가 빠짐없는지는 꼴 목록이 아니라 자리 × 꾸밈 격자 1202꼴과 재작업 3의 새 축 격자 1576꼴로 쟀습니다. 두 격자 안에서 두 사본은 놓친 쓰기가 없고, 과잉은 새 격자의 한 부류 48꼴(감싼 공백 값의 `tag` 목록 + 홀로 선 따옴표가 든 주석 — 막는 쪽 · 재작업 2와 같음)뿐입니다. 격자 밖은 재지 않았습니다 |
| 7 | 충족 | 위 「T07 재서술 자리」 — 검색 패턴 · 대상 파일 집합(44개) · 대조 항목 · 검색 루트와 자리마다의 처분 |
| 8 | 충족 | 아래 「마지막 측정」. dash · bash 축은 릴리즈 PR의 CI `posix` 레그로 방전합니다 |

## 변경 파일 요약

| 구분 | 파일 |
|---|---|
| 추가 | `docs/reports/M117-impl.md` |
| 수정 | `hooks/tide-guard.sh` · `hooks/tide-guard.ps1` · `tests/multi-repo/run.sh` · `tests/multi-repo/run.ps1` · `tests/multi-repo/README.md` · `tests/guard-latency/measure.sh` · `tests/guard-latency/README.md` · `.github/workflows/tests.yml` · `docs/conventions.md` · `docs/project-context.md` |
| 삭제 | 없음 |

`docs/milestones/M117.md`(신규)와 `docs/epics/E2.md`(M117 줄)는 직전 `/tide:milestone`의 미커밋 산출물이라 git 기준으로는 이 트리의 변경에 함께 보입니다.

## 테스트 결과

| 축 | 값의 출처 | 값 |
|---|---|---|
| 로컬에서 잰 값 | `axis-valued-locally` (pwsh 7.7.1 · Windows PowerShell 5.1.26100 · Git Bash `sh` — Windows 11 · Docker `alpine:latest`(BusyBox 1.37.0) · `ubuntu:24.04`(dash · mawk 1.3.4)) | 아래 「마지막 측정」 · 표 3 · 표 4 |
| 판정을 CI에 넘긴 축 | `axis-judged-by-ci` (`sh` — `dash` · `bash`, 잡 `posix` · macOS awk 지연) | 릴리즈 단계에서 확인 |

**마지막 측정** — 재작업 3의 이 보고서를 쓴 뒤의 트리에서 잰 값입니다.

| 하니스 | 실행 환경 | 결과 |
|---|---|---|
| `tests/discover` 전수 | pwsh 7.7.1 | PASS=1092 FAIL=0 · 실행 머리 `# plan input: local` · README `cases:` 1092와 같음 |
| `tests/discover` 전수 | Windows PowerShell 5.1.26100 | PASS=1092 FAIL=0 |
| `tests/discover` Part F · G · P · U · V(바뀐 파일을 읽는 파트) | Git Bash `sh` | 185/0 · 37/0 · 47/0 · 7/0 · 73/0(부분 실행의 Part F는 `F1`이 빠져 선언 186보다 하나 적다 — README의 부분 실행 문단) |
| `tests/multi-repo` | Git Bash `sh`(jq 없는 폴백) · pwsh 7.7.1 · Windows PowerShell 5.1 | 셋 다 PASS=265 FAIL=0 · README `cases:` 265와 같음 |
| `tests/site-includes` | pwsh 7.7.1 | PASS=57 FAIL=0 |

`dash` · `bash` 전수는 넘긴 축(`posix` 잡)이라 로컬에서 재지 않았습니다. Git Bash의 `tests/discover`는 이번 변경이 읽히는 파트(규약 인용 G · 케이스 수 F · 보고서 P · U · V)만 돌렸습니다.

**표 3 — 판정 대조(v2.77.0 대 작업 트리, 9691꼴 — 재작업 3 뒤)**

꼴은 M114 · M115 · M116이 모은 대조 묶음(`cases` 1773 · `cases2` 2500 · `m114` 3136)과 T01 104꼴(합 7513), 재작업 1이 더한 이스케이프 리다이렉트 부류 `esc` 976꼴, 그리고 재작업 2가 더한 격자 `q2` 1202꼴(위 「재작업 2 재서술 자리」)입니다. 훅 입력 JSON을 두 가드에 먹여 rc를 견줬습니다(sh는 jq 없는 폴백 · ps1은 같은 JSON을 프로세스 안에서 판정하는 배치).

| 환경 | 꼴 | 차이 | 통과 → 막음 | 막음 → 통과 | 0 · 2 밖 rc |
|---|---|---|---|---|---|
| Git Bash gawk(sh 폴백) | 9691 | 941 | 837 | 104 | 0 |
| dash + mawk(Docker `ubuntu:24.04`) | 9691 | 941 | 837 | 104 | 0 |
| BusyBox(Docker `alpine:latest`) | 9691 | 941 | 837 | 104 | 0 |
| pwsh 7.7.1 | 9691 | 943 | 841 | 102 | 0 |
| Windows PowerShell 5.1 | 9691 | 943 | 841 | 102 | 0 |

- **재작업 2 사본과 견준 변화(재작업 3)** — 9691꼴에서 판정이 바뀐 꼴은 다섯 환경 모두 T01의 따옴표 안 구분자 셋(`t01/s-semi` · `s-pipe` · `s-amp` — 통과 → 막음)뿐입니다. 가린 읽기 · 공백 든 git 토큰 · 탭 · `tag`와 주석은 대조 묶음의 다른 꼴을 바꾸지 않았습니다. sh 세 환경의 결과는 재작업 2와 같은 다섯 꼴(`cases/53` · `m114/0249`~`0252`)에서만 Git Bash와 Docker 둘이 갈리고, pwsh 7과 PS 5.1은 재작업 2와 같은 한 꼴(`cases/46`)에서만 갈립니다. 새 축 격자 1576꼴은 위 「재작업 3 재서술 자리」에 따로 적었습니다(sh 세 환경 · pwsh 7 — 대조 묶음에는 넣지 않았습니다).
- **재작업 1 사본과 견준 변화** — 앞의 8489꼴에서 sh 판정이 바뀐 꼴은 `GIT push` · `Git push`(`m114/0308` · `0309` — 통과 → 막음) 둘뿐이고, ps1은 바뀐 꼴이 없습니다(원래 대소문자를 무시). 나머지 차이(sh 461 · ps1 459)는 격자 `q2`에서 나왔습니다.
- **`q2` 1202꼴의 bash 정답** — v2.77.0과 견줘 올라간 459꼴은 정답이 쓰기인 447꼴과, 파일 없는 입력 리다이렉트(`git <a" b"c push` 꼴) 뒤의 쓰기 12꼴입니다. 내려간 꼴은 없습니다. 작업 트리는 실행된 1138꼴에서 정답과 모두 같습니다(sh · ps1 같음).
- **`esc` 976꼴** — 재작업 1 때와 판정이 같습니다(통과시키는 쓰기는 경계로 적은 `git $'\x70ush'` 하나).
- sh 세 환경의 차이 집합은 같고, dash와 BusyBox의 결과 파일은 바이트까지 같습니다. Git Bash와 Docker 둘이 갈리는 꼴은 impl 때와 같은 다섯(`cases/53` · `m114/0249`~`0252` — v2.77.0부터)입니다. pwsh 7과 PS 5.1이 갈리는 꼴은 `cases/46` 하나이고 v2.77.0도 같습니다.
- 두 사본의 판정이 다른 꼴(7513꼴 쪽 · sh는 Git Bash)은 v2.77.0 50 → impl 40 → 재작업 1 뒤 38 → 재작업 2 뒤 36입니다(`GIT push` · `Git push`를 맞춘 몫). `esc` · `q2`에서는 두 사본이 갈리는 꼴이 없습니다.

**표 4 — 지연(`tests/guard-latency/measure.sh` · jq 없는 폴백 · 초 · 재작업 2 뒤의 작업 트리 · 모든 칸 rc가 기대와 같음 · 다른 부하 없이 잼)**

| 환경 | 꼴 | 64KB | 128KB | 256KB | 512KB | 1MB | 비 256→512 · 512→1M |
|---|---|---|---|---|---|---|---|
| BusyBox | push-tail | 0.10 | 0.19 | 0.38 | 0.77 | 1.53 | 2.03 · 1.99 |
| BusyBox | git-run | 0.45 | 0.79 | 1.60 | 3.11 | 6.16 | 1.94 · 1.98 |
| BusyBox | x-lines | 0.63 | 1.27 | 2.60 | 5.18 | 10.51 | 1.99 · 2.03 |
| BusyBox | tag-list | 0.51 | 1.00 | 1.99 | 4.05 | 8.13 | 2.04 · 2.01 |
| BusyBox | subst-tail | 1.50 | 2.96 | 5.90 | 12.23 | 24.69 | 2.07 · 2.02 |
| BusyBox | cont-crlf | 1.63 | 3.65 | 7.19 | 14.75 | 29.70 | 2.05 · 2.01 |
| BusyBox | redir-head | 1.00 | 1.94 | 3.94 | 7.83 | 16.04 | 1.99 · 2.05 |
| BusyBox | quoted-git | 1.60 | 3.30 | 6.55 | 13.00 | 25.93 | 1.98 · 1.99 |
| dash + mawk | push-tail | 0.04 | 0.04 | 0.07 | 0.14 | 0.28 | 2.00 · 2.00 |
| dash + mawk | git-run | 0.04 | 0.07 | 0.13 | 0.24 | 0.48 | 1.85 · 2.00 |
| dash + mawk | x-lines | 0.06 | 0.09 | 0.17 | 0.35 | 0.74 | 2.06 · 2.11 |
| dash + mawk | tag-list | 0.05 | 0.08 | 0.16 | 0.32 | 0.66 | 2.00 · 2.06 |
| dash + mawk | subst-tail | 0.21 | 0.32 | 0.65 | 1.50 | 3.18 | 2.31 · 2.12 |
| dash + mawk | cont-crlf | 0.27 | 0.25 | 0.47 | 0.86 | 1.77 | 1.83 · 2.06 |
| dash + mawk | redir-head | 0.16 | 0.17 | 0.26 | 0.56 | 1.06 | 2.15 · 1.89 |
| dash + mawk | quoted-git | 0.10 | 0.19 | 0.37 | 0.74 | 1.47 | 2.00 · 1.99 |
| Git Bash gawk | push-tail | 0.74 | 0.75 | 0.85 | 0.91 | 1.08 | 1.07 · 1.19 |
| Git Bash gawk | git-run | 0.74 | 0.86 | 1.02 | 1.27 | 1.90 | 1.25 · 1.50 |
| Git Bash gawk | x-lines | 1.09 | 1.41 | 1.86 | 2.90 | 4.93 | 1.56 · 1.70 |
| Git Bash gawk | tag-list | 0.71 | 0.81 | 0.98 | 1.24 | 1.80 | 1.27 · 1.45 |
| Git Bash gawk | subst-tail | 0.90 | 1.05 | 1.41 | 2.11 | 3.58 | 1.50 · 1.70 |
| Git Bash gawk | cont-crlf | 0.94 | 1.20 | 1.73 | 2.80 | 4.98 | 1.62 · 1.78 |
| Git Bash gawk | redir-head | 0.88 | 1.03 | 1.13 | 1.54 | 2.41 | 1.36 · 1.56 |
| Git Bash gawk | quoted-git | 0.94 | 1.12 | 1.52 | 2.27 | 3.79 | 1.49 · 1.67 |

v2.77.0 기준선(BusyBox, 256KB · 512KB): `subst-tail` 5.81 · 12.02 · `cont-crlf` 6.87 · 13.12 · `redir-head` 8.43 · 17.11(rc 0 — 쓰기를 못 봄) · `quoted-git` 2.23 · 4.50(rc 0). 재작업 1 뒤 BusyBox 512KB: `subst-tail` 11.96 · `cont-crlf` 14.85 · `redir-head` 7.68 · `quoted-git` 11.44초. 재작업 2는 sh 사본의 판정 awk에 세그먼트 앞거름 · git 자리의 소문자 견주기(`tolower`)와, 따옴표 · 역슬래시가 든 세그먼트의 덧읽기(`mrg` — 조각마다 정규식 한 번, 따옴표 · 역슬래시가 든 조각만 글자 배열로 상태를 셈)를 더했습니다. BusyBox 512KB에서 재작업 1과 견주면 `subst-tail` 12.23 · `cont-crlf` 14.75 · `redir-head` 7.83 · `quoted-git` 13.00초입니다. ps1 사본의 지연은 이 표의 대상이 아닙니다(위 「구현 중 발견」의 PS 5.1 값 참조).

재작업 3 뒤 BusyBox 512KB(같은 컨테이너 · 다른 부하 없이): `subst-tail` 12.05 · `cont-crlf` 15.20 · `quoted-git` 13.00 · `tag-list` 4.43초로 재작업 2와 같은 수준입니다. 표의 여덟 꼴 가운데 쓰기가 아닌 꼴은 `tag-list` 하나이고 따옴표가 없어, 가린 읽기는 어느 꼴에서도 서지 않습니다(sh는 첫 판정이 쓰기면 세우지 않고, 따옴표 · 역슬래시와 구분자 · `#` · 줄바꿈이 함께 있어야 세웁니다). 그래서 표 4는 다시 재지 않고 이 네 칸으로 확인했습니다.

**표 5 — 가린 읽기가 서는 큰 명령(재작업 3 · 쓰기 없음 · rc 0 · 초)** — `mask-sep`은 `git log -1 ` + `"a;b" `×N, `mask-cmt`는 `git status` 줄 + `x # don't` 줄×N입니다. 재작업 2 사본과 같은 입력으로 견줬습니다.

| 환경 | 꼴 | 256KB | 512KB | 1MB | 재작업 2 사본 512KB |
|---|---|---|---|---|---|
| BusyBox | mask-sep | 6.74 | 9.86 | 20.18 | 3.79 |
| BusyBox | mask-cmt | 6.88 | 12.09 | 20.92 | 7.99 |
| dash + mawk | mask-sep | 0.28 | 0.55 | — | 0.27 |
| dash + mawk | mask-cmt | 0.28 | 0.46 | — | 0.35 |
| Git Bash gawk | mask-sep | 1.73 | 2.21 | — | 1.36 |
| Git Bash gawk | mask-cmt | 2.29 | 3.53 | — | 2.09 |
| Windows PowerShell 5.1 | mask-sep | 4.94 | 9.08 | 17.20 | 1.69 |
| Windows PowerShell 5.1 | mask-cmt | 10.86 | 21.14 | 32.93 | 17.21 |

크기에 비례합니다(BusyBox · PS 5.1의 256KB → 1MB가 3~4배). 늘어난 몫은 가린 명령을 한 번 더 판정하는 비용이고, 가리기 자체는 작습니다(PS 5.1에서 `Get-Masked`만 512KB 0.42초 · 0.21초). BusyBox 512KB `mask-cmt`가 10초를 넘습니다 — 2026-12-19 사용자 결정의 BusyBox 512KB 경계(미해결 1)와 같은 부류로 적습니다. dash · Git Bash의 1MB 칸과 pwsh 7은 재지 않았습니다. BusyBox · dash 칸은 `/proc/uptime`(1/100초), Git Bash 칸은 `date +%N`, PS 5.1 칸은 `Stopwatch`로 쟀고, 표 4의 하니스(`tests/guard-latency/measure.sh`)는 쓰지 않았습니다(이 두 꼴은 하니스에 넣지 않았습니다).

실제 실행 확인(`measure-not-cached`) — 하니스는 캐시가 없는 스크립트입니다. 매 실행의 샌드박스 경로(프로세스 번호가 붙는다)와 결과 줄의 총계를 보고, 그 실행이 이 트리에서 새로 돈 것을 확인했습니다.

**구현 중 발견 · 수정한 것**
- **재작업 2 — ps1 덧읽기의 PS 5.1 비용** — 처음 `Join-Quoted`는 조각마다 상태 함수를 불러, `git tag -l` + `"a b" `×80000(512KB)이 PS 5.1에서 재작업 1 사본 13초 → 32초였습니다. 상태 계산을 반복문 안에 펼쳐 19초가 됐습니다(나머지는 두 읽기를 모두 판정하는 몫 · 다른 부하가 있는 채 잼). 펼친 판본으로 격자 · 대조 묶음 · 되돌림을 다시 쟀습니다.
- **재작업 2 — sh 판정 awk의 BusyBox 지연** — 처음 형태(줄마다 `tolower` 복사 · 토큰마다 소문자 견주기 · 토큰 배열을 함수 인자로 넘김 · 덧읽기 상태를 늘 걷기)를 같은 BusyBox 컨테이너에서 재작업 1 사본과 번갈아 재니 512KB `x-lines` 8.1 → 12.7초 · `push-tail` 0.75 → 1.2초 · `quoted-git` 11.3 → 15.7초였습니다. 판정 awk만 바꿔 끼운 사본과 바깥만 바꿔 끼운 사본으로 원인을 판정 awk에 좁히고, 한 갈래씩 되돌려 원인 넷을 찾았습니다 — 줄마다의 정규식(묶음 안의 `$`가 BusyBox 정규식을 눈에 띄게 늦춘다 · 대문자 갈래를 정규식에 더하는 것도 같다) · 배열 인자 · 대소문자 처리 · 덧읽기 상태 걷기. 그래서 `git`이 없는 줄은 g · G가 없으면 정규식 없이 넘기고, `T`를 전역으로 되돌리고, 대문자는 G · I · T가 든 세그먼트에서만 다루고(`nrm`), 한 종류 따옴표 줄은 미리 가립니다(`one`). 바꾼 뒤 같은 방식으로 재니 `x-lines` 5.1초(재작업 1보다 빠름) · `push-tail` 0.75초로 재작업 1과 같거나 빠르고, `quoted-git`은 13.0초로 재작업 1(11.5초)보다 약 1.5초 깁니다. 처음 `one`은 공백 없는 쌍을 `gsub`로 지웠는데(BusyBox 11.5초), 그 판본으로 잰 지연 표에서 Git Bash gawk(5.0.0)의 `quoted-git`이 256KB 23초 · 512KB 89초로 크기의 제곱이었습니다 — gawk 5.0의 `gsub`가 바꿀 자리 수의 제곱으로 들었습니다(`"git" `×1만 · 2만 · 4만이 로캘과 무관하게 1.4 · 4.6 · 18.4초). 그래서 따옴표 글자로 한 번 `split`하는 꼴로 바꿨고(gawk 512KB 2.3초), BusyBox의 1.5초는 그 값입니다. 최종 형태로 탐침 · 대조 묶음(sh 세 환경) · 되돌림 · 지연을 다시 쟀고, 대조 묶음의 sh 판정은 바꾸기 전 사본과 9691꼴 모두 같았습니다.
- **재작업 2 — 첫 되돌림 실행** — 위 펼치기 전의 ps1을 읽은 채 시작해 멈추고, 최종 사본으로 처음부터 다시 쟀습니다.
- **재작업 1 — `git tag {fd}>x v1` 케이스** — 차단 케이스로 넣었으나 어느 되돌림 행에서도 붉지 않았습니다(`{fd}`를 리다이렉트로 몰라도 `tag`의 위치 인자로 보여 막힘). 붉을 수 있는 통제 `git tag {fd}>x`(목록 · 통과)로 바꿨고, 그 케이스는 `R3` · `R14` · `R21`에서 붉습니다.
- **재작업 1 — bash 정답의 역슬래시** — 정답 러너가 처음에는 명령을 `bash -c` 인자로 넘겨 Windows 명령줄이 짝수 역슬래시를 접었습니다(`x\\>`가 `x\>`가 됨). 명령을 스크립트 파일로 넘기게 고쳐 다시 쟀습니다.
- **재작업 1 — 지연 오염** — 첫 지연 측정이 되돌림 실행과 겹쳐 몇 칸이 최대 11% 높았습니다. 다른 부하 없이 다시 재 표 4에 실었습니다.
- **끝에 홀로 선 역슬래시** — 처음 `unq`는 끝의 역슬래시를 버려 `git\` 줄바꿈 `push`(bash에서는 줄 잇기라 `gitpush` — 쓰기 없음)를 `git push`로 보고 막았습니다(대조 묶음 `m114/0336`). 원문을 돌려주게 고치고 통제 케이스(`mr117-75`)를 더했습니다.
- **`redir-head` 첫 꼴** — `>x `×N을 서브커맨드 뒤에 두었더니 bash에서 리다이렉트 뒤 토큰이 서브커맨드가 되지 않아 쓰기가 아니었습니다. `git ` + `>x `×N + `push`로 바꿨습니다.

**생명주기 상태표**(`lifecycle-state-table`) — 판정 조건이 바뀐 것은 가드의 쓰기 판정(두 사본)과 `tests/multi-repo`의 새 케이스입니다. 가드는 `.tide/phase` 값과 명령만 읽습니다. 마일스톤 · 보고서 · 버전 파일 · CHANGELOG · 회고는 읽지 않습니다. 전이 가운데 이 입력을 바꾸는 것은 phase를 쓰는 단계뿐이라, 가드 행은 phase 값마다 사본(빈 임시 디렉터리에 `.tide/phase`만 둠)에서 v2.77.0과 작업 트리 가드를 함께 돌렸습니다. 꼴 넷: `git push >x`(v2.77.0도 막음) · `"git" push` · `git tag --sort=refname v1` · `git tag -l >x`(읽기).

| 상태 | 사본에서 만든 방법 | 기대 | 실제 |
|---|---|---|---|
| ⑴ 사이클 중 — `tr-draft` `tr-impl` | 작업 트리 그대로 | multi-repo 새 케이스 초록 | 마지막 측정의 multi-repo 세 러너 |
| ⑵ 리뷰 뒤 릴리즈 전 — ⑴ + `tr-review` | 해당 없음(입력 항등 — 리뷰 보고서는 가드 입력 밖) | 초록 | ⑴의 값 |
| ⑶ 릴리즈 커밋 — ⑵ + `tr-release-commit` | 해당 없음(버전 파일 · CHANGELOG · 표지는 입력 밖, phase만 `release` — 아래 가드 행) | 초록 | ⑴의 값 |
| ⑷ 태그 뒤 후처리 전 — ⑶ + `tr-tag` 또는 `tr-pr-finalize` | 해당 없음(트리가 ⑶과 같다) | 초록 | ⑴의 값 |
| ⑸ 태그 뒤 후처리 후 — ⑷ + `tr-retro` | 해당 없음(회고 문서 · 원장은 입력 밖) | 초록 | ⑴의 값 |
| ⑹~⑻ 다음 마일스톤 초안 — ⑵ · ⑶ · ⑷ + `tr-draft`(⑻은 `tr-retro-skip`도) | 해당 없음(마일스톤 문서 · 에픽은 입력 밖, phase는 `milestone` — 아래 가드 행) | 초록 | ⑴의 값 |
| ⑼ debug 릴리즈 커밋 · ⑽ 후처리를 건너뛴 뒤 debug 릴리즈 커밋 — `tr-debug-open` `tr-debug-done` `tr-debug-release` | 해당 없음(debug 보고서 · 세션 파일은 입력 밖, phase는 `debug` · `release` — 아래 가드 행) | 초록 | ⑴의 값 |
| ⑾ 강행 릴리즈 커밋 — ⑴ + `tr-forced` | 해당 없음(입력 항등 — phase `release`) | 초록 | ⑴의 값 |
| ⑿ 파트 선택 실행 — `tr-part-select` | 해당 없음(`tests/multi-repo`에는 부분 실행 경로가 없고, `tests/discover`의 판정은 바꾸지 않음) | — | — |
| ⒀~⒄ debug · 강행 · 함께 릴리즈의 조합 | 해당 없음(입력 항등 — 바뀌는 입력이 모두 가드 입력 밖) | 초록 | ⑴의 값 |
| ⒅ 대상 레포에서 새 규칙이 처음 도는 릴리즈 — ⑵ + `tr-downstream` + `tr-release-commit` | 문면 — 가드는 대상 레포의 `.tide/phase`를 읽고 같은 판정을 냅니다(이 저장소의 선언을 읽지 않음). `hooks/hooks.json`은 v2.77.0과 같습니다 | 대상 레포에서도 같은 판정 | 문면(실측 없음) |
| ⒆ 진행 중인 사이클에 debug 세션이 열린 채 · ⒇ 리뷰 판정 `불가`인 채 재작업 전 · `st-fail-then-draft` | 해당 없음(입력 항등) | 초록 | ⑴의 값 |
| 가드 — phase `idle` · `impl` · `review` · `debug` · `milestone` · `convert` · 목록 밖 값(`bogus`) | 사본 디렉터리에 그 값을 쓰고 위 네 꼴을 넣음(sh는 Git Bash jq 없는 폴백, ps1은 pwsh 7) | 2 · 2 · 2 · 0 | 일곱 값 모두 작업 트리 두 사본이 2 · 2 · 2 · 0, v2.77.0 두 사본은 2 · 0 · 0 · 0(재작업 1 · 2 · 3 뒤 사본으로 다시 재 같음) |
| 가드 — phase `release` · 상태 파일 없음 | 같음 | 0 · 0 · 0 · 0 | 두 경우 모두 네 가드(작업 트리 · v2.77.0 × sh · ps1)가 0 · 0 · 0 · 0(재작업 1 · 2 · 3 뒤 사본으로 다시 재 같음) |
| 가드 실패 — 시간 한도 초과 · `sh` 없음 · 0과 2가 아닌 종료 | 해당 없음(`hooks/hooks.json`이 v2.77.0과 같아 처리가 바뀌지 않음) | 지나감(v2.77.0과 같음) | 문서 근거만(규약 「훅 시간 한도」 항) |

## 되돌림 실측

기준선은 교란 없는 두 사본입니다(행 `R0` — 136케이스 모두 기대와 같음, sh · ps1). 재작업 3 뒤의 최종 사본으로 행 37개를 모두 다시 쟀습니다(R31~R37은 재작업 3이 더한 행이고, R25~R30은 재작업 2가 더한 행입니다. 재작업 3은 sh 판정 블록을 함수 `jdg`로 감쌌으나 교란 앵커는 그대로 한 번씩 나옵니다). 행마다 작업 트리 가드를 임시 디렉터리에 복사하고 판정 줄 하나(또는 한 갈래)를 바꾼 사본에 136케이스를 먹였습니다(원본은 건드리지 않아 복원이 필요 없습니다). 케이스 명령 · JSON · 기대는 `tests/multi-repo` 두 러너와 같은 목록에서 생성했고, `.tide/phase`는 `impl`입니다. sh 열은 Git Bash `sh`의 jq 없는 폴백, ps1 열은 pwsh 7에서 잰 값이며, 교란은 두 사본의 같은 갈래를 함께 바꿨습니다(앵커 문자열이 정확히 한 번 나올 때만). 결과 칸의 `k/136`은 136케이스 가운데 붉은 수입니다. 붉은 케이스 칸은 sh 열의 집합이고, ps1 열이 다른 행은 결과 칸에 그 차이를 적었습니다.

<!-- reversal-table:start -->
<!-- reversal-table-main: mr117-07 mr117-14 mr117-97 mr117-109 mr117-123 -->

| 행 이름 | 깬 것 | 축 | 붉은 케이스 | 결과 |
|---|---|---|---|---|
| R1 | `>&` `<&` `&>`의 `&`를 다시 구분자로(분리 전 지우기를 뺌) | broken | mr117-08;mr117-13;mr117-15;mr117-21;mr117-22;mr117-24;mr117-25;mr117-90;mr117-91 | sh 9/136 · ps1 9/136 |
| R2 | `>` 바로 뒤 파이프 글자(덮어쓰기 리다이렉트)를 다시 구분자로 | broken | mr117-14 | sh 1/136 · ps1 1/136 |
| R3 | 리다이렉트 걷기 전체를 뺌(토큰을 그대로 판정) | broken | mr117-00;mr117-01;mr117-02;mr117-03;mr117-04;mr117-05;mr117-06;mr117-07;mr117-08;mr117-09;mr117-10;mr117-11;mr117-12;mr117-13;mr117-14;mr117-15;mr117-16;mr117-29;mr117-33;mr117-88;mr117-89;mr117-92;mr117-93 | sh 23/136 · ps1 26/136(ps1만 `mr117-103` · `mr117-104` · `mr117-117`) |
| R4 | 연산자만 든 토큰이 대상 토큰을 걷지 않음 | broken | mr117-07 | sh 1/136 · ps1 1/136 |
| R5 | 낱말에 붙은 리다이렉트를 자르지 않음 | broken | mr117-00;mr117-01;mr117-02;mr117-03;mr117-04;mr117-05;mr117-33;mr117-92;mr117-93 | sh 9/136 · ps1 9/136 |
| R6 | 옛 목록 옵션 집합으로 되돌림(`--sort` · `--format` 값 꼴 · `-i` 등 일곱을 목록 옵션으로) | adversarial | mr117-36;mr117-37;mr117-38;mr117-39;mr117-40;mr117-41;mr117-42;mr117-43;mr117-106 | sh 9/136 · ps1 10/136(ps1만 `mr117-97`) |
| R7 | 묶은 짧은 옵션을 펼치지 않음 | broken | mr117-55 | sh 1/136 · ps1 1/136 |
| R8 | 값 옵션이 값을 먹지 않음 | broken | mr117-50;mr117-51;mr117-114 | sh 3/136 · ps1 3/136 |
| R9 | git 자리에서 감싼 낱말을 풀지 않음 | broken | mr117-57;mr117-58;mr117-59;mr117-60;mr117-68;mr117-69;mr117-86;mr117-98;mr117-99;mr117-124;mr117-125 | sh 11/136 · ps1 11/136 |
| R10 | 서브커맨드 · 전역 옵션 자리에서 감싼 낱말을 풀지 않음 | broken | mr117-61;mr117-62;mr117-63;mr117-64;mr117-65;mr117-66;mr117-67;mr117-68;mr117-84;mr117-85;mr117-87 | sh 11/136 · ps1 11/136 |
| R11 | 세그먼트 앞검사를 맨 `git` 글자열만 보게 | broken | mr117-59;mr117-60;mr117-98;mr117-99;mr117-107;mr117-108 | sh 6/136 · ps1 4/136(sh만 `mr117-107` · `mr117-108`) |
| R12 | 닫히지 않은 따옴표도 풂 | broken | mr117-70;mr117-71;mr117-72 | sh 3/136 · ps1 3/136 |
| R14 | v2.77.0의 tag 판정으로 되돌림(리다이렉트에서 tag 인자를 멈춤 · 리다이렉트 걷기 없음) | adversarial | mr117-00;mr117-01;mr117-02;mr117-03;mr117-04;mr117-05;mr117-06;mr117-07;mr117-08;mr117-09;mr117-10;mr117-11;mr117-12;mr117-13;mr117-14;mr117-15;mr117-16;mr117-17;mr117-18;mr117-19;mr117-20;mr117-21;mr117-22;mr117-23;mr117-24;mr117-25;mr117-26;mr117-33;mr117-35;mr117-88;mr117-89;mr117-92;mr117-93 | sh 33/136 · ps1 36/136(ps1만 `mr117-103` · `mr117-104` · `mr117-117`) |
| R15 | T03 전체를 되돌림(옛 목록 옵션 집합 · 묶음 펼치기 없음) | adversarial | mr117-36;mr117-37;mr117-38;mr117-39;mr117-40;mr117-41;mr117-42;mr117-43;mr117-45;mr117-55;mr117-106 | sh 11/136 · ps1 12/136(ps1만 `mr117-97`) |
| R13 | 끝에 홀로 선 역슬래시를 버림 | broken | mr117-75 | sh 1/136 · ps1 1/136 |
| R16 | 연산자만 든 리다이렉트가 대상 대신 앞 토큰을 걷음(한 칸 어긋남) | adversarial | mr117-07;mr117-19;mr117-26;mr117-27 | sh 4/136 · ps1 4/136 |
| R17 | 값 옵션이 토큰 둘을 먹음(한 칸 어긋남) | adversarial | mr117-37;mr117-44 | sh 2/136 · ps1 2/136 |
| R18 | 묶음에 `i`가 있으면 묶음 전체를 목록 옵션으로(옛 `-i` 규칙) | adversarial | mr117-45;mr117-46;mr117-47 | sh 3/136 · ps1 3/136 |
| R19 | `&` 파이프 지우기가 이스케이프된 `<` `>`도 연산자로 봄(이스케이프 검사를 뺌) | broken | mr117-76;mr117-77;mr117-78 | sh 3/136 · ps1 3/136 |
| R20 | 낱말 자르기가 이스케이프된 `<` `>`에서도 자름(이스케이프 건너뛰기를 뺌) | broken | mr117-79;mr117-80;mr117-81;mr117-82;mr117-83 | sh 5/136 · ps1 5/136 |
| R21 | 이름 붙은 fd 머리(`{fd}>`)를 리다이렉트 토큰으로 보지 않음 | broken | mr117-88;mr117-89 | sh 2/136 · ps1 2/136 |
| R22 | ANSI-C 따옴표를 풀지 않음 | broken | mr117-86;mr117-87;mr117-98;mr117-99 | sh 4/136 · ps1 4/136 |
| R23 | 감싼 전역 옵션을 푼 값이 옵션 꼴이면 원문으로 되돌림(서브커맨드로 읽힘) | adversarial | mr117-84;mr117-85 | sh 2/136 · ps1 2/136 |
| R24 | `tag` 목록 옵션 대조가 대소문자를 무시함(옛 ps1 `-match`) | adversarial | mr117-97 | sh 1/136 · ps1 1/136 |
| R25 | git 낱말 앞거름 · git 토큰 판정이 낱말 가운데 `$`를 다시 받지 않음 | broken | mr117-98;mr117-99 | sh 2/136 · ps1 2/136 |
| R26 | 명령 낱말 git을 대소문자를 가려 견줌(재작업 1의 sh `isgit`) | adversarial | mr117-107;mr117-108 | sh 2/136 · ps1 2/136 |
| R27 | 감싼 공백의 덧읽기를 세우지 않음 | broken | mr117-100;mr117-101;mr117-102;mr117-103;mr117-104;mr117-105;mr117-113;mr117-114;mr117-116;mr117-117;mr117-118;mr117-119;mr117-120;mr117-121;mr117-123;mr117-124;mr117-125;mr117-126;mr117-127;mr117-130;mr117-132;mr117-133 | sh 22/136 · ps1 22/136 |
| R28 | 덧읽기를 세우되 판정하지 않음(원래 읽기의 `tag` 위치 인자 억제만 남음) | adversarial | mr117-100;mr117-101;mr117-102;mr117-103;mr117-104;mr117-105;mr117-106;mr117-116;mr117-117;mr117-118;mr117-119;mr117-120;mr117-121;mr117-123;mr117-124;mr117-125;mr117-126;mr117-127 | sh 18/136 · ps1 18/136 |
| R29 | 덧읽기가 선 세그먼트에서도 원래 읽기의 `tag` 위치 인자로 막음 | broken | mr117-113;mr117-114;mr117-130;mr117-132;mr117-133 | sh 5/136 · ps1 5/136 |
| R30 | 덧읽기가 서면 원래 읽기를 판정하지 않음(덧읽기만 믿음) | adversarial | mr117-109 | sh 1/136 · ps1 1/136 |
| R31 | 가린 읽기를 세우지 않음 | broken | mr117-116;mr117-117;mr117-118;mr117-119;mr117-120;mr117-121;mr117-122;mr117-123 | sh 8/136 · ps1 8/136 |
| R32 | 공백 든 토큰을 git 토큰에서 다시 기각(재작업 2의 `isgit` · `Test-GitToken`) | adversarial | mr117-124;mr117-125 | sh 2/136 · ps1 2/136 |
| R33 | 덧읽기 앞검사가 따옴표 안의 공백만 봄(재작업 2의 sh `one` · ps1은 같은 앞검사가 없어 항등) | adversarial | mr117-126;mr117-127;mr117-132 | sh 3/136 · ps1 0/136(sh만 `mr117-126` · `mr117-127` · `mr117-132`) |
| R34 | 끝에 홀로 선 역슬래시를 닫히지 않은 따옴표로 봄(재작업 2의 `mrg` · `Join-Quoted`) | adversarial | mr117-133 | sh 1/136 · ps1 1/136 |
| R35 | `tag` 인자가 주석에서 멈추지 않음 | broken | mr117-130;mr117-131 | sh 2/136 · ps1 2/136 |
| R36 | 가린 읽기가 주석을 지우지 않음 | broken | mr117-116;mr117-117;mr117-123 | sh 3/136 · ps1 3/136 |
| R37 | 가린 읽기가 heredoc 본문을 건너뛰지 않음 | broken | mr117-123 | sh 1/136 · ps1 1/136 |

<!-- reversal-table:end -->

- **목록 줄의 본 검사**는 이 표에서 단독 행을 가진 차단 케이스 다섯입니다(`mr117-07` — `R4` · `mr117-14` — `R2` · `mr117-97` — `R24` · `mr117-109` — `R30` · `mr117-123` — `R37`). 나머지 차단 86케이스는 목록에서 뺐습니다: 모두 한 행 이상에서 붉지만, 그 행들이 여러 케이스를 함께 붉혀 단독 행을 만들지 않았습니다(하지 않았다 — 케이스마다 그 케이스만 깨는 교란을 찾지 않았습니다). 같은 갈래를 공유하는 케이스는 그 갈래 하나를 깨면 함께 붉으므로, 단독 행을 만들려면 케이스마다 명령 문자열에 맞춘 교란이 필요합니다.
- **통제 45케이스**(기대 통과)는 본 검사가 아닙니다(음성 통제 · 과잉 방향). 그래도 붉은 것이 스물하나입니다(케이스마다 붉힌 행은 위 「케이스 이름 목록」 표의 마지막 칸). 최초의 열은 `R3` · `R5` · `R14`(리다이렉트를 걷지 않거나 자르지 않으면 `git tag >x` · `git stash list>x` · `git tag v2 >x -l`이 다시 막힘) · `R8`(값 옵션이 값을 먹지 않으면 `git tag --sort refname` · `git tag --format x`가 막힘) · `R7` · `R15`(묶음을 펼치지 않으면 `git tag -in v2`가 막힘) · `R12`(닫히지 않은 따옴표를 풀면 `echo "git commit"` 등 셋이 막힘) · `R13`(끝 역슬래시를 버리면 `git\` 줄바꿈 `push`가 막힘)입니다. 재작업 1의 다섯은 `R1`(`&`를 구분자로 되돌리면 이스케이프한 역슬래시 뒤 진짜 `>&` · 이스케이프 없는 `>&`가 막힘) · `R3` · `R5` · `R14`(`-c` 값 끝의 진짜 `>` 둘이 막힘) · `R3` · `R14` · `R21`(`git tag {fd}>x` 목록이 막힘)입니다. 재작업 2의 둘은 `R27` · `R29`(덧읽기를 세우지 않거나 원래 읽기의 `tag` 위치 인자를 그대로 두면 감싼 공백 `--format` 값의 두 목록이 막힘 · 값을 띄어 쓴 꼴은 `R8`에서도)입니다. 재작업 3의 넷은 `R27` · `R29` · `R35`(덧읽기를 세우지 않거나 원래 읽기의 위치 인자를 두거나 `tag` 인자가 주석에서 멈추지 않으면 `git tag --format="a b" # list`가 막힘) · `R35`(`git tag --format=x # list tags`) · `R27` · `R29` · `R33`(감싼 탭 `--format` 값 목록 — `R33`은 sh만) · `R27` · `R29` · `R34`(끝 역슬래시가 붙은 `tag --format` 목록)입니다. `R34` · `R35`는 통제만 붉힙니다 — 두 행은 과잉을 푼 갈래라 막는 쪽 케이스가 없습니다. 재작업 1까지의 이 항목은 붉은 통제를 열둘로 적었으나 재작업 1 되돌림 결과에서도 열다섯이었습니다(`git tag >x`와 `R8`의 둘을 빠뜨림) — 이번에 고쳤습니다.
- **`adversarial` 행**은 열넷입니다(`R6` · `R14` · `R15` 옛 판 규칙으로의 되돌림 · `R16` · `R17` 한 칸 어긋남 · `R18` 옛 `-i` 규칙을 묶음에 옮김 · `R23` 옵션 꼴만 풀지 않음 · `R24` 옛 ps1 대소문자 무시 · `R26` 재작업 1의 sh 대소문자 · `R28` 덧읽기를 세우고 판정하지 않음 · `R30` 덧읽기만 믿음 · `R32` · `R33` · `R34` 재작업 2 판본의 공백 기각 · 공백만 보는 앞검사 · 끝 역슬래시 — 그럴듯하게 틀린 꼴). 나머지는 갈래를 지운 `broken` 행입니다.

## 미해결·후속 메모

1. **BusyBox 512KB 10초(완료 기준 5 부분 · 경계)** — 재작업 3의 가린 읽기 꼴(표 5 `mask-cmt` 12.09초)도 같은 부류입니다. `subst-tail` 12.23초 · `cont-crlf` 14.75초 · `quoted-git` 13.00초 칸은 2026-12-19 사용자 결정으로 규약 지연 문장에 경계로 적었습니다. 크기에 비례합니다. 상수를 줄이려면 판정 awk의 토큰마다 함수 호출을 줄여야 합니다. `quoted-git`은 재작업 2의 덧읽기 앞검사(`one`)로 재작업 1보다 약 1.5초 길어졌습니다 — 같은 일을 `gsub`로 하면 BusyBox에서 재작업 1과 같았지만 gawk에서 제곱이 되어 버렸습니다(위 「구현 중 발견」).
2. **완료 기준 4의 문면** — 차이 집합에 완화 방향 104꼴(sh) · 102꼴(ps1)이 있습니다(재작업 1과 같은 집합). 모두 bash가 쓰지 않는 꼴이지만 기준의 문면(차이 = 「막음」 집합)과 다릅니다.
3. **단독 행** — 차단 86케이스가 단독 되돌림 행 없이 목록 밖에 있습니다(위 되돌림 절). 리뷰가 단독성을 요구하면 케이스별 교란이 필요합니다.
4. **과잉으로 남긴 꼴** — `echo 'git' push`(T04) · `git {fd}<x push`처럼 리다이렉트가 실패할 꼴(재작업 1) · 대소문자를 가리는 Linux 파일 시스템의 `GIT push`(재작업 2)는 규약 경계 항 · 표 3에 적었습니다. 덧읽기는 원래 읽기에 더하는 판정이라, 원래 읽기가 막던 과잉(`git -c x="a push"`의 `push"` 등 — v2.77.0부터)은 그대로 막습니다.
5. **남은 경계(부류)** — 셸이 실행 때 만드는 낱말(변수 · 매개변수 · 명령 치환 전개, 글롭, 중괄호 확장, 별칭 · 함수)과 bash만의 이스케이프 해독(ANSI-C 글자 코드)은 보지 않습니다. 덧읽기가 선 세그먼트에서 PowerShell 규칙으로만 서는 `tag` 위치 인자는 원래 읽기로 막지 않습니다(재지 않았다). 규약 경계 항 · 범위 항에 까닭과 함께 적었습니다. 가린 읽기는 bash 따옴표 상태만 세므로 bash 문법의 다른 겹(산술 · `[[ ]]` · `case` 패턴 안의 `;;` · 치환 안의 따옴표)은 보지 않습니다 — 두 격자와 케이스 밖이라 재지 않았습니다.
6. **ps1 지연** — 덧읽기로 따옴표 · 역슬래시가 많은 큰 명령에서 ps1 판정이 늘었습니다(PS 5.1 · 512KB `git tag -l "a b"`×80000 — 재작업 1 사본 13초 · 작업 트리 19초, 다른 부하가 있는 채 잼). sh 지연 표의 대상 밖이라 재지 않은 칸이 있습니다.
7. **과잉으로 남긴 부류(재작업 3)** — 감싼 공백이 든 값을 받은 `tag` 목록에 홀로 선 따옴표가 든 주석이 붙은 꼴(`git tag --format="a b" # don't`)은 막힙니다(새 격자 48꼴 · 재작업 2 사본도 막음). 원래 읽기의 과잉을 가린 읽기가 지우지 못하는 까닭은 읽기가 더하기만 하기 때문이고, 읽기가 판정을 풀게 하면 가린 읽기가 잘못 가린 꼴에서 놓침이 생깁니다(막는 쪽에 둡니다).
8. **가린 읽기의 지연** — 아래 「표 5」. 쓰기가 아닌 큰 명령에 따옴표 안 구분자나 주석이 많으면 가린 명령을 한 번 더 판정합니다. 크기에 비례합니다.
9. **CI 방전** — dash · bash 하니스 축, macOS awk 지연(여덟 꼴 · 32칸)은 릴리즈 PR의 CI `posix` 레그에서 확인합니다.

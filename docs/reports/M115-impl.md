# M115 완료보고서 (impl)

## 개요

M115의 태스크 일곱(T01~T07)을 모두 구현했습니다. `hooks/tide-guard.sh`가 jq 없이 명령을 읽는 세 awk(JSON 추출 · 분리 앞 · 판정)를, 큰 문자열에 덧붙이지 않고 큰 문자열을 글자마다 `substr`로 읽지 않는 구조로 바꿨습니다. 그 결과 BusyBox awk · mawk에서도 지연이 명령 크기에 비례합니다. BusyBox 512KB는 147~270초에서 0.8~5.0초로 줄었습니다. 판정은 v2.76.0과 같습니다(세 환경 · 세 묶음 7409꼴에서 차이 0).
지연 측정 드라이버 `tests/guard-latency/measure.sh`를 저장소에 두었고, macOS awk는 CI `posix` 레그가 같은 드라이버로 잽니다. 훅 시간 한도는 설정을 두지 않고 경계로 적었습니다. `hooks/hooks.json`은 v2.76.0 그대로이므로 목표 버전은 v2.76.1(patch)입니다.

**재작업 라운드 1(2026-12-17)** — 리뷰 라운드 0의 판정 `불가`에서 돌려받은 차단 셋 · 권장 둘 · 사소 하나를 처리했습니다. 차단 1은 사용자 결정(처분 ⓐ — 두지 않는다)을 따랐습니다.
- 차단 1: `hooks/hooks.json`의 `"onFailure": "block"`을 걷었습니다(v2.76.0과 같은 파일). 그 설정은 `sh`가 시작하지 못하는 환경에서 `.tide/phase`가 없는 프로젝트까지 모든 셸 호출을 막아, 안정 계약 「상태 파일 부재 시 무차단」을 뒤집었습니다. 규약 「훅 시간 한도」 항을 「두지 않은 까닭」과 남은 경계로 다시 썼습니다.
- 차단 2: README · `site/docs/concepts.md`의 실패 시 막음 문장을 걷었고(두 파일은 v2.76.0과 같습니다), `docs/project-context.md` · 가드 주석은 한도에 걸린 가드가 지나가는 경계를 적게 고쳤습니다.
- 차단 3: `tests/multi-repo/run.sh`의 새 케이스를 `chk2raw`(원시 입력을 기본 경로와 `TIDE_GUARD_EXTRACT=sed`로 두 번)로 바꿨습니다. jq가 있는 경로에서도 되돌림이 붉습니다(아래 되돌림 표).
- 권장 4: 드라이버에 글자 길 꼴 둘(`subst-tail` · `cont-crlf`)을 더하고, CI 단계와 규약 경계 문장에 반영했습니다.
- 권장 5: M114의 대조 묶음 3136꼴을 세 환경에서 돌렸습니다(표 3 묶음 3).
- 사소 6: 규약의 옛 Git Bash gawk 값 문장을 새 코드에서 다시 잰 값으로 바꿨습니다.

재작업 라운드(rework): 1

## 태스크별 수행 내용

- **M115-T01** — `tests/guard-latency/measure.sh`(POSIX sh · ASCII)와 `tests/guard-latency/README.md`를 두었습니다. 인자는 가드 경로 · 꼴 목록 · 크기 목록이고, 한 칸마다 `{awk}|{꼴}|{바이트}|{rc}|{초}` 한 줄을 냅니다.
  - 꼴 여섯: `push-tail` · `git-run` · `x-lines` · `tag-list`(셸 빠른 길) · `subst-tail` · `cont-crlf`(분리 awk의 글자 길 — 재작업 1). 크기 다섯: 64KB~1MB.
  - 입력 JSON은 awk `-v` 없이 printf와 반복으로 만듭니다. jq를 피하는 방법은 README에 적었습니다. 드라이버가 `TIDE_GUARD_EXTRACT=sed`를 줍니다. jq가 없는 Docker 이미지는 그 자체로 폴백입니다.
  - 시계는 `date +%s%N` → `/proc/uptime` → `perl` 순으로 고릅니다. awk 꼬리표는 `awk --version`의 처음 세 줄에서 BusyBox를 알아봅니다.
  - rc가 기대와 다르면 `(want N)`을 붙입니다. `timeout`이 끊은 칸(GNU 124 · BusyBox 143)은 `timeout`으로 적습니다.
  - README 첫 줄에 「하니스가 아니다」와 그 까닭(시간 값은 기계마다 달라 통과/실패 판정을 두지 않는다)을 적었습니다.
  - `tests/discover`의 하니스 발견은 이 디렉터리를 하니스로 잡지 않았습니다. 그 근거는 보고서 전의 pwsh 7 전수 측정입니다. `F1`이 선언 수와 실행 수가 같다고 냈고, 붉은 것은 이 보고서가 없어서 나는 `U6` 하나였습니다. 그래서 `tests/` 안에 두었습니다.
  - v2.76.0 기준선은 아래 「테스트 결과」의 표 1입니다.
- **M115-T02** — JSON 추출 awk를 바꿨습니다.
  - 입력 모으기: 레코드를 배열 `L`에 두고, END에서 줄이 하나면 그 줄을 그대로 씁니다. 여럿이면 분할 정복(`jn`)으로 `"\n"`을 넣어 잇습니다. 이어 붙이는 깊이가 log₂(줄 수)라서 복사량은 크기 × log입니다.
  - `RS`는 바꾸지 않았습니다. 마일스톤이 예로 든 「`RS`를 입력에 없는 한 글자로」는 Git Bash gawk에서 판정을 바꿉니다. RS가 `"\n"`이면 gawk가 줄 끝 · 입력 끝의 CR을 떼고, 다른 글자면 CR이 남습니다(실측: `RS="\001"`에서 CR이 값에 남음). 이 차이가 v2.76.0과 갈려서 고르지 않았습니다.
  - 값 읽기: `"command"` 뒤를 역슬래시로 한 번 `split`합니다. 조각마다 이스케이프 한 단위를 풀고 나머지를 통째로 다룹니다. `\u`와 서로게이트 짝은 조각 커서 `take(cnt)`로 4 · 2 · 4글자를 읽습니다. 짝이 맞지 않으면 커서를 되돌리고 U+FFFD로 냅니다(v2.76.0과 같은 값).
  - 닫는 따옴표: 「먼저 확인한 뒤 낸다」를 골랐습니다. 풀어 낸 조각을 배열 `O`에 모으고, 조각 안에서 따옴표를 찾았을 때만 `O` 전체를 `printf`합니다. 끝까지 못 찾으면 아무것도 내지 않습니다(빈 값 → 원문 폴백 스캔). 이 갈래는 T04의 multi-repo 새 케이스와 대조 묶음 2의 「닫히지 않은 값」 꼴로 잽니다.
- **M115-T03** — 분리 앞 awk를 바꿨습니다.
  - 셸 빠른 길: 명령에 치환 · 괄호 글자 · 역슬래시 · CR · VT · FF · 유니코드 공백 첫 바이트(`\302` `\341` `\342` `\343`)가 하나도 없으면, awk 없이 `printf`와 `tr`로 v2.76.0 awk가 내던 세 줄(원문 줄들 · 원문 · 줄을 공백으로 이은 원문)을 냅니다. 판단은 `tr -cd`의 출력이 비었는지로 합니다. awk가 줄마다 드는 비용(BusyBox에서 줄 26만 개에 13초)을 피하려는 길입니다.
  - awk 빠른 길: 특수 글자가 있어도 레코드에 특수 글자가 없고 마지막이 아닌 줄이 역슬래시로 끝나지 않으면, 레코드 배열 `L`에서 같은 세 줄을 냅니다.
  - 글자 길: 나머지는 `split(s, S, "")`로 글자 배열을 만들고, 배열의 범위로 일합니다.
    - `prep`은 줄 잇기를 빼고, 결과를 배열 B와 변경 표지 `PCHG`로 둡니다. `psform`은 PowerShell 낱말 규칙으로 바꾼 배열과 `QCHG`를 냅니다.
    - `scan`의 치환 버퍼 `buf[d]`는 범위 목록(`seg` · `lit` · `pbuf`)으로 바꿨습니다. 출력은 `emit`이 512글자 덩어리로 냅니다.
    - `rep`(`split` 뒤 `r = r by A[k]`)는 쓰는 자리가 없어져 지웠습니다.
  - 판정 awk(`judge_awk`)도 바꿨습니다. 마일스톤 범위(두 awk) 밖이고 판정은 같습니다(아래 「계획과 달라진 점」).
    - 토큰을 `split($0, R, " ")`로 가릅니다. 정규식 `/[ \t]+/`는 BusyBox에서 토큰 수의 제곱이었고(1MB 한 줄이 10분 안에 끝나지 않음), 탭은 앞의 `tr`이 줄바꿈 · 공백으로 바꾸지 않으므로 `" "` 분리가 같은 토큰을 냅니다.
    - `git`이 없는 줄은 건너뜁니다. 토큰 분류 결과는 세 배열 대신 한 배열 `TF`에 담았습니다.
    - `strip`과 `tagcls`에 첫 글자 · 끝 글자 빠른 길을 두었습니다.
  - 출력되는 줄의 집합과 차례는 바꾸지 않았습니다. 대조 묶음이 분리 출력 바이트까지 견주어 같았습니다(T04).
  - ps1 사본은 손대지 않았습니다.
- **M115-T04** — 대조 결과는 아래 「테스트 결과」의 표 3입니다.
  - 묶음 둘:
    - 묶음 1(1773꼴): 손으로 둔 69꼴, 무작위 1500꼴(seed 1), `tests/multi-repo` 두 러너가 가드에 먹인 입력을 기록한 204꼴.
    - 묶음 2(2500꼴, seed 2): 이스케이프 꼴 1000, 판정 꼴 1500. `\u` · 서로게이트 · 닫히지 않은 값 · 빈 명령 · 여러 줄 · 깊은 치환 · CR · NBSP · 줄 끝 역슬래시를 섞었습니다.
  - 꼴마다 v2.76.0과 작업 트리 가드에서 rc를 견줬습니다. 추출된 명령 바이트와 분리 출력 바이트도 견줬습니다. 바이트를 보려고 탐침 사본(작업 트리 밖)을 썼습니다.
  - 탐침이 차이를 보는지는 변이 셋으로 확인했습니다. 셋 다 차이를 냈습니다.
  - 묶음 3(재작업 1): M114 리뷰가 쓴 3136꼴(M114 세션 scratch에 남은 JSON 입력)을 같은 탐침으로 견줬습니다. 라운드 0에서는 이 묶음을 넣지 않았고 보고서에 그 사실도 적지 않았습니다(리뷰 권장 5).
  - 새 갈래인 「닫는 따옴표 없음 + 이스케이프」는 `tests/multi-repo`에 두 러너 같은 결과로 한 케이스를 더했습니다. sh 러너는 재작업 1부터 `chk2raw`로 기본 경로와 폴백을 함께 잽니다. `cases:` 선언을 128에서 129로 고쳤습니다.
    - 이 케이스의 `CLAUDE_PROJECT_DIR`는 레포 `A`입니다. 닫히지 않은 JSON에서는 ps1의 `ConvertFrom-Json`이 실패해 `cwd`를 못 읽습니다. 그래서 CPD 폴백 레포가 phase를 가져야 합니다. 처음 둔 샌드박스는 phase가 없어 ps1이 0을 냈고, `A`로 고쳤습니다.
- **M115-T05** — 지연을 다시 쟀습니다(아래 「테스트 결과」의 표 2).
  - `.github/workflows/tests.yml`의 `posix` 잡에 「guard latency on the macOS awk (measurement only)」 단계를 더했습니다(`if: matrix.os == 'macos-latest'`). 여섯 꼴 × 64KB~512KB를 잽니다(재작업 1에서 넷 → 여섯). 시간으로는 실패하지 않습니다. 칸 수가 24가 아니거나 `want` 표지가 있으면 실패합니다.
  - 규약 "tide-guard hook" 절의 지연 문장을 이번 값과 드라이버 경로, macOS는 CI가 낸다는 사실, 남은 경계로 바꿨습니다. 남은 경계를 잰 값도 함께 적었습니다(아래 「미해결·후속 메모」 1).
- **M115-T06** — Claude Code 훅 문서 https://code.claude.com/docs/en/hooks 의 두 소절을 읽었습니다.
  - 「Timeouts」: command 훅의 기본 한도는 600초입니다. 한도에 걸린 `PreToolUse` 훅은 막지 않습니다.
  - 「Block the action when a hook fails」: `"onFailure": "block"`(v2.1.295부터)이 시간 초과 · 실행 실패 · 0과 2가 아닌 종료 코드 · 잘못된 출력을 막음으로 바꿉니다.
  - **결정: 둘 다 두지 않습니다**(재작업 1 — 2026-12-17 사용자 결정, 리뷰 처분 ⓐ). 라운드 0은 마일스톤의 기본안대로 `onFailure`를 두었으나, 리뷰가 그 설정이 「훅이 시작하지 못함」(`sh` 없음)도 막아 안정 계약 「상태 파일 부재 시 무차단」을 뒤집는다고 찾았습니다(리뷰 차단 1). 계약을 바꾸는 것은 major입니다.
  - `timeout`만 늘리는 것은 지나가는 길을 닫지 않으므로 두지 않습니다.
  - 남는 경계: 한도(기본 600초)에 걸린 가드는 막지 않고 지나갑니다. 이번 사이클로 sh 폴백에서 600초에 닿는 명령은 BusyBox awk에서 약 3MB 넘는 크기가 되었습니다(리뷰 라운드 1이 판정 awk의 테두리 꼴로 고침)(규약 지연 문장 · 아래 표 2b).
  - 규약 「훅 시간 한도」 항이 출처 · 두지 않은 까닭 · 남는 경계를 적습니다. 짧은 `timeout` 사본 플러그인 실측은 하지 않았습니다(재지 않음 — 문서 근거만).
- **M115-T07** — 재서술 자리를 조사해 넷을 고쳤습니다(아래 완료 기준 7의 근거 칸). 보고서를 쓴 뒤 하니스 전 축을 다시 돌렸습니다(아래 「테스트 결과」).

**계획과 달라진 점**

1. 판정 awk도 고쳤습니다(판정은 같음). 그러지 않으면 기준 3이 서지 않았습니다 — 추출과 분리만 고친 판에서 BusyBox `x-lines` · `git-run`의 판정 단계가 크기의 제곱으로 남았습니다.
2. 셸 빠른 길을 더했습니다(T03).
3. 글자마다 `printf`하는 대신 512글자 덩어리로 냅니다(`emit`). 출력 호출 수가 크기에 비례하되 덩어리 수로 줄어듭니다.
4. `RS`는 바꾸지 않았습니다(T02).

## 완료 기준 대조

| 기준 | 판정 | 근거 |
|---|---|---|
| 1 | 충족 | 검색 패턴 `\b(이름)(\[…\])? = \1[ ;]`(자기 자신을 오른쪽 첫 항으로 두는 대입) · 대상 `hooks/tide-guard.sh` 전체 · 루트 저장소. 맞은 자리는 넷입니다. 줄 215는 주석입니다. 줄 228 `v = v * 16 + …`는 수 계산이고 반복이 4로 묶입니다. 줄 247 · 249 `r = r …`는 `take(cnt)` 안에 있고, 부르는 자리가 `take(4)` · `take(2)`뿐이라 r의 길이가 4 이하입니다. 줄 326 `o = o c`는 `emit` 안에 있고, 512글자마다 내고 비우므로 길이가 512 이하입니다. 분할 정복 `jn`은 자기 덧붙이기가 아니라 두 반쪽을 잇는 꼴입니다(깊이 log₂ 줄 수). |
| 2 | 충족 | 묶음 1(1773꼴) · 묶음 2(2500꼴) · 묶음 3(M114의 3136꼴, 재작업 1) 모두, 세 환경(Git Bash gawk · `ubuntu:24.04` dash + mawk · `alpine:latest` BusyBox, 모두 jq 없는 폴백)에서 rc · 추출 바이트 · 분리 바이트 차이가 0입니다. 표 3이 환경별 결과와 변이 통제입니다. |
| 3 | 충족 | 표 1(기준선)과 표 2(작업 트리)를 보십시오. 512KB 칸: BusyBox 0.83~4.97초, mawk 0.14~0.32초로 모두 10초 이하입니다. 256KB→512KB→1MB의 시간 비는 BusyBox 1.89~2.10, mawk 1.68~2.00으로 모두 3 이하입니다. 표 2의 모든 칸이 rc 기대와 같습니다(`tag-list` 0 · 나머지 2 · `want` 표지 0). 기준은 T01이 고정한 네 꼴의 것입니다. 재작업 1이 더한 글자 길 두 꼴(표 2b)은 BusyBox 512KB가 11.9 · 13.2초로 10초를 넘습니다. 비는 1.93~2.31로 3 이하입니다. |
| 4 | 부분 | 남은 조각은 macOS 값 자체입니다(릴리즈 PR의 CI로 방전). 이 기계에서 macOS awk를 잴 수 없습니다(Windows). CI `posix` 잡 macOS 레그에 측정 단계를 두었습니다. 이 단계는 칸 수 24(여섯 꼴 × 네 크기)와 rc 기대를 실패 조건으로 둡니다. 값과 256KB→512KB 비는 릴리즈 PR의 CI 로그에서 읽습니다. |
| 5 | 충족 | `docs/conventions.md` "tide-guard hook" 절의 지연 문장(M114 항 안)이 적는 것: 여섯 꼴의 BusyBox · mawk · gawk 값과 v2.76.0 값, 시간 비, 드라이버 경로 `tests/guard-latency/measure.sh`와 README, 네 꼴은 셸 빠른 길 · 두 꼴은 글자 길이라는 덮음, macOS는 CI 로그라는 것, 남은 경계(마지막 덧읽기에서만 드러나는 쓰기 512KB 44.4초 · 쓰기 없는 명령 59.9초 · 600초에는 BusyBox awk에서 약 3MB 넘게 — 리뷰 라운드 1이 판정 awk의 테두리 꼴로 고침). 옛 Git Bash gawk 값 문장은 새 코드에서 다시 잰 값으로 바꿨습니다(재작업 1). |
| 6 | 충족 | 두지 않기로 정했습니다(재작업 1 — 사용자 결정). 규약 "tide-guard hook" 절의 새 항 「훅 시간 한도(M115 · `rf-157` — 경계)」가 적는 것: 출처(훅 문서 URL과 「Timeouts」 · 「Block the action when a hook fails」 소절), `timeout`을 두지 않은 까닭, `onFailure`가 안정 계약 「상태 파일 부재 시 무차단」과 부딪힌다는 까닭, 남는 경계. `hooks/hooks.json`은 v2.76.0과 같습니다. |
| 7 | 충족 | 아래 「재서술 자리 조사」입니다. |
| 8 | 충족 | 아래 「테스트 결과」의 마지막 측정입니다. 로컬 축은 pwsh 7 · Windows PowerShell 5.1 전수 · Git Bash 바뀐 파트 · multi-repo 두 러너 · site-includes입니다. `dash` · `bash` 전수는 CI `posix` 레그(릴리즈 PR)에서 값이 납니다. |

**재서술 자리 조사**(기준 7)

- 검색 패턴 둘을 썼습니다.
  - 패턴 ①: `out = out|600초|600 ?s|제곱|BusyBox|mawk|timeout|onFailure|시간 제한|시간 한도|훅 시간`
  - 패턴 ②: `hooks\.json|tide-guard`
- 대상 파일 집합도 둘입니다.
  - 패턴 ①: `docs/conventions*.md` · `docs/project-context.md` · `skills/*/SKILL.md` · `skills/*/*.md` · `hooks/*` · `tests/*/README.md` · `README.md` · `site/docs/*.md` · `CHANGELOG.md`
  - 패턴 ②: `docs/project-context.md` · `README.md` · `site/docs/*.md` · `skills/*/SKILL.md` · `AGENTS.md` · `CLAUDE.md` · `docs/commands.md`
- 대조 항목은 이 사이클이 바꾼 사실 셋입니다: 추출 · 분리 방식, 지연 값, 훅 시간 한도의 처리.
- 검색 루트는 저장소 루트입니다.
- `docs/conventions.md`의 지연 문장과 새 「훅 시간 한도」 항은 이 사이클이 쓴 자리라 목록에서 뺐습니다.

| 자리 | 처분 |
|---|---|
| `hooks/tide-guard.sh` 판정 awk 머리 주석의 「훅 시간 제한을 넘기면 판정을 피한다」 | 그대로 — 라운드 0에서 고쳤다가 재작업 1에서 되돌림(설정을 두지 않아 여전히 참) |
| `docs/project-context.md`의 tide-guard 개념 블록(jq 없는 추출 문장 뒤) | 고침 — 세 awk가 크기에 비례하고(측정 드라이버 경로 포함) 한도에 걸린 가드는 지나가는 경계가 남는다는 한 문장(재작업 1에서 `onFailure` 단언을 걷음) |
| `README.md`의 tide-guard 소개 단락 | 그대로 — 라운드 0에서 더한 실패 시 막음 문장을 재작업 1에서 걷음(리뷰 차단 2) |
| `site/docs/concepts.md` 「tide-guard hook」 목록 | 그대로 — 라운드 0에서 더한 「가드가 실패할 때」 항목을 재작업 1에서 걷음(리뷰 차단 2). 「상태 파일이 없을 때 … 아무것도 차단하지 않습니다」는 그대로 참 |
| `tests/multi-repo/README.md` 시나리오 13 행 | 고침 — 닫히지 않은 값 케이스를 한 문장으로 더함(`cases:`는 129) |
| `docs/conventions.md` 「안정 계약」의 「상태 파일 부재 시 무차단」 · 같은 절의 부재 시 무차단 서술 | 그대로 — 재작업 1이 `onFailure`를 걷어 다시 참(재작업 1에서 대조) |
| `tests/guard-latency/README.md` · `.github/workflows/tests.yml` 측정 단계 | 고침 — 꼴 여섯 · 칸 수 24(재작업 1) |
| `docs/project-context.md` 저장소 구조 표의 `hooks/` 행(「`hooks.json`(PreToolUse 등록)」) | 그대로 — 여전히 참 |
| `hooks/tide-guard.sh`의 M115 지연 주석(줄 96 · 215~216 · 304~305 · 314) | 그대로 — 이 사이클이 쓴 자리 |
| `docs/conventions.md` 줄 3298(mawk가 문자열 안 개행을 받는다) | 그대로 — 다른 주제 |
| `tests/discover/README.md` 줄 1667(CR을 레코드에 남기는 awk) | 그대로 — 다른 주제 |
| `CHANGELOG.md`의 옛 릴리즈 노트(줄 13 · 1036 · 1048 · 1059 · 1060) | 그대로 — 지난 릴리즈의 기록 |
| `skills/*` | 맞은 자리 없음(패턴 ①). 패턴 ②로는 `skills/cycle/SKILL.md`의 개념 언급 둘이 맞았지만, 지연 · 한도와 무관해 그대로 |
| `site/docs/getting-started.md` · `site/docs/index.md` · `README.md`의 설치 · 개요 줄(패턴 ②) | 그대로 — 가드가 설치로 켜진다는 사실만 적고 이번 사실을 재서술하지 않음 |

## 변경 파일 요약

| 구분 | 파일 |
|---|---|
| 추가 | `tests/guard-latency/measure.sh` · `tests/guard-latency/README.md` · `docs/reports/M115-impl.md` |
| 수정 | `hooks/tide-guard.sh` · `docs/conventions.md` · `docs/project-context.md` · `.github/workflows/tests.yml` · `tests/multi-repo/run.sh` · `tests/multi-repo/run.ps1` · `tests/multi-repo/README.md` |
| 삭제 | 없음 |

`hooks/hooks.json` · `README.md` · `site/docs/concepts.md`는 라운드 0에서 고쳤다가 재작업 1에서 v2.76.0과 같게 되돌려 목록에서 뺐습니다. `docs/reports/M115-review.md`는 리뷰 단계의 산출물입니다. `docs/milestones/M115.md`와 `docs/epics/E2.md`는 직전 milestone 단계의 미커밋 산출물입니다. 그래서 git 기준으로는 각각 새 파일 · 수정으로 보이지만, 이 단계에서는 바꾸지 않았습니다.

## 테스트 결과

| 축 | 값의 출처 | 값 |
|---|---|---|
| 로컬에서 잰 값 | `axis-valued-locally` (pwsh 7.7.1 · Windows PowerShell 5.1 · Git Bash bash/gawk — Windows 11) | 아래 「마지막 측정」 |
| 판정을 CI에 넘긴 축 | `axis-judged-by-ci` (없음) | 없음 |

`axis-judged-by-ci`는 「없음」으로 적었습니다. 이 저장소는 그 선언을 두지 않았기 때문입니다. `dash` · `bash` 전수와 macOS 지연은 넘긴 축이 아니라 완료 기준 4 · 8이 정한 CI 값입니다.

**마일스톤 완료 기준의 측정 환경**

- BusyBox awk: Docker `alpine:latest`
- dash + mawk: Docker `ubuntu:24.04`
- 두 이미지 모두 `--network none`이고 저장소를 읽기 전용으로 마운트했습니다.
- Git Bash: Git for Windows의 `sh`와 gawk입니다.
- 모두 jq 없는 폴백입니다(드라이버가 `TIDE_GUARD_EXTRACT=sed`를 줌).

**표 1 — v2.76.0 기준선(초, rc는 모든 칸이 기대와 같음)**

| 환경 | 꼴 | 64KB | 128KB | 256KB | 512KB | 1MB |
|---|---|---|---|---|---|---|
| BusyBox | push-tail | 3.59 | 11.43 | 40.63 | 150.33 | 559.15 |
| BusyBox | git-run | 3.33 | 11.08 | 39.57 | 146.79 | 560.61 |
| BusyBox | x-lines | 7.50 | 19.65 | 69.88 | 270.23 | 900초 넘음(`timeout 900`이 rc 143으로 끊음) |
| BusyBox | tag-list | 6.08 | 16.90 | 51.95 | 174.80 | 640.38 |
| mawk | push-tail | 0.11 | 0.29 | 0.95 | 3.45 | 13.20 |
| mawk | git-run | 0.11 | 0.28 | 0.87 | 3.28 | 13.08 |
| mawk | x-lines | 0.22 | 0.75 | 4.06 | 12.97 | 54.70 |
| mawk | tag-list | 0.30 | 0.67 | 1.64 | 4.80 | 15.79 |
| Git Bash gawk | push-tail | 0.73 | 0.91 | 1.14 | 1.87 | 2.57 |
| Git Bash gawk | git-run | 0.78 | 0.88 | 1.10 | 1.54 | 2.41 |
| Git Bash gawk | x-lines | 0.86 | 1.14 | 1.48 | 2.30 | 3.77 |
| Git Bash gawk | tag-list | 1.10 | 1.56 | 2.47 | 4.61 | 8.05 |

기준선 BusyBox 로그는 두 가지를 알고 읽어야 합니다.

- 행 꼬리표가 `awk`로 찍혔습니다. 드라이버의 BusyBox 감지를 고치기 전의 실행이라 그렇고, 실제로는 BusyBox입니다.
- 끝의 두 줄(겹친 행 하나와 `line 111 syntax error`)은 실행 중에 드라이버를 고친 잔재라 값에서 뺐습니다.

**표 2 — 작업 트리(초, 모든 칸 rc 기대와 같음 · `want` 표지 0)**

| 환경 | 꼴 | 64KB | 128KB | 256KB | 512KB | 1MB | 비 256→512 · 512→1M |
|---|---|---|---|---|---|---|---|
| BusyBox | push-tail | 0.12 | 0.23 | 0.44 | 0.83 | 1.69 | 1.89 · 2.04 |
| BusyBox | git-run | 0.34 | 0.66 | 1.29 | 2.52 | 5.17 | 1.95 · 2.05 |
| BusyBox | x-lines | 0.65 | 1.24 | 2.48 | 4.97 | 10.22 | 2.00 · 2.06 |
| BusyBox | tag-list | 0.30 | 0.61 | 1.20 | 2.52 | 4.90 | 2.10 · 1.94 |
| mawk | push-tail | 0.03 | 0.05 | 0.08 | 0.14 | 0.27 | 1.75 · 1.93 |
| mawk | git-run | 0.04 | 0.07 | 0.12 | 0.23 | 0.46 | 1.92 · 2.00 |
| mawk | x-lines | 0.06 | 0.11 | 0.19 | 0.32 | 0.64 | 1.68 · 2.00 |
| mawk | tag-list | 0.04 | 0.07 | 0.12 | 0.24 | 0.47 | 2.00 · 1.96 |
| Git Bash gawk | push-tail | 0.80 | 0.82 | 1.05 | 0.94 | 1.18 | 0.90 · 1.26 |
| Git Bash gawk | git-run | 0.84 | 0.90 | 1.07 | 1.31 | 1.85 | 1.22 · 1.41 |
| Git Bash gawk | x-lines | 1.27 | 1.71 | 2.18 | 3.47 | 6.06 | 1.59 · 1.75 |
| Git Bash gawk | tag-list | 0.81 | 0.92 | 0.99 | 1.22 | 1.72 | 1.23 · 1.41 |

Git Bash gawk의 `x-lines`는 기준선보다 느립니다(1MB 3.77초 → 6.06초). 이스케이프 조각마다 awk 일이 들기 때문입니다. 비는 3 이하입니다.

**표 2b — 작업 트리, 글자 길 두 꼴(재작업 1, 초, 모든 칸 rc 2 · `want` 표지 0)**

| 환경 | 꼴 | 64KB | 128KB | 256KB | 512KB | 1MB | 비 256→512 · 512→1M |
|---|---|---|---|---|---|---|---|
| BusyBox | subst-tail | 1.43 | 3.01 | 6.08 | 11.90 | 24.74 | 1.96 · 2.08 |
| BusyBox | cont-crlf | 1.69 | 3.52 | 6.85 | 13.19 | 30.43 | 1.93 · 2.31 |
| mawk | subst-tail | 0.22 | 0.31 | 0.72 | 1.50 | 3.38 | 2.08 · 2.25 |
| mawk | cont-crlf | 0.24 | 0.24 | 0.47 | 0.82 | 1.63 | 1.74 · 1.99 |
| Git Bash gawk | subst-tail | 0.92 | 1.17 | 1.49 | 2.14 | 3.65 | 1.44 · 1.71 |
| Git Bash gawk | cont-crlf | 0.98 | 1.27 | 1.83 | 3.09 | 5.46 | 1.69 · 1.77 |

v2.76.0 기준선은 이 두 꼴에서 재지 않았습니다(재작업 1에서 더한 꼴입니다). 판정 awk가 쓰기를 찾으면 앞 단계가 멈추므로, 위 값은 첫 읽기에서 드러나는 쓰기의 값입니다. 마지막 덧읽기(CR을 지운 명령)에서만 드러나는 쓰기(`x \` CR LF ×N 뒤 `git pu` CR `sh`)는 따로 재 BusyBox 256KB 21.44초 · 512KB 44.41초, mawk 1.65 · 3.41초였습니다(rc 2 · 임시 스크립트 · jq 없는 폴백).

**M114의 23꼴 — 새 코드, Git Bash gawk(재작업 1, 규약 문장 교체용)**: M114 재작업 10이 잰 입력(M114 세션 scratch)을 작업 트리 가드에 먹였습니다. 약 6만 4천 글자 23꼴이 0.69~1.49초, 네 배 크기 5꼴이 1.21~3.25초이고, rc는 22꼴 2 · `tokens-nowrite` 0으로 기대와 같았습니다.

**표 3 — 판정 대조(v2.76.0 대 작업 트리)**

| 묶음 | 환경 | 꼴 | rc 차이 | 추출 바이트 차이 | 분리 바이트 차이 | v2.76.0 rc 2 · 0 |
|---|---|---|---|---|---|---|
| 1 | BusyBox | 1773 | 0 | 0 | 0 | 246 · 1527 |
| 1 | mawk | 1773 | 0 | 0 | 0 | 246 · 1527 |
| 1 | Git Bash gawk | 1773 | 0 | 0 | 0 | 247 · 1526 |
| 2 | BusyBox | 2500 | 0 | 0 | 0 | 586 · 1914 |
| 2 | mawk | 2500 | 0 | 0 | 0 | 586 · 1914 |
| 2 | Git Bash gawk | 2500 | 0 | 0 | 0 | 586 · 1914 |
| 3 | BusyBox | 3136 | 0 | 0 | 0 | 1303 · 1833 |
| 3 | mawk | 3136 | 0 | 0 | 0 | 1303 · 1833 |
| 3 | Git Bash gawk | 3136 | 0 | 0 | 0 | 1299 · 1837 |

Git Bash gawk에서 v2.76.0의 rc 2는 묶음 1에서 하나 더 많고(247), 묶음 3에서는 넷 적습니다(1299 — 묶음 3은 Git Bash에서 메모리 부족을 피하려고 196꼴씩 열여섯 조각으로 나눠, 여덟씩 나란히 돌렸습니다). 대조는 환경마다 같은 awk에서 두 가드를 견준 것이므로, 환경 사이의 이 차이는 대조와 무관합니다. 다른 한 꼴은 gawk가 줄 끝 CR을 먼저 떼는 데서 오는 것으로 봅니다(규약 "tide-guard hook" 절의 Git Bash gawk CR 문장 — 그 꼴을 따로 짚어 확인하지는 않았습니다).

변이 통제(BusyBox · mawk, 같은 탐침):

| 변이 | 결과 |
|---|---|
| CR 덧읽기를 끔 | rc 5꼴 · 분리 431꼴이 다름 |
| 판정의 `c == 1`을 `c == 3`으로 | rc 12꼴이 다름 |
| 추출의 서로게이트 실패 때 커서를 되돌리지 않음 | 추출 · 분리 394꼴이 다름 |

탐침이 차이를 볼 수 있다는 근거입니다.

**마지막 측정**(재작업 1 — 이 보고서를 고쳐 쓴 뒤의 작업 트리, 2026-12-17):

| 실행 환경 | 명령 | 결과 |
|---|---|---|
| pwsh 7.7.1 | `pwsh -NoProfile -File tests/discover/run.ps1` (전수) | PASS=1074 FAIL=0 (14:01:17 → 14:03:13) |
| Windows PowerShell 5.1 | `powershell -NoProfile -ExecutionPolicy Bypass -File tests/discover/run.ps1` (전수) | PASS=1074 FAIL=0 (14:03:13 → 14:06:08) |
| Git Bash `bash` | `bash tests/discover/run.sh {U · V · G · E · F} < /dev/null` (파트 다섯 — 아래 기준) | U 7/0 · V 73/0 · G 37/0 · E 26/0 (13:43:32 → 13:53:30) · F 185/0 (13:53:35 → 14:01:12) |
| Git Bash `sh` · pwsh 7.7.1 · Windows PowerShell 5.1 | `tests/multi-repo/run.sh` · `run.ps1` | sh 129/0 · pwsh 129/0 · PS 5.1 129/0 |
| Git Bash `sh` + jq shim | `PATH="{jq shim}:$PATH" sh tests/multi-repo/run.sh` (CI처럼 jq가 있는 경로) | 129/0 |
| Git Bash `sh` · pwsh 7.7.1 · Windows PowerShell 5.1 | `tests/site-includes/run.sh` · `run.ps1` | 세 러너 모두 PASS=57 FAIL=0 |

multi-repo · site-includes는 이 보고서를 읽지 않는 하니스라, 보고서를 고쳐 쓰는 동안(13:36 무렵) 잰 값입니다. 그 뒤로 그 하니스가 읽는 파일(가드 · 러너 · README · 사이트)은 바꾸지 않았습니다.

라운드 0의 마지막 측정(2026-12-17): pwsh 7 · Windows PowerShell 5.1 전수 1074/0, Git Bash U · V · G · E · F 모두 FAIL 0, multi-repo 세 러너 129/0, site-includes 57/0.

**Git Bash 파트 다섯을 고른 기준**: U · V는 이 보고서의 완료 기준 대조와 되돌림 표를 읽습니다. G · E는 규약과 보고서의 인용과 ASCII 병기어를 읽습니다. F는 `tests/**`의 파일 규칙(ps1 비ASCII · 로캘 · `cases:` 자기 정합)과 재서술 자리의 전파를 봅니다. 그 밖의 파트는 이 사이클이 케이스와 판정 코드를 바꾸지 않았습니다. `dash` · `bash` 전수는 릴리즈 PR의 CI `posix` 레그에서 값이 납니다.

**보고서 전과 사이의 측정**: 보고서 전 pwsh 7 전수는 1073/1이었습니다. 붉은 것은 보고서가 아직 없어서 나는 `U6` 하나였습니다. 보고서를 쓴 뒤의 첫 pwsh 전수도 1073/1(`V25`)이었습니다. 되돌림 목록 줄의 이름 `multi-repo:unclosed-esc-raw`에 든 `:`가 이름 규칙 밖이었기 때문입니다. `:`를 빼 `unclosed-esc-raw`로 고치자 Part V가 초록이 되었고, 그 뒤 위 전수도 초록이었습니다.

실제 실행 확인(`measure-not-cached`) — 하니스는 캐시가 없는 스크립트입니다. 매 실행의 결과 줄 총계와 시작 · 끝 시각을 보고, 그 실행이 이 트리에서 돈 것을 확인했습니다. 전수 총계 1074는 `F1`을 거쳐 `cases:` 선언과 같습니다. multi-repo 129는 이 사이클이 케이스를 더한 뒤의 새 선언이라, 옛 트리에서 돌았다면 다른 수가 나옵니다.

**생명주기 상태표**(`lifecycle-state-table`) — 판정 조건이 바뀐 것은 셋입니다.

- 가드의 쓰기 판정: 판정은 같게 두었지만, 판정을 내는 코드와 jq 없는 추출의 「닫는 따옴표 없음」 갈래가 바뀌었습니다.
- `tests/multi-repo`의 새 케이스(재작업 1에서 기본 경로와 폴백 두 경로).
- 라운드 0의 `hooks/hooks.json` 실패 처리는 재작업 1에서 걷어 v2.76.0과 같습니다.

가드는 `.tide/phase` 값과 명령만 읽습니다. 마일스톤 · 보고서 · 버전 파일 · CHANGELOG · 회고는 읽지 않습니다. 전이 가운데 이 입력을 바꾸는 것은 phase를 쓰는 단계뿐입니다. 그래서 가드 행은 phase 값마다 사본(빈 임시 디렉터리에 `.tide/phase`만 둠)에서 v2.76.0과 작업 트리 가드를 Git Bash에서 함께 돌렸습니다. 네 꼴을 썼습니다.

- `git push` — 빠른 길
- `x=$(git stash)` — 글자 길
- `git status\ngit log` — 읽기
- 닫히지 않은 값 `git log --grep=push\n` — 원문 폴백

| 상태 | 사본에서 만든 방법 | 기대 | 실제 |
|---|---|---|---|
| ⑴ 사이클 중 — `tr-draft` `tr-impl` | 작업 트리 그대로 · jq 없는 셸과 jq shim(`PATH` 앞에 둔 python 대역 — M114가 쓴 것) 셸 둘 | multi-repo 새 케이스 초록 | 마지막 측정의 multi-repo 세 러너 · jq shim 셸 sh 129/0 |
| ⑵ 리뷰 뒤 릴리즈 전 — ⑴ + `tr-review` | 해당 없음(입력 항등 — 리뷰 보고서는 가드 입력 밖) | 초록 | ⑴의 값 |
| ⑶ 릴리즈 커밋 — ⑵ + `tr-release-commit` | 해당 없음(입력 항등 — 버전 파일 · CHANGELOG · 표지는 입력 밖, phase만 `release`로 바뀜 — 아래 가드 행) | 초록 | ⑴의 값 |
| ⑷ 태그 뒤 후처리 전 — ⑶ + `tr-tag` 또는 `tr-pr-finalize` | 해당 없음(트리가 ⑶과 같다) | 초록 | ⑴의 값 |
| ⑸ 태그 뒤 후처리 후 — ⑷ + `tr-retro` | 해당 없음(회고 문서 · 원장은 입력 밖) | 초록 | ⑴의 값 |
| ⑹~⑻ 다음 마일스톤 초안 — ⑵ · ⑶ · ⑷ + `tr-draft`(⑻은 `tr-retro-skip`도) | 해당 없음(마일스톤 문서 · 에픽은 입력 밖, phase는 `milestone` — 아래 가드 행) | 초록 | ⑴의 값 |
| ⑼ debug 릴리즈 커밋 · ⑽ 후처리를 건너뛴 뒤 debug 릴리즈 커밋 — `tr-debug-open` `tr-debug-done` `tr-debug-release` | 해당 없음(debug 보고서 · 세션 파일은 입력 밖, phase는 `debug` · `release` — 아래 가드 행) | 초록 | ⑴의 값 |
| ⑾ 강행 릴리즈 커밋 — ⑴ + `tr-forced` | 해당 없음(입력 항등 — phase `release`) | 초록 | ⑴의 값 |
| ⑿ 파트 선택 실행 — `tr-part-select` | 해당 없음(`tests/multi-repo`에는 부분 실행 경로가 없고, `tests/discover`의 판정은 바꾸지 않음) | — | — |
| ⒀~⒄ debug · 강행 · 함께 릴리즈의 조합 | 해당 없음(입력 항등 — 바뀌는 입력이 모두 가드 입력 밖) | 초록 | ⑴의 값 |
| ⒅ 대상 레포에서 새 규칙이 처음 도는 릴리즈 — ⑵ + `tr-downstream` + `tr-release-commit` | 문면 — 가드는 대상 레포의 `.tide/phase`를 읽고 같은 판정을 냅니다(이 저장소의 선언을 읽지 않음). `hooks/hooks.json`은 v2.76.0과 같으므로 훅 등록 · 실패 처리는 바뀌지 않습니다. | 대상 레포에서도 같은 판정 | 문면(실측 없음) |
| ⒆ 진행 중인 사이클에 debug 세션이 열린 채 · ⒇ 리뷰 판정 `불가`인 채 재작업 전 · `st-fail-then-draft` | 해당 없음(입력 항등) | 초록 | ⑴의 값 |
| 가드 — phase `idle` · `impl` · `review` · `debug` | 사본 디렉터리에 그 값을 쓰고 위 네 꼴을 넣음(jq 없는 폴백) | 2 · 2 · 0 · 2 | 네 값 모두 v2.76.0 · 작업 트리가 2 · 2 · 0 · 2 |
| 가드 — phase `release` · 상태 파일 없음 | 같음 | 0 · 0 · 0 · 0 | 두 경우 모두 두 가드가 0 · 0 · 0 · 0 |
| 가드 — phase `milestone` · `convert` · 목록 밖 값(`bogus`) | 같은 방법으로 `git push` · `git status` | 2 · 0 | 세 값 모두 두 가드가 2 · 0 |
| 가드 실패 — 시간 한도 초과 · `sh` 없음 · 0과 2가 아닌 종료 | 해당 없음(`hooks/hooks.json`이 v2.76.0과 같아 처리가 바뀌지 않음 — 문서상 지나감) | 지나감(v2.76.0과 같음) | 문서 근거만(T06) |

## 되돌림 실측

<!-- reversal-table:start -->
<!-- reversal-table-main: unclosed-esc-raw -->

| 행 이름 | 깬 것 | 축 | 붉은 케이스 | 결과 |
|---|---|---|---|---|
| mr-base | 교란 없음(작업 트리) | broken | — | sh multi-repo 129/0 · pwsh 7 · PS 5.1 「all scenarios passed」 |
| mr-early-emit-sh | 사본의 `hooks/tide-guard.sh` 추출 awk에서, 값 끝(`CK >= M`)에 닿으면 모은 조각 `O`를 내고 끝나게 바꿈(닫는 따옴표 확인 없이 흘려 쓰는 판) — jq 없는 셸, 재작업 1의 `run.sh` | adversarial | unclosed-esc-raw | sh multi-repo 128/1(got 0/0) |
| mr-early-emit-sh-jq | 같은 변이 — jq shim을 `PATH` 앞에 둔 셸(CI처럼 jq가 있는 경로), 재작업 1의 `run.sh` | adversarial | unclosed-esc-raw | sh multi-repo 128/1(got 2/0 — 기본 경로는 원문 스캔이 막고 폴백 경로가 붉음) |

<!-- reversal-table:end -->

`unclosed-esc-raw`는 `tests/multi-repo`의 새 케이스, 곧 `run.sh`의 「A(impl) 닫히지 않은 JSON 문자열(이스케이프 포함) 원문 폴백 차단」과 `run.ps1`의 「A(impl) unclosed JSON string with an escape falls back to the raw scan」입니다. 같은 변이를 ps1에 맞출 자리는 없습니다. ps1 사본은 `ConvertFrom-Json`이 실패하면 처음부터 원문을 훑으므로, 흘려 쓰기 갈래 자체가 없기 때문입니다(`tests/multi-repo/run.ps1`의 그 케이스가 기대 2를 내는 경로). 같은 변이를 라운드 0의 `run.sh`(`chk … raw`)에 jq shim과 함께 먹이면 129/0으로 초록이었습니다 — 리뷰 차단 3이 찾은 공허의 재현이고, 재작업 1의 `chk2raw`가 그 자리를 닫습니다(위 두 행). v2.76.0 가드는 이 케이스에서도 초록입니다(129/0). 이 케이스는 이 사이클의 구조 변경이 열 수 있던 갈래를 무는 것이지, 옛 결함을 무는 것이 아닙니다.

## 미해결·후속 메모

1. **남은 경계 — 글자 길과 훅 시간 한도.** 치환 · 괄호 글자 · 역슬래시 · CR · VT · FF · 유니코드 공백이 든 명령은 글자 길을 탑니다. 크기에는 비례하지만 BusyBox에서는 상수가 큽니다(표 2b · 리뷰 실측 쓰기 없는 명령 512KB 59.9초). 한도(600초)에 걸린 가드는 막지 않고 지나가며(설정을 두지 않음 — T06), BusyBox에서 그 크기는 약 3MB 넘는 명령입니다 — 판정 awk의 `strip`이 긴 테두리 토큰에 제곱으로 남은 꼴이 가장 작습니다(1MB 69.3초에서 어림 · 재지 않음 · M115 리뷰 라운드 1이 찾아 규약을 고침). 규약 경계 문장과 「훅 시간 한도」 항에 적었습니다. 「다른 제곱 꼴이 없다」는 증명은 아닙니다.
2. **macOS awk 값(완료 기준 4)** 은 릴리즈 PR의 CI `posix (macos-latest)` 로그에서 읽어 방전해야 합니다. CI 단계는 칸 수와 rc만 실패 조건으로 둡니다. 256KB→512KB 비 3 이하는 사람이 로그에서 대조합니다.
3. **한도를 닫는 길은 안정 계약과 함께 다뤄야 합니다.** `onFailure: "block"`은 「훅이 시작하지 못함」도 막아 「상태 파일 부재 시 무차단」을 뒤집습니다. 이 경계를 닫으려면 그 계약을 고치는 major 사이클이 필요합니다(규약 「훅 시간 한도」 항).
4. **ps1 사본의 지연**은 범위 밖으로 두었습니다(마일스톤 「범위 밖」).
5. `tests/guard-latency`는 하니스가 아니라서 `tests/discover`의 하니스 발견에 걸리지 않습니다. 앞으로 발견 규칙이 「README가 있는 `tests/` 아래 디렉터리」로 바뀌면 이 디렉터리가 걸립니다. 그때는 `scripts/`로 옮겨야 합니다.

# M116 완료보고서 (impl)

## 개요

M116의 태스크 일곱을 구현했습니다. 하니스가 이 저장소의 계획(마일스톤 · 에픽)을 읽는 실제 트리 자리를 모두 계획 입력 루트 하나로 모았습니다. 연결 설정이 트래커이면 실행마다 이슈를 받아 로컬 문서 꼴로 렌더하고 로컬 이력과 합칩니다.
규칙은 `docs/conventions-tracker.md`의 "하니스 계획 입력" 절과 선언 셋이고, 코드는 `tests/lib/plan-input.sh` · `tests/lib/plan-input.ps1` 한 쌍입니다. 녹화 응답으로 문는 케이스 열여덟(`X55`~`X72`)을 두 러너에 더했고, CI에는 강제 스냅숏 단계를 두 레그에 더했습니다.
이 사이클은 연결하지 않았습니다 — `.tide/tracker`는 `local github` 그대로입니다.

재작업 라운드(rework): 0

## 태스크별 수행 내용

- **M116-T01 — 계획 문서를 읽는 자리의 전수와 분류** — 결과는 아래 「T01 표」입니다. 실제 트리 자리는 `tests/discover`의 두 러너에만 있었고, 다른 하니스(`fleet` · `fleet-cycle` · `fleet-verify` · `multi-repo` · `site-includes` · `mutation` · `guard-latency`)와 `tests/lib`의 다른 파일은 샌드박스 사본이나 경로 문자열만 다룹니다. 그래서 T03 · T04의 「다른 `tests/*/run.{sh,ps1}`」은 고칠 것이 없었습니다.
- **M116-T02 — 규약 선언** — 자리는 조각 `docs/conventions-tracker.md`의 「가짜 어댑터」 소절 바로 뒤 「하니스 계획 입력」 소절입니다. 까닭: 이 규칙은 이 저장소 하니스의 사실이고, 같은 조각에 같은 층의 선언(`tracker-fake-dir:` — 하니스의 녹화 자리)이 이미 있습니다. 받는 명령 · 라벨 · 체크리스트 꼴 · 에픽 블록 이름을 같은 조각의 GitHub 표와 규약 본체에서 가리켜 읽을 수 있어 다시 적지 않습니다. 선언은 셋입니다.
  - `plan-input-sources:` — `{첫 낱말}={원천}`. 첫 토큰이 로컬, 둘째가 스냅숏입니다. 선언 밖 낱말은 `pi-setting`으로 붉습니다.
  - `plan-input-switches:` — 녹화 원천(`TIDE_PLAN_RECORDED`) · 강제 스냅숏(`TIDE_PLAN_SNAPSHOT`). 러너는 환경 변수 이름을 이 선언에서 읽습니다(식별자 꼴만 받습니다).
  - `plan-input-sections:` — 사이클 이슈 본문의 필수 구획. 둘째 토큰이 태스크 목록 구획입니다(렌더가 그 구획의 체크리스트를 `- ` 줄로 되돌립니다).
  - 닫힌 이슈를 받는가: 받습니다(`--state all` — 사이클 · 에픽 모두). T01 표의 판정 가운데 릴리즈 표지 · 완료 기준 대조 대상 · 되돌림 대상 · 에픽 양방향이 릴리즈된 사이클과 닫힌 에픽을 읽기 때문입니다. 연결 뒤 릴리즈된 연결 사이클은 로컬 문서가 없으므로 트래커가 유일한 이력입니다.
  - 실행 머리에 원천 한 줄(`# plan input: local` · `snapshot` · `recorded`, 실패면 뒤에 `FAILED (사유)`)을 냅니다.
- **M116-T03 — sh** — `tests/lib/plan-input.sh`를 더했습니다. `pi_resolve`가 원천을 정하고 받기(`pi_fetch`) · JSON 읽기(`PI_JSON_AWK`) · 렌더(`PI_CYCLE_AWK` · `PI_EPIC_AWK`) · 합치기를 차례로 합니다. 실패면 루트는 빈 디렉터리입니다 — 받지 못한 실행이 로컬 문서만 읽고 초록이 되지 않게 했습니다. 렌더 트리는 러너 샌드박스 아래(`$SBX/plan-input`)에 두어 실행 끝에 함께 지워집니다.
  - `tests/discover/run.sh`: 실제 트리 자리가 `PLAN_DIR`(그 아래 `MDIR`)을 거칩니다. `epic_list_into`는 셋째 인자를 계획 디렉터리로 받습니다(실제 트리는 `$PLAN_DIR`, 픽스처는 사본의 `docs`).
  - JSON은 jq를 쓰지 않습니다. 근거: CI에 jq 없는 레그가 있고, 같은 저장소의 jq 없는 경로(가드)가 이미 awk 폴백이며, 글자마다 이어 붙이는 꼴은 mawk · BusyBox에서 제곱 비용이 됩니다(M114 · M115 실측). 그래서 큰따옴표를 레코드 구분자로 둔 awk 한 번으로 읽습니다 — jq 있음 · 없음 레그가 같은 코드를 탑니다.
  - 정렬 · 비교는 같은 줄에 `LC_ALL=C`를 둡니다.
- **M116-T04 — ps1** — `tests/lib/plan-input.ps1`(ASCII)을 더했습니다. 같은 갈래 · 렌더 · 합치기를 `ConvertFrom-Json`으로 합니다. 받기는 `ProcessStartInfo`로 `gh`를 불러 UTF-8 출력과 레포 루트 작업 디렉터리를 고정합니다. 인자 없는 `Sort-Object`는 쓰지 않았습니다(목록은 `[Array]::Sort`와 `StringComparer.Ordinal`).
  - `tests/discover/run.ps1`: 실제 트리 자리가 `$PLAN_DIR` · `$MDIR`을 거칩니다. `EpicFilesIn` · `MilestoneFilesIn`은 계획 디렉터리를 받습니다.
  - 세 실행 환경(sh · pwsh 7 · Windows PowerShell 5.1)의 합친 트리가 바이트 단위로 같음을 녹화 왕복으로 확인했습니다(작업 중 `diff -r`).
- **M116-T05 — 녹화 케이스** — `tests/discover` Part X에 `X55`~`X72`를 더했습니다(54 → 72). 목록과 사유 이름은 `tests/discover/README.md`의 Part X 절 「계획 입력 루트」입니다.
  - 녹화 자리는 마일스톤이 적은 `tests/discover/fixtures/tracker/`가 아니라 `tests/discover/fixtures/snapshot/`입니다. 까닭: `fixtures/tracker/`는 Part X가 「파일 하나 = 가짜 어댑터 상태 하나」로 세고(위생 · README 등재 · 상태마다 기대 대조) 위생 검사가 응답 파일 꼴을 묻습니다. 계획 입력 녹화는 디렉터리 하나가 응답 묶음이라 그 규칙에 들지 않습니다. 자리를 섞으면 기존 판정에 예외를 더해야 합니다.
  - 「같음」의 녹화는 고정 파일이 아니라 **실행마다 합성**합니다(`pi_synth` · `PiSynth`). 고정 녹화는 `M116` · `E6`을 고칠 때마다 붉어지기 때문입니다. 합성은 최대 번호 마일스톤을 사이클 이슈(번호 1000+N)로, `status: open` 에픽을 에픽 이슈(900+N)로 옮깁니다. 태스크 목록은 체크리스트로 바꾸고, HTML 이스케이프 꼴(`\u003c` 등 — `gh`의 실제 출력 꼴)로 적어 렌더의 되돌림 길을 함께 탑니다.
  - 정적 녹화(`base/` — 닫힌 M1 · 열린 M2 · 에픽 E1 · sub-issue 하나 · `\"` · `\\` · `\u003c` · CRLF 본문)는 `expect/`와 견줍니다(`X62`).
- **M116-T06 — CI** — `.github/workflows/tests.yml`에 `permissions: issues: read`와 강제 스냅숏 `tests/discover` 단계 둘을 더했습니다(`posix` 잡의 ubuntu 레그 · `powershell` 잡의 `pwsh` 레그). 단계는 실행 머리가 `# plan input: snapshot`이 아니면 붉고, 하니스의 종료 코드를 그대로 냅니다. 총계는 `F1`(README `cases:` 대조)이 로컬 원천 실행과 같은 선에 묶습니다. 레그를 둘로 한정한 까닭은 시간입니다 — sh 전수가 CI에서 수 분이 들고, macOS 레그는 러너 부족으로 취소되기도 했습니다(v2.76.1 PR CI).
  - 틀린 토큰의 재현: 아래 「테스트 결과」.
- **M116-T07 — 재서술 · E6 · 측정** — 재서술 자리는 아래 「재서술 자리」 표입니다. E6 본문에 「M116 결과」를 더했습니다.

### T01 표 — 하니스가 이 저장소의 계획 문서를 읽는 자리

범위 선언(`scope-declared`) — **검색 패턴**: `docs/milestones|milestones/|docs/epics|epics/|M\*\.md|E\*\.md`, 그리고 ps1의 경로 조립 꼴 `docs[\/]milestones|'milestones'|'epics'`. 변수에 담은 자리(`MDIR` · `$MDIR` · `$PLAN_DIR`)는 쓰임까지 따라갔습니다. **대상 파일 집합**: `tests/*/run.sh` · `tests/*/run.ps1` · `tests/lib/*.sh` · `tests/lib/*.ps1`(작업 트리, 계획 입력 lib 한 쌍 포함). **대조 항목**: 자리마다 실제 트리 · 사본 픽스처 · 경로 문자열만의 셋 중 어디인가. **검색 루트**: 저장소 루트. 히트 줄 수(첫 패턴 · 둘째 패턴): `discover/run.sh` 53 · 18, `discover/run.ps1` 38 · 30, `fleet/run.sh` 28 · 28, `fleet/run.ps1` 3 · 17, `fleet-verify/run.sh` 2 · 2, `fleet-cycle/run.sh` 1 · 1, `fleet-cycle/run.ps1` · `fleet-verify/run.ps1` 0 · 1, `lib/discover.sh` 1 · 1, `lib/discover.ps1` 0 · 1, 계획 입력 lib 2 · 1(sh) · 2 · 6(ps1). 나머지 파일은 0입니다.

| 자리(두 러너) | 분류 | 무엇을 묻는가 | 연결 뒤 읽어야 하는 것 |
|---|---|---|---|
| Part M 에픽 목록 · 양방향(`epic_list_into` · `EpicScan`) | 실제 트리 | 에픽 ↔ 마일스톤 양방향 참조 · 유령 · 고아 | 합집합(닫힌 에픽 · 릴리즈된 사이클은 로컬 · 열린 것은 트래커) |
| Part O `MDIR`(`mst_max` · `base_ver` · `mst_claims` · `target_claims` · `claim_extract_ok` · `mst_claim_dup` · `mst_claim_empty` · `silence_fixture`의 원본) | 실제 트리 | 회고 행 선언 · 기반 버전 · 선언 추출 | 합집합(최대 번호와 기반 버전은 열린 사이클 — 트래커) |
| Part O 릴리즈 표지(`mark_dup` · `mark_since` · `mark_gap` · `claim_base_missing`) | 실제 트리 · 보고서 짝(`docs/reports/M{N}-impl.md`) | 표지 중복 · 도입 번호 · 누락 · CHANGELOG 대조 | 합집합(릴리즈된 연결 사이클은 닫힌 이슈 — 그래서 `--state all`) |
| Part P 완료 기준(`crit_targets` · `crit_mismatch` · `crit_eol`의 원본 · 사본 원천) | 실제 트리 · 보고서 짝 | 마일스톤의 완료 기준 번호 ↔ impl 보고서 대조 | 합집합 |
| Part U 대조 제외(`skipped_ms`) | 실제 트리 · 보고서 짝 | impl 보고서 없는 마일스톤 | 합집합 |
| Part V 되돌림 대상(`rv_targets`) | 실제 트리 · 보고서 짝 | 되돌림 표 대상 마일스톤 | 합집합 |
| `tests/discover`의 사본 픽스처(에픽 · 마일스톤 사본, `$SBX` 아래) | 사본 픽스처 | 각 판정의 통제 | 바꾸지 않음 |
| `tests/fleet` · `fleet-cycle` · `fleet-verify`의 `mk_repo` · `classify` 등 | 사본 픽스처(`$SBX` 아래 자식 레포) | 멀티 레포 분류 | 바꾸지 않음 |
| `tests/lib/discover.{sh,ps1}`의 `docs/milestones` 디렉터리 있음 검사 | 경로 문자열 · 존재 검사(사본 레포에만 불린다) | tide 레포 발견 | 바꾸지 않음 |
| `tests/discover`의 경로 글자 판정(문서 인용 · 스킬 문면의 `docs/milestones/` 언급) | 경로 문자열만 | 문면 대조 | 바꾸지 않음 |

완료 기준 2의 「판정 목록」은 위 표의 실제 트리 여섯 행이고, `pi_verdicts` · `PiVerdicts`가 그 값을 한 줄씩 냅니다. 내는 값: `M`(에픽 스캔 레코드 전부) · `O`(최대 번호 · 기반 버전 · 선언 전부 · 중복 · 빈 값 · 추출) · `O`(표지 중복 · 도입 번호 · 누락 · 기반 버전 누락) · `P`(완료 기준 대상) · `U`(대조 제외) · `V`(되돌림 대상). `crit_mismatch` · `crit_eol`은 `crit_targets`가 고른 마일스톤 문서를 읽으므로 그 대상의 같음으로 대신했습니다. 이 대신이 놓치는 것은 「대상은 같고 문서 본문이 다르다」인데, 그것은 `X63` · `X64`의 문서 비교(다른 문서 0)가 뭅니다.

### 재서술 자리

범위 선언 — **검색 패턴**: `docs/milestones` · `계획 문서` · `하니스.*읽` · `tests/lib` · `plan-input`. **대상 파일 집합**: `docs/conventions*.md` · `docs/project-context.md` · `docs/commands.md` · `tests/*/README.md` · `skills/*/SKILL.md` · `CLAUDE.md` · `docs/epics/E6.md`. **대조 항목**: 「하니스가 이 저장소의 계획을 어디서 읽는가」를 서술한 문장인가. **검색 루트**: 저장소 루트.

| 자리 | 처리 |
|---|---|
| `docs/conventions-tracker.md` 「옮기지 않은 자리」 목록의 「이 저장소 하니스가 자기 `docs/milestones/`를 읽는 자리」 | 계획 입력 루트를 거치고 연결 설정이 트래커이면 스냅숏을 받는다고 고쳤습니다 |
| `docs/project-context.md` 조각 행(25행) | 「하니스 계획 입력」 소절과 선언 셋을 더했습니다 |
| `docs/project-context.md` `tests/` 행(27행 — 하니스 개념 블록) | 계획 입력 루트 · `X71` · 스냅숏 녹화 자리를 더했습니다 |
| `tests/discover/README.md` Part X 절 · `cases:` | 「계획 입력 루트」 문단과 케이스 목록 · CI 경계 · 묻지 않는 것을 더했습니다 |
| `docs/epics/E6.md` | 「M116 결과」를 더했습니다 |
| 고치지 않음: `docs/conventions.md` "트래커 계약 (분리된 조각)" 절 | 조각의 선언을 열거하지 않고 가리키기만 합니다 — 고칠 문장이 없습니다 |
| 고치지 않음: `skills/*/SKILL.md` · `docs/commands.md` | 사용자 스킬은 이 규칙을 읽지 않습니다(이 저장소의 하니스 규칙입니다) |
| 고치지 않음: `docs/conventions.md` 「Part A~L과 Part M이 다른 자리다」 항목(`docs/milestones/`·`docs/epics/`를 무는 첫 자리) · 이력 항목의 `tests/lib/{encoding,discover,deps,toposort}` | 앞은 Part M이 무는 산출물의 **부류**를 적은 문장이고 읽는 자리를 적지 않습니다(렌더 문서도 같은 꼴입니다). 뒤는 M23 · M26의 사건 기록입니다 |
| 고치지 않음: `CLAUDE.md` | 함정 목록입니다(히트 둘은 사이클 이력 표의 경로 안내입니다). 새 규칙에 「모르면 조용히 깨지는 자리」가 있는가를 보았습니다 — 직접 읽는 줄은 `X71`이 붉히므로 조용하지 않습니다 |

## 완료 기준 대조

| 기준 | 판정 | 근거 |
|---|---|---|
| 1 | 충족 | `.tide/tracker`가 `local github`인 작업 트리입니다. 실행 머리는 `# plan input: local`입니다. pwsh 7과 Windows PowerShell 5.1 전수가 README `cases:` 1092와 같은 총계를 냅니다(아래 「테스트 결과」). `dash` · `bash` 전수는 `axis-judged-by-ci`(`posix` 잡)이고 릴리즈가 태그 전에 소비합니다. 로컬 Git Bash `sh`로는 Part X 72/0을 쟀습니다. 기존 파트의 판정은 바뀌지 않았습니다 — 로컬 원천의 루트는 `$ROOT/docs` 그 문자열이고, 리팩터 뒤 Part M 28/0 · U는 `U6` 하나(보고서 전)를 두 러너에서 확인했습니다. |
| 2 | 충족 | `X63`(로컬 문서에 짝 줄을 단 사본) · `X64`(로컬 문서를 지운 사본)가 두 러너에서 `0\|same`입니다 — 다른 문서 0, T01 표의 판정 값이 같습니다. 판정 값이 비어 같은 것이 아님을 확인했습니다: 출력에 에픽 레코드 · 선언 · 대상 번호가 실제로 들었습니다(사본에 출력 줄을 더해 확인). 비교가 「다르다」를 낼 수 있음은 되돌림 `drop-base`(렌더가 `- 기반 버전:` 줄을 버림 → `1\|differ`)가 보입니다. 옮긴 것은 열린 계획 여섯(M116 · E1 · E2 · E3 · E4 · E6)입니다. |
| 3 | 충족 | 여섯 교란이 녹화 원천에서 각자의 사유로 붉습니다: 종료 코드 `X65` · JSON 아님 `X66` · 짝 줄 없는 겹침 `X67` · 짝 번호 다름 `X68` · 필수 구획 없음 `X69` · 선언 밖 설정 `X70`. 각 사유를 내는 코드를 끈 되돌림(`rc-ignored` · `json-lenient` · `overlap-wins` · `pointer-any` · `section-off` · `setting-any`)이 그 케이스 하나만 붉힙니다(ps1 실측 · 교란은 두 lib의 같은 갈래 — sh 열은 아래 「되돌림 실측」의 고지). |
| 4 | 충족 | T01 표의 실제 트리 자리가 모두 `PLAN_DIR` · `MDIR`을 거칩니다. 구조 검사 `X71`(lib 한 쌍 밖의 러너 · lib 소스에서 루트 변수 뒤 다섯 글자 안의 `docs/milestones` · `docs/epics` 줄 0)과 통제 `X72`가 있습니다. 되돌림 `direct-read`(`tests/fleet/run.sh`에 `true "$ROOT"/docs/milestones` 한 줄)가 `X71`만 붉힙니다(ps1 실측 — sh 열은 「되돌림 실측」의 고지). 범위 경계: 경로를 문자열 조각으로 조립하는 꼴(예: 변수에 `docs`와 `milestones`를 따로 담기)은 이 패턴이 보지 않습니다 — 아래 「미해결 · 후속 메모」 2. |
| 5 | 부분 | 틀린 토큰 재현은 있습니다: `GH_TOKEN`을 틀린 값으로 두고 강제 스냅숏을 켜면 pwsh 실행 머리가 `# plan input: snapshot FAILED (pi-fetch)`이고 `X61`이 붉어 종료 코드 1이며, sh `pi_resolve`도 `pi-fetch`를 냅니다(`gh`의 응답은 401 Bad credentials). 남은 조각: CI 강제 스냅숏 단계의 성공과 총계는 릴리즈 PR의 CI가 처음 냅니다(이 단계에서 push는 하지 않습니다). 로컬에서는 인증된 강제 스냅숏의 받기 성공(지금 tide 라벨 이슈가 없어 합친 트리 = 로컬)을 작업 중에 확인했습니다. |
| 6 | 충족 | `run.sh`와 `run.ps1`의 Part X가 같은 72이고, 새 케이스 수는 `tests/discover/README.md`의 `cases:` 한 줄(1092)과 Part X 제목에만 적었습니다. 전수 총계의 일치(`F1`)는 아래 「테스트 결과」입니다. |
| 7 | 충족 | `.tide/tracker`는 `local github`입니다(`git diff`에 없음). `gh`로 이슈를 만들거나 고치는 명령은 부르지 않았습니다 — 계획 입력 lib가 부르는 것은 `gh issue list`와 `gh api .../sub_issues`(GET) 둘뿐이고, 작업 중 실제로 부른 것은 강제 스냅숏의 읽기와 틀린 토큰 재현뿐입니다. 녹화는 저장소 안의 파일(`tests/discover/fixtures/snapshot/`)이거나 실행마다 샌드박스에 합성됩니다. |
| 8 | 충족 | 재서술 자리는 위 「재서술 자리」 표(범위 선언 포함)이고 같은 편집에서 맞췄습니다. E6 본문에 「M116 결과」가 있습니다. 생명주기 상태표는 아래 「테스트 결과」에 있습니다. |

## 변경 파일 요약

| 구분 | 파일 |
|---|---|
| 추가 | `tests/lib/plan-input.sh` · `tests/lib/plan-input.ps1` · `tests/discover/fixtures/snapshot/`(README · `base/` · `expect/` · `bad-rc/` · `not-json/` · `no-section/`) · `docs/reports/M116-impl.md` |
| 수정 | `docs/conventions-tracker.md` · `tests/discover/run.sh` · `tests/discover/run.ps1` · `tests/discover/README.md` · `.github/workflows/tests.yml` · `docs/project-context.md` · `docs/epics/E6.md` |
| 삭제 | (없음) |

`docs/milestones/M116.md` · `docs/epics/E6.md`는 직전 `/tide:milestone`의 미커밋 산출물이라 git 기준으로는 신규 파일입니다. E6에는 이 단계에서 「M116 결과」만 더했습니다.

## 테스트 결과

| 축 | 값의 출처 | 값 |
|---|---|---|
| 로컬에서 잰 값 | `axis-valued-locally` (pwsh 7.7.1 · Windows PowerShell 5.1.26100 · Git Bash `sh` — Windows 11) | 아래 「마지막 측정」 |
| 판정을 CI에 넘긴 축 | `axis-judged-by-ci` (`sh` — `dash` · `bash`, 잡 `posix`) | 릴리즈 단계에서 확인 |

**마지막 측정** — 이 보고서를 쓴 뒤의 트리에서 잰 값입니다.

| 하니스 | 실행 환경 | 결과 |
|---|---|---|
| `tests/discover` 전수 | pwsh 7.7.1 | PASS=1092 FAIL=0 · 실행 머리 `# plan input: local` · README `cases:` 1092와 같음 |
| `tests/discover` 전수 | Windows PowerShell 5.1.26100 | PASS=1092 FAIL=0 · 실행 머리 `# plan input: local` |
| `tests/discover` Part X | Git Bash `sh`(작업 중 — 보고서 전 마지막 sh 값) | PASS=72 FAIL=0 |
| `tests/fleet` · `fleet-cycle` · `fleet-verify` · `multi-repo` · `site-includes` 전수 | pwsh 7.7.1 | 55/0 · 24/0 · 30/0 · 129/0 · 57/0 |

`dash` · `bash` 전수는 넘긴 축(`posix` 잡)이라 로컬에서 재지 않았습니다. 계획 입력을 바꾼 하니스는 `tests/discover` 하나라(T01) 다른 하니스의 sh 값도 CI가 냅니다.

실제 실행 확인(`measure-not-cached`) — 하니스는 캐시가 없는 스크립트입니다. 매 실행의 샌드박스 경로(프로세스 번호가 붙는다)와 결과 줄의 총계를 보고, 그 실행이 이 트리에서 새로 돈 것을 확인했습니다.

**틀린 토큰 재현(완료 기준 5)** — `GH_TOKEN=ghp_invalidtoken0000 TIDE_PLAN_SNAPSHOT=1 pwsh -File tests/discover/run.ps1 -Part X` → `# plan input: snapshot FAILED (pi-fetch)` · `X61` FAIL(`got pi-fetch`) · `PASS=71 FAIL=1` · 종료 코드 1. 같은 환경의 sh `pi_resolve` → `src=snapshot err=pi-fetch`이고 `gh`의 오류 출력은 `401 Unauthorized`(`Bad credentials`)입니다.

**구현 중 발견 · 수정한 것**
- **PowerShell 변수 이름의 대소문자** — 세 번 났습니다. 줄 목록 `$L`과 반복 변수 `$l`, 트리 비교의 인자 `$a` · `$b`와 표 `$A` · `$B`, 함수 인자 `$root`와 러너 전역 `$ROOT`가 같은 변수라 서로를 덮었습니다. 마지막 것은 `PiTry` · `PiSame`이 러너의 `$ROOT`를 사본 루트로 바꿔 규약 디렉터리를 잃게 했고, 녹화 교란 여섯이 모두 `pi-setting`으로 붉었습니다. 이름을 갈랐습니다(`$ln` · `$setA` · `$tryRoot` · `$sameRoot` · lib의 `$repoRoot`).
- **합성 녹화의 태스크 목록 조건** — sh 합성 awk가 태스크 구획 이름이 빈 에픽에서도 `sec == TASKS`(빈 문자열끼리)를 참으로 읽어, 에픽 본문 앞머리의 `- ` 줄을 체크리스트로 바꿨습니다. 「같음」이 다른 문서 5로 붉었고, 구획 이름이 빈 경우를 막았습니다.
- **sh 복사의 프로세스 비용** — 문서마다 `cp`를 띄우던 것을 디렉터리마다 한 번으로 바꿨습니다. 아래 원본 판정 값의 재계산을 한 번으로 줄인 것과 함께, Part X 실행이 10분 36초에서 8분 55초로 줄었습니다(같은 기계 · `time` — 두 변경을 따로 재지는 않았습니다).
- **판정 값 원본의 재계산** — 「같음」 둘이 원본 트리의 판정 값을 각자 다시 셌습니다. 한 번 세어 샌드박스에 두고 둘이 함께 씁니다.

**생명주기 상태표**(`lifecycle-state-table`) — 새로 선 판정은 `X55`~`X72`이고, 조건이 바뀐 판정은 T01 표의 실제 트리 자리(경로만 루트 변수로 — 로컬 원천에서 같은 문자열)입니다. 새 판정이 읽는 입력: `.tide/tracker` · 계획 문서(최대 번호 마일스톤 · 열린 에픽 · 문서 전부) · impl 보고서(판정 값의 `P` · `U` · `V`) · CHANGELOG(`O` 둘째 줄) · 녹화 픽스처 · 러너와 lib 소스 · 조각의 선언. 전이 표에서 이 입력을 바꾸는 전이는 `tr-draft`(마일스톤 문서 · 에픽 블록) · `tr-impl`(impl 보고서) · `tr-release-commit` · `tr-forced` · `tr-debug-release`(표지 · CHANGELOG — `tr-debug-release`는 CHANGELOG만) · `tr-part-select`(실행 경로)입니다. `tr-review` · `tr-retro` · `tr-retro-skip` · `tr-debug-open` · `tr-debug-done` · `tr-tag` · `tr-pr-*` · `tr-continuous-stop`은 이 입력에 항등입니다(리뷰 · 회고 · debug 보고서와 세션 파일, git 상태를 읽지 않습니다). 사본은 작업 트리를 통째로 복사한 뒤(`.git` · `site` 제외) 상태를 만들고 `pwsh -File {사본}/tests/discover/run.ps1 -Part X`로 쟀습니다.

| 상태 | 사본에서 만든 방법 | 기대 | 실제 |
|---|---|---|---|
| ⑴ 사이클 중 — `tr-draft` `tr-impl` | 작업 트리 그대로 | 초록 · 같음 `0\|same` | Part X 72/0(sh · pwsh 7 · PS 5.1) |
| ⑵ 리뷰 뒤 릴리즈 전 — ⑴ + `tr-review` | 해당 없음(입력 항등 — 리뷰 보고서를 읽지 않는다) | 초록 | ⑴의 값 |
| ⑶ 릴리즈 커밋 — ⑵ + `tr-release-commit` | `M116.md`에 `- released: v2.77.0` · CHANGELOG 노트 머리에 `[v2.77.0]` | 초록 · 같음 | 72/0 · `0\|same` 둘 |
| ⑷ 태그 뒤 후처리 전 — ⑶ + `tr-tag` | 해당 없음(트리가 ⑶과 같다 — 하니스는 git을 읽지 않는다) | 초록 | ⑶의 값 |
| ⑸ 태그 뒤 후처리 후 — ⑷ + `tr-retro` | 해당 없음(입력 항등 — 회고 문서를 읽지 않는다) | 초록 | ⑶의 값 |
| ⑹ ⑵에서 다음 마일스톤 초안 — ⑵ + `tr-draft` | `M117.md` 초안(`epic: E6`) · E6 블록에 `M117` 줄 | 초록 · 같음(합성은 `M117`을 옮기고 `M116`은 로컬에 남는다) | 72/0 · `0\|same` 둘 |
| ⑺ ⑶에서 다음 마일스톤 초안 — ⑶ + `tr-draft` | ⑶ + ⑹의 초안 | 초록 · 같음 | 72/0 · `0\|same` 둘 |
| ⑻ ⑷에서 다음 마일스톤 초안 — ⑷ + `tr-retro-skip` + `tr-draft` | 해당 없음(트리가 ⑺과 같다 — 회고 건너뜀은 항등) | 초록 | ⑺의 값 |
| ⑼ debug 릴리즈 커밋 | 해당 없음(⑸의 트리에 CHANGELOG 머리만 오른다 — 표지 없음. CHANGELOG 머리는 `claim_base_missing`이 읽지만 원본과 합친 트리가 같은 CHANGELOG를 읽어 값이 같다) | 초록 | ⑶의 값 |
| ⑽ 후처리를 건너뛴 뒤 debug 릴리즈 커밋 | 해당 없음(⑼와 같은 사유) | 초록 | ⑶의 값 |
| ⑾ 강행 릴리즈 커밋 — ⑴ + `tr-forced` | 해당 없음(트리 꼴이 ⑶과 같다 — 판정 근거가 없다는 차이는 리뷰 보고서뿐이다) | 초록 | ⑶의 값 |
| ⑿ 파트 선택 실행 — `tr-part-select` | 같은 트리에서 `run.sh X` · `run.ps1 -Part X`와 전수를 견줌. ps1의 판정 값 함수 일부(`EpicScan` 등)는 Part M 가드 안에 정의되어 있어, 부분 실행에서도 값이 비지 않는지를 출력으로 확인 | 초록 · 같은 72 · 값이 비지 않는다 | 부분 sh 72/0 · pwsh 72/0 · PS 5.1 72/0, 전수에서도 Part X 72 초록 · 부분 실행의 판정 값에 에픽 레코드와 대상 번호가 든다 |
| ⒀ ⑴·⑵에서 debug 릴리즈 태그 뒤 후처리 후 | 해당 없음(⑼와 같은 사유) | 초록 | ⑴의 값 |
| ⒁ ⑹에서 debug 릴리즈 태그 뒤 후처리 후 | 해당 없음(⑼와 같은 사유) | 초록 | ⑹의 값 |
| ⒂ ⑹에서 직전 마일스톤만 강행 릴리즈 | 해당 없음(트리가 ⑺과 같다) | 초록 | ⑺의 값 |
| ⒃ ⑹에서 다음 사이클까지 마친 뒤 함께 릴리즈 | ⑹ + `M117-impl.md` + `M116` · `M117` 둘에 `- released: v2.77.0` · CHANGELOG 머리 | 초록 · 같음(표지 둘) | 72/0 · `0\|same` 둘 |
| ⒄ 다음 마일스톤 impl 뒤 직전 강행 릴리즈 | 해당 없음(트리가 ⒃에서 `M117`의 표지만 없는 꼴 — 표지 판정은 ⑺이 같은 꼴로 덮는다) | 초록 | ⑺ · ⒃의 값 |
| ⒅ 대상 레포에서 새 규칙이 처음 도는 릴리즈 — ⑵ + `tr-downstream` + `tr-release-commit` | 문면 — 대상 레포에는 `tests/discover`와 `tests/lib/plan-input.*`가 배포되지 않습니다(이 저장소의 하니스 규칙). 스킬은 이 절을 읽지 않으므로 대상 레포의 동작은 바뀌지 않습니다 | 해당 없음 | 해당 없음 |
| ⒆ 진행 중인 사이클에 debug 세션이 열린 채 | 해당 없음(입력 항등 — 세션 파일 · debug 보고서를 읽지 않는다) | 초록 | ⑴의 값 |
| ⒇ 리뷰 판정 `불가`인 채 재작업 전 | 해당 없음(입력 항등) | 초록 | ⑴의 값 |
| `st-fail-then-draft` | 해당 없음(트리 꼴이 ⑹과 같다 — 판정 값만 다르고 그것을 읽지 않는다) | 초록 | ⑹의 값 |
| 열린 에픽이 없는 트리(격자 — `tr-draft`가 닫힌 에픽만 둔 부류) | 모든 에픽의 `status: open`을 `done`으로 | 초록 · 같음(합성 에픽 0) | 72/0 · `0\|same` 둘 |
| LF 체크아웃(CI — 실행 환경 축) | 마일스톤 · 에픽 문서 전부를 LF로 | 초록 · 같음 | 72/0 · `0\|same` 둘 |
| 강제 스냅숏 · 인증됨(이 저장소 — 트래커에 계획 이슈 없음) | 작업 트리 · `TIDE_PLAN_SNAPSHOT=1` | 받기 성공 · 합친 트리 = 로컬 | 작업 중 확인(실행 머리 `snapshot` · 사유 없음). CI 값은 릴리즈 PR |
| 강제 스냅숏 · 틀린 토큰 | 작업 트리 · `GH_TOKEN` 틀린 값 | `X61` 붉음(`pi-fetch`) | 위 「틀린 토큰 재현」 |

## 되돌림 실측

기준선은 Part X 72/0입니다(sh · pwsh 7 · PS 5.1). 행마다 작업 트리를 `.git` · `site`를 뺀 채 경로째 새 사본으로 복사하고, 사본 하나에 교란 하나를 넣었습니다(원본 트리는 건드리지 않아 복원이 필요 없습니다). 교란은 앵커 문자열이 정확히 한 번 나올 때만 넣었습니다. 각 사본에서 `pwsh -File {사본}/tests/discover/run.ps1 -Part X`를 돌렸고, `sh {사본}/tests/discover/run.sh X`는 순차 배치로 돌렸습니다(끝난 행만 결과 칸에 적었습니다 — 표 아래 고지). 교란이 두 러너에 걸치는 행은 lib 한 쌍(또는 러너 한 쌍)의 같은 갈래를 함께 바꿨습니다.

<!-- reversal-table:start -->
<!-- reversal-table-main: X55 X56 X57 X58 X59 X60 X61 X63 X64 X71 -->

| 행 이름 | 깬 것 | 축 | 붉은 케이스 | 결과 |
|---|---|---|---|---|
| setting-gitlab | 사본의 `.tide/tracker`를 `gitlab`으로(선언 밖 첫 낱말 — 실행 머리가 `pi-setting`) | broken | X61 | ps1 71/1 · sh 71/1 |
| x55-dup | `plan-input-sources:` 선언 줄을 둘로 | broken | X55 | ps1 71/1 · sh 71/1 |
| x56-tab | `plan-input-sources:` 꼬리 끝에 탭 | broken | X56 | ps1 71/1 · sh 미측정(아래) |
| x57-dup | `plan-input-switches:` 선언 줄을 둘로 | broken | X57 | ps1 71/1 · sh 미측정(아래) |
| x58-tab | `plan-input-switches:` 꼬리 끝에 탭 | broken | X58 | ps1 71/1 · sh 미측정(아래) |
| x59-dup | `plan-input-sections:` 선언 줄을 둘로 | broken | X59 | ps1 71/1 · sh 미측정(아래) |
| x60-tab | `plan-input-sections:` 꼬리 끝에 탭 | broken | X60 | ps1 71/1 · sh 미측정(아래) |
| cr-keep | 본문 줄 끝 CR을 벗기지 않음(두 lib) | broken | X62;X67;X68 | ps1 69/3 · sh 미측정(아래) |
| sub-off | 에픽의 속한 사이클에서 sub-issue를 버림(체크리스트 참조만 — 두 lib) | adversarial | X62 | ps1 71/1 · sh 미측정(아래) |
| ptr-lose | 짝 줄을 단 로컬 문서가 렌더 문서를 이김(두 lib) | adversarial | X63 | ps1 71/1 · sh 미측정(아래) |
| del-keep-epics | 「지운 사본」 갈래가 에픽 문서를 남김(케이스 배치 — 두 러너) | broken | X64 | ps1 71/1 · sh 미측정(아래) |
| rc-ignored | 받기 종료 코드를 늘 0으로(두 lib) | broken | X65 | ps1 71/1 · sh 미측정(아래) |
| json-lenient | JSON 아닌 사이클 응답을 빈 목록으로(두 lib) | broken | X66 | ps1 71/1 · sh 미측정(아래) |
| overlap-wins | 짝 줄 없는 겹침의 거절을 지움(두 lib) | broken | X67 | ps1 71/1 · sh 미측정(아래) |
| pointer-any | 짝 번호 대조를 지움(두 lib) | broken | X68 | ps1 71/1 · sh 미측정(아래) |
| section-off | 필수 구획 검사를 끔(두 lib) | broken | X69 | ps1 71/1 · sh 미측정(아래) |
| setting-any | 선언 밖 첫 낱말을 로컬로 읽음(두 lib) | broken | X70 | ps1 71/1 · sh 미측정(아래) |
| direct-read | `tests/fleet/run.sh` 끝에 `true "$ROOT"/docs/milestones` 한 줄 | broken | X71 | ps1 71/1 · sh 미측정(아래) |
| drop-base | 사이클 렌더가 `- 기반 버전:` 줄을 버림(두 lib) | adversarial | X62;X63;X64 | ps1 69/3 · sh 미측정(아래) |

<!-- reversal-table:end -->

**sh 열의 미측정(정직 고지)** — 되돌림 사본의 sh Part X가 이 기계에서 한 행에 10분이 넘게 걸려(pwsh 실행과 겹치면 더 길다) 열아홉 행을 순차로 도는 배치가 보고서를 닫을 때 두 행만 끝났습니다. 끝난 두 행(`setting-gitlab` · `x55-dup`)은 ps1과 같은 케이스 하나만 붉었습니다. 나머지 sh 열은 재지 않았습니다 — 교란은 lib 한 쌍의 같은 갈래를 바꿨고 ps1이 각 행에서 기대한 케이스만 붉혔다는 데까지가 근거이고, sh 쪽 단독성은 리뷰가 확인할 몫으로 넘깁니다(배치 결과 파일은 세션 scratchpad의 `rev/sh-results.txt`). `drop-base`는 배치를 시작한 뒤 더한 행이라 sh 배치에 없습니다.

목록 줄의 본 검사는 실제 트리를 무는 케이스입니다 — 선언 줄(`X55`~`X60`) · 실행 머리(`X61`) · 열린 계획의 같음(`X63` · `X64`) · 러너 소스(`X71`). `X62` · `X65`~`X70`은 정적 녹화 픽스처를 무는 케이스라 목록 밖이지만 각자 단독 행을 가졌습니다(`cr-keep`만 셋이 함께 붉습니다 — 아래).
- `cr-keep`은 `X62` · `X67` · `X68`이 함께 붉습니다. 줄 끝 CR을 남기면 정적 녹화의 CRLF 본문(`M2`)에서 필수 구획 줄이 `## 완료 기준\r`이 되어 `pi-form`으로 먼저 멈추고, `X67` · `X68`도 같은 `base/`를 쓰기 때문입니다.
- `X62`의 단독 행은 `sub-off`(sub-issue로만 잇는 `M2`가 에픽 블록에서 빠진다)입니다.
- `del-keep-epics`는 제품 코드가 아니라 케이스의 배치(로컬 문서를 지우는 갈래가 에픽을 남김)를 깬 행입니다. `X64`의 단독 행을 제품 코드에서 만들 수 없는 근거(`infeasible-evidenced`): `X63`과 `X64`가 다른 것은 로컬 문서의 있음뿐이고, 둘 다 렌더 문서가 이깁니다. 렌더 · 합치기의 갈래를 깨면 두 케이스가 같은 렌더 문서를 보므로 함께 붉습니다(`drop-base` 실측). 로컬 문서가 없는 키에서만 갈리는 합치기 갈래는 `X62`(빈 로컬 트리)도 함께 탑니다. 그래서 `X64` 하나만 붉히는 교란은 케이스의 배치에만 있습니다.
- `adversarial` 행은 셋입니다(`sub-off` · `ptr-lose` · `drop-base`) — 렌더 · 합치기가 「그럴듯하게 틀린」 꼴입니다. `ptr-lose`는 문서 비교만 붉고(`6\|same` — 판정 값은 짝 줄을 읽지 않는다), `drop-base`는 판정 값 비교까지 붉습니다(`1\|differ`).

## 미해결·후속 메모

1. **완료 기준 5의 남은 조각** — CI 강제 스냅숏 단계의 성공과 총계는 릴리즈 PR의 CI(`posix` ubuntu 레그 · `powershell` `pwsh` 레그 — 단계 이름 `discover with a forced plan snapshot (M116)`)에서 읽어 방전해야 합니다. 실패하면 받기 권한(`permissions: issues: read`)과 `GH_TOKEN` 전달부터 봅니다.
2. **`X71`이 보지 않는 꼴** — 패턴은 루트 변수 뒤 다섯 글자 안의 `docs/milestones` · `docs/epics`입니다. 경로를 조각으로 조립하는 꼴(`d=docs; ls "$ROOT/$d/milestones"`) · `Join-Path`를 겹친 꼴(`Join-Path (Join-Path $ROOT 'docs') 'milestones'`) · 루트를 다른 이름의 변수로 옮긴 꼴은 잡지 않습니다. 앞의 둘은 T01 검색의 둘째 패턴(`'milestones'`)으로 이번에는 손으로 보았습니다(히트는 모두 사본 픽스처 · 계획 입력 lib). 다음 사이클에 실제 트리 자리를 더하는 사람이 그 꼴을 쓰면 조용합니다.
3. **「같음」의 합성 범위** — 합성은 최대 번호 마일스톤 하나와 열린 에픽만 옮깁니다. 열린 사이클이 둘 이상인 트리(⑹ · ⒃)에서 나머지는 로컬 문서로 남아, 「둘 다 트래커에 있다」는 꼴은 녹화로 묻지 않았습니다. 연결 뒤 실측(E6 사이클 배분 3)의 몫입니다.
4. **두 러너의 JSON 읽기가 픽스처 밖에서 같은가** — sh awk는 깊이 · 짝 · 리터럴 꼴만 보고, ps1은 `ConvertFrom-Json`이 판정합니다. 뒤따르는 쉼표 같은 깨진 JSON에서 둘이 갈릴 수 있습니다(README 「계획 입력이 묻지 않는 것」). `gh`가 내는 JSON에는 나오지 않는 꼴이라 이번에는 잇지 않았습니다.
5. **sh Part X 실행 시간** — 이 기계의 Git Bash에서 Part X 하나가 약 9분입니다(계획 입력 열여덟 케이스가 그중 상당 부분 — 녹화 원천의 `pi_resolve`가 케이스마다 awk · `cp`를 여러 번 띄웁니다). 전수 비용이 커졌으므로 리뷰가 CI 시간과 함께 보기를 권합니다.
6. **`.tide/tracker`의 첫 낱말이 `gitlab`인 경우** — 선언이 `local` · `github`만 들어 `pi-setting`으로 붉습니다(마일스톤 T02의 정함). 이 저장소가 GitLab으로 옮길 계획이 없어 렌더를 두지 않았습니다.

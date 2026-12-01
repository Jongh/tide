# M103 완료보고서 (impl)

## 개요

M103의 태스크 넷을 마쳤습니다.
- T01: 직전 회고 섹션에 행은 있는데 열린 행이 0이면, `O124`가 합성 미반영 행 사본에서 추출을 다시 묻게 했습니다.
- T02: `status-items:`에 `release-mark`를 더했습니다. `/tide:status`의 판정 `가능` 갈래는 릴리즈 표지와 그 버전의 태그로 셋으로 갈립니다.
- T03: `fleet`의 position 매핑과 `tests/fleet` 참조 구현을 같은 규칙에 맞췄습니다.
- T04: M101 보관 기록의 GraphQL 노드 ID 28건을 `NODE`로 바꿨습니다.

T04는 다른 태스크와 파일이 겹치지 않아 서브에이전트에 맡겼습니다. T01 · T02는 `tests/discover/run.*`이 겹칠 수 있어 메인이 차례로 했고, T03은 T02 뒤에 했습니다.

재작업 라운드(rework): 0

## 태스크별 수행 내용

- **M103-T01**(`rf-132`)
  - **판정 변경**: `RtPrevVerdict` · `rt_prev_verdict`의 차례는 넷입니다.
    1. 섹션이 둘 미만이면 `ok`입니다(지금과 같음).
    2. 직전 섹션의 열린 키 추출이 비지 않으면 `ok`입니다(지금과 같음).
    3. 직전 섹션에 키 꼴 행이 하나도 없으면 `no`입니다.
    4. 그 밖(행은 있고 열린 행이 0)이면, `rf-128`의 합성 사본(`RtOpenFixture` · `rt_open_fixture` — 직전 섹션 표 끝과 최상단 표에 `rf-00`을 더한다)에서 추출이 비지 않을 때만 `ok`입니다.
  - **지킨 것**: 러너 주석(M91 `rf-117`)이 적은 성질, 곧 「대상 없음」을 섹션 수로만 정하는 것은 그대로입니다. 표를 찾지 못한 것(3)과 열린 행이 없는 것(4)을 가릅니다. 상태 읽기가 깨지면 합성 행도 읽지 못해 붉습니다(아래 되돌림 `o124-statusbroken`).
  - **새 픽스처**: 두 러너의 섹션 사본에 `notable` 모드(직전 섹션 제목만 있고 키 꼴 행이 없는 사본)를 더했습니다.
  - **`O127`**: 넷째 칸이 `noopen` 대신 `notable`을 읽습니다. 「두 섹션인데 추출할 것이 없으면 붉다」는 통제의 뜻을 그대로 지키려는 것이고, 기대값 `ok|0|1|0|0|no|2`는 바뀌지 않았습니다.
  - **새 통제 `O130`**: 마일스톤이 「칸을 더하거나 새 케이스」 가운데 하나를 고르라 했고, 새 케이스로 정했습니다. 새 갈래를 따로 이름 붙여 되돌림에서 단독으로 붉게 하려는 것입니다.
    - `noopen` 사본(직전 표 행을 모두 반영으로 바꾼 두 섹션 사본)에서 실물 추출 0 · 키 꼴 행 있음 · `O124` `ok`를 묻습니다(`0|rows|ok`).
  - **문서**: 하니스 README Part O(`O124` · `O127` 서술, `O130` 설명, 파트 제목 수 130, 머리 `cases:` 999)를 고쳤습니다. 규약 "회고 후속 항목의 소비" 절의 「섹션이 둘 이상인데 직전 열린 키 추출이 0이면 여전히 붉다」를 같은 편집에서 새 갈래로 고쳤습니다.
  - `.ps1` 주석은 ASCII만 썼습니다(아래 「테스트 결과」의 바이트 확인).
- **M103-T02**(`rf-129`)
  - **선언**: "상태 확인 항목과 시작점 판단 (선언)" 절의 `status-items:`에 `release-mark`를 `review-report` 다음에 더하고, 읽는 법 표에 행을 하나 더했습니다.
    - 읽는 것은 그 사이클 메타데이터의 `- released: v{X}`와 태그 `v{X}`의 존재입니다.
    - 표지는 `rd-cycle-doc`이 돌려주는 계획에서 읽으므로, 연결한 레포에서는 이슈 본문의 같은 줄입니다.
  - **판단 규칙**: `skills/status/SKILL.md` 「기존 사이클 규칙」의 판정 `가능` 갈래를 셋으로 갈랐습니다.
    - 표지 + 태그 → `/tide:milestone`
    - 표지만 → `/tide:release v{표지의 버전}`, 그리고 `pr` 모드면 PR 머지 뒤라고 같은 줄에 알림
    - 표지 없음 → `/tide:release v{추천 버전}`
    - `status`는 `gh`를 부르지 않습니다. PR 상태는 `release`가 1단계에서 조회합니다.
  - **판정 `불가` 갈래**는 고치지 않았습니다. 표지는 `release`가 버전 파일을 건드리기 직전(3단계)에 쓰므로, 판정 `불가`인 사이클에 표지가 생기는 길은 강행 릴리즈(`pf-verdict` d)뿐입니다.
    - 그 경우 표지가 있어도 규칙은 재작업 라운드 대조로 갑니다. 강행으로 이미 나간 사이클에 「보완 후 재실행」을 권하는 것이라 사실과 어긋나지 않습니다. 후속 메모 3에 적었습니다.
  - **`/tide:cycle`**: 인자 없는 시작점(`start-point-map:`의 `가능=milestone`)은 표지와 무관하게 이미 `milestone`이라 바꾸지 않았습니다.
    - 다만 `skills/cycle/SKILL.md`의 설명 줄 「`/tide:status`는 같은 판정에 `/tide:release`를 권하는데」가 이제 반만 맞습니다. 재서술처라 같은 편집에서 「아직 나가지 않았으면 … 이미 나갔으면 `/tide:milestone`」으로 고쳤습니다.
    - 이 줄은 `start-point-*` 선언과 대조되는 갈래 줄이 아니라 그 아래 설명 줄입니다(같은 파일 56행이 「설명은 그 줄들에 붙이지 않고 여기에 둔다」고 적습니다).
  - **재서술처**: `docs/commands.md`의 `/tide:status` 항목에는 갈래가 재서술돼 있지 않았습니다. 사용자가 보는 동작이 바뀌므로 「릴리즈 표지」 한 항목을 메일 어투로 더했습니다. 찾은 명령과 자리는 아래 완료 기준 4에 있습니다.
- **M103-T03**(`rf-129`)
  - **매핑**: 규약 "advisory 계획 규칙" 절의 `release 가능` 줄에 한 줄을 붙였습니다. 표지가 있으면 인자를 표지에서 읽고, 표지와 태그가 함께 있으면 `milestone 필요`로 셉니다. position은 일곱 그대로이고 교차 요약 형식도 바뀌지 않았습니다.
  - **`tests/fleet` 참조 구현**(`classify` · `Classify`)
    - 판정 가능에서 표지(`release_mark` · `ReleaseMark`)와 태그(`git tag -l` 읽기)를 봅니다.
    - advisory 인자 참조 `release_arg` · `ReleaseArg`를 더했습니다.
  - **픽스처**
    - 두 픽스처(`marked-tag` · `marked-only`)는 별도 상위 폴더 `marks/`에 둬서 기존 발견 · 요약 기대값을 바꾸지 않았습니다.
    - 태그는 커밋 없이 빈 트리를 가리키는 ref로 만들었습니다(`git hash-object -w -t tree` + `git update-ref`). 러너에 차단 동사가 들어가지 않습니다. 같은 방법으로 `git tag -l`이 이름을 내는 것을 scratchpad에서 먼저 확인했습니다.
  - **케이스와 문서**: 넷을 더했습니다(표지 + 태그 분류 · 표지만 분류 · 표지만 인자 · 표지 없음 인자 회귀). `tests/fleet/README.md`의 `cases:`를 45 → 49로 고치고 「릴리즈 표지 픽스처」 소절을 더했습니다.
  - `skills/fleet/SKILL.md`에는 이 규칙의 재서술이 없어 고치지 않았습니다(아래 기준 4의 검색).
- **M103-T04**(`rf-131`, 서브에이전트)
  - **스캔**: `docs/reports/M102-recordings/README.md` 스캔 표의 「노드 ID」 행과 같은 정규식을 바이트로 썼습니다. 그 디렉터리의 `.json` · `.txt` 31파일을 훑었습니다.
  - **원본 28건**: 모두 `"id":"LA_kw…"` 꼴 라벨 ID였고, 여섯 파일에 있었습니다(`intake-01` 6 · `intake-03` 1 · `intake-10` 9 · `intake-12` 3 · `intake-16` 2 · `intake-23` 7).
  - **치환**: 바이트로 `NODE`로 바꿨고, 줄 끝 CR · LF 수가 바뀌지 않음을 단언했습니다.
  - **확인**: 다시 훑으면 0건이고, 같은 스크립트의 합성 양성 통제(`[{"id":"IC_kwDOabcdef12"}]`)는 1건입니다. 여섯 파일 모두 `json.loads`로 읽혔고, 형태 서명(타입 · 키 · 배열 길이 — 원소 하나짜리 배열 포함)이 `git show HEAD:` 원본과 같습니다.
  - **README**: 디렉터리 README 스캔 표의 노드 ID 행을 고치고 설명 한 줄을 더했습니다. 파일 이름 집합은 그대로입니다.
  - 메인이 `git diff --stat`(7파일, 파일마다 한 줄)과 GraphQL 꼴 잔재 0을 다시 확인했습니다.

## 완료 기준 대조

| 기준 | 판정 | 근거 |
|---|---|---|
| 1 | 충족 | 아래 「`O124` 값」 표입니다. 실물 `retro.md`(직전 섹션 열린 행 0)는 고치기 전 `no`(pwsh Part O 128/1)에서 고친 뒤 `ok`입니다. 사본 ⑴ 섹션 하나 `ok` · ⑵ 직전 섹션에 열린 행 `ok` · ⑶ 직전 행이 모두 반영 `ok` · ⑷ 키 꼴 행 없음 `no`입니다. ⑸ 상태 읽기를 깨뜨린 러너 사본에서는 `O124`가 붉습니다(되돌림 `o124-statusbroken`). ⑴~⑷와 실물은 임시 러너 사본에 출력 한 줄을 더해 한 번에 쟀습니다(pwsh). Part O 전체는 pwsh 130/0입니다. |
| 2 | 충족 | `docs/conventions.md` `status-items:` 줄과 읽는 법 표의 `release-mark` 행, `skills/status/SKILL.md` 「기존 사이클 규칙」의 판정 `가능` 세 갈래가 있습니다. 세 상태의 손 적용은 아래 「세 상태의 다음 커맨드」 표에 있습니다. 이 저장소의 현재 상태(M102 · 표지 v2.65.0 · 태그 v2.65.0 있음)는 ⑴이라 `/tide:milestone`입니다. 다만 지금 최대 번호는 M103이고, M103은 impl 보고서만 있어 `/tide:review`가 먼저입니다. |
| 3 | 충족 | 세 상태 픽스처(`marks/marked-tag` · `marks/marked-only` · 표지 없는 `repo-a`)와 네 케이스가 있습니다. 고치기 전 참조 구현은 작업 트리 밖 사본(`tests/fleet` · `tests/lib`를 scratchpad로 복사하고 표지 두 줄을 지움)에서 쟀고, dash · pwsh 모두 47/2입니다. 붉은 둘은 `marked-tag` 분류(`release-ready`)와 `marked-only` 인자(`v0.2.0`)입니다. 인자 쪽은 옛 참조 구현에 인자 함수가 없어, 새 `release_arg` · `ReleaseArg`에서 표지 갈래 줄만 지운 사본의 값입니다(옛 규칙 「리뷰 추천」을 그대로 낸 것). `marked-only`의 분류 라벨은 고치기 전에도 `release-ready`라 그 상태는 인자 케이스로 붉습니다. 고친 뒤 dash · bash · PS 5.1 · pwsh 7 모두 49/0이고 `cases:` 49와 같습니다. 교차 요약 케이스(일곱 버킷)는 바뀌지 않았습니다. |
| 4 | 충족 | 재서술을 찾은 명령은 다섯입니다. 결과와 처리는 아래 목록에 있습니다. |
| 5 | 충족 | 노드 ID 스캔 0건 · 합성 양성 통제 1건(같은 스크립트) · 여섯 JSON 파싱 · 형태 서명 같음(위 T04). `tests/discover/run.ps1 F`는 175/0이고 `F131`이 통과합니다(서브에이전트 실행). 메인 전수에서도 Part F가 붉지 않았습니다(아래 「테스트 결과」). |
| 6 | 충족 | 아래 「테스트 결과」의 pwsh 7 · PS 5.1 전수 값입니다. 둘 다 FAIL 0이고 총계가 `cases:` 999와 같습니다. sh 축 전수는 측정 배당대로 릴리즈 PR의 CI `posix` 레그가 판정합니다. 이 사이클이 고친 sh 판정은 bash Part O(130/0)와 되돌림 두 행으로 쟀습니다. |
| 7 | 부분 | `hooks/` 변경 0이고 `.tide/tracker`는 `local` 그대로입니다. `skills/` 변경은 `skills/status/SKILL.md`와 `skills/cycle/SKILL.md` 설명 한 줄입니다. 기준이 허용한 「`skills/status/SKILL.md`와 T03이 재서술을 찾았을 때의 `skills/fleet/SKILL.md`뿐」보다 넓습니다. `cycle`의 그 줄은 `status`의 갈래를 재서술해 이번 변경으로 반만 맞게 됐고, 진입 문서의 「규칙을 고치면 재서술한 자리를 같은 편집에서 고친다」를 따랐습니다. `skills/fleet/SKILL.md`는 재서술이 없어 고치지 않았습니다. |

## 변경 파일 요약

| 구분 | 파일 |
|---|---|
| 추가 | `docs/reports/M103-impl.md` |
| 수정 | `tests/discover/run.ps1` · `tests/discover/run.sh` · `tests/discover/README.md` · `docs/conventions.md` · `skills/status/SKILL.md` · `skills/cycle/SKILL.md` · `docs/commands.md` · `tests/fleet/run.sh` · `tests/fleet/run.ps1` · `tests/fleet/README.md` · `docs/reports/M101-recordings/intake-01-open-list-before.json` · `docs/reports/M101-recordings/intake-03-backlog-before.json` · `docs/reports/M101-recordings/intake-10-open-list-after.json` · `docs/reports/M101-recordings/intake-12-backlog-after.json` · `docs/reports/M101-recordings/intake-16-deferred-x3.json` · `docs/reports/M101-recordings/intake-23-open-list-final.json` · `docs/reports/M101-recordings/README.md` |
| 삭제 | — |

이 단계는 미커밋 산출물 위에 얹혔습니다. 직전 단계에서 git 기준으로 새 파일이나 수정인 것은 셋이고, 모두 이 사이클의 릴리즈 커밋에 함께 실립니다.
- `docs/reports/retro.md`: v2.65.0 자동 회고의 미커밋 산출물입니다. `O124`가 붉어 문서 커밋 경로로 내지 못했습니다.
- `docs/milestones/M103.md`: `/tide:milestone`의 미커밋 산출물입니다.
- `docs/epics/E5.md`: 같은 단계의 M103 등재입니다.

## 테스트 결과

| 축 | 값의 출처 | 값 |
|---|---|---|
| 로컬에서 잰 값 | `axis-valued-locally` (pwsh 7.7.0 · Windows PowerShell 5.1) | `tests/discover` 전수: pwsh 999/0 · PS 5.1 999/0. `tests/fleet`: dash · bash · PS 5.1 · pwsh 7 모두 49/0 |
| 판정을 CI에 넘긴 축 | `axis-judged-by-ci` (`tests/discover`의 sh 축 — dash · bash 전수) | 릴리즈 PR의 CI `posix` 레그에서 확인 |

- **`tests/discover` 전수**: `pwsh -NoProfile -File tests/discover/run.ps1`와 `powershell -NoProfile -File tests/discover/run.ps1`입니다. 위 값은 이 보고서를 쓴 뒤의 마지막 측정입니다.
  - 보고서를 쓰기 전 pwsh 전수는 998/1이었습니다(`U6` — M103 impl 보고서가 아직 없어 기준 대조를 건너뛴 마일스톤 1, 진행 신호).
  - 캐시 없음(`measure-not-cached`): 러너는 빌드 캐시가 없는 스크립트이고, 매 실행이 sandbox를 새로 만듭니다. 마지막 측정의 총계 줄에 이 보고서를 읽은 `U6` · Part P 값이 들어 있는 것으로 실제 실행을 확인했습니다.
- **`tests/discover`의 sh 축(이 사이클이 고친 판정만)**
  - Git Bash `bash tests/discover/run.sh O`: 130/0(약 5분)
  - Part N: 되돌림 기준으로 63/0
  - 전수는 CI에 넘겼습니다.
- **`tests/fleet`**: `dash tests/fleet/run.sh` · `bash tests/fleet/run.sh` · `powershell -File tests/fleet/run.ps1` · `pwsh -File tests/fleet/run.ps1` 모두 49/0입니다.
- **`.ps1` 비-ASCII**: `LC_ALL=C grep -c $'[\x80-\xff]'`로 셌고 `tests/discover/run.ps1` · `tests/fleet/run.ps1` 모두 0줄입니다.
- **구현 중 이슈**
  - 되돌림 드라이버(파이썬)에서 `bash`가 WSL bash로 풀려 빈 출력이 났습니다. Git Bash 경로(`cygpath -w "$(command -v bash)"`)로 다시 돌렸습니다.
  - 파이썬 `-I`가 `PYTHONIOENCODING`을 무시해 cp949 출력에서 한 번 죽었습니다. 그때도 `finally`가 원본을 되돌렸고, 바이트 비교 단언과 `grep -c`로 확인했습니다.

**완료 기준 대조의 근거 표** — 「완료 기준 대조」 절 안에 다른 표를 두면 Part P의 기준 표 읽기가 멈추므로 여기에 둡니다.

기준 4의 재서술 검색은 다섯 명령입니다(검색 루트는 저장소 루트).
- `grep -n "판정 .가능|가능. →|release 가능" docs/*.md`(규약 본체 제외)
- `grep -n "status" docs/commands.md`
- `grep -rn "다음 커맨드|다음 권장" docs/project-context.md docs/getting-started.md README.md site`
- `grep -rn "v{추천" skills/ docs/commands.md docs/orchestration.md site/docs`
- `grep -n "release-mark|가능=milestone|가능" skills/cycle/SKILL.md`

찾은 자리와 처리는 넷입니다.
- `skills/cycle/SKILL.md` 61행의 설명 줄: 고쳤습니다.
- `docs/commands.md`의 `/tide:status` 항목: 재서술은 없었고, 동작이 바뀌므로 「릴리즈 표지」 항목을 더했습니다.
- `docs/orchestration.md` 38행 「5버킷 교차 요약」: 이 규칙의 재서술이 아니라 M52 때부터 낡은 버킷 수입니다(지금은 일곱). 이 사이클의 범위 밖이라 후속 메모 4에 남겼습니다.
- `site/docs` · `README.md`: `status`를 「다음 권장 커맨드」로만 적어 갈래가 없습니다.

`O124`의 동작을 재서술한 자리는 `grep -n "O124|O127|O129" docs/conventions*.md docs/project-context.md`(0건)와 `grep -n "직전 섹션" docs/conventions.md`로 찾았습니다. 규약 본체의 한 자리를 고쳤습니다.

**`O124` 값**(pwsh — 임시 러너 사본 `tests/discover/run-m103probe-states.ps1`에 출력 한 줄을 더해 `O` 파트로 돌리고 지웠습니다)

| 상태 | 사본 | 고치기 전 | 고친 뒤 |
|---|---|---|---|
| 실물 | 지금의 `retro.md`(최상단 v2.65.0 · 직전 v2.64.0 수동 회고, 열린 행 0) | `no`(Part O 128/1, v2.65.0 회고 직후 측정) | `ok` |
| ⑴ | 섹션 하나뿐(`one`) | `ok` | `ok` |
| ⑵ | 직전 섹션에 열린 행이 있음(`prev` — 최상단 표의 행을 상태 그대로 옮긴 직전 섹션) | `ok` | `ok` |
| ⑶ | 직전 행이 모두 반영(`noopen`) | `no` | `ok` |
| ⑷ | 직전 섹션에 키 꼴 행 없음(`notable`) | `no` | `no` |
| ⑸ | 상태 읽기를 깨뜨린 러너 | — | `no`(붉음 — 되돌림 `o124-statusbroken`) |

고치기 전 열의 ⑴ · ⑵ · ⑶ · ⑷는 고치기 전 판정 문(섹션 수 → 실물 추출)을 사본에 손으로 적용한 값입니다. 되돌림 `o124-nofallback`(합성 사본 갈래만 지운 러너)이 같은 갈래를 실행으로 재현합니다 — 실물에서 `O124` · `O130`이 붉습니다.

**세 상태의 다음 커맨드**(`skills/status/SKILL.md` 규칙의 손 적용 — debug 규칙에 해당하지 않는 트리)

| 상태 | 표지 | 그 버전의 태그 | 다음 커맨드 |
|---|---|---|---|
| ⑴ 이미 나감 | `- released: v2.65.0` | 있음 | `/tide:milestone` |
| ⑵ 릴리즈 진행 중(`pr` 모드 PR 열림 · 머지 뒤 마무리 전 · 중단된 실행) | `- released: v2.65.0` | 없음 | `/tide:release v2.65.0` + 「`pr` 모드면 PR을 머지한 뒤」 |
| ⑶ 표지 없음(리뷰 뒤 릴리즈 전) | 없음 | — | `/tide:release v{리뷰 추천}` |

M102 실측의 두 갈래는 이 표로 다시 읽힙니다.
- 「릴리즈 PR이 열림」은 ⑵입니다. `pr` 모드 생성 실행이 표지를 쓰고 태그는 머지 뒤에 달기 때문입니다.
- 「최신 사이클이 이미 릴리즈됨」은 ⑴입니다.

**생명주기 상태표**(`lifecycle-state-table`)
- 조건이 바뀐 판정은 `O124`이고, 새 통제는 `O130`입니다. 둘이 읽는 입력은 `docs/reports/retro.md`의 회고 섹션 수와 직전 섹션 표입니다.
- 그 입력을 바꾸는 전이는 `tr-retro`(⑸ · ⒀ · ⒁)와 수동 회고뿐입니다. 판정별 격자가 낸 목록 밖 상태 둘(직전 섹션 열린 행 0 · 직전 섹션에 표 없음)을 행으로 더했습니다.
- `tests/fleet`의 참조 분류는 대상 레포의 제품 상태(마일스톤 · 보고서 · 표지 · 태그)를 읽습니다. 전이 `tr-release-commit` · `tr-pr-create`(표지) · `tr-tag` · `tr-pr-finalize`(태그)가 그 입력을 바꿉니다.

| 상태 | 사본에서 만든 방법 | 기대 | 실제 |
|---|---|---|---|
| ⑴ 사이클 중(`tr-draft` `tr-impl`) | 이 사이클의 편집을 마친 작업 트리 | 초록 | pwsh Part O 130/0 · bash Part O 130/0 · fleet 네 환경 49/0 |
| ⑵ · ⒇ · `st-fail-then-draft` | 해당 없음(리뷰 보고서 · 다음 마일스톤만 는다 — `O124`가 읽지 않는 입력) | — | ⑴과 같다 |
| ⑶ 릴리즈 커밋 · ⑾ · ⒂ · ⒃ · ⒄ (`tr-release-commit` · `tr-pr-create`) — 표지만 있다 | fleet `marks/marked-only`(표지 v0.3.0 · 그 버전의 태그 없음 — 리뷰가 옛 태그 v0.2.0을 더했다) | `release-ready` · 인자 v0.3.0 | 네 환경 모두 기대대로 |
| ⑷ 태그 뒤(`tr-tag` · `tr-pr-finalize`) — 표지와 태그 | fleet `marks/marked-tag`(빈 트리 태그 ref) | `milestone-needed` | 네 환경 모두 기대대로 |
| ⑸ 회고 뒤(`tr-retro`) — 직전 섹션에 열린 행 있음 | 섹션 사본 `prev` | `O124` `ok` | `ok`(pwsh) |
| 목록 밖 — 회고 뒤, 직전 섹션 열린 행 0 | 이 저장소의 지금 `retro.md`(실물) · 섹션 사본 `noopen` | `O124` `ok` · `O130` `0\|rows\|ok` | 실물 `ok` · `noopen` `ok`(pwsh · bash Part O 130/0) |
| 목록 밖 — 직전 섹션에 키 꼴 행 없음 | 섹션 사본 `notable` | `O124` `no`(`O127` 넷째 칸) | `no` |
| ⑸ 과거 섹션을 `retro-archive.md`로 나눔(섹션 하나) | 섹션 사본 `one` | `O124` `ok` | `ok` |
| ⑹ · ⑺ · ⑻ | 해당 없음(마일스톤 문서 · 에픽 등재만 바뀐다) | — | ⑴과 같다 |
| ⑼ · ⑽ · ⒆ | `O124`: 해당 없음(debug 산출물은 회고 문서를 바꾸지 않는다). fleet: debug position이 먼저라 기존 `repo-f` · `repo-g` 케이스가 덮는다 | 기존 케이스 초록 | 49/0 안에 있다 |
| ⑿ 파트 선택 실행(`tr-part-select`) | 위 값과 되돌림 모두 `run.ps1 O` · `run.sh O` · `run.ps1 N` · `run.sh N`의 파트 실행입니다 | 기준 초록 · 행마다 기대 케이스 붉음 | 아래 되돌림 표 |
| ⒅ 대상 레포에서 처음 도는 릴리즈(`tr-downstream`) | 사본을 만들지 않았습니다 — 하니스는 이 저장소에서만 돕니다 | 아래 목록 | 문면으로만 확인했습니다 |

⒅ 대상 레포에서 `status`의 새 갈래가 도는 값은 문면으로만 확인했습니다.
- 릴리즈 표지는 M70부터 `release`가 쓰므로, 그 뒤 버전으로 릴리즈한 대상 레포에는 표지가 있습니다.
- 표지가 없는 옛 레포의 판정 `가능`은 「표지 없음」 갈래라 이 사이클 전과 같은 답입니다.
- 연결한 레포는 이슈 본문의 표지를 `rd-cycle-doc`으로 읽습니다.

## 되돌림 실측

새 본 검사 없음 — 고친 파일을 읽는 기존 본 검사로 채웠습니다. 이 사이클의 새 케이스는 통제 `O130`과 `tests/fleet`의 네 케이스입니다. 고친 파일 가운데 `skills/status/SKILL.md`를 읽는 기존 본 검사가 `N8`(두 소비자가 선언을 가리킨다)입니다.
`N4`(선언 토큰 수 == 표 행 수)도 고친 표를 읽습니다. 하지만 통제 `N7`(손대지 않은 사본)이 같은 규약 파일의 사본이라, 실물 표를 깨면 늘 함께 붉어 단독 행을 가질 수 없습니다(`r-si-norow` 행의 실측). 그래서 목록에서 뺐습니다.

각 행의 교란 방법:
- discover 행은 작업 트리에서 교란했습니다.
  - 러너 교란은 같은 디렉터리의 임시 사본(`tests/discover/run-m103probe*.ps1` · `.sh`)으로 돌리고 지웠습니다.
  - 문서 교란은 원본 바이트를 들고 파일을 바꿔 돌린 뒤 `finally`로 되돌렸습니다.
  - 행마다 앵커가 정확히 하나인지 단언했고, 끝에 원본 바이트와 같은지 단언했습니다.
- fleet 행은 작업 트리 밖 사본(scratchpad의 `tests/fleet` · `tests/lib`)입니다.
- 기준(교란 없는 작업 트리)은 ps1 O 130/0 · sh O 130/0 · ps1 N 63/0 · sh N 63/0입니다.

<!-- reversal-table:start -->
<!-- reversal-table-main: N8 -->

| 행 이름 | 깬 것 | 축 | 붉은 케이스 | 결과 |
|---|---|---|---|---|
| o124-nofallback | 두 러너의 `O124` 판정에서 합성 미반영 행 사본 갈래 한 줄을 지움(실물 `retro.md`) | broken | O124 · O130 | ps1 O 128/2 · sh O 128/2 |
| o124-alwaysfallback | `O124` 판정에서 「직전 섹션에 키 꼴 행이 없으면 `no`」 한 줄을 지움 | adversarial | O127 | ps1 O 129/1 |
| o124-statusbroken | 직전 섹션 행 추출(`RtPrevRows`)이 상태 칸 대신 고정 값 `x`를 내게 함 | broken | O124 · O126 · O127 · O128 · O129 · O130 | ps1 O 124/6 |
| r-si-norow | 규약 읽는 법 표에서 `release-mark` 행을 지움 | broken | N4 · N6 · N7 | ps1 N 60/3 · sh N 60/3 |
| r-status-ptr | `skills/status/SKILL.md`의 `status-items:` 포인터 토큰을 `status-list`로 바꿈 | broken | N8 | ps1 N 62/1 · sh N 62/1 |
| r-fleet-nomark | fleet 참조 구현에서 표지 + 태그 갈래 줄과 인자의 표지 갈래 줄을 지움(작업 트리 밖 사본) | broken | 표지 + 태그 분류 · 표지만 인자 | dash fleet 47/2 · pwsh fleet 47/2 |

<!-- reversal-table:end -->

## 미해결·후속 메모

1. **고친 `status` 갈래는 실행으로 재지 않았습니다.** 판정이 프롬프트 규칙이라, 이번에는 규칙을 손으로 적용한 표(위)와 `tests/fleet` 참조 구현으로 덮었습니다. 설치본에 든 뒤 다음 릴리즈 PR이 열린 동안 `/tide:status`를 불러 ⑵ 갈래를 보면 실측이 됩니다. E5 완료 신호 5의 「부분」을 닫는 판정은 GitLab 사이클의 연결 레포 실측이 이 갈래를 다시 볼 때 합니다.
2. **`O124`의 새 갈래는 직전 섹션 하나만 봅니다.** 더 아래 섹션의 열린 행은 지금처럼 묻지 않습니다(하니스 README Part O 「묻지 않는 것」).
3. **판정 `불가` + 표지(강행 릴리즈로 나간 사이클)** — 규칙은 재작업 라운드 대조로 갑니다. 「보완 후 재실행 또는 후속 계획」을 권하므로 틀리지는 않지만, 표지를 보고 「이미 나갔다」를 함께 알리지는 않습니다. 실측 사례가 없어 갈래를 더하지 않았습니다.
4. **`docs/orchestration.md` 38행의 「5버킷 교차 요약」** — 규약의 교차 요약은 M52부터 일곱 버킷입니다. 이 사이클의 규칙 재서술이 아니라 옛 수이고 범위 밖이라 고치지 않았습니다(회고 행 후보).
5. **M101 기록의 옛 노드 ID 값은 저장소 이력에 남아 있습니다** — 이력을 다시 쓰지 않았습니다. 시험 저장소는 이미 지워졌습니다.

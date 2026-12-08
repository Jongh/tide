# M111 완료보고서 (impl)

## 개요

M111의 열 태스크를 구현했습니다. 겹치지 않는 두 묶음을 서브에이전트 둘에 맡겼습니다 — T02 · T03(`status`의 읽기 꼴 멈춤 갈래 · 출력 형식)과 T04 → T05 → T06(변환의 빈자리 둘 · GitLab 변환 · 가짜 어댑터)입니다. 그동안 메인은 T01(E5 남은 몫 대조)과 T07(`rf-142` 실측 · `rf-145` 결정)을 했고, 두 결과를 받은 뒤 T08(GitLab 실측) · T09 · T10을 했습니다.

E5의 남은 몫이 모두 닫혔고 E5 머리를 `status: done`으로 바꿨습니다. 이 저장소에서 처음 닫힌 에픽입니다. 완료 신호 일곱의 판정은 아래 「E5 완료 신호 판정」에 있습니다.

재작업 라운드(rework): 0

## 태스크별 수행 내용

- **M111-T01 E5 남은 몫 대조와 처분** — 앞 사이클들이 남은 몫으로 적은 `status` 갈래 셋을 대조했습니다.
  - 둘(릴리즈 PR이 열린 동안 · 최신 사이클이 이미 릴리즈된 뒤)은 M103의 릴리즈 표지 갈래(`rf-129`)가 이미 받습니다.
  - 근거는 규칙 대조입니다. 연결된 레포에서 `wr-release-mark`는 릴리즈 커밋 전에 이슈 본문의 `## 메타데이터`에 표지를 씁니다. `status`의 `release-mark` 행은 `rd-cycle-doc`으로 그 표지를 읽고, 목록은 닫힌 이슈도 싣습니다(GitHub `--state all` · GitLab `state=all`). 그래서 「표지 있고 태그 없음」 → `/tide:release v{표지}`, 「표지 · 태그 모두 있음」 → `/tide:milestone`으로 갑니다.
  - 연결된 레포에서 「표지만 있고 태그 없음」 상태는 재지 않았습니다. 그 사실을 E5 「못 무는 것」에 적었습니다.
  - E5의 세 자리(M102 결과 · M110 결과 · 2026-12-07의 차례)에 이 대조를 가리키는 포인터를 더했습니다.
  - 처분 둘(변환 대기 표지 · 닫힌 상태로 옮기는 선택지 — 세우지 않음)은 조각의 「세우지 않은 것」과 E5의 「무엇을 옮기는가」 · 「못 무는 것」에 적었습니다(사용자 결정 2026-12-08).
- **M111-T02 `status`의 읽기 꼴 멈춤 갈래(`rf-146`)** — `skills/status/SKILL.md` 「기존 사이클 규칙」의 「트래커 미연결」 갈래 바로 뒤에 갈래를 더했습니다.
  - 조건: 판별이 트래커 어댑터로 끝났는데 `rd-cycle-latest` · `rd-cycle-doc`이 「사이클 이슈 본문의 읽기 꼴」로 멈췄다.
  - 출력: 고칠 자리 한 줄(빠진 구획이면 이슈 번호와 구획 제목, 머리 겹침이면 그 `M{N}`과 이슈 번호 전부)과 `다음: 계획을 바로잡은 뒤 /tide:status`. 아래 갈래로는 가지 않습니다.
  - `docs/conventions.md`의 「상태 확인 항목과 시작점 판단 (선언)」 절에 같은 갈래를 적었습니다.
  - `start-point-map:`의 키로 두지 않았습니다. 그 선언은 판정을 읽은 뒤의 갈래이고, 이 멈춤은 읽기에서 먼저 납니다.
  - `cycle`은 판별 문단에서 같은 멈춤을 사이클 중단으로 받습니다(`skills/cycle/SKILL.md` — Part W 블록 밖).
  - 「advisory 계획 규칙」 절의 position 목록에는 `fleet`이 이 갈래를 갖지 않는다고 적었습니다. `fleet`은 판별 없이 자식 레포를 로컬 문서로 읽습니다.
  - `docs/commands.md`에 사용자용 한 문장을 더했습니다.
- **M111-T03 `status`의 출력 형식(`rf-140`)** — `skills/status/SKILL.md`에 **출력 형식** 표 하나(8행 — 차례 · 줄 · 나오는 조건 · 없으면)를 두었습니다.
  - 열린 에픽 줄과 선별 전 외부 이슈 줄의 「없으면」 칸은 「줄이 없다」입니다.
  - 표 위 문장은 표에 없는 줄은 내지 않는다고 적습니다. 조건이 거짓임을 알리는 줄(「열린 에픽 없음」 등)도 그래서 나오지 않습니다.
  - 상태 표 **안의** 칸 값 「없음」은 이 금지에 들지 않습니다.
  - 예전 보고 형식 문장은 표의 `다음:` 행으로 대체했고, 겹치던 산문(유입 문장의 예 · `open-epic` 예외)은 표를 가리키게 했습니다.
- **M111-T04 변환의 빈자리 둘(`rf-147` · `rf-148`)**
  - `rf-148`:
    - `tracker-convert-results:`에 `cv-list-failed`를 더하고 정의 항목을 두었습니다. 짝 대조 ⑴의 라벨 목록 읽기가 0이 아닌 종료 코드를 내거나 목록으로 읽히지 않으면, 아무것도 쓰지 않고 멈춥니다.
    - 멈춤 다섯의 차례에서 맨 앞입니다.
    - 「변환」 소절에 고정 알림 문구가 있고, 스킬 5단계가 같은 이름을 듭니다.
    - 두 러너의 참조 구현은 예전에 실패한 목록을 빈 목록으로 읽어 모두 `cv-create`를 냈습니다. 지금은 `cv-list-failed`를 냅니다.
  - `rf-147`:
    - 「만들 것 없음」이어도 한 줄이 빠진 문서에는 그 한 줄을 씁니다. 같은 문장을 조각 「차례」와 스킬 6단계에 두었습니다.
    - 로컬 문서 편집이라 쓰기 승인을 묻지 않고, 「만들 것 없음」 알림이 그 문서들을 듭니다.
    - 참조 구현이 한 줄을 받을 문서를 계획에 내고, 픽스처 키 `expect-pointer:`가 기대를 적습니다(`X15`).
- **M111-T05 GitLab 변환**
  - GitLab 쓰기 표의 `wr-epic-create` · `wr-cycle-convert` 행을 채웠습니다. `curl --data-urlencode title@/description@`에 라벨 `tide:epic` · `tide:cycle`이고, 201 응답의 `iid`가 번호입니다.
  - 「변환」 소절 끝에 **변환의 읽기 표**(GitHub · GitLab 두 칸 · 짝 목록 · 한 줄의 이슈 · 매달림)를 세웠습니다.
    - GitLab 짝 목록은 `state=all` · `X-Next-Page` 쪽 넘김이고, 읽지 못한 것의 기준이 있습니다.
    - GitLab 매달림은 `/issues/{에픽 iid}/links`의 `relates_to`입니다(14.9 Free에는 sub-issue가 없습니다).
  - 「변환」 문장 안에 있던 `gh issue view …` 명령을 표로 옮겨, 소절과 스킬은 플랫폼 이름 없이 적힙니다.
  - 낡은 「아직 없다」 문장 다섯을 고쳤습니다. 여섯 스킬의 일반 멈춤 문장은 앞으로의 어댑터에도 서는 규칙이라 두었습니다.
  - `docs/commands.md`의 변환 절과 `docs/project-context.md`의 조각 행을 고쳤습니다.
- **M111-T06 가짜 어댑터의 GitLab 변환 · `rf-149`**
  - 픽스처 키 `adapter`가 응답 꼴도 고르게 했습니다. 단일 원본은 픽스처 `README.md`입니다.
  - 참조 구현이 GitLab 목록(상태 줄 · 헤더 · 빈 줄 · 배열 · `X-Next-Page` · `iid`)과 한 줄의 이슈 · 링크 응답(마지막 줄이 응답 코드)을 읽습니다. sh는 awk `listbody` · `viewtitle` · `linked`, ps1은 `FkListBody` · `FkViewTitle` · `FkLinked`입니다.
  - 합성 픽스처 여섯을 더했습니다: `c-gl-first` · `c-gl-full` · `c-gl-unpaired` · `c-gl-list-failed` · `c-list-failed` · `c-nothing-pointer`.
  - 새 케이스 `X31`(어댑터마다 `after` 짝이 있다)과 통제 `X32`를 두었고, Part X가 30에서 32가 됐습니다.
  - `rf-149`의 단독 되돌림(`X14` · `X16` · `X17` · `X18`)은 아래 되돌림 표에 있습니다. `X18`의 입력 교란이 단독으로 서지 않는 것은 세 요소를 갖춘 불가 주장으로 하니스 README Part X 절에 적었습니다.
- **M111-T07 `rf-142` · `rf-145`** — 메인이 했습니다.
  - `rf-142` 실측:
    - GitHub 시험 레포에서 `wr-cycle-create`와 같은 꼴로 만든 직후 목록을 거듭 읽었습니다.
    - 여덟 시도(#20~#27) 모두 첫 목록에 없었고, 시각을 잰 셋은 4.1~6.2초에 실렸습니다. 그동안 `rd-cycle-latest`가 직전 사이클을 냈습니다.
    - 라벨을 떼는 쪽도 같은 지연이었습니다(`docs/reports/M111-recordings/t07-*`).
  - 규칙: 조각의 읽기 꼴 문단 뒤에 「목록이 막 만든 이슈를 늦게 싣는다」를 두었습니다 — 같은 실행 안에서 앞 단계가 만든 사이클 이슈는 `wr-cycle-create`가 돌려준 번호로 직접 읽습니다. `cycle` 스킬에 같은 한 문장을 두었습니다.
  - 사람이 단계를 따로 부르는 경우는 경계로 적었습니다.
  - (리뷰에서 더함) 시험 레포의 흉내 이슈 #14는 닫거나 고치지 않고 `tide:cycle` 라벨을 단 채 두었습니다 — run1 첫 폴링의 「최신」이 그 이슈입니다. T02 갈래를 커맨드로 재지 않아 그 상태로는 쓰지 않았습니다.
  - `rf-145`: 경계를 유지하기로 정했고, 그 까닭을 조각 「번호」 아래 문단에 적었습니다. 회고는 태그마다 돌아 변환 전 로컬의 릴리즈된 사이클을 이미 후속 표에 옮겨 두고, 옮긴 미릴리즈 사이클의 `- retro-rows:`는 이슈 본문으로 갑니다.
  - `tracker-record-dirs:`에 `docs/reports/M111-recordings`를 더했습니다.
- **M111-T08 GitLab 실측** — M104~M106의 비공개 시험 프로젝트(GitLab 14.9.3 · 프로젝트 액세스 토큰 · Developer)에 원격을 둔 사본 레포에 로컬 계획 셋(에픽 `E2` · 사이클 `M8` · `M9`)을 두었습니다. 작업 트리의 변환 문면을 손으로 따라 불렀습니다 — 설치본에 GitLab 변환 행이 없습니다.
  - ⑴ 이력 상태: 짝 목록이 로컬에 없는 머리(`E1` · `M1`~`M7`)를 실어, 문면대로면 쓰기 전에 `cv-unpaired`로 멈춥니다.
  - ⑵ 빈 상태: 사용자 승인으로 옛 이슈 아홉의 tide 라벨을 뗐습니다.
  - ⑶ 첫 변환: 만들기 셋(201 · 제목이 로컬 제목 줄과 같음), 만들 때마다 한 줄, 매달기 둘(201 · `relates_to`)입니다.
  - ⑷ 다시 돌림: 만들 것 0 · 링크 둘이 이미 있습니다.
  - ⑸ 연결 뒤 읽기 꼴: `rd-cycle-latest`가 M9(#25)를 고르고 필수 구획 넷을 읽습니다. 응답 사본에서 구획 하나를 바꾸면 「구획 없음」, 머리를 하나 더 넣으면 「머리 겹침」으로 멈춥니다.
  - ⑹ 뒷정리(사용자 결정): 새 이슈 셋을 닫고 라벨을 뗐고, 옛 라벨 아홉을 되돌렸습니다.
  - GitLab 목록에는 지연이 보이지 않았습니다.
  - 기록과 정제는 `docs/reports/M111-recordings/README.md`가 듭니다. 남긴 식별자는 사용자가 확인했습니다.
- **M111-T09 하니스 문서 · 되돌림 · 생명주기** — `tests/discover/README.md`의 Part X 절과 `cases:` 1041은 T06이 반영했습니다. 되돌림은 아래 표이고, 생명주기 상태표는 `## 테스트 결과`에 있습니다. `tests/fleet`은 바뀌지 않았습니다(52/0).
- **M111-T10 E5 닫기**
  - E5에 「M111 결과」를 두었습니다. 사이클 배분 5의 「남은 몫」 문장을 닫고, 「못 무는 것」에 남은 몫 넷을 더했고, 「사용자 판단」에 2026-12-08의 결정 셋을 적었습니다.
  - 머리를 마지막 편집으로 `status: done`으로 바꿨습니다.
  - 하니스가 닫힌 에픽을 읽는 자리를 먼저 확인했습니다. Part M의 `epic_scan`은 `status: open`만 열린 에픽으로 세고(규칙 1 — 열린 에픽이 있으면 `epic:` 없는 마일스톤이 위반), E1~E4가 열려 있어 규칙이 그대로 섭니다. 등재 검사는 닫힌 에픽에도 걸리고, M111은 E5 블록에 있습니다.
  - `docs/project-context.md`의 에픽 행과 조각 행에 닫힘을 적었습니다.
  - 회고 표의 E5 관련 열린 행은 건드리지 않았습니다.

### E5 완료 신호 판정

| 신호 | 쪽 | 판정 | 근거 사이클 | 근거 기록 |
|---|---|---|---|---|
| 1 사이클이 트래커 항목으로만 존재 | GitHub | 충족 | M102 · M108 | `docs/reports/M102-recordings/` · `docs/reports/M108-recordings/` |
| 1 | GitLab | 충족 | M106 | `docs/reports/M106-recordings/` |
| 2 스킬 문면에 플랫폼 이름 없음 | — | 충족 | M98~M105 · M111 | 「변환」 소절의 마지막 GitHub 명령을 「변환의 읽기 표」로 옮겼다(M111 T05). M106의 `rf-135`는 문면을 넓힌 것이고 반례가 아니다 |
| 3 닿지 않는 레포는 전과 같다 · 알림 한 줄 | — | 충족 | M99 · M101 | E5 「M99 결과」 · 「M101 결과」 — 하니스가 알림 줄과 로컬 동작을 묻는다 |
| 4 변환 한 번 · 두 번째는 0 | GitHub | 충족 | M109 · M110 | `docs/reports/M109-recordings/` · `docs/reports/M110-recordings/` |
| 4 | GitLab | 충족 | M111 | `docs/reports/M111-recordings/t08-*` — 문면을 손으로 따랐다(스킬 커맨드가 아니다) |
| 5 연결된 레포의 `status`가 같은 다음 커맨드 | GitHub | 경계 | M102 · M108 · M109 · M111 | 나타난 상태에서 같았다. 읽기 꼴 멈춤 갈래는 M111에 규칙으로 섰고 커맨드로 재지 않았다. 연결된 「표지만 있고 태그 없음」은 재지 않았다 — E5 「못 무는 것」 |
| 5 | GitLab | 경계 | M106 · M111 | M106의 다섯 상태 · M111 T08 ⑸의 읽기 꼴. 남은 몫은 GitHub 쪽과 같다 |
| 6 하니스가 네트워크 없이 문다 | — | 충족 | M110 · M111 | Part X 32 — GitLab 변환 합성 픽스처 여섯(둘은 리뷰가 더함) · `X31` |
| 7 외부 이슈가 들어오고 닫힌다 | GitHub | 충족 | M102 · M108 | E5 「M102 결과」 · 「M108 결과」 |
| 7 | GitLab | 충족 | M106 | E5 「M106 결과」 |

「경계」로 남은 신호 5의 몫(모델 출력이 표와 규칙대로 나오는가 · 재지 않은 두 상태)은 E5 「못 무는 것」의 첫 항목에 들어 있습니다.

## 완료 기준 대조

| 기준 | 판정 | 근거 |
|---|---|---|
| 1 | 충족 | `skills/status/SKILL.md` 「기존 사이클 규칙」의 읽기 꼴 갈래와 `docs/conventions.md` 「상태 확인 항목과 시작점 판단 (선언)」 절의 같은 갈래가 둘 다 `다음: 계획을 바로잡은 뒤 /tide:status`를 냅니다. 대조 범위는 두 파일의 그 갈래 문장이고, 낱말 `rf-146`으로 찾았습니다(`skills/status/SKILL.md` 1건 · `docs/conventions.md` 2건 · `skills/cycle/SKILL.md` 1건). 뺀 히트 둘: `docs/conventions.md`의 「advisory 계획 규칙」 절 position 목록 1건(`fleet`에는 이 갈래가 없다는 문장이라 다음 커맨드를 내지 않는다)과 `cycle` 스킬의 중단 문장 1건(같은 멈춤을 다른 단계가 처리하는 문장)입니다. 기계는 묻지 않습니다. |
| 2 | 충족 | `skills/status/SKILL.md`의 **출력 형식** 표 8행 — 열린 에픽 줄 · 선별 전 외부 이슈 줄의 「없으면」 칸이 「줄이 없다」입니다. |
| 3 | 충족 | 조각 「변환」의 「차례」와 `skills/convert/SKILL.md` 6단계가 같은 문장 「「만들 것 없음」이어도 한 줄이 빠진 문서에는 그 한 줄을 쓴다」를 듭니다. 픽스처 `c-nothing-pointer`의 `expect-pointer: E1 M4`를 참조 구현이 내고(`X15` 초록), 규칙을 끈 교란 `pointer-off`가 `X15`만 붉힙니다. |
| 4 | 충족 | `c-list-failed`(GitHub · 종료 1) · `c-gl-list-failed`(GitLab · 401)에서 두 러너가 `cv-list-failed`로 멈추고 계획이 비었습니다(`X15`). 이름은 `tracker-convert-results:`에서 읽습니다(`X16` — 선언의 모든 결론이 한 번 이상 나온다). 멈춤을 끈 교란 `listfail-off`가 `X15` · `X16`을 붉힙니다. |
| 5 | 충족 | GitLab 쓰기 표의 두 행이 명령을 듭니다. 낡은 「아직 없다」 문장 다섯을 고쳤습니다. `grep -n "아직 없" docs/conventions-tracker.md`의 남은 히트는 「행이 비어 있는 쓰기 표」의 일반 규칙과 다른 항목의 것이고 변환 행을 가리키지 않습니다. |
| 6 | 충족 | GitLab 픽스처 넷(`c-gl-first` 첫 변환 · `c-gl-full` 다시 돌림 0 · `c-gl-unpaired` 전제 검사 멈춤 · `c-gl-list-failed` — 리뷰가 직접 읽기 · 매달림의 부정 방향 `c-gl-pointer-bad` · `c-gl-attach-missing`을 더했다)을 두 러너가 기대대로 판정합니다(`X15`). `c-gl-first`의 `after: c-gl-full`로 GitLab 짝이 서고 `X17` · `X31`이 초록입니다. 네 환경의 총계는 아래 마지막 측정과 `cases:` 1041이 같습니다(sh 축 전수는 CI). |
| 7 | 충족 | 아래 되돌림 표 — ⑴ `listfail-off` · ⑵ `gl-as-gh` · ⑶ `pointer-off` · ⑷ `x14b-d-forced`(`X14`만) · `x16-dup-head-gone`(`X16`만) · `x17-after-swap`(`X17`만) · `x18-code-pair-count`(`X18`만). `X18`의 입력 교란이 단독이 아닌 것은 README Part X 절의 세 요소 불가 주장입니다. |
| 8 | 충족 | `rf-142` — 조각의 「목록이 막 만든 이슈를 늦게 싣는다」(규칙과 경계) · `cycle` 스킬 한 문장. 실측은 `t07-lag-run1.txt`(다섯 시도 · 다섯 모두 첫 목록에 없음) · `t07-lag-run2.txt`(세 시도 · 지연 4.1~6.2초)입니다. `rf-145` — 조각 「번호」 아래 문단(경계 유지와 근거) · E5 「M111 결과」. |
| 9 | 부분 | (리뷰에서 「충족」을 「부분」으로 고침) 남은 조각: 연결 뒤 `status`는 스킬을 커맨드로 돌린 기록이 아니다 — 읽기 꼴을 응답에 손으로 적용한 기록뿐이고, T03의 「연결 뒤 `status`의 출력 대조」도 하지 않았다(E5 신호 5 「경계」와 같은 몫). 나머지는 충족: `docs/reports/M111-recordings/`에 첫 변환(`t08-s3-*`) · 다시 돌림 0(`t08-s4-*`) · 연결 뒤 읽기 꼴(`t08-sequence.txt`의 s5)이 있습니다. 정제 표: 토큰 꼴 0 → 0 · 계정 이름 180 → 0 · 시험 프로젝트 경로 68 → 0 · 프로젝트 숫자 ID 82 → 0(리뷰가 `_links` 경로의 64건을 더 정제했다 · 양성 통제 각각 있음 · 다른 도구로 다시 훑어 0). 연결 뒤 `status`는 스킬을 커맨드로 돌린 것이 아니라 읽기 꼴을 응답에 적용한 것입니다 — README에 적었습니다. |
| 10 | 충족 | 위 「E5 완료 신호 판정」 표 · `docs/epics/E5.md` 머리 `status: done` · 「못 무는 것」의 첫 항목(신호 5의 몫) · 처분 둘은 조각 「세우지 않은 것」과 E5 「못 무는 것」에 있습니다. |

## 변경 파일 요약

| 구분 | 파일 |
|---|---|
| 추가 | `docs/reports/M111-impl.md` · `docs/reports/M111-recordings/README.md` · `docs/reports/M111-recordings/t07-lag-run1.txt` · `docs/reports/M111-recordings/t07-lag-run2.txt` · `docs/reports/M111-recordings/t07-lag-cleanup.txt` · `docs/reports/M111-recordings/t08-sequence.txt` · `docs/reports/M111-recordings/t08-s1-history-cycle.json` · `docs/reports/M111-recordings/t08-s1-history-epic.json` · `docs/reports/M111-recordings/t08-s3-create-E2.json` · `docs/reports/M111-recordings/t08-s3-create-M8.json` · `docs/reports/M111-recordings/t08-s3-attach-M8.json` · `docs/reports/M111-recordings/t08-s4-rerun-cycle.json` · `docs/reports/M111-recordings/t08-s4-rerun-epic.json` · `docs/reports/M111-recordings/t08-s4-rerun-links-23.json` · `tests/discover/fixtures/tracker/c-gl-first.txt` · `tests/discover/fixtures/tracker/c-gl-full.txt` · `tests/discover/fixtures/tracker/c-gl-unpaired.txt` · `tests/discover/fixtures/tracker/c-gl-list-failed.txt` · `tests/discover/fixtures/tracker/c-list-failed.txt` · `tests/discover/fixtures/tracker/c-nothing-pointer.txt` |
| 수정 | `docs/commands.md` · `docs/conventions.md` · `docs/conventions-tracker.md` · `docs/epics/E5.md` · `docs/project-context.md` · `skills/convert/SKILL.md` · `skills/cycle/SKILL.md` · `skills/status/SKILL.md` · `tests/discover/README.md` · `tests/discover/run.sh` · `tests/discover/run.ps1` · `tests/discover/fixtures/tracker/README.md` · `tests/discover/fixtures/tracker/c-attach-missing.txt` · `tests/discover/fixtures/tracker/c-connected-beyond.txt` · `tests/discover/fixtures/tracker/c-first.txt` · `tests/discover/fixtures/tracker/c-full.txt` · `tests/discover/fixtures/tracker/c-interrupted.txt` · `tests/discover/fixtures/tracker/c-pointer-lag.txt` · `tests/discover/fixtures/tracker/c-title-same.txt` |
| 삭제 | 없음 |

`docs/milestones/M111.md`와 `docs/epics/E5.md`의 「속한 마일스톤」 한 줄은 직전 milestone 단계의 미커밋 산출물이라 git 기준으로는 신규 · 수정입니다.

## 테스트 결과

| 축 | 값의 출처 | 값 |
|---|---|---|
| 로컬에서 잰 값 | `axis-valued-locally` (pwsh 7.7.0 · Windows PowerShell 5.1 전수 · Git Bash `bash`의 Part X) | 아래 「마지막 측정」 |
| 판정을 CI에 넘긴 축 | `axis-judged-by-ci` (`sh` 축 전수 — `dash` · `bash`) | 릴리즈 단계에서 PR CI `posix` 레그로 확인 |

**마지막 측정**(이 보고서를 쓴 뒤의 작업 트리, 2026-12-08):

| 실행 환경 | 명령 | 결과 |
|---|---|---|
| pwsh 7.7.0 | `pwsh -NoProfile -File tests/discover/run.ps1` (전수) | PASS=1041 FAIL=0 (11:44:46 → 11:46:59) |
| Windows PowerShell 5.1 | `powershell.exe -NoProfile -File tests/discover/run.ps1` (전수) | PASS=1041 FAIL=0 (5.1.26100.9818 · 11:46:59 → 11:49:58) |
| Git Bash `bash` | `bash tests/discover/run.sh X < /dev/null` (작업 트리) | Part X PASS=32 FAIL=0 (11:49:58 → 11:50:38) |
| pwsh 7.7.0 | `pwsh -NoProfile -File tests/discover/run.ps1 X` · `pwsh -NoProfile -File tests/fleet/run.ps1` | Part X PASS=32 FAIL=0 · fleet PASS=52 FAIL=0 (11:50:38 → 11:51:00) |

실제 실행 확인(`measure-not-cached`) — 하니스는 캐시가 없는 스크립트이고, 매 실행 결과 줄의 총계와 시작 · 끝 시각을 보고 그 실행이 이 트리에서 돈 것을 확인했습니다. 보고서를 쓰기 전 같은 작업 중 pwsh 전수는 PASS=1040 FAIL=1이었습니다(`U6` — impl 보고서 없음). 총계 1041은 `cases:` 선언과 같습니다(`F1`).

**구현 중 발견 · 수정한 것**
- **되돌림 백업의 낡음** — T06 서브에이전트의 백업은 그 에이전트가 끝나기 전의 트리였습니다. 되돌림을 다시 재기 전에 현재 트리로 백업을 새로 떴고, 행마다 복원 뒤 md5 합이 그 값과 같았습니다.
- **T08 본문 꼴** — 첫 만들기 스크립트가 태스크 줄을 체크리스트로 바꾸지 않아, 같은 실행에서 쓰기 꼴대로 고쳐 썼습니다(`docs/reports/M111-recordings/README.md` 「판단한 자리」).

**생명주기 상태표**(`lifecycle-state-table`) — 바뀌거나 새로 선 판정은 Part X의 `X15` · `X16`(결론 `cv-list-failed` · 키 `expect-pointer:` · GitLab 응답 꼴)과 `X31` · `X32`입니다. 읽는 입력은 M110과 같은 다섯입니다(조각 · 픽스처 디렉터리와 README · `origin:`의 보관 기록 · `skills/convert/SKILL.md` · 하니스 실행 경로). 전이 표에서 이 입력을 바꾸는 전이는 `tr-part-select` 하나라서, 나머지 상태는 입력 항등입니다(마일스톤 문서 · 보고서 · 버전 파일 · `CHANGELOG.md` · 회고 · 표지 · 에픽 등재 · `.tide/`는 Part X 입력이 아닙니다). 이번 사이클이 E5를 `done`으로 바꾼 것도 Part X 입력이 아닙니다 — Part M의 입력이고, Part M은 판정을 바꾸지 않았습니다.

| 상태 | 사본에서 만든 방법 | 기대 | 실제 (sh Part X · ps1 Part X) |
|---|---|---|---|
| ⑴ 사이클 중 — `tr-draft` `tr-impl` | 작업 트리 그대로 | 초록 | 전수의 Part X 초록(pwsh · 5.1 전수 1041/0) · sh Part X 32/0 |
| ⑵ 리뷰 뒤 릴리즈 전 — ⑴ + `tr-review` | 해당 없음(입력 항등 — 리뷰 보고서는 Part X 입력이 아니다) | 초록 | ⑴의 값 |
| ⑶ 릴리즈 커밋 — ⑵ + `tr-release-commit` | 해당 없음(입력 항등 — 버전 파일 · 표지는 Part X 입력이 아니다) | 초록 | ⑴의 값 |
| ⑷ 태그 뒤 후처리 전 — ⑶ + `tr-tag` | 해당 없음(트리가 ⑶과 같다 — 하니스는 git을 읽지 않는다) | 초록 | ⑴의 값 |
| ⑸ 태그 뒤 후처리 후 — ⑷ + `tr-retro` | 해당 없음(입력 항등 — 회고 문서는 Part X 입력이 아니다) | 초록 | ⑴의 값 |
| ⑹ ⑵에서 다음 마일스톤 초안 — ⑵ + `tr-draft` | 해당 없음(입력 항등 — 마일스톤 문서는 Part X 입력이 아니다) | 초록 | ⑴의 값 |
| ⑺ ⑶에서 다음 마일스톤 초안 — ⑶ + `tr-draft` | 해당 없음(같은 사유) | 초록 | ⑴의 값 |
| ⑻ ⑷에서 다음 마일스톤 초안 — ⑷ + `tr-retro-skip` + `tr-draft` | 해당 없음(같은 사유) | 초록 | ⑴의 값 |
| ⑼ debug 릴리즈 커밋 | 해당 없음(입력 항등 — debug 보고서 · 버전 파일 · CHANGELOG는 Part X 입력이 아니다) | 초록 | ⑴의 값 |
| ⑽ 후처리를 건너뛴 뒤 debug 릴리즈 커밋 | 해당 없음(같은 사유) | 초록 | ⑴의 값 |
| ⑾ 강행 릴리즈 커밋 — ⑴ + `tr-forced` | 해당 없음(입력 항등) | 초록 | ⑴의 값 |
| ⑿ 파트 선택 실행 — `tr-part-select` | 같은 트리에서 `run.sh X` · `run.ps1 X` 부분 실행과 전수 실행을 견줌 | 초록 · 같은 32 | 부분 sh 32/0 · ps1 32/0, 전수에서도 Part X 32 모두 초록 |
| ⒀ ⑴·⑵에서 debug 릴리즈 태그 뒤 후처리 후 | 해당 없음(입력 항등) | 초록 | ⑴의 값 |
| ⒁ ⑹에서 debug 릴리즈 태그 뒤 후처리 후 | 해당 없음(입력 항등) | 초록 | ⑴의 값 |
| ⒂ ⑹에서 직전 마일스톤만 강행 릴리즈 | 해당 없음(입력 항등) | 초록 | ⑴의 값 |
| ⒃ ⑹에서 다음 사이클까지 마친 뒤 함께 릴리즈 | 해당 없음(입력 항등) | 초록 | ⑴의 값 |
| ⒄ 다음 마일스톤 impl 뒤 직전 강행 릴리즈 | 해당 없음(입력 항등) | 초록 | ⑴의 값 |
| ⒅ 대상 레포에서 새 규칙이 처음 도는 릴리즈 — ⑵ + `tr-downstream` + `tr-release-commit` | 문면 — 대상 레포에는 `tests/discover`가 없어 이 판정이 돌지 않습니다. 대상 레포가 받는 것은 스킬 문면(`status`의 갈래와 출력 형식 · `convert`의 목록 실패 멈춤과 한 줄 규칙)이고, 이 저장소의 값을 묻는 선언은 더하지 않았습니다 | 해당 없음 | 해당 없음 |
| ⒆ 진행 중인 사이클에 debug 세션이 열린 채 | 해당 없음(입력 항등 — `.tide/debug-session`은 Part X 입력이 아니다) | 초록 | ⑴의 값 |
| ⒇ 리뷰 판정 `불가`인 채 재작업 전 | 해당 없음(입력 항등) | 초록 | ⑴의 값 |
| `st-fail-then-draft` | 해당 없음(입력 항등) | 초록 | ⑴의 값 |

## 되돌림 실측

기준선은 Part X 32/0(sh · ps1 모두)입니다. 행마다 `run.sh` · `run.ps1` · 픽스처 디렉터리의 원본을 경로째 백업하고, 교란을 넣은 뒤 `run.sh X`와 `run.ps1 X`(pwsh 7)를 돌렸습니다. 끝나면 백업으로 되돌리고 세 대상의 md5 합을 대조했습니다(행마다 같은 값). 드라이버는 scratchpad의 `mutate.py` · `mutrun.sh`이고 저장소에 두지 않았습니다.

<!-- reversal-table:start -->
<!-- reversal-table-main: X14 X15 X16 X17 X18 -->

| 행 이름 | 깬 것 | 축 | 붉은 케이스 | 결과 |
|---|---|---|---|---|
| x14b-d-forced | 픽스처 `d-forced`와 그 README 행을 지움 | broken | X14 | sh 31/1 · ps1 31/1 |
| x14-d-unset | 픽스처 `d-unset`과 그 README 행을 지움 | broken | X14;X26 | sh 30/2 · ps1 30/2 |
| x16-dup-head-gone | 픽스처 `c-dup-head`와 그 README 행을 지움 | broken | X16 | sh 31/1 · ps1 31/1 |
| x17-after-swap | `c-interrupted`의 `after: c-full`을 `after: c-first`로 | broken | X17 | sh 31/1 · ps1 31/1 |
| x18-input-all-after | 모든 픽스처의 `after:`를 `-`로 | broken | X18;X23;X31;X32 | sh 28/4 · ps1 28/4 |
| x18-code-pair-count | 짝 셈에서 `after` 수 더하기를 뺌(두 러너) | broken | X18 | sh 31/1 · ps1 31/1 |
| listfail-off | 참조 구현의 목록 실패 멈춤을 끔(두 러너) | broken | X15;X16 | sh 30/2 · ps1 30/2 |
| pointer-off | 「만들 것 없음」일 때 한 줄을 받을 문서를 비움(두 러너) | broken | X15 | sh 31/1 · ps1 31/1 |
| x31-input | `c-gl-first`의 `after:`를 `-`로(GitLab 짝을 없앰) | broken | X31;X32 | sh 30/2 · ps1 30/2 |
| x32-noclear | 통제 `X32`의 `after` 지우기를 끔(두 러너) | broken | X32 | sh 31/1 · ps1 31/1 |
| gl-as-gh | GitLab 목록을 GitHub 꼴로 읽음(헤더를 벗기지 않고 번호를 `number`로 — 두 러너) | adversarial | X15 | sh 31/1 · ps1 31/1 |

<!-- reversal-table:end -->

- **`adversarial` 행이 하나인 까닭** — 이번 사이클의 새 읽기는 GitLab 응답 꼴 하나이고, 그럴듯한 오구현은 「이미 있는 GitHub 꼴로 읽는다」입니다. 목록 실패 · 한 줄 규칙은 끄는 교란이 곧 그 규칙의 부재라 `broken`으로 적었습니다.
- **`X31`은 목록 줄에 없습니다** — 추출 positive-control입니다. 입력 교란(`x31-input`)은 `X32`와 함께 붉습니다. 불가 주장은 세 요소로 적습니다.
  - ⑴ 해 본 것: GitLab 짝을 없애는 입력 교란에서 `X31` · `X32`가 함께 붉었습니다.
  - ⑵ 왜: `X32`는 실제 트리의 「짝 없는 어댑터 수」와 사본의 수의 차를 묻습니다. 실제 트리에서 마지막 어댑터의 짝이 이미 없으면 사본과의 차가 0이 됩니다.
  - ⑶ 덮는 자리: `X32` 자신은 `x32-noclear`가 단독으로 붉힙니다. (리뷰에서 고침) GitLab 짝의 존재를 `X17`이 묻지는 않습니다 — `x31-input`에서 `X17`은 초록이었습니다. 또 `X31`은 짝의 `after`가 같은 어댑터의 픽스처를 가리키는지 묻지 않습니다(경계 — `c-gl-first`의 `after`를 GitHub 픽스처로 바꾸면 만듦 키가 같아 초록일 수 있다).
- **`X18`의 입력 교란** — 단독이 서지 않는 불가 주장은 `tests/discover/README.md` Part X 절에 있습니다. 단독 행은 코드 교란 `x18-code-pair-count`입니다.
- **`status` 갈래 · 출력 형식(T02 · T03)은 행이 없습니다** — 기계 판정이 없는 문면입니다. 갈래를 더한 뒤 그 스킬을 읽는 Part W(`W121` · `W131` · `W170`~`W175`)와 Part N의 `status-items:` 언급 수가 초록인 것만 확인했습니다.

## 미해결·후속 메모

1. **매달림 읽기 실패의 규칙과 참조 구현이 다르다.** 「변환의 읽기 표」 GitLab 칸은 200이 아니면 알리고 멈춘다고 적습니다. 참조 구현은 그 경우를 「매달리지 않음」으로 셉니다. GitHub 칸에는 이 경우의 규칙이 없습니다. 조각과 README의 「묻지 않는 것」에 경계로 적었고 고치지 않았습니다.
2. **읽기 꼴 멈춤 밖의 읽기 멈춤** — GitLab 어댑터의 「응답이 200이 아니면 알리고 멈춘다」도 판별 뒤의 읽기 멈춤입니다. `status`의 새 갈래는 읽기 꼴 멈춤만 받습니다. 넓힐지는 다음 사이클이 판단합니다.
3. **`status`의 새 갈래와 출력 형식은 커맨드로 재지 않았다** — 설치본(2.71.0)에 없는 문면이라 릴리즈 뒤 연결된 레포에서 처음 돕니다. E5 「못 무는 것」의 첫 항목입니다.
4. **GitLab 픽스처는 합성이다** — 실제 응답의 객체를 평평한 배열로 적었습니다. 이번 T08의 정제 응답(`t08-s4-*`)을 다음에 픽스처의 원본으로 옮길 수 있습니다.
5. **E5가 닫혔다** — 다음 차례는 E5 「사용자 판단」의 ③(유입만 트래커에 연결하는 사이클)입니다. 회고 표의 E5 관련 열린 행(`rf-139` · `rf-141`)은 회고가 다룹니다.

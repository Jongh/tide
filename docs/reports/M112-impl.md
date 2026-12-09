# M112 완료보고서 (impl)

## 개요

M112의 아홉 태스크를 메인이 순차로 구현했습니다. 계약(T01~T04)과 참조 구현(T05 · T06)과 하니스 문서(T08)가 같은 파일 셋(`docs/conventions-tracker.md` · `tests/discover/run.sh` · `run.ps1`)을 함께 고쳐서 병렬 디스패치를 하지 않았습니다(파일 충돌 안전장치의 겹침 폴백).

연결 설정 `local github`처럼 `local` 뒤에 트래커를 적는 「유입만 연결」 꼴을 세웠습니다. 계획은 로컬 문서에 두고 외부 이슈 후보만 그 트래커에서 받습니다. 이 저장소의 `.tide/tracker`를 그 꼴로 바꿨습니다. `#72`는 사용자 승인 뒤 사유 댓글과 함께 닫았습니다(기준 11).

재작업 라운드 1(2026-12-08)은 리뷰 라운드 0의 판정 `불가`(`docs/reports/M112-review.md`)에서 돌려받은 일곱 항목을 처리했습니다. 차단 1은 `tracker-intake-items:`의 둘째 이름부터 아무 검사도 받지 않은 것입니다. Part X에 본 검사 `X48` · `X49`와 통제 `X50` · `X51`을 세웠고, 조각과 이 보고서의 주장을 사실에 맞게 좁혔습니다. 권장 다섯과 사소 하나도 처리했습니다 — 판별 쪽 되돌림과 갈래 · 통제 표, T01 조사 표, 다음 차례, `i-absorb-filter`의 원천을 M101 녹화로 바꾼 것, `release`의 `Closes` 문장, 기준 6 표입니다.

재작업 라운드 2(2026-12-09)는 리뷰 라운드 1의 판정 `불가`에서 돌려받은 두 항목을 처리했습니다.
- 차단 1은 `tracker-intake-items:`에서 `rd-intake-backlog`를 지워도 하니스가 초록이었던 것입니다. 하니스 README는 그런데도 「나머지 이름은 이 둘이 묻는다」고 적었습니다. 본 검사 `X52`(읽기 빠짐 · 유입 밖 항목의 섞임)와 통제 `X53` · `X54`를 세우고, README와 조각의 문장을 세 검사의 실제 범위로 고쳤습니다.
- 권장 2는 남는 낱말 거절 셋 가운데 둘에 픽스처가 없었던 것입니다. 픽스처 셋(`d-gl-extra` · `d-mixed-gh-extra` · `d-mixed-gl-extra`)을 더하고, 갈래마다 단독 되돌림을 쟀습니다.

재작업 라운드(rework): 2

## 태스크별 수행 내용

- **M112-T01 섞인 연결 꼴의 계약** — `docs/conventions-tracker.md`를 고쳤습니다.
  - 머리 소개와 「스킬이 소비하는 것」에 「유입만 연결」을 더했습니다.
  - `td-explicit`의 정의와 판별 절차 표 행: 첫 낱말이 `local`이고 둘째 낱말이 있으면 그것이 유입 어댑터입니다(`gitlab`이면 셋째 낱말이 기준 URL). 둘째 낱말이 `local`이거나 어댑터 이름이 아니거나 낱말이 남으면 `tl-unsupported`입니다. `github` 뒤의 둘째 낱말, `gitlab` 뒤의 셋째 낱말도 `tl-unsupported`로 적었습니다(예전에는 문면이 정하지 않았습니다).
  - 새 소절 `### 유입만 연결`을 두었습니다. 설정 · 판별 · 항목마다의 어댑터 · 흡수 구획의 자리 · 후보에서 빼기 · 닫힘 줄 · 보류 · 읽기 실패를 적습니다.
  - 이름 선언 둘을 새로 두었습니다. `tracker-intake-items:`(유입 다섯 항목 — 기준 2)는 이름 목록만 둡니다(정의 항목이 없다 — 항목의 뜻은 읽기 · 쓰기 항목의 정의가 이미 든다). `tracker-intake-alerts:`(`ia-unreached` · `ia-list-failed`)는 정의 항목과 고정 문구가 있습니다. (재작업 1에서 고침 — 라운드 0은 「둘 다 정의 항목이 있다」고 잘못 적었다)
  - 조사(유입 항목을 부르는 스킬) — 패턴 `rd-intake|wr-intake|ti-` · 대상 `skills/*/SKILL.md` 열세 파일 · 루트 저장소 · 대조 항목 「그 스킬이 유입 읽기 · 쓰기 항목을 부르는가」로 찾았습니다(재작업 1에서 표로 옮김). 결론: 부르는 스킬은 `milestone` · `status` 둘이고, `cycle`은 이어 돌린 `milestone` 단계로만 닿습니다.

    | 스킬 | 유입 항목 | 범위에 넣었는가 |
    |---|---|---|
    | `milestone` | `rd-intake-open` · `rd-intake-backlog` · `wr-intake-absorb` · `wr-intake-defer` · `wr-intake-close` · `tracker-intake-verdicts:` | 넣음(T02 · T03) |
    | `status` | `rd-intake-open`(후보 수 한 줄) | 넣음(T03) |
    | `cycle` | 직접 부르지 않음 — 이어 돌린 `milestone` 단계가 후보를 보이기만 한다(조각 「유입 선별」) | 해당 없음 |
    | `convert` · `impl` · `review` · `release` · `retro` · `debug` · `kickoff` · `fleet` · `fleet-cycle` · `fleet-verify` | 히트 0 | 해당 없음 |
- **M112-T02 로컬 마일스톤 문서의 흡수 구획과 닫힘**
  - 흡수 구획: 섞인 꼴에서는 로컬 마일스톤 문서 끝에 `## 흡수한 이슈`를 둡니다.
  - 후보에서 빼기: 릴리즈 표지가 없는 로컬 문서의 구획 번호만 뺍니다. 표지가 있는 문서의 구획은 빼지 않습니다 — 릴리즈했는데 열린 이슈는 다시 볼 후보입니다.
  - 닫힘 줄: 로컬 쓰기 표의 `wr-cycle-close` 행에 예외를 달았습니다. 이번 버전의 표지를 가진 문서의 구획 번호마다 `Closes #{번호}` 한 줄이고, 닫을 사이클 이슈가 없어 `pr` 모드 마무리 확인은 하지 않습니다.
  - 보류는 라벨만 붙입니다(매달 에픽 이슈가 없습니다).
  - 스킬: `release`에 같은 문장을, `milestone`에 섞인 꼴 문단을 더했습니다.
- **M112-T03 판별 뒤 읽기 실패의 갈래(`rf-151`)**
  - GitHub 읽기 표 아래에 「명령이 실패해도 「없음」으로 넘기지 않는다」를 두었습니다. GitLab 쪽은 이미 있던 「응답이 200이 아니면」입니다. 두 자리 모두 유입 두 행의 예외를 적었습니다 — 멈추지 않고 `ia-list-failed`를 내고 계속합니다.
  - 「판별 뒤 읽기 멈춤」 문단과 두 부류의 표(계획의 꼴 → `계획을 바로잡은 뒤 /tide:status` · 응답 실패 → `연결을 바로잡은 뒤 /tide:status`)를 두었습니다.
  - 표에 들지 않는 것은 쓰기 멈춤 · 변환만 쓰는 읽기 · 유입 읽기이고, 그 까닭을 적었습니다.
  - 응답 실패 갈래를 같은 편집에서 셋에 더했습니다: `skills/status/SKILL.md` 「기존 사이클 규칙」, `docs/conventions.md`의 두 재서술 자리(시작점 판단 절 · advisory position 목록), `skills/cycle/SKILL.md`의 중단 문장.
- **M112-T04 변환의 매달림 읽기 실패(`rf-150`)**
  - 「매달림을 읽지 못하면 멈춘다」 문단과 고정 알림을 두었습니다.
  - 「변환의 읽기 표」의 매달림 행에 어댑터마다 실패 기준을 적었습니다. GitHub은 종료 코드가 0이 아닐 때입니다. GitLab은 종료 코드나 응답 코드가 200이 아닐 때입니다.
  - `tracker-convert-results:`에 `cv-attach-failed`를 더하고 정의 항목을 두었습니다. 멈춤 다섯은 여섯이 됐습니다.
  - `skills/convert/SKILL.md` 5단계와 `docs/commands.md`에 같은 멈춤을 적었습니다.
  - 참조 구현의 `linked()` · `FkLinked`는 1 · 0 · -1을 돌려줍니다. -1이면 변환이 `cv-attach-failed {키}`로 멈춥니다.
- **M112-T05 가짜 어댑터의 섞인 꼴**
  - 판별: `FK_AWK`의 `detect()` · `FkDetect`에서 `td-remote` · `td-reach`를 `probe()` · `FkProbe`로 떼었습니다. 판별 결론에 넷째 칸(유입 어댑터의 결론)을 더했습니다.
  - 유입: 픽스처 종류 `kind: intake`와 `intake()` · `FkIntake`를 더했습니다. 후보 목록 호출 이름은 `tracker-intake-items:`의 첫 이름, 실패 알림은 `tracker-intake-alerts:`의 둘째 이름, 거를 라벨은 `tracker-labels:`의 이름에서 읽습니다. 러너에 이름 목록은 없습니다.
  - 픽스처: 판별 일곱(섞인 꼴 넷 · 교란 셋)과 유입 넷을 더했습니다. 재작업 1에서 `i-absorb-filter`의 원천을 M101 녹화 `intake-10-open-list-after.json`(열린 이슈 열셋 — `#11`은 `bug` 뒤 둘째 라벨이 `tide:backlog`)으로 바꿨습니다. 로컬 문서 조각은 합성입니다(녹화 레포에는 릴리즈 표지가 붙은 로컬 문서가 없다).
  - 케이스: `X33`~`X47`(라운드 0) · `X48`~`X51`(재작업 1 — 유입 항목 선언의 이름 하나하나) · `X52`~`X54`(재작업 2 — 유입 항목 선언의 범위).
  - 재작업 2의 `X52`는 기준 집합을 선언에서 파생합니다. 읽기 쪽은 `tracker-read-items:` 가운데 머리가 `rd-intake-`인 이름이고, 쓰기 쪽은 `tracker-write-ranges:`의 범위가 `intake`인 쓰기입니다.
    - 세는 것은 둘입니다. 하나는 그 읽기 가운데 `tracker-intake-items:`에 없는 것의 수이고, 다른 하나는 `tracker-intake-items:`의 이름 가운데 선언된 읽기 · 쓰기 항목이면서 기준 집합 밖인 것의 수입니다.
    - 선언되지 않은 이름은 `X48`이 맡고, 쓰기 쪽 빠짐은 `X49`가 맡습니다. 셋이 맡는 실패의 종류는 서로 겹치지 않아 단독 되돌림이 각각 섭니다. 다만 편집 하나가 두 종류를 함께 낼 수 있습니다 — 이름 오타는 선언 밖 이름을 더하면서 원래 이름을 지웁니다(되돌림 `x48-in`).
    - 읽기 항목에는 범위 선언이 없어 이름의 머리로 고릅니다. 그래서 그 머리를 갖지 않은 새 유입 읽기는 묻히지 않습니다 — 하니스 README Part X 「묻지 않는 것」 ⑼과 조각 「항목마다의 어댑터」에 적었습니다.
  - 재작업 2의 남는 낱말 픽스처 셋은 합성입니다(녹화가 이 설정 꼴을 만든 적이 없습니다). 기대는 모두 `local` · `td-explicit td-local` · `tl-unsupported` · 유입 `-`입니다.
  - **판정 갈래 · 그 갈래를 지우면 붉는 통제**(재작업 1 — 마일스톤이 요구한 표). 되돌림은 아래 「되돌림 실측」의 행 이름이고, 두 러너 모두 같은 결과입니다.

    | 판정 갈래 | 지우는 교란 | 붉는 케이스 |
    |---|---|---|
    | 섞인 꼴 인식(`local` 뒤 둘째 낱말) | `mixed-off` — 둘째 낱말을 보지 않고 늘 `tl-forced` | `X12` |
    | 유입 어댑터의 판별(`probe` 호출 결과) | `probe-off` — 판별 결과와 관계없이 유입 = 둘째 낱말 | `X12` |
    | 유입 낱말 거절(`local` · 어댑터 밖 이름) | `word-off` | `X12` |
    | 남는 낱말 거절 — `github` 뒤 둘째(픽스처 `d-extra-word`) | `extra-gh-off`(재작업 2) | `X12` |
    | 남는 낱말 거절 — `gitlab` 뒤 셋째(픽스처 `d-gl-extra` · 재작업 2) | `extra-gl-off`(재작업 2) | `X12` |
    | 남는 낱말 거절 — `local {유입}` 뒤 남는 낱말(픽스처 `d-mixed-gh-extra` · `d-mixed-gl-extra` · 재작업 2) | `extra-mixed-off`(섞인 꼴 한도 전체) · `extra-mixed-gl-off`(유입 `gitlab`의 한도만) | `X12` |
    | 미릴리즈 조건(후보에서 빼기) | `x42-rel` · 통제 `X44` | `X42`(+ 통제) |
    | 흡수 구획 읽기 | `x42-abs` · 통제 `X45` | `X42`(+ 통제) |
    | tide 라벨 거르기 | `x42-lbl` · `lbl-first`(첫 라벨만) · 통제 `X47` | `X42`(+ 통제) |
    | 매달림 읽기 실패 멈춤 | `x15-gh` · `x15-gl` | `X15` |
    | 유입 항목 이름의 소속(선언된 항목인가) | `x48-add` · 통제 `X50` | `X48` |
    | 유입 쓰기의 빠짐 | `x49-in` · 통제 `X51` | `X49` |
    | 유입 읽기의 빠짐(재작업 2) | `x52-drop` · 통제 `X53` | `X52` |
    | 유입 밖 항목의 섞임(재작업 2) | `x52-add` · 통제 `X54` | `X52` |
  - 픽스처 키 `local-absorb` · `expect-intake`를 픽스처 README에 적었습니다.
- **M112-T06 GitLab 변환 픽스처를 녹화로(`rf-153`)**
  - `c-gl-first`와 `c-gl-unpaired`를 M111 T08 녹화로 다시 만들었습니다(원천 `t08-sequence.txt` · `t08-s1-history-cycle.json`). 다시 돌림 짝 `c-gl-rerun`(원천 `t08-s4-rerun-cycle.json`)을 새로 두었습니다.
  - 합성으로 남긴 다섯과 그 까닭은 픽스처 README 「GitLab 합성으로 남긴 까닭」에 적었습니다.
- **M112-T07 이 저장소에 적용하고 실측**
  - `.tide/tracker`를 `local`에서 `local github`로 바꿨습니다. 원래 줄 끝(LF)을 지켰습니다.
  - 하니스는 이 파일을 읽지 않습니다. `tests/discover/run.sh` · `run.ps1`에서 `.tide/tracker`와 `'tracker'`를 grep해 0건이었습니다.
  - 후보 목록을 GitHub 표의 명령으로 손으로 불러 기록했습니다(`docs/reports/M112-recordings/` · README가 「스킬을 돌린 것이 아니다」를 적습니다).
  - `tracker-record-dirs:`에 그 디렉터리를 더했습니다.
  - 이 보고서를 쓰기 전에 같은 명령을 다시 불러 같은 아홉을 받았습니다.
  - `#72`는 사용자 승인 뒤 사유 댓글과 함께 닫았습니다(기준 11 — 이 단계 끝에 닫았습니다).
- **M112-T08 하니스 문서 · 되돌림 · 생명주기 상태표**
  - `tests/discover/README.md` Part X 절에 다음을 적었습니다: 상태 목록, `td-explicit` 칸, 유입 대응, 멈춤 여섯, 검증 목록, 「묻지 않는 것」 ⑻ 갱신과 ⑼ 신설.
  - `cases:` 한 줄을 고쳤습니다(아래 「테스트 결과」).
- **M112-T09 재서술 자리와 다음 차례** — 재서술 자리는 아래 기준 12의 목록입니다. 다음 차례는 재작업 1에서 `docs/project-context.md` 조각 행 끝에 적었습니다 — M113 `/tide:milestone`의 외부 이슈 선별(설치본 v2.74.0 이상이 먼저) → ④ 새 줄기. 라운드 0은 옛 「다음은 …」을 지우고 새 차례를 넣지 않았습니다.

### 판별 뒤 멈춤 자리 대응 (기준 6)

| 조각의 자리 | 무엇이 멈추나 | 부류 | `status`의 다음 커맨드 |
|---|---|---|---|
| 87행 「읽지 못하면 「없음」으로 넘기지 않는다」(사이클 이슈 본문의 읽기 꼴) | 구획 없음 · 같은 머리 둘 이상 | 계획의 꼴 | `계획을 바로잡은 뒤 /tide:status` |
| 88행 「명령이 실패해도」(GitHub 읽기 표) | `gh` 종료 코드 ≠ 0 | 응답 실패 | `연결을 바로잡은 뒤 /tide:status` |
| 110행 「응답이 200이 아니면」(GitLab 읽기 표) | 응답 코드 ≠ 200 | 응답 실패 | `연결을 바로잡은 뒤 /tide:status` |
| 88 · 110행의 유입 두 행 예외 | 멈추지 않음 — `ia-list-failed` | 표 밖(계획이 아니다) | 바꾸지 않음 |
| 209 · 227 · 261~268행 | 쓰기의 응답 코드 · 「아직 없다」 · 닿지 않을 때 · 끊겼을 때 | 표 밖(쓰는 단계의 멈춤 — `status`는 쓰지 않는다) | — (닿지 않을 때는 「트래커 미연결」 갈래) |
| 392~419 · 423 · 441 · 469~474행 | 변환의 한 줄 · 목록 · 전제 검사 · 매달림 · 옮긴 문서의 한 줄 · 「변환의 읽기 표」 매달림 행 · 결론 정의 | 표 밖(변환만 쓰는 읽기 — `status`는 부르지 않는다) | — |
| 302행 | 판별 순서(「처음 결론을 내는 갈래에서 멈춘다」) | 판별 단계 — 읽기 멈춤이 아니다 | — |
| 188 · 255 · 354 · 396 · 400~410 · 529 · 536 · 565 · 609 · 659행 | 문법 주석 · 지연 설명 · 실측 서술 · 경계 | 멈춤 규칙이 아니다 | — |

### 재서술 자리 (기준 12)

| 자리 | 예전 | 처리 |
|---|---|---|
| `skills/convert/SKILL.md` 11 · 12행 | 「`.tide/tracker`의 값」 · 「없거나 `local`이면」 | 「첫 낱말」 · 「첫 낱말이 `local`이면(유입만 연결한 꼴도)」 |
| `skills/impl/SKILL.md` 11행 · `skills/review/SKILL.md` 14행 | 「없거나 `local`인 레포에서는 쓰는 것이 없다」 | 「`local`로 시작하는」 — 섞인 꼴도 계획 쓰기는 로컬이다 |
| `skills/release/SKILL.md` 17행 | 「없거나 `local`인 레포에서는 이 문장이 서기 전과 같다」 | 「`local`로 시작하는」 |
| `skills/release/SKILL.md` 18행 | 「없거나 `local`인 레포에서는 흡수가 없어」 | 「`local` 하나인」 + 19행에 섞인 꼴의 닫힘 줄 |
| `skills/milestone/SKILL.md` 65행 · `skills/status/SKILL.md` 22행 | 「없거나 `local`인 레포에서는 두 읽기가 늘 「없음」」 | 「`local` 하나인」 + 섞인 꼴 문단(milestone 66~69 · status 23) |
| `docs/conventions-tracker.md` 403행 | 「연결 전(설정이 없거나 `local`)」 | 「첫 낱말이 `local`」 |
| `docs/commands.md` 203~210행(`status`의 연결 설정) | `local` · `github` · `gitlab` 셋 | 섞인 꼴 · 응답 실패 안내 두 문장을 더함 |
| `docs/commands.md` 244행(`convert` 인자) | 「없거나 `local`이면」 | 「`local`로 시작하면(유입만 연결하신 경우도)」 |
| `docs/project-context.md` 25행(조각 행) | E5 닫힘 뒤 「다음은 유입만 …」 | M112의 산출을 더함 |
| 고치지 않음: `skills/kickoff/SKILL.md` 35행 · `docs/conventions.md` 360행 · `site/docs/concepts.md` 27행 | 「연결 설정 한 줄」 · 값은 조각을 가리킴 | 값을 재서술하지 않는다 — 고칠 문장이 없다 |
| 고치지 않음: `docs/conventions-tracker.md` 285 · 328행 | `td-explicit` 정의 · 표 | T01에서 고쳤다(재서술이 아니라 원본) |

## 완료 기준 대조

| 기준 | 판정 | 근거 |
|---|---|---|
| 1 | 충족 | 판별 절차 표의 `td-explicit` 행과 정의가 섞인 꼴을 적습니다. 정상 픽스처는 넷입니다: `d-mixed-gh-ok`(유입 `github`) · `d-mixed-gl-base`(셋째 낱말 URL · 유입 `gitlab`) · `d-mixed-gl-ok` · `d-mixed-gh-unauth`(유입 `tl-unauth`). 모두 계획은 `local` · `td-explicit td-local` · `tl-forced`입니다. 교란 셋은 `d-mixed-bad-word`(`local tracker`) · `d-mixed-local-local` · `d-extra-word`(`github extra`)이고 모두 `tl-unsupported`입니다. 재작업 2에서 남는 낱말의 나머지 두 갈래(`gitlab {URL}` 뒤 · `local {유입}` 뒤) 픽스처 셋을 더했고, 기대는 모두 `tl-unsupported`입니다. `X12`가 넷째 칸까지 견주고 초록입니다. |
| 2 | 충족 | `tracker-intake-items:` rd-intake-open rd-intake-backlog wr-intake-absorb wr-intake-defer wr-intake-close 한 줄이 있습니다(조각 「유입만 연결」). 참조 구현은 첫 이름을 후보 목록 호출 이름으로 읽고, 배선 통제 `X46`이 「는다」입니다. 둘째 이름부터는 참조 구현이 읽지 않습니다. 그래서 `X48`(이름마다 선언된 읽기 · 쓰기 항목)과 `X49`(결론마다의 유입 쓰기가 빠짐없이 든다)가 묻고, 단독 되돌림 `x48-add` · `x49-in`이 각각 하나만 붉힙니다(재작업 1 · `x48-add`는 재작업 2). 재작업 2는 읽기 쪽 빠짐과 유입 밖 항목의 섞임을 `X52`로 묻고, 단독 되돌림 `x52-drop` · `x52-add`가 각각 `X52`만 붉힙니다. 읽기 쪽 기준은 이름의 머리 `rd-intake-`라는 경계가 있습니다(위 T05). 나머지 항목이 로컬 표를 쓴다는 문장은 같은 소절의 「항목마다의 어댑터」와 로컬 표 아래 주석입니다. |
| 3 | 충족 | `i-absorb-filter`에서 릴리즈된 `M5`의 `#71`은 남고, 미릴리즈 `M6`의 `#72`는 빠집니다. 문서가 없는 `M9`의 `#73`은 남고, tide 라벨 둘은 빠집니다. 통제는 두 방향입니다. 미릴리즈 조건: `X44`(사본) · 되돌림 `x42-rel`. 구획 읽기: `X45`(사본) · 되돌림 `x42-abs`. 셋 다 붉습니다. |
| 4 | 충족 | 같은 세 요소를 두 자리에 적었습니다. 하나는 조각 「유입만 연결」의 「닫힘 줄」과 로컬 쓰기 표의 `wr-cycle-close` 행, 다른 하나는 `skills/release/SKILL.md` 19행입니다. 세 요소는 이번 버전 표지의 로컬 문서 · 흡수 구획 번호마다 `Closes #{번호}` 한 줄을 커밋 메시지 본문 끝(트레일러 앞)과 `pr` 모드의 PR 본문에 · `pr` 모드 확인 없음입니다. 재작업 1에서 스킬 쪽에 `Closes #{번호}` 글자와 자리를 더했습니다. 「같은 문장」은 이 세 요소가 같다는 뜻으로 읽었습니다 — 조각 쪽이 더 깁니다. |
| 5 | 충족 | 조각 「유입만 연결」의 「읽기 실패」와 `ia-unreached` · `ia-list-failed` 정의, 그리고 `skills/milestone/SKILL.md` 66~69행이 같은 내용을 적습니다. 실패해도 계획을 만들고, 알림 한 줄을 내고, 외부 이슈 후보는 없습니다(후보가 없으니 유입 쓰기도 없습니다). |
| 6 | 충족 | 대응표는 위 「판별 뒤 멈춤 자리 대응」에 있습니다. 범위: 패턴 `멈춘다\|멈춥니다` · 대상 `docs/conventions-tracker.md` 한 파일 · 대조 항목 「판별이 트래커 어댑터로 끝난 뒤 읽기 항목이 알리고 멈추는가」 · 루트 저장소. 히트 39줄 가운데 읽기 멈춤은 셋(87 · 88 · 110행)입니다. 나머지는 쓰기 · 변환 · 판별 단계 · 실측 서술이라 뺐고, 그 사유는 표에 있습니다(줄 번호는 재작업 1의 트리 · 리뷰가 짚은 변환 멈춤 두 자리 423 · 441행을 더함). |
| 7 | 충족 | 조각에 「매달림을 읽지 못하면 멈춘다」 · `cv-attach-failed`가 있습니다. 픽스처는 `c-attach-read-failed`(GitHub 502)와 `c-gl-attach-read-failed`(GitLab 500)입니다. 참조 구현을 「매달리지 않음」으로 되돌리면 어댑터마다 `X15`만 붉습니다(되돌림 `x15-gh` · `x15-gl`). 두 어댑터를 함께 되돌리면 `X15` · `X16`이 붉습니다. |
| 8 | 충족 | `c-gl-first` · `c-gl-rerun` · `c-gl-unpaired`의 `origin:`이 `docs/reports/M111-recordings/`의 파일을 가리키고, `X11`이 그 실재를 묻습니다. 합성 다섯의 까닭은 픽스처 README에 있습니다. 옮긴 뒤 결론이 바뀐 자리가 둘 있습니다 — 녹화의 상태가 옛 합성과 달라서입니다. `c-gl-first`는 키 넷에서 셋(`M8>E2 M9>E2`)이 됐고, `c-gl-unpaired`는 `M9`에서 `E1 M1`~`M7`이 됐습니다. 결론 덮음(`X16`)과 GitLab 짝(`X31`)은 같고 Part X는 초록입니다. 리뷰 라운드 0이 「Part X의 판정이 같다」로 읽고 받아들였습니다. |
| 9 | 부분 | 충족한 것: `.tide/tracker` = `local github`이고, 하니스는 그 파일을 읽지 않습니다(T07의 grep). 케이스 수는 `tests/discover/README.md`의 `cases:` 한 줄에만 있습니다. pwsh 7 전수와 Git Bash `bash` · pwsh의 Part X는 아래 「마지막 측정」입니다. 못 한 것: `dash` 축과 `bash` 전수는 로컬에서 돌리지 않았습니다. 재작업 2의 트리에서 Windows PowerShell 5.1 전수는 메모리 부족으로 멈춰 값이 없습니다(재작업 1의 트리에서는 1060/0) — CI `posix` 레그에 넘깁니다(`axis-judged-by-ci`). |
| 10 | 충족 | `docs/reports/M112-recordings/README.md`가 무엇을 돌렸는지 적습니다 — 표의 명령을 손으로 불렀고 스킬은 아니었습니다. 이 보고서 T07도 같은 사실을 적습니다. |
| 11 | 충족 | `#72`는 사용자 승인(2026-12-08) 뒤 사유 댓글 한 줄을 달고 닫았습니다(`gh issue comment 72 --body-file` · `gh issue close 72` — 둘 다 종료 코드 0, 뒤이은 `gh issue view 72`가 `CLOSED` · 댓글 1을 냄). 다른 외부 이슈에는 쓰인 것이 없습니다 — 이번 사이클이 부른 `gh`는 `issue list` 읽기와 이 두 쓰기뿐입니다. |
| 12 | 충족 | 목록은 위 「재서술 자리」에 있습니다. 범위: 패턴 「없거나 `local`」 · `\`local\`이면` · 「어댑터 이름 하나」 · 「첫 줄이 어댑터」 · `.tide/tracker` · 대상 `skills/*/SKILL.md` · `docs/*.md` · `site/docs/*.md` · `README.md` · 루트 저장소. 「값이 어댑터 이름 하나」로 읽히던 자리는 열 곳이고 모두 고쳤습니다. 고치지 않은 자리와 그 사유는 표에 있습니다. |

## 변경 파일 요약

| 구분 | 파일 |
|---|---|
| 추가 | `docs/reports/M112-recordings/`(README · `t07-intake-open.json` · `t07-intake-unauth.out.txt` · `t07-intake-unauth.err.txt`) · `tests/discover/fixtures/tracker/`의 `d-mixed-gh-ok` · `d-mixed-gh-unauth` · `d-mixed-gl-ok` · `d-mixed-gl-base` · `d-mixed-bad-word` · `d-mixed-local-local` · `d-extra-word` · `i-open-all` · `i-absorb-filter` · `i-list-failed` · `i-not-array` · `c-attach-read-failed` · `c-gl-attach-read-failed` · `c-gl-rerun` · `d-gl-extra` · `d-mixed-gh-extra` · `d-mixed-gl-extra`(모두 `.txt` · 뒤의 셋은 재작업 2) · `docs/reports/M112-impl.md` |
| 수정 | `.tide/tracker` · `docs/conventions-tracker.md` · `docs/conventions.md` · `docs/commands.md` · `docs/project-context.md` · `docs/epics/E1.md`(milestone 단계) · `skills/{convert,cycle,impl,milestone,release,review,status}/SKILL.md` · `tests/discover/run.sh` · `tests/discover/run.ps1` · `tests/discover/README.md` · `tests/discover/fixtures/tracker/README.md` · `c-gl-first.txt` · `c-gl-unpaired.txt` |
| 삭제 | 없음 |

`docs/milestones/M112.md`와 `docs/epics/E1.md`의 한 줄은 직전 milestone 단계의 미커밋 산출물입니다. 그래서 git 기준으로는 신규 · 수정입니다.

## 테스트 결과

| 축 | 값의 출처 | 값 |
|---|---|---|
| 로컬에서 잰 값 | `axis-valued-locally` (재작업 2: pwsh 7.7.0 전수 · Git Bash `bash`와 pwsh의 Part X — Windows PowerShell 5.1 전수는 재작업 1까지) | 아래 「마지막 측정」 |
| 판정을 CI에 넘긴 축 | `axis-judged-by-ci` (`sh` 축 전수 — `dash` · `bash`) | 릴리즈 단계에서 PR CI `posix` 레그로 확인 |

**마지막 측정**(재작업 2 · 이 보고서를 쓴 뒤의 작업 트리, 2026-12-09):

| 실행 환경 | 명령 | 결과 |
|---|---|---|
| pwsh 7.7.0 | `pwsh -NoProfile -File tests/discover/run.ps1` (전수 · 보고서를 쓴 뒤) | PASS=1063 FAIL=0 (09:49:47 → 09:52:00) |
| Git Bash `bash` · pwsh 7.7.0 | `bash tests/discover/run.sh X < /dev/null` · `pwsh -NoProfile -File tests/discover/run.ps1 -Part X` (보고서를 고치기 전 · Part X는 이 보고서를 읽지 않는다) | Part X PASS=54 FAIL=0 · Part X PASS=54 FAIL=0 (09:22:14 → 09:24:16) |
| Windows PowerShell 5.1 · Git Bash Part X(보고서 뒤) · `site-includes` | 위 전수에 이어 차례로 돌린 명령 | 값 없음 — 시스템 메모리가 부족해 Claude Code가 백그라운드 실행을 멈췄습니다(pwsh 전수 결과 뒤 · 09:52 무렵). 다시 돌리지 않았습니다. 그 뒤 이 보고서의 측정 문장(이 표 · 기준 9 · 값의 출처)을 고쳤고, 고친 뒤의 전수는 돌리지 않았습니다 — 다음 측정이 확인할 자리입니다 |

재작업 1의 마지막 측정(2026-12-08)은 pwsh 7 · Windows PowerShell 5.1 전수 1060/0, Git Bash · pwsh Part X 51/0, site-includes 57/0이었습니다. 재작업 2가 고친 파일은 조각 · 두 러너 · 두 README · 픽스처 셋 · 이 보고서이고, `site-includes`가 읽는 조각의 인클루드 마커는 건드리지 않았습니다.

실제 실행 확인(`measure-not-cached`) — 하니스는 캐시가 없는 스크립트입니다. 매 실행 결과 줄의 총계와 시작 · 끝 시각을 보고 그 실행이 이 트리에서 돈 것을 확인했습니다. 보고서를 쓰기 전 pwsh 전수는 PASS=1055 FAIL=1이었습니다(`U6` — impl 보고서 없음). 보고서를 처음 쓴 뒤의 전수는 두 번 붉었습니다. 「완료 기준 대조」 절 안에 표를 두자 러너가 ABORT했고, 판정 값에 선언 밖 값(「부분 충족」)을 쓰자 `P5`가 붉었습니다. 둘을 고친 뒤 라운드 0의 마지막 측정은 1056/0이었습니다. 재작업 1의 트리는 케이스 넷을 더해 1060이었고, 재작업 2의 트리는 셋을 더해 위 표의 총계이며 `cases:` 선언과 같습니다(`F1`).
작업 중 다른 하니스 다섯도 pwsh로 돌렸습니다. 네 하니스(`fleet` 52/0 · `fleet-cycle` 24/0 · `fleet-verify` 30/0 · `multi-repo` 37/0)는 전수 결과입니다. `site-includes`는 위 표의 마지막 측정에 다시 넣었습니다. 네 하니스는 이 보고서 전에 잰 값이고, 그 하니스들이 읽는 파일은 이번 사이클에서 고치지 않았습니다(fleet 계열 · multi-repo는 `skills/fleet*` · `tests/` 자기 픽스처를 읽습니다). `mutation`은 한 칸에 10분을 넘겨 중간에 멈췄고 값이 없습니다(돌리지 않은 것으로 적습니다 — 다른 측정과 섞이지 않게 끊었고, 멈춘 뒤 남은 프로세스가 없음을 확인했습니다).

**구현 중 발견 · 수정한 것**
- **기록 디렉터리 README의 이름** — README가 픽스처 파일 이름(`i-list-failed.txt`)을 백틱으로 들자 `F131`이 붉었습니다. 기록 파일이 아닌 이름은 확장자 없이 적었습니다.
- **기존 픽스처의 매달림 호출** — 매달림 호출이 없는 것도 실패(-1)로 읽게 바꿨습니다. 기존 변환 픽스처 가운데 다시 돌림 짝이 있는 것은 모두 `sub-issues-*` · `links-*` 호출을 이미 갖고 있어 결론이 바뀌지 않았습니다(Part X 47/0).

**생명주기 상태표**(`lifecycle-state-table`) — 새로 선 판정은 `X33`~`X54`이고, 조건이 바뀐 판정은 `X9`(유입 픽스처와 선언 둘) · `X11`(`kind: intake`) · `X12`(넷째 칸) · `X15` · `X16`(`cv-attach-failed`)입니다. 읽는 입력은 M111과 같은 다섯입니다(조각 · 픽스처 디렉터리와 README · `origin:`의 보관 기록 · `skills/convert/SKILL.md` · 하니스 실행 경로). 전이 표에서 이 입력을 바꾸는 전이는 `tr-part-select` 하나라서 나머지 상태는 입력 항등입니다. `.tide/tracker`는 Part X 입력이 아닙니다 — 마일스톤이 요구한 섞인 꼴 레포의 상태 셋(미연결 · 유입만 연결 · 유입 연결 실패)은 그래서 이 저장소의 하니스가 아니라 픽스처의 상태로 묻습니다(표 끝 세 행).

| 상태 | 사본에서 만든 방법 | 기대 | 실제 (sh Part X · ps1 Part X) |
|---|---|---|---|
| ⑴ 사이클 중 — `tr-draft` `tr-impl` | 작업 트리 그대로 | 초록 | 전수의 Part X 초록 · sh Part X 54/0 |
| ⑵ 리뷰 뒤 릴리즈 전 — ⑴ + `tr-review` | 해당 없음(입력 항등 — 리뷰 보고서는 Part X 입력이 아니다) | 초록 | ⑴의 값 |
| ⑶ 릴리즈 커밋 — ⑵ + `tr-release-commit` | 해당 없음(입력 항등 — 버전 파일 · 표지는 Part X 입력이 아니다) | 초록 | ⑴의 값 |
| ⑷ 태그 뒤 후처리 전 — ⑶ + `tr-tag` | 해당 없음(트리가 ⑶과 같다 — 하니스는 git을 읽지 않는다) | 초록 | ⑴의 값 |
| ⑸ 태그 뒤 후처리 후 — ⑷ + `tr-retro` | 해당 없음(입력 항등 — 회고 문서는 Part X 입력이 아니다) | 초록 | ⑴의 값 |
| ⑹ ⑵에서 다음 마일스톤 초안 — ⑵ + `tr-draft` | 해당 없음(입력 항등 — 마일스톤 문서는 Part X 입력이 아니다) | 초록 | ⑴의 값 |
| ⑺ ⑶에서 다음 마일스톤 초안 — ⑶ + `tr-draft` | 해당 없음(같은 사유) | 초록 | ⑴의 값 |
| ⑻ ⑷에서 다음 마일스톤 초안 — ⑷ + `tr-retro-skip` + `tr-draft` | 해당 없음(같은 사유) | 초록 | ⑴의 값 |
| ⑼ debug 릴리즈 커밋 | 해당 없음(입력 항등) | 초록 | ⑴의 값 |
| ⑽ 후처리를 건너뛴 뒤 debug 릴리즈 커밋 | 해당 없음(같은 사유) | 초록 | ⑴의 값 |
| ⑾ 강행 릴리즈 커밋 — ⑴ + `tr-forced` | 해당 없음(입력 항등) | 초록 | ⑴의 값 |
| ⑿ 파트 선택 실행 — `tr-part-select` | 같은 트리에서 `run.sh X` · `run.ps1 -Part X` 부분 실행과 전수 실행을 견줌 | 초록 · 같은 54 | 부분 sh 54/0 · ps1 54/0, 전수에서도 Part X 54 모두 초록 |
| ⒀ ⑴·⑵에서 debug 릴리즈 태그 뒤 후처리 후 | 해당 없음(입력 항등) | 초록 | ⑴의 값 |
| ⒁ ⑹에서 debug 릴리즈 태그 뒤 후처리 후 | 해당 없음(입력 항등) | 초록 | ⑴의 값 |
| ⒂ ⑹에서 직전 마일스톤만 강행 릴리즈 | 해당 없음(입력 항등) | 초록 | ⑴의 값 |
| ⒃ ⑹에서 다음 사이클까지 마친 뒤 함께 릴리즈 | 해당 없음(입력 항등) | 초록 | ⑴의 값 |
| ⒄ 다음 마일스톤 impl 뒤 직전 강행 릴리즈 | 해당 없음(입력 항등) | 초록 | ⑴의 값 |
| ⒅ 대상 레포에서 새 규칙이 처음 도는 릴리즈 — ⑵ + `tr-downstream` + `tr-release-commit` | 문면 — 대상 레포에는 `tests/discover`가 없어 이 판정이 돌지 않습니다. 대상 레포가 받는 것은 스킬 문면(섞인 꼴 · 응답 실패 갈래 · 매달림 실패 멈춤)이고, 이 저장소의 값을 묻는 선언은 더하지 않았습니다 | 해당 없음 | 해당 없음 |
| ⒆ 진행 중인 사이클에 debug 세션이 열린 채 | 해당 없음(입력 항등) | 초록 | ⑴의 값 |
| ⒇ 리뷰 판정 `불가`인 채 재작업 전 | 해당 없음(입력 항등) | 초록 | ⑴의 값 |
| `st-fail-then-draft` | 해당 없음(입력 항등) | 초록 | ⑴의 값 |
| 섞인 꼴 레포 — 미연결(설정 `local` · 없음) | 픽스처 `d-forced` · `d-unset` | 유입 `-` | 기대와 같음(`X12` 초록) |
| 섞인 꼴 레포 — 유입만 연결 | 픽스처 `d-mixed-gh-ok` · `d-mixed-gl-ok` · `d-mixed-gl-base` · `i-open-all` · `i-absorb-filter` | 유입 어댑터 이름 · 남는 후보 | 기대와 같음(`X12` · `X42` 초록) |
| 섞인 꼴 레포 — 유입 연결 실패 | 픽스처 `d-mixed-gh-unauth`(판별) · `i-list-failed` · `i-not-array`(목록) | 유입 `tl-unauth` · `ia-list-failed` | 기대와 같음 |

## 되돌림 실측

기준선은 라운드 0 행이 Part X 47/0, 재작업 1 행이 51/0, 재작업 2 행이 54/0입니다(sh · ps1 모두). 행마다 조각 · `run.sh` · `run.ps1` · `i-open-all.txt`의 원본을 경로째 메모리에 백업했습니다. 교란을 넣은 뒤 `sh tests/discover/run.sh X`와 `pwsh -File tests/discover/run.ps1 -Part X`를 차례로 돌렸습니다. 끝나면 백업으로 되돌리고 네 파일의 sha256이 교란 전과 같음을 행마다 확인했습니다. 드라이버는 scratchpad의 `rev.py`이고 저장소에 두지 않았습니다.

<!-- reversal-table:start -->
<!-- reversal-table-main: X35 X38 X39 X40 X41 X42 X48 X49 X52 -->

| 행 이름 | 깬 것 | 축 | 붉은 케이스 | 결과 |
|---|---|---|---|---|
| x35-dup-item | `tracker-intake-items:` 끝에 `wr-intake-close`를 한 번 더 | broken | X35 | sh 46/1 · ps1 46/1 |
| x38-dup-alert | `tracker-intake-alerts:` 끝에 `ia-list-failed`를 한 번 더 | broken | X38 | sh 46/1 · ps1 46/1 |
| x39-def-twice | `ia-list-failed` 정의 항목을 둘로 | broken | X39 | sh 46/1 · ps1 46/1 |
| x40-orphan | 선언 밖 이름 `ia-zz-orphan`의 정의 항목을 더함 | broken | X40 | sh 46/1 · ps1 46/1 |
| x41-swap | 두 유입 알림 정의 항목의 차례를 맞바꿈 | broken | X41 | sh 46/1 · ps1 46/1 |
| x42-expect | `i-open-all`의 기대에서 `94`를 뺌 | broken | X42 | sh 46/1 · ps1 46/1 |
| x42-rel | 흡수 번호를 릴리즈 여부와 관계없이 뺌(두 러너) | adversarial | X42;X43;X44;X45;X47 | sh 42/5 · ps1 42/5 |
| x42-abs | `local-absorb` 줄을 읽지 않음(두 러너) | broken | X42;X43;X44;X45;X47 | sh 42/5 · ps1 42/5 |
| x42-lbl | tide 라벨 거르기를 끔(두 러너) | broken | X42;X43;X44;X45;X47 | sh 42/5 · ps1 42/5 |
| x15-gh | GitHub 매달림 읽기 실패를 「매달리지 않음」으로(두 러너) | adversarial | X15 | sh 46/1 · ps1 46/1 |
| x15-gl | GitLab 매달림 읽기 실패를 「매달리지 않음」으로(두 러너) | adversarial | X15 | sh 46/1 · ps1 46/1 |
| x15-both | 두 어댑터 모두 「매달리지 않음」으로(두 러너) | broken | X15;X16 | sh 45/2 · ps1 45/2 |
| mixed-off | `local` 뒤 둘째 낱말을 보지 않고 늘 `tl-forced`(재작업 1 · 두 러너) | adversarial | X12 | sh 50/1 · ps1 50/1 |
| probe-off | 유입 어댑터의 판별 결과를 버리고 유입 = 둘째 낱말(재작업 1 · 두 러너) | adversarial | X12 | sh 50/1 · ps1 50/1 |
| word-off | 유입 낱말이 `local`이거나 어댑터 밖 이름일 때의 거절을 지움(재작업 1 · 두 러너) | broken | X12 | sh 50/1 · ps1 50/1 |
| extra-off | 계획 어댑터 뒤 남는 낱말의 거절을 지움(재작업 1 · 두 러너) | broken | X12 | sh 50/1 · ps1 50/1 |
| lbl-first | 라벨 거르기가 첫 라벨만 봄(재작업 1 · 두 러너) | adversarial | X42;X43;X44;X45;X47 | sh 46/5 · ps1 46/5 |
| x48-in | `tracker-intake-items:`의 `rd-intake-backlog`를 `rd-intake-backlgo`로(재작업 2에서 다시 잼 — 재작업 1은 `X48` 하나였다) | broken | X48;X52;X53 | sh 51/3 · ps1 51/3 |
| x48-add | `tracker-intake-items:`의 `rd-intake-open` 뒤에 선언 밖 이름 `zz-intake-typo`를 넣음(재작업 2) | broken | X48 | sh 53/1 · ps1 53/1 |
| x49-in | `tracker-intake-items:`에서 `wr-intake-defer`를 지움(재작업 2에서 다시 잼) | broken | X49 | sh 53/1 · ps1 53/1 |
| x52-drop | `tracker-intake-items:`에서 `rd-intake-backlog`를 지움(재작업 2 — 리뷰 라운드 1 차단 1의 실패 경로) | broken | X52 | sh 53/1 · ps1 53/1 |
| x52-add | `tracker-intake-items:`의 `rd-intake-open` 뒤에 유입 밖 쓰기 `wr-cycle-create`를 넣음(재작업 2) | adversarial | X52 | sh 53/1 · ps1 53/1 |
| extra-gh-off | `github` 뒤 남는 낱말의 한도만 99로(재작업 2 · 두 러너) | broken | X12 | sh 53/1 · ps1 53/1 |
| extra-gl-off | `gitlab` 뒤 남는 낱말의 한도만 99로(재작업 2 · 두 러너) | broken | X12 | sh 53/1 · ps1 53/1 |
| extra-mixed-off | `local {유입}` 뒤 남는 낱말의 거절을 지움(재작업 2 · 두 러너) | broken | X12 | sh 53/1 · ps1 53/1 |
| extra-mixed-gl-off | `local gitlab` 뒤 남는 낱말의 한도만 99로(재작업 2 · 두 러너) | adversarial | X12 | sh 53/1 · ps1 53/1 |

<!-- reversal-table:end -->

- **재작업 2의 선언 교란은 이름을 끝이 아니라 가운데에 넣습니다** — 처음 잰 `x48-add` · `x52-add`는 이름을 선언 끝에 더했습니다. 그러자 통제 `X50` · `X51`(마지막 이름을 바꾸거나 지운 사본)이 함께 붉었습니다(sh · ps1 모두 `X48;X50;X51` · `X51;X52`). 끝에 더한 이름이 통제가 고르는 「마지막 이름」이 되어 통제의 차이가 사라졌기 때문입니다. 이름을 `rd-intake-open` 뒤에 넣어 다시 쟀고, 표는 그 값입니다.
- **`extra-off`(재작업 1)는 남는 낱말 거절 셋을 함께 지운 교란입니다** — 그때 붉은 것은 `d-extra-word`(`github`) 하나였습니다. 재작업 2는 갈래마다 따로 지우고(`extra-gh-off` · `extra-gl-off` · `extra-mixed-off` · `extra-mixed-gl-off`), 새 픽스처 셋이 각 갈래를 붉힙니다.
- **유입 코드 교란 셋은 통제 `X43`~`X45` · `X47`이 함께 붉습니다** — 통제는 실물과 사본의 불일치 차이를 묻습니다. 실물이 이미 틀리면 사본의 교란이 더하는 불일치가 겹쳐 차이가 사라집니다. `X42`의 단독 행은 입력 교란 `x42-expect`입니다.
- **`adversarial` 셋** — 그럴듯한 오구현 둘을 골랐습니다. 하나는 흡수 번호를 표지와 관계없이 빼는 것이고(조각이 막는 까닭을 적은 자리), 하나는 매달림 읽기 실패를 예전처럼 「매달리지 않음」으로 읽는 것입니다(M111까지의 참조 구현).
- **`X33` · `X34` · `X36` · `X37`은 목록 줄에 없습니다** — 등록표의 줄 수 · 꼬리 구분자 검사이고 「본 검사」가 아닙니다. `X43`~`X47` · `X50` · `X51` · `X53` · `X54`는 통제입니다.
- **`X12`는 목록 줄에 없습니다** — M110의 본 검사이고, 이번에는 조건(넷째 칸)만 바뀌었습니다. 그래도 섞인 꼴 갈래 넷의 단독 행(`mixed-off` · `probe-off` · `word-off` · `extra-off`)을 재작업 1에서 재었습니다.
- **`lbl-first`는 통제가 함께 붉습니다** — `x42-lbl`과 같은 까닭입니다(실물이 이미 틀리면 사본의 차이가 사라진다). 라운드 0의 픽스처는 tide 라벨이 늘 첫 라벨이라, 이 교란에 초록이었을 것입니다(재작업 1에서 원천을 바꾼 이유).
- **`status` · `milestone` · `release` · `cycle` 문면(T02 · T03)은 행이 없습니다** — 기계 판정이 없는 문면입니다. 고친 뒤 그 스킬을 읽는 Part W · Part N · Part E가 초록인 것만 확인했습니다.

## 미해결·후속 메모

1. **재작업 2에서 바꾼 판단** — 리뷰 라운드 1이 권한 두 처방 가운데 기준 집합과 견주는 쪽을 골랐습니다. `X52`는 새 판정이고 `X48` · `X49`를 지우지 않았습니다 — 셋이 맡는 실패의 종류(선언 밖 이름 · 쓰기 빠짐 · 읽기 빠짐과 섞임)가 겹치지 않아 단독 되돌림이 각각 섭니다(편집 하나가 두 종류를 함께 낼 수는 있습니다). 라운드 1의 `x48-in`(이름 오타)은 이제 `X48`과 `X52`를 함께 붉힙니다. 오타는 원래 이름을 지우기도 하기 때문입니다. 그래서 `X48`의 단독 행은 선언 밖 이름을 더하는 `x48-add`로 바꿨습니다.
2. **재작업 1에서 바꾼 판단** — 차단 1의 처방은 리뷰가 권한 ⑴(이름마다 묻는 본 검사)을 골랐습니다. 반대 방향(`X49`)도 함께 세웠습니다 — 결론마다의 유입 쓰기가 유입 항목에서 빠지면 그 쓰기가 로컬 표(「쓰지 않는다」)로 가는 조용한 실패가 됩니다.
3. **`#72` 닫음** — 승인 뒤 impl 단계 끝에 닫았습니다(기준 11). 사유 댓글의 근거는 M103 v2.66.0 · M108 `rf-133`입니다.
4. **멈춤 차례의 이탈(리뷰 라운드 0이 받아들임)** — 마일스톤 T04는 `cv-attach-failed`를 「목록 읽기 실패 다음」에 두라고 적었지만, 멈춤 여섯의 **마지막**에 두었습니다. 매달림 읽기는 짝 대조와 전제 검사로 계획이 선 뒤, 짝이 선 사이클에만 부르는 읽기입니다. 앞에 두면 전제 검사로 멈출 실행에서도 매달림을 불러야 합니다. 리뷰가 확인할 자리입니다.
5. **스킬 경로 실측은 M113** — 섞인 꼴의 `/tide:milestone`이 후보를 보이고 로컬 문서에 흡수 구획을 쓰는 것은 설치본이 v2.74.0 이상이 된 뒤의 첫 실행이 처음 잽니다. 이번 실측은 표의 명령을 손으로 부른 것입니다.
6. **참조 구현이 묻지 않는 유입 꼴** — 유입의 GitLab 꼴, `rd-intake-backlog`, 유입 쓰기와 섞인 꼴의 닫힘 줄은 참조 구현에 없습니다(`tests/discover/README.md` Part X 「묻지 않는 것」 ⑼).
7. **`dash` · `bash` 전수와 `mutation`은 로컬에서 돌리지 않았습니다** — CI `posix` 레그와 릴리즈 단계의 몫입니다.

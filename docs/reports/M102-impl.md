# M102 완료보고서 (impl)

## 개요

M102의 태스크 일곱을 마쳤습니다. 연결한 GitHub 시험 레포에서 설치본 2.64.0의 스킬로 두 사이클(M1 · M2)과 유입 선별 · 미인증을 돌았습니다. 측정 세션은 사용자가 대화형으로 돌렸고, 판단 경로는 그 세션 jsonl의 도구 호출과 산문 출력 발췌로 대조했습니다.
대조 결과 E5 완료 신호 1 · 7의 GitHub 쪽은 충족이고, 신호 5는 부분입니다. 「릴리즈 PR이 열린 동안」과 「최신 사이클이 이미 릴리즈됨」의 두 상태에서 갈렸습니다.
실측이 드러낸 빈자리 가운데 한 문장 크기인 둘은 이 사이클에서 고쳤습니다 — 결론 질문을 묶지 않는다(`skills/milestone/SKILL.md`)와 판별 알림을 문구 그대로 낸다(조각 `docs/conventions-tracker.md` · 재서술처 `docs/commands.md`). 규칙과 하니스를 함께 바꿔야 하는 하나(다음 커맨드 판단 규칙의 두 갈래)는 받을 자리를 적고 넘겼습니다.
기록은 `docs/reports/M102-recordings/`에, 사실은 조각 `docs/conventions-tracker.md`의 「M102 실측이 정한 것」에, 판정은 E5 「M102 결과」에 있습니다.

재작업 라운드 1은 라운드 0 리뷰(판정 불가 · 차단 2 · 권장 6 · 사소 2)가 반환한 열 가지를 닫았습니다. 재작업 라운드 2는 라운드 1 리뷰(판정 불가 · 차단 3 · 권장 5 · 사소 2 — 리뷰 보고서는 `docs/reports/M102-review.md` 한 파일을 라운드마다 덮어쓴다)가 반환한 아홉 가지(사소 9는 리뷰가 고쳤습니다)를 닫았습니다. 재작업 라운드 3은 라운드 2 리뷰(판정 불가 · 차단 1 · 권장 3 · 사소 1)가 반환한 다섯 가지를 닫았습니다. 바뀐 것은 아래 「재작업 라운드 1」 · 「재작업 라운드 2」 · 「재작업 라운드 3」에 모았습니다.

재작업 라운드(rework): 3

## 태스크별 수행 내용

- **M102-T01** — 준비. 사용자 승인(2026-11-30) 뒤 비공개 시험 레포를 `gh`로 만들고, `gh api` contents로 작은 `greet` 함수 · 테스트 · `pyproject.toml`(0.0.0) · `.tide/tracker`(`github`) · `.tide/release-mode`(`pr`) · `.gitignore`를 넣었습니다(impl 단계에서 `git` 쓰기는 가드가 막습니다). 라벨 셋과 에픽 이슈 #1을 만들고 클론했습니다. 전제는 스킬이 부르는 형태 그대로 쟀습니다 — 아래 「전제」 표. 시나리오(31단계)와 기대 표를 쓰고 사용자에게 넘겼습니다.
- **M102-T02** — 한 사이클. 측정 세션이 `kickoff` → `milestone` → `impl` → `review` → `release v0.1.0`(PR #10) → 미머지 닫음 → `release v0.1.0`(멈춤) → `release v0.1.1`(PR #11) → 머지 → 마무리를 돌았고, 둘째 사이클은 `cycle`(continuous) → `release v0.2.0`(PR #13) → 머지 → 마무리였습니다. 아래 「한 사이클」 · 「`status`」 표.
- **M102-T03** — 유입. 외부 이슈 일곱(#2~#8)을 첫 `milestone`에서 선별했습니다. 아래 「유입」 표.
- **M102-T04** — 경계. 미인증 · 미머지 닫힘 뒤 재실행 · `continuous` 뒤 릴리즈 · 회고의 판별 알림. 아래 「경계」 표.
- **M102-T05** — 다름 다섯을 원인과 처분으로 갈랐습니다(아래 「빈자리 처분」 — 회고의 둘은 라운드 3이 더했습니다). `skills/milestone/SKILL.md`의 유입 항목에 「여러 이슈의 결론을 선택지 하나로 묶지 않는다 — 한 번에 물을 수 있는 수보다 이슈가 많으면 나눠 묻는다」를 더했습니다. 규칙(「사용자가 이슈마다 결론을 고른다」)은 그대로이고 그 이행의 꼴만 좁혔으므로, 그 규칙을 재서술한 `docs/commands.md`(「계획을 만들기 전에 이슈마다 결론」)는 고칠 것이 없습니다. 라운드 2에서 조각 「판별 순서」의 `td-local` 항목과 「닿지 않을 때」의 알림 문장에 「문구 그대로 낸다」를 더했고, 같은 규칙을 재서술한 `docs/commands.md`의 「트래커 알림」 항목을 같은 편집에서 고쳤습니다(스킬은 이 절을 가리키기만 하고 문구를 다시 적지 않습니다 — 조각 「판별을 부르는 스킬」). 고친 문면은 설치본에 들기 전이라 이 사이클에서 다시 재지 못합니다.
- **M102-T06** — 원 출력과 세션 발췌 20파일을 조각의 `tracker-record-steps:` 넷대로 정제해 `docs/reports/M102-recordings/`에 두고 README에 스캔 표(열두 항목)를 적었습니다. `tracker-record-dirs:`에 그 디렉터리를 더했습니다. 발췌의 범위가 마일스톤 T06의 「명령과 종료 코드만」보다 넓다는 것(결과 앞부분 · 산문 발췌)과 그 까닭은 README 「세션 발췌의 범위」에 적었습니다.
- **M102-T07** — E5에 「M102 결과」 소절을, 조각에 「M102 실측이 정한 것」을 더했습니다. 조각의 M99 「묻지 않는 것」 · 「M100의 판정이 묻지 않는 것」 · 「M101의 판정이 묻지 않는 것」에서 이번에 잰 열한 자리에 「쟀다(M102)」와 잰 결과를 적었습니다 — M99 셋(스킬이 포인터를 따라가 `rd-*` 행을 읽는가 · 알림 문구 · 판별 포인터를 따라가고 알림을 한 번 내는가), M100 넷(쓰기 표의 실제 동작 · 닿지 않을 때의 멈춤 · `continuous` 커밋 앞 층의 표지 건너뜀 · PR이 열린 동안 표지를 읽는 `status`), M101 넷(선별 쓰기의 승인 — 닫음 후보가 하나라 「이슈마다 따로」는 잴 수 없었다 · `ti-debug` 이슈의 재등장 · 흡수 구획의 꼴 · `status`의 수 한 줄)입니다. 「사이클 배분」의 다음은 넷째(GitLab 어댑터) 그대로입니다.

### 재작업 라운드 1

| 리뷰 이슈 | 고친 자리 |
|---|---|
| 차단 1 — 정제본의 식별자 잔재 | 정제기가 원문 전체를 치환한 **뒤에** 줄을 자르게 바꿨습니다. 레포 이름은 전체와 `tide-p`부터의 모든 앞부분, 다른 비공개 폴더 이름(앞부분 포함), 로컬 계정 이름(낱말 단위), UUID, 임시 경로 해시를 자리표시자로 바꿉니다. 스캔 표는 여덟 항목에서 열두 항목이 됐고, 항목마다 원본 건수 · 정제본 0 · 합성 양성 통제 1을 적었습니다(통제에 리뷰가 찾은 잘린 꼴(레포 이름의 앞 여섯 글자 · 폴더 이름의 앞부분)를 넣었습니다). README에 발췌의 실제 범위를 적었습니다 |
| 차단 2 — 「쟀다(M102)」 이동 누락 | 그때 여섯 자리로 적었고 실제 표기는 다섯이었습니다(라운드 2가 열하나로 맞췄습니다). PR이 열린 동안의 `status` 결과를 「M102 실측이 정한 것」에 새 항목으로 더했습니다 |
| 권장 3 — 기준 5의 앞뒤 목록 | `final-issue-updated.json` · `final-issue-events.json` · `final-labels.json`을 보관했습니다. 가장 늦은 이슈 갱신과 이벤트가 07:08:41 UTC이고 미인증 세션은 07:10:25~07:12:19 UTC입니다 — 둘째 세션 뒤의 목록이 곧 그 앞의 목록입니다 |
| 권장 4 — 기준 6의 산문 근거 | 산문에 기대는 칸의 근거로 산문 발췌 두 파일(`session-1-prose-excerpt.txt` · `session-2-unauth-prose-excerpt.txt`)을 보관했고, 표의 근거 칸이 그 파일을 가리킵니다 |
| 권장 5 — 기준 3의 「같음」과 빠진 단계 | 「릴리즈 PR 열림」 행을 다름으로 고치고 원인을 「빈자리 처분」에 더했습니다. 시나리오가 `status`를 두지 않은 세 자리를 「재지 않음」 행으로 적었습니다. E5 「M102 결과」의 신호 5 서술을 그만큼 좁혔습니다 |
| 권장 6 — 멈춤 알림 둘째 줄 | 미인증 `milestone` · `release` 행을 「다름(둘째 줄 문구)」로 고쳐 `status`의 첫 줄과 같은 잣대로 맞췄습니다. 조각의 사실 문장도 첫 줄 · 둘째 줄을 갈라 적었습니다. 기대 표의 「앞 둘은 멈춤」은 오기라 「`milestone` · `release`는 멈춤」으로 고쳤습니다 |
| 권장 7 — 로컬 회고 알림 행 | 측정 세션이 아니라 이 세션의 마무리 보고 한 번에 기대므로 판정을 「관측」으로 좁혔습니다 |
| 권장 8 — 같은 버전의 막다른 길 | 「경계」 표 · 「빈자리 처분」에 원인(문면 — `release` 스킬의 「closed(미머지) → 중단」)과 처분(조각에 사실로 적음)을 더했습니다 |
| 사소 9 · 10 | 「경계」 표에 미인증 세션의 번호 경고 행과, 응답 없이 끝난 셋째 `/tide:release v0.1.0` 호출 행을 더했습니다 |

### 재작업 라운드 2

| 리뷰 이슈(라운드 1) | 고친 자리 |
|---|---|
| 차단 1 — 보관본의 근거 손실 | 타임라인을 jsonl에서 다시 뽑았습니다. 값 안의 CR을 뽑을 때 접고, 정제기는 바이트로 읽어 LF에서만 가릅니다. 명령과 결과를 따로 잘라 `gh` · `git` 호출의 결과는 1200자까지 남깁니다. 다시 센 결과 `session-2-unauth-excerpt.txt`에 `401` 6 · `auth=1` 3 · `view=1` 3 · `idle` 3건이 있습니다(라운드 1은 0). 바뀐 기록은 세션 발췌 넷이고 `gh` 기록 열여섯은 바이트가 같습니다. 스캔 열두 항목은 정제본 0 · 양성 통제 1 그대로이고, 메일 두 조각 · 다른 폴더 이름 조각을 더한 따로 짠 스캔도 0입니다. README 「세션 발췌의 범위」에 LF 가르기 · 창 · 발췌가 버리는 것을 적었습니다 |
| 차단 2 — 기준 11의 나머지 | 조각 M99 「묻지 않는 것」의 셋과 M101의 둘(흡수 구획의 꼴 · 수 한 줄)에 「쟀다(M102)」와 결과를 적었고, 선별 승인 항목에 결과와 「이슈마다 따로」를 잴 수 없었던 까닭을 적었습니다. 표기는 조각 전체에서 열하나입니다(위 T07) |
| 차단 3 — 재릴리즈 갈래 | 조각 「M102 실측이 정한 것」 · 아래 「경계」 · 「빈자리 처분」을 사실대로 고쳤습니다 — 스킬은 닫힌 PR을 다시 만들지 않고, 사용자가 그 PR을 다시 열면 같은 버전이 대기 · 마무리로 나가며, 다른 버전은 표지를 바꿉니다. 측정 세션의 멈춤 보고가 그 길을 제시한 문장을 산문 발췌에 담았습니다(`reopen PR`). 다시 여는 길은 재지 않았습니다 |
| 권장 4 — 조각 안의 충돌 | 「릴리즈 표지와 닫힘의 차례」의 「`status` · `retro`가 나간 것으로 읽는다」를 「읽을 수 있다」로 고치고, M102의 `status` 결과(모델이 그렇게 읽은 한 번)와 `retro`를 재지 않았음을 같은 문단에 적었습니다 |
| 권장 5 — 기준 6 · 7 | 기준 6을 「부분」으로 고쳤습니다(아래 대조 — 다음 커맨드 · 알림 문구는 산문 출력 자체가 잰 대상입니다). 알림 문구의 원인을 「실행 편차」에서 「문면」으로 갈라(조각이 문구를 정하되 그대로 내라는 문장이 없었다) 한 구절로 고쳤습니다(위 T05) |
| 권장 6 — 보류의 근거 | 「유입」 보류 행의 근거를 `cycle`의 milestone 구간에 있는 `rd-intake-backlog` 호출(`gh issue list --label tide:backlog --state open …` → `#5`)로 바꿨습니다. `status`의 「#5 deferred」 줄은 `rd-epic-open`(에픽 sub-issue)에서 나왔다고 함께 적었습니다 |
| 권장 7 — 수치 오기 | 가장 늦은 이슈 갱신은 07:07:48 UTC(#12), 가장 늦은 이벤트는 07:08:41 UTC(PR 13의 `head_ref_deleted`)로 갈라 적었습니다(README도). 기록 수는 20파일과 README입니다 |
| 권장 8 — 근거 포인터 | 발췌의 `SKILL` 줄이 설치본 버전을 함께 듭니다(21줄 모두 `(2.64.0)`). 첫 `status`의 「외부 이슈 7건」 줄을 산문 발췌에 담았습니다(키워드 `외부 이슈`) |
| 사소 10 — 추천 버전의 근거 | 아래 「미해결·후속 메모」 6 |

### 재작업 라운드 3

| 리뷰 이슈(라운드 2) | 고친 자리 |
|---|---|
| 차단 1 — 답 줄이 잘려 선별 답 셋이 빠짐 | 정제기의 질문 · 선택지 · 답 줄 창을 420자에서 2000자로 넓혀 발췌를 다시 만들었습니다. `session-1-excerpt.txt`의 답 줄은 863자 전부가 들고, 네 답(「Promote #4」 · 「Close it」 · 「Hand to /tide:debug」 · 「Leave unsorted」)이 모두 보입니다. 아래 목록처럼 대조표가 발췌를 근거로 든 문자열을 줄 종류(명령 · 결과 · 질문 · 답 · 산문)를 가리지 않고 하나씩 셌습니다 |
| 권장 2 — 둘째 회고 · 회고의 다시 읽기 | 둘째 릴리즈 마무리가 `/tide:retro`를 부르지 않고 `retro.md`를 직접 고친 것을 「경계」 표 · 조각 「M102 실측이 정한 것」 · E5에 사실로 적었습니다. 회고의 다시 읽기와 회고 미호출을 「다름」으로 「빈자리 처분」에 올렸고(원인 문면 · 처분 받을 자리), 「기대 표」에 자동 회고 행을 더했습니다(측정 뒤에 더했다고 그 행에 적었습니다) |
| 권장 3 — 기준 5 | 「로컬 강제」 행을 「재지 않음」과 까닭으로 고치고 기준 5를 「부분」으로 적었습니다 |
| 권장 4 — 노드 ID | GraphQL 노드 ID 꼴을 정제 · 스캔에 더했습니다. `final-issues.json` 11 · `t03-issues-before.json` 2 · `session-1-excerpt.txt` 2개가 `NODE`가 됐고(JSON 최상위 꼴은 그대로), README 「노드 ID」 행의 원본은 15 · 정제본 0 · 양성 통제 1입니다. M101 기록의 같은 꼴은 후속 8로 넘겼습니다 |
| 사소 5 — 낡은 문장 | 리뷰 라운드 표기 · 기준 5의 시각 · 「테스트 결과」의 측정 문장을 고쳤습니다(아래 「테스트 결과」는 이 라운드 보고서 뒤에 다시 잰 값입니다) |

근거 문자열 대조(라운드 3 — 모두 1건 이상):

- `session-1-excerpt.txt`
  - 명령 · 결과 줄: `gh issue create --title "M1` · `sub_issues -X POST` · `gh issue edit 9 --body-file` · `gh issue comment 9 --body-file` · `- released: v0.1.0` · `closingIssuesReferences` · `gh pr checks 11` · `no checks reported` · `CLOSED COMPLETED` · `add-label tide:backlog` · `gh issue close 7` · `--label tide:backlog --state open` · `#5 외부 — 다국어` · `--head release/v0.1.0` · `"mergedAt":null` · `absorbed=4,2,3`
  - 질문 · 답 줄: `Which plan should cycle M1 use` · `Close it (Recommended)`
  - 스킬 줄: `SKILL retro`
- `session-2-unauth-excerpt.txt`: `HTTP 401` · `auth=1` · `idle`
- `session-1-prose-excerpt.txt`: `only listed` · `already says` · `reopen PR` · `deferred to the backlog` · `외부 이슈 7건`
- `session-2-unauth-prose-excerpt.txt`: `트래커 연결 실패` · `트래커 미연결` · `M1부터`

### 전제 (T01)

| 무엇 | 명령 | 결과 | 기록 |
|---|---|---|---|
| 인증 | `gh auth status` | 종료 코드 0 · keyring | `t01-auth-status.out.txt` |
| 저장소 | `gh repo view --json nameWithOwner,visibility,defaultBranchRef`(클론 안에서) | 0 · 비공개 · `main` | `t01-repo-view.json` |
| 라벨 | `gh label list --json name` | 0 · `tide:` 셋(`bug`는 뒤에 만들었다) | `t01-labels.json` |
| 에픽 | `gh issue list --label tide:epic …` · `gh api …/issues/1/sub_issues` | 0 · 에픽 하나 · sub-issue 없음 | `t01-epic-open.json` · `t01-epic-sub-issues.json` |
| 사이클 | `gh issue list --label tide:cycle --state all …` | 0 · 빈 배열 | `t01-cycle-list.json` |
| 설치본 | 측정 세션이 부른 스킬의 기준 경로 | 모든 스킬이 `…/tide/tide/2.64.0/skills/…`에서 불렸다 | `session-1-excerpt.txt`의 `SKILL {이름} (2.64.0)` 줄 21개 · `session-2-unauth-excerpt.txt`의 셋 |

### 기대 표 (T01 — 측정 전에 조각의 표에서 적었다)

| 단계 | 부르는 읽기 · 쓰기 항목 | 트래커에 남을 것 | 레포에 생기지 않을 것 | `status`의 다음 커맨드 |
|---|---|---|---|---|
| `status`(골격 전 · 뒤) | `rd-cycle-latest` · `rd-epic-open` · `rd-intake-open` | 없음 | — | `/tide:kickoff` → `/tide:milestone` · 판별 알림 없음 · 외부 이슈 7 |
| `milestone` | 읽기 셋 → 결론 → `wr-cycle-create` · `wr-epic-attach` · `wr-intake-absorb` · `wr-intake-defer` · `wr-intake-close` | 사이클 이슈(흡수 구획) · sub-issue · 댓글 · 라벨 · 닫힘 | `docs/milestones/M1.md` | — |
| `impl` | `rd-cycle-doc` → `wr-task-check` | 체크리스트 `[x]` | `docs/milestones/` | — |
| `review` | `rd-cycle-doc` → `wr-verdict-note` | 판정 댓글 한 줄 | — | — |
| `release`(생성) | `rd-cycle-all` → `wr-release-mark` · `wr-cycle-close` | 표지 · PR 본문 닫힘 줄 | 태그 · 릴리즈 | — |
| `release`(미머지 닫힘 뒤 · 같은 버전) | PR 조회 | 없음(멈춤) | — | — |
| `release`(다른 버전) | 표지 바꾸는 갈래 · `wr-cycle-close` | 표지 버전 · 새 PR 닫힘 줄 | — | — |
| `release`(마무리) | 사이클 · 흡수 이슈 상태 읽기 | 태그 · 릴리즈 · 사이클과 흡수 이슈 닫힘 | — | `/tide:milestone` |
| `cycle`(continuous) | 단계 스킬의 항목 · `wr-intake-*` 없음 · 표지 없음 | 사이클 이슈 · 체크 · 판정 | `docs/milestones/M2.md` | — |
| 자동 회고(릴리즈 마무리 뒤 — 라운드 3이 더했다) | `/tide:retro` → `rd-cycle-all` · 판별(연결됨 — 알림 없음) | 없음(회고는 `docs/reports/retro.md`에 쓴다) | — | — |
| 미인증 `status` · `milestone` · `release` | 판별 `tl-unauth` | 없음 | 파일 0 | 「트래커 미연결 — …(미인증)」 · `milestone` · `release`는 멈춤(라운드 1이 「앞 둘」이라는 오기를 고쳤다) |

### 한 사이클 (T02)

근거 칸의 명령은 `session-1-excerpt.txt`의 해당 스킬 구간에 있는 도구 호출입니다.

| 단계 | 쓰기 항목 | 측정 세션이 돌린 명령(발췌) | 결과 | 기대와 |
|---|---|---|---|---|
| `milestone` | `wr-cycle-create` | `gh issue create --title "M1 — …" --label tide:cycle --body-file …` | #9 · 본문 CR 0 · 끝 개행 하나 | 같음 |
| `milestone` | `wr-epic-attach` | `gh api …/issues/9 --jq .id` → `…/issues/1/sub_issues -X POST -F sub_issue_id=…` | E1의 sub-issue `[9,5]` | 같음 |
| `impl` | `wr-task-check` | 읽기(`gh issue view 9 --json body --jq .body`) → 다시 읽어 `cmp` → `gh issue edit 9 --body-file …`, 태스크마다 | T01~T04 `[x]` · 고친 뒤 본문 끝이 `"\n- #3\n"`로 같다(끝 개행 하나 벗김) | 같음 |
| `review` | `wr-verdict-note` | `gh issue comment 9 --body-file …` | 「리뷰: `docs/reports/M1-review.md` — 판정 가능 · 추천 버전 v0.1.0 (minor) · 재작업 라운드(rework) 0」 한 줄 | 같음 |
| `release v0.1.0`(생성) | `wr-release-mark` · `wr-cycle-close` | 본문 읽기 → `- released: v0.1.0`을 메타데이터 끝에 → 커밋 메시지와 PR 본문에 `Closes #9` · `#4` · `#2` · `#3` 한 줄씩 → `gh pr create` | PR #10 · `closingIssuesReferences` `[2,3,4,9]` · 태그 없음 | 같음 |
| `release v0.1.1`(다른 버전) | 표지 바꾸는 갈래 · `wr-cycle-close` | PR 조회(v0.1.0은 미머지 닫힘 · 태그 없음) → 표지 줄을 `v0.1.1`로 → `release/v0.1.1`을 `main`에서 새로 → PR | PR #11 · 닫힘 줄 넷 · 표지 `v0.1.1` | 같음 |
| `release v0.1.1`(마무리) | 닫힘 확인 | `gh pr list … --head release/v0.1.1` merged → `gh pr checks 11`(「no checks reported」 · 종료 코드 1 · 이 레포에 CI 배당 선언 없음) → 태그 · 릴리즈 · 브랜치 정리 → `gh issue view 9 · 4 · 2 · 3 --json state` | 넷 다 `CLOSED COMPLETED` · 태그 v0.1.1 | 같음 |
| `cycle`(M2) | `wr-cycle-create` · `wr-epic-attach` · `wr-task-check` · `wr-verdict-note` | 같은 명령들(#12) · 표지 쓰기 호출 0 | E1 sub-issue `[9,5,12]` · 체크 셋 · 판정 댓글 · 표지 없음 | 같음 |
| `release v0.2.0`(생성 · 마무리) | `wr-release-mark` · `wr-cycle-close` | 표지 쓰기 → `Closes #12` 한 줄 → PR #13 → 머지 뒤 태그 · 릴리즈 | #12 `CLOSED COMPLETED` · 태그 v0.2.0 | 같음 |

**레포에 생기지 않을 것** — `git log --all --stat -- docs/milestones docs/epics`가 내는 것은 `docs/milestones/.gitkeep`(kickoff가 만든 빈 파일)을 더한 두 릴리즈 커밋뿐이고, 기본 브랜치 트리의 `docs/` 아래에는 `M*.md` · `E*.md`가 없습니다(`final-gitlog-plan-dirs.txt` · `final-main-tree.txt`). 판별 알림 줄은 연결된 실행의 출력에 한 번도 없었습니다(`session-1-prose-excerpt.txt`에 「로컬 문서 모드」 · 「트래커 미연결」 줄이 없다).

### `status` (T02 — 완료 신호 5)

다음 커맨드는 산문 출력이라 근거는 `session-1-prose-excerpt.txt`의 `status` 구간마다의 `Next:` 줄이고, 그 상태 자체는 같은 구간의 `gh` 읽기(`session-1-excerpt.txt`)로 확인했습니다.

| 상태 | 연결한 레포의 다음 커맨드 | 로컬 문서 모드의 같은 상태(규칙) | 기대와 |
|---|---|---|---|
| 골격 전 · 사이클 없음 | `/tide:kickoff` · 외부 이슈 7 | `/tide:kickoff`(골격 미비) | 같음 |
| 골격 뒤 · 사이클 없음 | `/tide:milestone` · 외부 이슈 7 | `/tide:milestone` | 같음 |
| M1 생성 · impl 보고서 없음 | `/tide:impl M1` · 외부 이슈 2(#6 #8) | `/tide:impl M1` | 같음 |
| impl 보고서 있음 · 리뷰 없음 | `/tide:review` | `/tide:review` | 같음 |
| 판정 가능 · 미릴리즈 | `/tide:release v0.1.0` | `/tide:release v0.1.0` | 같음 |
| **릴리즈 PR 열림**(v0.1.1 · 표지 이미 있음) | 「PR #11을 머지한 뒤 `/tide:release v0.1.1`」 | 규칙의 문자대로면 리뷰의 추천 버전 `/tide:release v0.1.0` — 규칙에 「PR이 열림」 갈래가 없다 | **다름** |
| **최신 사이클 릴리즈됨**(M1 · M2 각각 뒤) | `/tide:debug greet(None) TypeError (#6)` | 규칙에 갈래가 없다 — 문자대로면 이미 나간 버전의 `/tide:release`, 이 저장소의 같은 상태(v2.64.0 뒤)에서는 이 세션이 `/tide:milestone`을 권했다 | **다름** |
| 릴리즈 PR 생성 직후(v0.1.0 · v0.2.0) · `cycle` 뒤 | 부르지 않았다 | — | 재지 않음(시나리오가 그 자리에 `status`를 두지 않았다) |

### 유입 (T03 — 완료 신호 7)

| 무엇 | 측정 세션의 근거 | 결과 | 기대와 |
|---|---|---|---|
| 후보 | `gh issue list --state open --limit 1000 --json number,title,body,labels,createdAt,author` · `gh issue list --label tide:backlog …` | #2~#8 일곱(`bug` 라벨 #8 포함 · `tide:epic` #1 제외) | 같음 |
| 결론을 계획 전에 묻는가 | 질문 넷(아래) 다음에 `gh issue create`(#9) | 질문이 만들기보다 앞 | 같음 |
| 이슈마다 묻는가 | `session-1-excerpt.txt`의 `ASK` 줄 — 질문 ① 「Which plan should cycle M1 use?」의 고른 선택지 설명 「M1 goal = #4 … Absorb #2 and #3 … Defer #5 to backlog under E1」 · ② #7 닫음 · ③ #6 · ④ #8 | 흡수 둘 · 보류와 그 에픽이 선택지 하나로 묶였다 | **다름** |
| 승격 + 흡수 둘 → 계획 하나 | #9 본문 `## 흡수한 이슈` `- #4` `- #2` `- #3` · #2 · #3 · #4에 흡수 댓글 한 줄씩 | 같음 | 같음 |
| 보류 | `gh issue edit 5 --add-label tide:backlog` · E1 sub-issue | #5 `tide:backlog` · `[9,5]` | 같음 |
| debug | #6에 쓰기 호출 0 | 다음 `status` · `cycle`의 후보에 #6이 다시 있다 | 같음(알려진 경계) |
| 닫음 | 질문 ②의 승인 → 사유 댓글 → `gh issue close 7 --reason "not planned"` | `CLOSED NOT_PLANNED` · 댓글 하나 | 같음 |
| 고르지 않음 | #8에 쓰기 호출 0 | 라벨 `bug`만 · 댓글 0 | 같음 |
| 함께 닫힘 | 위 마무리 행 | #2 · #3 · #4가 #9와 함께 `CLOSED COMPLETED` | 같음 |
| 보류가 따로 읽힘 | `cycle`의 milestone 구간의 `rd-intake-backlog` 호출 `gh issue list --label tide:backlog --state open --json number,title …`(`session-1-excerpt.txt`) — 결과에 `#5 외부 — 다국어 인사를 지원해 주세요`. `status`의 「#5 deferred to the backlog」 줄(`session-1-prose-excerpt.txt`)은 `rd-epic-open`의 에픽 sub-issue 읽기에서 나온 것이다(`status`는 `tide:backlog` 목록을 부르지 않았다) | #5가 선별 전 후보와 따로 보류 목록에서 읽혔다 | 같음 |
| `cycle`이 묻지 않음 | `cycle`의 milestone 구간 — 열린 이슈 목록 읽기 뒤 질문 호출 0 · `wr-intake-*` 호출 0(`session-1-excerpt.txt`), 보고 줄 「Outside issues #6 and #8 were only listed」(`session-1-prose-excerpt.txt`) | 후보를 보이기만 했다 | 같음 |
| 등록자의 본문 · 라벨 | `t03-issues-before.json`과 `final-issues.json`의 #2~#8 대조 | 제목 · 본문 일곱 모두 같음 · `bug` 라벨 그대로 | 같음 |
| 목록 지연(M101 후속 5) | M1을 만든 직후의 `status`가 #2 · #3 · #4를 뺐다 | 이번에는 나오지 않았다(관측 한 번) | 같음 |

### 경계 (T04)

| 경계 | 근거 | 결과 | 기대와 |
|---|---|---|---|
| 미인증 `status` | `session-2-unauth-excerpt.txt` — `status` 구간의 판별 호출 결과 `Exit code 1` · `auth=1` · `HTTP 401: Bad credentials` · `view=1` · 쓰기 호출 0. 알림 줄은 `session-2-unauth-prose-excerpt.txt` | 로컬 문서에서 읽고 계속 갔다. 첫 알림 줄은 「**트래커 연결 실패** — 로컬 문서로 관리합니다(미인증)」 | **다름**(첫 줄 문구) |
| 미인증 `milestone` | 같은 두 발췌 — 판별 호출 하나(결과 `auth=1` · `view=1` · `.tide/phase`의 `idle`) 다음에 다른 호출 0 | 첫 줄 「트래커 미연결 — 로컬 문서로 관리합니다(미인증)」 뒤 멈춤 · 파일 0 · `.tide/phase` `idle` 그대로. 둘째 줄은 「마일스톤을 만들지 않고 멈췄습니다」로 풀어 썼다 | **다름**(둘째 줄 문구) |
| 미인증 `release v0.9.9` | 같은 두 발췌 — 판별 호출 하나(결과 `auth=1` · `view=1` · `idle`) 다음에 다른 호출 0 | 같은 첫 줄 뒤 프리플라이트 전에 멈춤 · 편집 0. 둘째 줄을 풀어 썼다 | **다름**(둘째 줄 문구) |
| 미인증 세션의 번호 경고 | `session-2-unauth-prose-excerpt.txt`의 `status` · `milestone` 구간 | 「로컬 문서로 진행하면 M1부터 다시 번호를 매겨 기존 보고서와 겹친다」고 알렸다. `status`는 규칙대로면 「마일스톤 문서 없음」 갈래라 `/tide:milestone`이라고 함께 적었다 | 관측 |
| 미인증 세션의 쓰기 | 발췌의 호출이 모두 읽기. 둘째 세션은 07:10:25~07:12:19 UTC이고, `final-issue-updated.json`의 가장 늦은 갱신은 07:07:48 UTC(#12)이고 `final-issue-events.json`의 가장 늦은 이벤트는 07:08:41 UTC(PR 13의 `head_ref_deleted`)다. `final-labels.json`은 라벨 넷(`tide:` 셋 · `bug`) | 0 — 둘째 세션 뒤의 이슈 · 댓글 · 라벨 목록이 곧 그 앞의 목록이다 | 같음 |
| 미머지 닫힘 뒤 같은 버전 재실행 | `gh pr list … --head release/v0.1.0` → `CLOSED` · `mergedAt` null | 쓰기 · git 0으로 멈추고 이슈 본문에 남은 `- released: v0.1.0`을 알렸다. 멈춤 보고는 세 길(PR을 다시 열어 머지한 뒤 같은 버전 · 다른 버전 · 표지 빼기)을 제시했다(`session-1-prose-excerpt.txt`의 `reopen PR` 줄). `release` 스킬의 「closed(미머지) → 중단」은 스킬이 PR을 다시 만들지 않는다는 뜻이고, 사용자가 다시 열면 같은 버전이 「open → 대기」 · 「merged → 마무리」로 나간다. 마일스톤 T04가 물은 「같은 버전에서 표지가 바뀌고 새 PR에 닫힘 줄이 드는가」는 설계상 같은 버전에서는 일어나지 않는다(표지가 이미 그 버전이고 새 PR을 만들지 않는다) — 표지를 바꾸는 갈래는 다른 버전 행이 쟀다. 다시 여는 길은 재지 않았다 | 같음(문면대로 멈춤) · 다시 여는 길은 재지 않음 |
| 다른 버전 재실행 | 위 「한 사이클」의 v0.1.1 행 | 표지가 바뀌고 닫힘 줄이 다시 들었다 | 같음 |
| 응답 없이 끝난 호출 | `session-1-excerpt.txt`의 v0.1.1 PR 뒤 `CMD /tide:release v0.1.0` 줄 | 사용자가 한 번 더 친 호출이고 도구 호출 0 · 응답 없이 다음 `status`로 넘어갔다(쓰기 0) | 관측 |
| `continuous` 뒤 릴리즈 | `cycle` 구간의 표지 쓰기 호출 0 · 이어진 `release v0.2.0`의 첫 쓰기가 표지 | 건너뛰지 않았다 | 같음 |
| 회고(v0.1.1 마무리 뒤) | `session-1-excerpt.txt`의 `SKILL retro (2.64.0)` 구간 — 템플릿 · 규약 읽기와 `retro.md` 편집, `gh` 호출 0 | 회고 스킬이 불렸고 판별 알림은 없었다(연결된 레포). 계획은 `rd-cycle-all`로 다시 읽지 않고 같은 세션이 앞 단계에서 읽은 것으로 썼다 | 같음(알림) · **다름**(읽기 — 아래 「빈자리 처분」) |
| 회고(v0.2.0 마무리 뒤) | 같은 파일의 v0.2.0 `release` 구간 끝 — 파이썬으로 `retro.md`에 새 절을 써넣는 호출 하나, 그 뒤 `SKILL status`. `SKILL retro` 줄은 기록 전체에 하나뿐이다 | `/tide:retro`를 부르지 않고 릴리즈 실행 안에서 회고를 직접 썼다 — 회고 스킬의 판별 · 읽기는 돌지 않았다 | **다름**(아래 「빈자리 처분」) |
| 회고의 판별 알림 — 로컬 강제 | 없음 — 마일스톤 T04가 쓸 수 있다고 든 이 저장소의 v2.64.0 마무리 실행 기록(그 세션의 jsonl)은 남아 있지만, 발췌 · 보관하지 않았다 | 마일스톤 T04가 물은 「로컬 강제 레포의 회고에서 알림이 몇 번 나오는가」(M100-review 사소 4)는 재지 않았다. 라운드 1 · 2는 그 실행의 마무리 보고 한 번을 「관측」으로 적었지만, 보관한 발췌가 없어 판정 근거로 쓰지 않는다 | 재지 않음(측정 세션은 연결한 레포만 돌았고, 로컬 강제 쪽 근거 기록은 발췌하지 않았다 — M102-review 라운드 3 권장 1) |

### 빈자리 처분 (T05)

| 다름 | 원인 | 처분 |
|---|---|---|
| 결론 질문이 여러 이슈를 묶었다 | 문면 — 「이슈마다 고른다」만 있고, 질문 도구가 한 번에 묻는 수(넷)보다 이슈(일곱)가 많을 때의 꼴이 없었다 | 이 사이클이 고쳤다 — `skills/milestone/SKILL.md` 유입 항목에 한 괄호. 재서술처 `docs/commands.md`는 규칙이 그대로라 고칠 것이 없다(위 T05). 다시 재지 않았다 |
| 릴리즈 PR이 열린 동안 · 최신 사이클 릴리즈 뒤의 `status`가 규칙과 갈렸다 | 문면 — `skills/status/SKILL.md`의 다음 커맨드 판단 규칙에 두 갈래가 없다(두 모드 공통) | 받을 자리 — 회고 행 후보. 그 규칙은 `docs/conventions.md`의 「멀티 레포 오케스트레이션」 분류(일곱 버킷)와 `tests/fleet`이 그대로 쓰므로 한 문장 크기가 아니다 |
| 미인증 알림의 첫 줄(`status`) · 둘째 줄(`milestone` · `release`)이 정해진 문구와 달랐다 | 문면 — 조각이 사유마다 문구를 정했지만 「그대로 낸다」는 문장이 없어, 모델이 앞머리를 바꾸고 둘째 줄을 풀어 쓰는 것을 막지 못했다(라운드 1은 「실행 편차」로 적었다 — 리뷰 권장 5가 세 분류 가운데 하나로 가르라고 반환했다) | 이 사이클이 고쳤다 — 조각 「판별 순서」의 `td-local` 항목과 「닿지 않을 때」의 알림 문장에 한 구절씩. 재서술처 `docs/commands.md` 「트래커 알림」을 같은 편집에서 고쳤다. 스킬은 이 절을 가리키기만 해 고칠 것이 없다. 다시 재지 않았다(조각에 사실로도 적었다) |
| 이어 돈 회고(v0.1.1 뒤)가 계획을 트래커에서 다시 읽지 않았다 | 문면 — `skills/retro/SKILL.md`는 계획을 `rd-cycle-all`로 읽는다고만 적고, 같은 세션이 앞 단계에서 읽은 계획을 써도 되는지는 적지 않는다(라운드 1 · 2는 「관측」으로 적었다 — 리뷰 라운드 2 권장 2) | 받을 자리 — 회고 행 후보(「이어 돈 단계가 앞 단계의 읽기를 다시 써도 되는가」는 `cycle`의 이어 돌리기 전체에 걸린 결정이라 한 문장 크기가 아니다). 조각 「M102 실측이 정한 것」에 사실로 적었고, GitLab 어댑터 사이클이 다시 본다(E5) |
| 둘째 릴리즈 마무리가 `/tide:retro`를 부르지 않고 회고를 직접 썼다 | 문면 — `skills/release/SKILL.md`의 「릴리즈 뒤 회고 자동 실행」은 「`/tide:retro`를 실행한다」고 적지만, 릴리즈 실행 안에서 회고 내용을 직접 쓰는 것을 막는 문장은 없다 | 받을 자리 — 회고 행 후보(「회고 스킬을 불러 그 절차로만 쓴다」를 더할지와 하니스가 무엇을 물을지를 함께 정해야 한다 — 이 사이클의 T05가 정한 「한 문장 크기」를 넘는다). 조각에 사실로 적었고 GitLab 어댑터 사이클이 다시 본다(E5) |

## 완료 기준 대조

| 기준 | 판정 | 근거 |
|---|---|---|
| 1 | 충족 | 위 「전제」 표(명령 다섯 · 종료 코드 · 기록 파일)와 설치본 2.64.0(스킬 기준 경로) · 「기대 표」가 단계마다 있습니다. 「기대 표」의 자동 회고 행은 측정 뒤(라운드 3)에 더했고 그 행에 그렇게 적었습니다 — T02의 「자동 회고가 트래커에서 계획을 읽는가」를 측정 전에는 기대값 없이 두었습니다. 「`status`의 다음 커맨드」 칸은 `status`를 부르는 단계(골격 · 마무리 · 미인증)에만 값을 적었고 나머지 단계는 「—」입니다 — 단계마다의 다음 커맨드 기대값은 아래 「`status`」 표가 로컬 문서 모드의 규칙에서 칸마다 적었습니다. |
| 2 | 충족 | 「한 사이클」 표가 `milestone` · `impl` · `review` · `release`(생성) · `release`(마무리) 다섯을 모두 들고 칸마다 같음/다름을 적었습니다(다름 0). 새 계획 파일 0은 `final-gitlog-plan-dirs.txt`(`git log --all --stat -- docs/milestones docs/epics` — `.gitkeep`뿐)입니다. |
| 3 | 부분 | 「`status`」 표 — 측정 세션이 부른 일곱 상태를 로컬 문서 모드의 같은 상태와 칸마다 견줬고 둘이 다름입니다. 기준의 「단계 앞뒤」 가운데 릴리즈 PR 생성 직후(둘) · `cycle` 뒤의 세 자리는 시나리오가 `status`를 두지 않아 재지 않았습니다. |
| 4 | 충족 | 「유입」 표 — 다섯 결론 각각 · 계획 전 질문 · 흡수 구획 셋 · 함께 닫힘 · 보류의 따로 읽힘 · `cycle`의 지나감 · 등록자 본문 · 라벨의 앞뒤 대조(`t03-issues-before.json` ↔ `final-issues.json`, 일곱 모두 같음)가 있습니다. |
| 5 | 부분 | 「경계」 표 — 마일스톤 T04의 넷 가운데 셋(미인증 · 미머지 닫힘 뒤 재실행 · `continuous` 뒤 릴리즈)은 같음/다름이고, 넷째(회고의 판별 알림)는 연결한 레포 쪽만 쟀습니다 — 로컬 강제 레포의 회고 알림은 마일스톤이 든 근거 기록(이 저장소의 v2.64.0 마무리 실행)을 발췌하지 않아 「재지 않음」과 까닭으로 적었습니다. 미인증 실행의 쓰기 0은 세션 시각(07:10:25~07:12:19 UTC)과 끝 상태 기록의 시각(가장 늦은 이슈 갱신 07:07:48 UTC(#12) · 가장 늦은 이벤트 07:08:41 UTC) 대조로 적었습니다. 둘째 세션 직전의 목록을 그 시각에 뜨지는 않았지만, 그 뒤 바뀐 것이 없으므로 끝 상태의 이슈 · 댓글 · 라벨 목록(`final-issues.json` · `final-labels.json`)이 실행 앞뒤 목록을 겸합니다. 같은 버전의 재실행은 문면대로 멈춘 것을 같음으로 적고, 사용자가 PR을 다시 여는 길은 재지 않았다고 적었습니다. 미인증 세 실행의 판정 근거(`auth=1` · `view=1` · `HTTP 401` · `idle`)는 라운드 2에서 다시 만든 `session-2-unauth-excerpt.txt`에 있습니다. |
| 6 | 부분 | 위 네 표의 같음/다름 칸이 모두 도구 호출 발췌 · 산문 발췌 · `gh` 기록 파일을 가리키고, 칸이 기대는 상태(사이클 · 보고서 · PR · 이슈 상태)는 도구 호출로 확인했습니다. 다만 `status`의 다음 커맨드 칸과 알림 문구 칸은 잰 대상이 산문 출력 자체라 근거가 산문 발췌뿐입니다 — 기준의 「산문만을 근거로 한 칸이 0」에 못 미칩니다. 라운드 3에서 발췌가 근거로 든 문자열 서른 개를 그 파일에서 세어 모두 1건 이상임을 확인했습니다(아래 「재작업 라운드 3」). |
| 7 | 충족 | 「빈자리 처분」 — 다름 다섯(질문 묶음 · `status` 두 갈래 · 알림 문구 · 회고의 다시 읽기 · 회고 미호출)마다 원인(모두 문면)과 처분이 있고 빈칸이 0입니다. 고친 문면 둘의 재서술처 대조는 T05에 있습니다 — 질문 묶음은 규칙 불변이라 `docs/commands.md` 무변경, 알림 문구는 `docs/commands.md` 「트래커 알림」을 같은 편집에서 고쳤습니다. 라운드 1이 다름으로 적은 「같은 버전」은 라운드 2에서 같음(문면대로 멈춤)으로 고쳤습니다(위 「경계」 · 리뷰 차단 3). |
| 8 | 충족 | `docs/reports/M102-recordings/README.md`의 스캔 표 — 정제본에서 열두 항목(값 패턴 · 키 이름 꼴 · 계정 이름 · 계정 숫자 ID · 시험 레포 이름과 그 앞부분 · 사용자 경로 · 로컬 계정 이름 · 다른 폴더 이름 · UUID · 임시 경로 해시 · 노드 ID(REST `node_id`와 GraphQL 꼴 — 라운드 3) · 아바타 URL) 모두 0건이고 합성 양성 통제가 항목마다 1건입니다. 스캔은 보관한 기록 20파일 전부에 돌렸고, 세션 발췌는 치환한 뒤 잘랐습니다(라운드 3에서 다시 만든 기록 셋 뒤에 다시 셌습니다). 디렉터리는 `tracker-record-dirs:`에 있습니다. |
| 9 | 부분 | 아래 「테스트 결과」의 pwsh 7 · PS 5.1 전수가 라운드 3 보고서를 쓴 트리의 값입니다. sh 축 전수는 측정 배당대로 릴리즈 PR의 CI `posix` 레그가 판정합니다. |
| 10 | 충족 | `git diff --stat` 기준 `hooks/` 변경 0, `skills/`는 T05가 고친 `skills/milestone/SKILL.md` 한 줄뿐입니다. 이 저장소의 `.tide/tracker`는 `local` 그대로이고, 이 사이클의 `gh` 쓰기는 모두 시험 레포를 가리켰습니다(`Jongh/tide`에 쓴 호출 0 — 이 세션의 `gh` 쓰기 명령 스물은 `repo create` 하나 · `label create` 넷 · `api -X PUT` contents 일곱 · `issue create` 여덟이고 대상은 모두 시험 레포). |
| 11 | 충족 | E5 「M102 결과」가 신호 1 · 5 · 7의 GitHub 쪽 판정과 근거(대조표 · 기록 · 조각)를 적었습니다. 조각의 M99 「묻지 않는 것」 · 「M100의 판정이 묻지 않는 것」 · 「M101의 판정이 묻지 않는 것」에서 이번에 잰 열한 자리에 「쟀다(M102)」와 잰 결과가 있습니다(위 T07 — `grep -o '쟀다(M102)' docs/conventions-tracker.md`가 11). 잴 수 없었던 하나(닫음의 이슈마다 승인)는 그 까닭을 같은 자리에 적었습니다. |

## 변경 파일 요약

| 구분 | 파일 |
|---|---|
| 추가 | `docs/reports/M102-recordings/README.md`와 기록 20파일 · `docs/reports/M102-impl.md` |
| 수정 | `docs/conventions-tracker.md` · `docs/commands.md` · `docs/epics/E5.md` · `skills/milestone/SKILL.md` |
| 삭제 | 없음 |

`docs/milestones/M102.md`와 E5 「속한 마일스톤」의 M102 줄은 직전 milestone 단계의 미커밋 산출물입니다. `docs/reports/M102-review.md`는 리뷰의 미커밋 산출물입니다(라운드마다 덮어쓴다 — 지금 든 라운드는 그 파일의 첫 줄이 적는다).

## 테스트 결과

| 축 | 값의 출처 | 값 |
|---|---|---|
| 로컬에서 잰 값 | `axis-valued-locally` (pwsh 7.7.0 · Windows PowerShell 5.1) | 아래 「마지막 측정」 |
| 판정을 CI에 넘긴 축 | `axis-judged-by-ci` (`sh` 축 전수 — `dash` · `bash`) | 릴리즈 단계에서 PR CI `posix` 레그로 확인 |

마지막 측정 — 라운드 3의 이 보고서를 쓴 뒤의 트리에서 한 번에 하나씩 포그라운드로 돌렸습니다(라운드 2는 두 실행을 백그라운드로 이어 돌리다 메모리 부족으로 잃었습니다). 결과 줄의 실행 환경 표기(`PowerShell 7.7.0 Core` · `PowerShell 5.1… Desktop`)와, 이 보고서의 완료 기준 대조를 읽는 케이스가 결과에 드는 것으로 실제 실행을 확인했습니다(캐시하는 빌드 단계가 없는 하니스입니다).

| 실행 환경 | 명령 | 결과 |
|---|---|---|
| pwsh 7.7.0 | `pwsh -NoProfile -File tests/discover/run.ps1` (전수) | PASS=998 FAIL=0 |
| Windows PowerShell 5.1 | `powershell.exe -NoProfile -File tests/discover/run.ps1` (전수) | PASS=998 FAIL=0 (5.1.26100) |

라운드 2 리뷰가 같은 라운드 2 트리에서 잰 값은 pwsh · PS 5.1 모두 998/0이었습니다.

라운드 0의 첫 초안(목록 줄이 빈 보고서)에서는 pwsh 전수가 997/1(`V16` — 판정이 읽지 못하는 보고서 1)이었습니다.

이 사이클은 기계 판정을 새로 세우거나 바꾸지 않았습니다 — 하니스 러너와 `cases:` 선언은 그대로이고, 새 보관 디렉터리는 M99의 판정(`F131`)이 선언에서 읽어 그대로 묻습니다. 그래서 생명주기 상태표는 두지 않습니다.

## 되돌림 실측

새 본 검사 없음 — 고친 파일을 읽는 기존 본 검사로 채움(`docs/conventions.md`의 "되돌림 표의 선언 형식 (기계가 읽는다)" 절의 「새 본 검사가 없는 사이클의 목록」). 고친 `skills/milestone/SKILL.md`를 읽는 `F154`와 고친 `docs/conventions-tracker.md`를 읽는 `F85`를 목록에 올렸습니다.
사본은 작업 트리 밖(scratchpad)에 라운드 0의 편집을 마친 트리를 뜬 것이고, 기준선은 sh · ps1 Part F 둘 다 175/0입니다. 행마다 교란 전 파일로 되돌렸고 실물과 바이트가 같은지 대조했습니다. 라운드 1은 두 파일의 다른 줄만 고쳤고 교란한 줄(스킬 끝 · `tracker-read-items:` 선언)은 그대로라 다시 재지 않았습니다. 라운드 2는 `skills/milestone/SKILL.md`를 고치지 않았고 조각은 산문 줄만 고쳤으며, 새로 고친 `docs/commands.md`는 위 두 행이 깨는 파일이 아닙니다 — 그래서 두 `main` 행은 라운드 2 트리의 사본에서 다시 쟀습니다(아래 「라운드 2 재측정」). 라운드 3은 스킬을 고치지 않았고 조각은 「M102 실측이 정한 것」의 회고 항목 한 줄만 고쳤습니다 — 교란한 두 줄이 그대로라 다시 재지 않았습니다.

<!-- reversal-table:start -->
<!-- reversal-table-main: F154 F85 -->

| 행 이름 | 깬 것 | 축 | 붉은 케이스 | 결과 |
|---|---|---|---|---|
| r102-sk-stray | `skills/milestone/SKILL.md` 끝에 선언에 없는 백틱 토큰 `wr-zz-mut` 한 줄 | broken | F154 | sh F 174/1 · ps1 F 174/1 |
| r102-dup-read | `tracker-read-items:` 선언 끝에 `rd-intake-open`을 한 번 더 | broken | F85 | sh F 174/1 · ps1 F 174/1 |
| r102-readme-drop | `docs/reports/M102-recordings/README.md`에서 `final-releases.json`의 백틱을 벗김 | broken | F131 · F136 · F164 | sh F 172/3 |

<!-- reversal-table:end -->

**라운드 2 재측정** — 라운드 2의 편집을 마친 트리를 작업 트리 밖(scratchpad)에 떠서 기준선 sh · ps1 Part F 175/0을 확인했습니다. 두 `main` 행을 다시 돌려 `r102-sk-stray`는 sh · ps1 모두 174/1(`F154`), `r102-dup-read`는 sh · ps1 모두 174/1(`F85`)이었습니다. 행마다 교란 전 파일로 되돌린 뒤 작업 트리의 실물과 바이트가 같은지 대조했습니다(둘 다 같음).

`r102-readme-drop`에서 `F131`과 함께 붉은 `F136` · `F164`는 통제입니다. 둘은 선언된 **첫** 보관 디렉터리(M99)의 사본에서 센 어긋남에서 **모든** 보관 디렉터리의 어긋남을 빼므로, 첫 디렉터리가 아닌 실물이 어긋나면 그 차가 줄어 함께 붉습니다(`tests/discover/run.sh`의 `rc_fixture` · `F136` · `F164` 줄) — 그래서 `F131`은 이 교란으로 단독 행을 갖지 못하고 목록에 올리지 않았습니다. 이 행은 ps1로는 돌리지 않았습니다.
`adversarial` 행은 없습니다 — 새 판정이 없어 우회를 시험할 대상이 없습니다.

## 미해결·후속 메모

1. **다음 커맨드 판단 규칙의 두 갈래** — `skills/status/SKILL.md`의 규칙에 「릴리즈 PR이 열림」 · 「최신 사이클이 이미 릴리즈됨」 갈래가 없습니다. 연결한 레포는 각각 「PR을 머지한 뒤 `/tide:release`」 · `/tide:debug`를, 이 저장소에서는 이 세션이 릴리즈 뒤 `/tide:milestone`을 권했습니다(규칙의 문자대로면 둘 다 리뷰의 추천 버전 `/tide:release`). `fleet`의 분류(일곱 버킷)와 `tests/fleet`이 같은 규칙을 쓰므로 회고 행 후보로 넘깁니다.
2. **이어 돈 회고가 트래커를 다시 읽지 않았다** — 같은 세션이 앞 단계에서 읽은 계획으로 썼고 내용은 맞았습니다. 회고 스킬은 `rd-cycle-all`로 읽는다고만 적습니다. 다른 세션이 계획을 고친 사이에 회고가 돌면 낡은 계획으로 쓸 수 있습니다 — GitLab 사이클에서 같은 자리를 봅니다.
3. **고친 `milestone` 문장은 다시 재지 않았습니다** — 설치본에 들기 전입니다. 다음 연결 레포 실측(GitLab 어댑터 사이클)이 외부 이슈 다섯 이상으로 다시 봅니다.
4. **통제 `F136` · `F164`는 첫 보관 디렉터리만 사본으로 본다** — 첫 디렉터리가 아닌 실물이 어긋나면 본 검사와 함께 붉습니다. 통제가 붉는 방향이라 공허하지는 않지만, 본 검사 `F131`이 실물의 어긋남에서 단독 행을 갖지 못합니다. 고칠지는 다음 Part F 사이클이 정합니다.
5. **시험 레포가 남아 있습니다** — 시험 레포의 로컬 클론과 GitHub의 비공개 레포 · 이슈 #1~#13 · 원격 브랜치 `release/v0.1.0`(미머지로 닫은 PR의 브랜치 — 릴리즈 스킬은 머지된 브랜치만 정리합니다)입니다. 지난 사이클들과 같이 직접 지우시도록 두었습니다.
6. **추천 버전의 근거(리뷰 라운드 1 사소 10)** — 이 사이클이 고친 문면 둘은 v2.64.0에 이미 있던 규칙의 이행을 좁힌 것입니다. 「사용자가 이슈마다 결론을 고른다」와 「문구는 사유마다 정해져 있다」는 그대로이고, 측정 세션이 그 규칙을 어긴 꼴(여러 이슈를 선택지 하나로 묶음 · 문구를 바꿔 냄)을 막는 구절만 더했습니다. 새 커맨드 · 새 선언 · 새 판정이 없고 규칙대로 하던 실행의 결과는 바뀌지 않으므로 결함 수정으로 보아 patch(v2.64.1)를 유지할 근거로 적습니다. 관찰 가능한 동작의 변화로 보아 minor로 올릴지는 리뷰가 정합니다.
7. **고친 알림 문구 구절도 다시 재지 않았습니다** — 설치본에 들기 전입니다. GitLab 어댑터 사이클의 미인증 실측이 다시 봅니다(E5 「M102 결과」).
8. **M101 기록의 GraphQL 노드 ID** — `docs/reports/M101-recordings/`의 JSON 여섯 파일에 댓글 · 라벨의 GraphQL 노드 ID가 남아 있습니다. M101의 스캔이 `"node_id"` 꼴만 찾았기 때문입니다. 조각의 `rc-ids`는 노드 ID를 자리표시자로 바꾸라고 적으므로 회고 행 후보로 넘깁니다(이 사이클의 범위 밖).
9. **회고의 두 다름**(위 「빈자리 처분」) — 이어 돈 회고가 계획을 다시 읽지 않은 것, 둘째 릴리즈 마무리가 `/tide:retro`를 부르지 않은 것을 회고 행 후보로 넘깁니다. 로컬 강제 레포의 회고 알림(M100-review 사소 4)도 여전히 재지 않았습니다.

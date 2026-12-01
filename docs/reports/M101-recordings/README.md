# M101 실측 기록 (정제본)

M101-T04에서 비공개 GitHub 시험 저장소(`tide-tracker-probe`)에 외부 이슈 여덟을 만들고, 유입의 읽기 표 · 쓰기 표의 명령으로 후보를 읽고 선별 결론마다 한 번씩 쓴 뒤 닫힘의 두 경로를 잰 결과다.
대조표는 `docs/reports/M101-impl.md`가 든다. 읽기 · 쓰기 항목의 이름과 표는 `docs/conventions-tracker.md`의 `tracker-read-items:` · `tracker-write-items:` 선언과 그 소절이, 선별 결론은 같은 조각의 `tracker-intake-verdicts:` · `tracker-intake-writes:`가, 보관 절차의 이름은 `tracker-record-steps:`가 든다.

실측 환경은 Windows 11 · Git Bash · `gh` 2.94.0이고 날짜는 2026-11-30이다. 명령은 표에 적힌 그대로이되 저장소는 사본 루트 대신 `-R {owner}/tide-tracker-probe`로 가리켰다. **표의 명령을 손으로 돌린 것이고 스킬을 돌린 것이 아니다.**
커밋과 브랜치는 `git`이 아니라 `gh api`(git refs · contents)로 만들었다 — impl 단계에서는 가드가 `git` 쓰기를 막는다. 닫힘 줄이 든 커밋이 기본 브랜치에 닿는다는 점이 tide의 릴리즈 push와 같다.

이슈 번호: 외부 이슈 X1 = 9 · X2 = 10 · X3 = 11(`bug`) · X4 = 12 · X5 = 13(`tide:backlog`) · X6 = 14 · Y1 = 15 · Y2 = 16, 사이클 이슈 M6 = 17 · M7 = 18, PR = 19, 에픽 이슈 E1 = 1(M99가 만든 것).

## 보관 절차를 어떻게 밟았는가

- **`rc-raw`** — 명령의 표준 출력 · 표준 오류를 파일로 바로 받았다. JSON을 읽어 다시 쓰지 않았고 정제는 문자열 치환으로만 했다. 치환 전후에 JSON 파일마다 최상위 꼴(객체 · 배열과 그 길이)이 같은지 대조했다.
  빈 쪽 출력은 파일로 두지 않았다.
- **`rc-scan`** · **`rc-ids`** · **`rc-control`** — 스캔 항목마다 정제 전 원본에서의 건수와 정제본에서의 건수, 양성 통제를 따로 적는다.

| 스캔 항목 | 무엇을 찾는가 | 정제 전 원본 | 정제본 | 합성 양성 통제 | 바꾼 값 |
|---|---|---|---|---|---|
| 값 패턴 | `gh?_…` · `github_pat_…` · `glpat-…` 꼴의 토큰 값 | 0 | 0 | 1 | `TOKEN-MASKED` |
| 키 이름 꼴 | 이름에 `token` · `secret` · `password` · `passwd` · `private_key` · `api_key`가 든 JSON 키의 비어 있지 않은 문자열 값 | 0 | 0 | 1 | 해당 없음 |
| 계정 이름 | GitHub 계정 문자열(대소문자 무시) | 537 | 0 | 1 | `placeholder1` |
| 계정 숫자 ID | 계정의 숫자 ID와 같은 수(앞뒤가 숫자가 아닌 자리) | 34 | 0 | 1 | `1` |
| 노드 ID | `"node_id":"…"`의 값과, GraphQL 노드 ID 꼴(대문자 1~4자 · `_kw` · 영숫자 여섯 자 이상 — 라벨 `LA_…` 등). M101은 앞의 것만 찾았고 GraphQL 꼴은 M103이 더했다(`rf-131`) | 37 + 28 | 0 | 1(`"id":"IC_…"` 꼴) | `NODE` |
| 아바타 URL | `avatars.githubusercontent.com/u/{숫자}` | 17 | 0 | 1 | `https://avatars.example/u` |

- 노드 ID의 37건은 M101이 `"node_id"` 값에서 센 원본 건수다(`intake-14-epic-sub-issues.json` 21 · `intake-20-x4-timeline.json` 16). 28건은 M103이 이 정제본에서 센 GraphQL 꼴 라벨 ID다 — `intake-01-open-list-before.json` 6 · `intake-03-backlog-before.json` 1 · `intake-10-open-list-after.json` 9 · `intake-12-backlog-after.json` 3 · `intake-16-deferred-x3.json` 2 · `intake-23-open-list-final.json` 7. M103은 이 여섯 파일을 바이트로 읽어 값만 `NODE`로 바꿨고, 바꾼 뒤 같은 명령으로 0건 · 합성 통제 한 줄로 1건을 확인했다. 여섯 파일 모두 JSON으로 읽히고 바꾸기 전과 꼴(원소 1개 배열 포함 · 배열 길이)이 같다. 저장소 이력에는 옛 값이 남아 있다(이력은 다시 쓰지 않는다). 시험 저장소는 이미 지워졌다.
- 값 패턴과 키 이름 꼴은 원본에서 0건이었다. 그래서 두 항목의 양성은 항목마다 한 줄씩 심은 합성 문자열로만 확인했다. 나머지 넷은 원본에서 양성이었고 합성 통제도 함께 돌렸다.
- **남긴 것**(2026-11-30 사용자 확인) — 저장소 이름 `tide-tracker-probe`, 이슈 · PR 번호(1~19), 이슈 · 댓글 · 이벤트의 숫자 ID, 생성 시각이다. 정제본에 남은 메일 꼴 문자열은 `git@github.com` 하나다(저장소의 SSH 주소).
- 외부 이슈의 제목 · 본문 · 댓글은 이 실측을 위해 만든 문장만이다.

## 후보 읽기 — 선별 전

| 파일 | 항목 | 명령과 상태 |
|---|---|---|
| `intake-01-open-list-before.json` | `rd-intake-open` | `gh issue list --state open --limit 1000 --json number,title,labels,createdAt` — 열린 이슈 열둘(에픽 1 · 사이클 3 · 4 · 5 · 외부 9~16) |
| `intake-02-open-cycles-before.json` | `rd-intake-open` | `gh issue list --label tide:cycle --state open --limit 1000 --json number,body` — 흡수 구획이 든 사이클이 없다 |
| `intake-03-backlog-before.json` | `rd-intake-backlog` | `gh issue list --label tide:backlog --state open --limit 1000 --json number,title,labels,createdAt` — 이슈 13 하나 |

표의 규칙을 적용한 후보는 9 · 10 · 11 · 12 · 14 · 15 · 16이다(`bug` 라벨의 11은 남고, `tide:` 라벨의 1 · 3 · 4 · 5 · 13은 빠진다).

## 선별 결론마다의 쓰기

| 파일 | 항목 | 명령과 상태 |
|---|---|---|
| `intake-04-cycle-create-m6.out.txt` | `wr-cycle-create`(`ti-absorb`) | `gh issue create --title "M6 — …" --label tide:cycle --body-file {본문 파일}` — 본문 끝에 `## 흡수한 이슈`(`- #9` · `- #12`). 종료 코드 0, URL 한 줄. 이어 `wr-epic-attach`로 이슈 1에 매달았다 |
| `intake-05-absorb-comment.out.txt` | `wr-intake-absorb` | `gh issue comment 9 --body-file {댓글 파일}` — 종료 코드 0, 댓글 URL 한 줄. 이슈 12에도 같은 댓글을 달았다(출력은 보관하지 않았다) |
| `intake-06-cycle-create-m7.out.txt` | `wr-cycle-create`(`ti-promote`) | 같은 만들기 명령(제목 `M7 — …`, 흡수 구획은 `- #10` 하나) — 종료 코드 0 |
| `intake-07-promote-comment.out.txt` | `wr-intake-absorb`(`ti-promote`) | `gh issue comment 10 --body-file {댓글 파일}` — 종료 코드 0. 이슈 10의 제목 · 본문 · 라벨은 그대로다 |
| `intake-08-defer-label.out.txt` | `wr-intake-defer` | `gh issue edit 11 --add-label tide:backlog` — 종료 코드 0, URL 한 줄. 이어 `wr-epic-attach`와 같은 두 명령으로 이슈 1의 sub-issue로 달았다 |
| `intake-09-close.out.txt` | `wr-intake-close` | 사유 댓글(`gh issue comment 14 --body-file …`) 뒤 `gh issue close 14 --reason "not planned"` — 종료 코드 0. 표준 출력과 표준 오류를 함께 받았다 |

## 선별 뒤의 되읽기

| 파일 | 항목 | 명령과 상태 |
|---|---|---|
| `intake-10-open-list-after.json` | `rd-intake-open` | 위 목록 명령 — 이슈 14가 빠지고 사이클 17 · 18이 더해졌다 |
| `intake-11-open-cycles-after.json` | `rd-intake-open` | 위 사이클 목록 명령 — 17의 흡수 구획이 9 · 12를, 18의 흡수 구획이 10을 든다 |
| `intake-12-backlog-after.json` | `rd-intake-backlog` | 위 보류 목록 명령 — 13 · 11 |
| `intake-13-cycle-doc-m6.json` | `rd-cycle-doc` | `gh issue view 17 --json number,title,body,state` — 있어야 하는 구획 넷과 흡수 구획이 있다 |
| `intake-14-epic-sub-issues.json` | `rd-epic-open` | `gh api repos/{owner}/{repo}/issues/1/sub_issues` — 2 · 6 · 17 · 11 |
| `intake-15-closed-x6.json` | `wr-intake-close` | `gh issue view 14 --json number,state,stateReason,labels` — 닫힘 · `NOT_PLANNED` · 라벨 없음 |
| `intake-16-deferred-x3.json` | `wr-intake-defer` | `gh issue view 11 --json number,state,labels` — 열림 · `bug` · `tide:backlog` |

표의 규칙을 적용한 후보는 15 · 16뿐이다 — 흡수한 9 · 10 · 12는 열린 사이클의 흡수 구획으로 걸러졌다.

## 릴리즈 표지와 닫힘

| 파일 | 항목 | 명령과 상태 |
|---|---|---|
| `intake-17-cycle-doc-m6-marked.json` | `wr-release-mark` → `rd-cycle-doc` | 표의 명령으로 17 · 18에 표지를 쓴 뒤의 17 — 표지 줄이 `## 메타데이터` 구획 안에 있고 흡수 구획은 그대로다 |
| `intake-18-pr-create.out.txt` | `wr-cycle-close`(`pr` 경로) | `gh pr create --base main --head release/v0.3.0 --title … --body-file {본문 파일}` — 본문에 `Closes #17` · `Closes #9` · `Closes #12` 세 줄. 이슈 12는 그 전에 등록자 역할로 닫아 두었다 |
| `intake-19-after-pr-17.json` | `wr-cycle-close` | `gh pr merge 19 --merge` 뒤 `gh issue view 17 --json number,state,stateReason` — 닫힘 |
| `intake-19-after-pr-9.json` | `wr-cycle-close` | 같은 명령으로 이슈 9 — 닫힘 |
| `intake-19-after-pr-12.json` | `wr-cycle-close` | 같은 명령으로 이슈 12 — 닫힘(먼저 닫힌 그대로) |
| `intake-20-x4-timeline.json` | `wr-cycle-close` | `gh api repos/{owner}/{repo}/issues/12/timeline` — `closed` 이벤트는 하나(등록자 역할의 닫힘)이고 PR은 참조 이벤트만 남겼다 |
| `intake-21-after-push-18.json` | `wr-cycle-close`(push 경로) | 기본 브랜치 커밋 메시지에 `Closes #18` · `Closes #10` 두 줄 — 커밋이 올라간 뒤 이슈 18이 닫힘 |
| `intake-21-after-push-10.json` | `wr-cycle-close` | 같은 커밋 뒤 이슈 10 — 닫힘 |
| `intake-22-after-multi-15.json` | 한 줄 다중 꼴 | 기본 브랜치 커밋 메시지에 `Closes #15, #16` 한 줄 — 이슈 15 닫힘 |
| `intake-22-after-multi-16.json` | 한 줄 다중 꼴 | 같은 커밋 뒤 이슈 16 — 닫힘(쉼표 뒤의 번호도 닫혔다) |
| `intake-23-open-list-final.json` | `rd-intake-open` | 닫힘 뒤의 목록 명령 |
| `intake-24-open-cycles-final.json` | `rd-intake-open` | 닫힘 뒤의 사이클 목록 명령 — 열린 사이클(3 · 4 · 5)에 흡수 구획이 없다. 후보는 0이다 |

## 닿지 않을 때

빈 `GH_CONFIG_DIR`와 빈 `GH_TOKEN`으로 돌렸다(`gh auth logout`은 하지 않았다). 셋 다 종료 코드 4이고 표준 출력은 비어 파일이 없다. 저장소에 쓰인 것이 없다(이슈 15에 댓글 · 라벨이 생기지 않았다).

| 파일 | 항목 | 명령과 상태 |
|---|---|---|
| `intake-25-noauth-list.err.txt` | `rd-intake-open` | 위 목록 명령 — 종료 코드 4 |
| `intake-26-noauth-comment.err.txt` | `wr-intake-absorb` | 위 댓글 명령 — 종료 코드 4 |
| `intake-27-noauth-label.err.txt` | `wr-intake-defer` | 위 라벨 명령 — 종료 코드 4 |

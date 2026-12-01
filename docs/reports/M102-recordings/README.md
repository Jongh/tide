# M102 실측 기록 (정제본)

M102-T01~T04에서 비공개 GitHub 시험 레포(`{repo}`)에 `.tide/tracker` = `github`을 두고, 설치본 2.64.0의 스킬로 두 사이클(M1 · M2)과 유입 선별 · 미인증을 돈 기록이다.
대조표는 `docs/reports/M102-impl.md`가 든다. 읽기 · 쓰기 항목의 이름과 표는 `docs/conventions-tracker.md`의 "트래커 계약" 절이 든다.

실측 환경은 Windows 11 · Claude Code 대화형 세션 둘(사용자가 커맨드를 치고 질문에 답했다) · `gh` 인증은 keyring이고 날짜는 2026-11-30이다. **M97~M101과 달리 표의 명령을 손으로 돌린 것이 아니라 스킬이 돌렸다.**

이슈 번호: 에픽 E1 = 1 · 외부 이슈 2 · 3(흡수) · 4(승격) · 5(보류) · 6(debug) · 7(닫음) · 8(`bug` · 고르지 않음) · 사이클 M1 = 9 · M2 = 12 · 릴리즈 PR 10(미머지 닫힘) · 11(v0.1.1) · 13(v0.2.0).

## 세션 발췌의 범위

측정 세션의 jsonl에서 네 파일을 냈다. 사용자 프롬프트 원문은 싣지 않는다.

- **도구 호출 발췌**(`session-1-excerpt.txt` · `session-2-unauth-excerpt.txt`) — 스킬이 불린 자리(`SKILL {이름} ({설치본 버전})` — 버전은 스킬 기준 경로에서 읽었다), 도구 호출마다 `$ {명령} [ERR] | {결과}`(`ERR` — 도구가 0이 아닌 종료로 끝났다), `milestone`이 던진 질문과 선택지. 마일스톤 T06은 「명령과 종료 코드만」을 적었는데, 결과 앞부분까지 넓혔다 — 쓰기 0 · 종료 코드(`auth=1` · `view=1` 같은 출력) · `.tide/phase` 값 · `closingIssuesReferences` 같은 대조 근거가 결과에 있다.
- **산문 발췌**(`session-1-prose-excerpt.txt` · `session-2-unauth-prose-excerpt.txt`) — 대조표가 산문 출력에 기대는 칸(다음 커맨드 · 판별 알림 줄 · 멈춤 줄 · `cycle`의 후보 보고 · PR이 열린 동안의 표지 읽기 · 선별 전 외부 이슈 수 · 닫힌 PR 뒤의 멈춤 보고)의 근거로, 어시스턴트 출력에서 그 낱말(`Next:` · `다음:` · `트래커` · `Tracker` · `Outside issues` · `outside issue` · `only listed` · `already says` · `unsorted` · `멈췄` · `멈춥` · `번호` · `M1부터` · `backlog` · `외부 이슈` · `reopen PR`)이 든 문장만 골랐다. 스킬마다 `SKILL` 줄로 구간을 가른다.
- **줄은 LF로만 가른다** — 세션 jsonl에서 뽑은 타임라인을 바이트로 읽어 LF에서만 가르고, 값 안의 CR은 뽑을 때 줄바꿈으로 접어 ` / `로 이었다. 라운드 1은 타임라인을 텍스트 모드로 읽어 결과 안의 CR(Windows 명령 출력 · `gh` 오류 본문)에서도 줄을 갈랐고, 갈린 뒷조각을 버려 미인증 세션의 판정 근거(`auth=1` · `view=1` · `HTTP 401` · `idle`)가 발췌에서 빠졌다(M102-review 라운드 1 차단 1). 지금은 그 넷이 `session-2-unauth-excerpt.txt`에 있다.
- **치환한 뒤 명령과 결과를 따로 자른다** — 원문 전체에 아래 치환을 다 한 다음, 명령은 1200자, 결과는 명령이 `gh` · `git`을 부르면 1200자 · 그 밖(규약 문서 읽기 · 테스트 등)은 300자에서 자른다. 질문 · 선택지 · 답 줄은 2000자다 — 라운드 2는 420자에서 잘라 답 줄(`ASK-ANSWER`)의 넷 가운데 첫째만 남았다(M102-review 라운드 2 차단 1). 지금 가장 긴 답 줄은 863자로 창 안이다. 라운드 0은 자른 뒤 치환해, 잘린 이름 조각(레포 이름의 앞부분 · 다른 폴더 이름)이 스캔을 비켜 갔다(M102-review 라운드 0 차단 1).
- **발췌가 버리는 것** — 사용자 프롬프트 원문 · 스킬 본문 · 도구 결과의 창 밖(규약 문서를 읽은 결과는 대부분 300자 밖이다 — 그 결과는 대조 근거로 쓰지 않는다) · 키워드가 없는 산문 문장 · Write · Edit 호출의 내용(경로와 `ERR`만 남는다). 라운드 2는 「근거가 창 안에 있는지 다시 확인했다」고 적었지만 줄 종류마다 세지 않아 답 줄의 잘림을 놓쳤다. 라운드 3은 대조표가 발췌를 근거로 든 문자열 서른 개를 그 파일에서 하나씩 세어 모두 1건 이상임을 확인했다(목록은 `docs/reports/M102-impl.md` 「재작업 라운드 3」).

## 보관 절차를 어떻게 밟았는가

- **`rc-raw`** — 명령의 출력을 파일로 바로 받았다. 정제는 문자열 치환으로만 했고, JSON 파일마다 치환 전후의 최상위 꼴(배열 · 객체와 그 길이)이 같은지 대조했다. `final-issue-events.json`은 `gh api … --jq`의 출력이다(명령이 고른 필드만 받았다).
- **`rc-scan`** · **`rc-ids`** · **`rc-control`** — 스캔 항목마다 정제 전 원본에서의 건수와 정제본에서의 건수, 합성 양성 통제를 따로 적는다. 세션 발췌의 원본 건수는 자르기 전 전체 타임라인에서 센 값이다. 산문 발췌는 원본이 같은 타임라인이라 원본 칸을 따로 세지 않았다.

| 스캔 항목 | 무엇을 찾는가 | 정제 전 원본 | 정제본 | 합성 양성 통제 | 바꾼 값 |
|---|---|---|---|---|---|
| 값 패턴 | `gh?_…` · `github_pat_…` · `glpat-…` 꼴의 토큰 값 | 0 | 0 | 1 | `TOKEN-MASKED` |
| 키 이름 꼴 | 이름에 `token` · `secret` · `password` · `passwd` · `private_key` · `api_key`가 든 JSON 키의 비어 있지 않은 문자열 값 | 0 | 0 | 1 | 해당 없음 |
| 계정 이름 | GitHub 계정 문자열(대소문자 무시 — 다른 폴더 이름 안의 것 포함) | 90 | 0 | 1 | `placeholder1` |
| 계정 숫자 ID | 작성자 객체의 `login` · `id` 짝 | 0 | 0 | 1 | `1` |
| 시험 레포 이름과 그 앞부분 | 레포 이름 전체와, `tide-p`부터 한 글자씩 늘린 모든 앞부분 | 201 | 0 | 1(`…/tide-p`) | `{repo}` |
| 사용자 경로 | 사용자 홈 디렉터리 경로(드라이브 · `/c` 꼴) | 115 | 0 | 1 | `{home}` |
| 로컬 계정 이름 | 홈 경로 밖의 로컬 계정 이름(`ls -la`의 소유자 열 등 — 낱말 단위) | 161 | 0 | 1 | `{user}` |
| 다른 폴더 이름 | 시험 레포 옆의 다른 비공개 폴더 이름(`ls -d ../*/` 출력) — 앞부분 포함 | 6 | 0 | 1(이름 중간에서 잘린 폴더 이름 꼴) | `{sibling}` |
| 세션 · 파일 UUID | `8-4-4-4-12` 꼴의 UUID | 26 | 0 | 1 | `{uuid}` |
| 임시 경로 해시 | 세션 임시 디렉터리의 16자리 해시 | 22 | 0 | 1 | `claude/{tmp}` |
| 노드 ID | `"node_id":"…"`의 값과, GraphQL 노드 ID 꼴(대문자 1~4자 · `_kw` · 영숫자 여섯 자 이상 — 댓글 `IC_…` · 라벨 `LA_…` 등). 라운드 2까지는 앞의 것만 찾아 GraphQL 꼴 열한 개가 `final-issues.json`에 남았다(M102-review 라운드 2 권장 4) | 15 | 0 | 1(`"id":"IC_…"` 꼴) | `NODE` |
| 아바타 URL | `avatars.githubusercontent.com/u/{숫자}` | 0 | 0 | 1 | `avatars.example/u` |

- 노드 ID 원본 15건은 `final-issues.json` 11 · `t03-issues-before.json` 2 · 세션 발췌 원문 2다. `docs/reports/M101-recordings/`의 JSON 여섯 파일에도 같은 GraphQL 꼴이 남아 있다 — M101의 스캔 패턴도 `"node_id"`만 찾았다. 이 사이클의 범위 밖이라 고치지 않았고 회고 행 후보로 넘긴다(`docs/reports/M102-impl.md` 후속).
- 원본에서 0건인 넷(값 패턴 · 키 이름 꼴 · 계정 숫자 ID · 아바타 URL)의 양성은 항목마다 한 줄씩 심은 합성 문자열로만 확인했다.
- 정제본에 남은 메일 꼴 문자열은 커밋 공동 작성자 줄의 공개 주소다.
- 외부 이슈의 제목 · 본문 · 댓글은 이 실측을 위해 만든 문장만이다.

## 준비 (T01)

| 파일 | 무엇 | 명령과 상태 |
|---|---|---|
| `t01-auth-status.out.txt` | 판별 `td-reach` | `gh auth status` — 종료 코드 0 |
| `t01-repo-view.json` | 판별 `td-reach` | `gh repo view --json nameWithOwner,visibility,defaultBranchRef` — 비공개 · 기본 브랜치 `main` |
| `t01-labels.json` | `tracker-labels:` | `gh label list --json name` — `tide:` 셋(`bug`는 뒤에 만들었다) |
| `t01-epic-open.json` | `rd-epic-open` | `gh issue list --label tide:epic --state open --limit 1000 --json number,title,body` — 에픽 하나 |
| `t01-epic-sub-issues.json` | `rd-epic-open` | `gh api repos/{owner}/{repo}/issues/1/sub_issues` — 빈 배열 |
| `t01-cycle-list.json` | `rd-cycle-latest` | `gh issue list --label tide:cycle --state all --limit 1000 --json number,title,state` — 빈 배열(사이클 없음) |
| `t03-issues-before.json` | 등록자 본문 · 라벨의 앞 | `gh issue list --state all --limit 100 --json number,title,body,labels,state` — 외부 이슈 일곱을 만든 직후 |

## 측정 세션

| 파일 | 무엇 |
|---|---|
| `session-1-excerpt.txt` | 첫 세션(0~26단계)의 도구 호출 발췌 |
| `session-1-prose-excerpt.txt` | 첫 세션의 산문 발췌 |
| `session-2-unauth-excerpt.txt` | 둘째 세션(27~31단계, 틀린 `GH_TOKEN`)의 도구 호출 발췌 — 모두 읽기이고 `gh auth status` · `gh repo view`가 실패한다. 세션의 첫 기록은 07:10:25 UTC, 마지막 기록은 07:12:19 UTC다(jsonl 타임스탬프) |
| `session-2-unauth-prose-excerpt.txt` | 둘째 세션의 산문 발췌 — 알림 줄 · 멈춤 줄 · 번호 경고 |

## 끝 상태

| 파일 | 무엇 | 명령과 상태 |
|---|---|---|
| `final-issues.json` | 이슈 전부 | `gh issue list --state all --limit 100 --json number,title,body,labels,state,stateReason,comments` |
| `final-issue-updated.json` | 미인증 세션의 쓰기 0 | `gh issue list --state all --limit 100 --json number,updatedAt` — 가장 늦은 갱신이 07:07:48 UTC(#12)다 |
| `final-issue-events.json` | 미인증 세션의 쓰기 0 | `gh api repos/{owner}/{repo}/issues/events --paginate --jq …` — 가장 늦은 이벤트가 07:08:41 UTC(`head_ref_deleted`, PR 13) |
| `final-labels.json` | 라벨의 뒤 | `gh label list --json name` — `tide:` 셋과 `bug` |
| `final-epic-sub-issues.json` | `rd-epic-open` | 에픽의 sub-issue — 9(닫힘) · 5(열림) · 12(닫힘) |
| `final-prs.json` | `wr-cycle-close` | `gh pr list --state all --json number,title,state,body,headRefName` — 본문의 `Closes` 줄 |
| `final-releases.json` | 마무리 | `gh release list --json tagName` — v0.2.0 · v0.1.1 |
| `final-gitlog-plan-dirs.txt` | 로컬 계획 문서 | `git log --all --stat -- docs/milestones docs/epics` — `docs/milestones/.gitkeep`(kickoff가 만든 빈 파일)뿐 |
| `final-main-tree.txt` | 기본 브랜치 트리 | `git ls-tree -r --name-only origin/main` |

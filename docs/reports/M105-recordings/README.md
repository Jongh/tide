# M105 실측 기록 (정제본)

M105-T04에서 M104와 같은 자체 호스팅 GitLab 14.9.3 CE의 비공개 시험 프로젝트에 「GitLab 어댑터의 쓰기 표」의 명령을 손으로 돌려 쓰고, 닫힘 경로 둘을 밟은 결과다.
쓰기 항목 대조표 · 닫힘 대조표 · 근거 대조표는 `docs/reports/M105-impl.md`가 든다. 보관 절차의 이름은 `docs/conventions-tracker.md`의 `tracker-record-steps:` 선언이 든다.

실측 환경은 Windows 11 · Git Bash · curl 8.15.0(Schannel) · PowerShell 7.7.0 · Windows PowerShell 5.1이고 날짜는 2026-12-02다. 토큰은 사용자 범위 환경변수에서 셸 변수로만 읽었고 명령 줄 · 파일 · 출력에 값을 쓰지 않았다.

## 보관 절차를 어떻게 밟았는가

- **`rc-raw`** — 응답 본문과 응답 코드를 `curl -w "\n%{http_code}"`로 한 파일에 받았다(쓰기 표의 명령과 같은 꼴이다). PowerShell 두 셸의 만들기 응답은 보관하지 않았다 — 셸이 `curl.exe`의 출력을 콘솔 코드 페이지로 다시 디코드해 받아 한글이 깨진 채 파일에 남았다. 그 두 이슈는 Git Bash로 다시 읽은 응답을 보관한다(아래 `write-02` · `write-03`). 정제본은 마지막 줄(응답 코드)을 떼어 아래 표에 옮기고 본문만 남겼다. JSON을 읽어 다시 쓰지 않았고 정제는 문자열 치환으로만 했다.
- **`rc-scan`** · **`rc-ids`** · **`rc-control`** — 스캔 항목마다 정제 전 원본(보관한 43개 파일의 본문)에서의 건수와 정제본에서의 건수를 따로 적는다. 바꿀 값은 원본 응답의 사용자 객체에서 읽었고 스크립트에 적지 않았다.

| 스캔 항목 | 무엇을 찾는가 | 정제 전 원본 | 정제본 | 바꾼 값 |
|---|---|---|---|---|
| 값 패턴 | `glpat-` 토큰 꼴과 GitLab 러너 등록 토큰 꼴(`GR1348941…`) | 0 | 0 | `TOKEN-MASKED` |
| 키 이름 꼴 | 이름에 `token` · `secret` · `password` · `passwd` · `private_key` · `api_key`가 든 JSON 키의 비어 있지 않은 문자열 값 | 0 | 0 | `TOKEN-MASKED` |
| 계정 이름 | 계정 이름(대소문자 무시)과 표시 이름 | 304 | 0 | `placeholder1` · `Placeholder One` |
| 계정 숫자 ID | 사용자 객체의 `id`와 `author_id` · `creator_id` · `assignee_id` · `closed_by_id` | 71 | 0 | `1` |
| 메일 주소 | 커밋 응답의 작성자 · 커미터 메일 | 2 | 0 | `placeholder1@example.invalid` |
| 아바타 URL | `gravatar.com/avatar/{해시}` | 71 | 0 | `https://avatars.example/u` |
| 사내 호스트 | 인스턴스의 IP 주소 | 272 | 0 | `gitlab.example` |
| 사내 프로젝트 경로 | 시험 프로젝트 이름 | 89 | 0 | `project`(경로는 `placeholder1/project`) |

- **값 패턴 · 키 이름 꼴은 원본에서 0건이다** — 쓰기 응답은 프로젝트 조회와 달리 `runners_token`을 싣지 않는다. 그래서 두 항목의 스캔이 무엇을 잡는지는 원본이 아니라 합성 문자열로만 확인했다. 여덟 항목 모두 그 항목을 한 줄씩 심은 합성 문자열에 돌려 각각 1건을 확인했다.
- 같은 정제본을 다른 도구(PowerShell `Select-String`)로 계정 이름 · IP 앞자리 · 메일 도메인 · 프로젝트 이름 · `gravatar` · 표시 이름의 글자로 다시 훑어 모두 0건이었다.
- **남긴 것**(2026-12-02 사용자 확인) — 프로젝트 숫자 ID, 이슈 번호(`iid`)와 전역 ID, 링크 ID, 댓글 ID, 라벨 ID와 색, 머지 요청 번호와 ID, 시험 프로젝트의 커밋 해시, 생성 · 수정 · 닫힘 시각, 대역 서버의 주소(`127.0.0.1`)다.
- **가짜 어댑터 입력으로 쓸 때 알아 둘 것** — 계정 ID 자리의 `1`은 실제 ID 공간 안의 값이다. 이슈 본문의 한글은 원본 그대로다.

## 쓰기 (쓰기 표의 명령 그대로)

| 파일 | 쓰기 항목 | 응답 코드 | 무엇 |
|---|---|---|---|
| `write-01-cycle-create-bash.json` | `wr-cycle-create` | 201 | Git Bash에서 한글 · 특수 문자 제목과 쓰기 꼴 본문을 파일로 넘긴 만들기. 제목은 원본과 같고 본문은 끝 개행만 벗겨졌다 |
| `write-02-cycle-create-ps51-reread.json` | `wr-cycle-create` | 200 | Windows PowerShell 5.1의 `curl.exe`로 만든(201) 사이클 이슈를 Git Bash로 다시 읽은 응답 — 제목(따옴표 · `&` · `%` · `#`)이 넘긴 파일과 같다. 본문의 `## 흡수한 이슈`가 `#11`을 든다. 닫힘 실측 뒤에 읽어 상태는 `closed`다 |
| `write-03-cycle-create-pwsh7-reread.json` | `wr-cycle-create` | 200 | PowerShell 7의 `curl.exe`로 만든(201) 한글 제목 이슈(외부 이슈의 꼴)를 Git Bash로 다시 읽은 응답 — 제목이 넘긴 파일과 같다. 상태는 `closed`다(머지 요청 경로가 닫았다) |
| `write-04-cycle-list.json` | `rd-cycle-all` | 200 | 만든 직후의 사이클 목록 — 새 이슈가 바로 있었다 |
| `write-05-label-autocreate.json` | 라벨 | 201 | 프로젝트에 없는 라벨을 붙인 만들기 |
| `write-06-labels.json` | 라벨 | 200 | 그 직후 라벨 목록 — 새 라벨이 GitLab이 고른 색과 빈 설명으로 생겼다 |
| `write-07-epic-attach.json` | `wr-epic-attach` | 201 | 에픽 이슈에서 사이클 이슈로 `relates_to` 링크 |
| `write-08-link-blocks.json` | `wr-epic-attach` | 201 | `link_type=blocks`를 넘긴 링크 — 응답의 종류가 `relates_to`다 |
| `write-09-epic-links.json` | `rd-epic-open` | 200 | 링크 뒤의 에픽 링크 목록 |
| `write-10-task-check.json` | `wr-task-check` | 200 | 다시 읽어 같음을 본 뒤 `T01` 줄을 체크해 고쳐 쓴 응답 |
| `write-11-reread-human.json` | `wr-task-check` | 200 | 첫 읽기 뒤 사람이 고친 본문을 다시 읽은 응답 — 첫 읽기와 달라 쓰지 않았다 |
| `write-12-release-mark.json` | `wr-release-mark` | 200 | `## 메타데이터` 끝에 `- released:` 줄을 더해 고쳐 쓴 응답 |
| `write-13-verdict-note.json` | `wr-verdict-note` | 201 | 판정 한 줄 댓글 |
| `write-14-intake-absorb.json` | `wr-intake-absorb` | 201 | 외부 이슈에 흡수 댓글 |
| `write-15-intake-defer.json` | `wr-intake-defer` | 200 | 외부 이슈에 `tide:backlog` 라벨 |
| `write-16-intake-defer-link.json` | `wr-intake-defer` | 201 | 에픽 이슈에서 그 외부 이슈로 링크 |
| `write-17-intake-close-note.json` | `wr-intake-close` | 201 | 닫기 전의 사유 댓글 |
| `write-18-intake-close.json` | `wr-intake-close` | 200 | `state_event=close` — 상태가 `closed`다 |
| `write-19-note-notoken.json` | 인증 | 401 | 토큰 없이 댓글 |
| `write-20-note-badtoken.json` | 인증 | 401 | 틀린 토큰으로 댓글 |

## 닫힘 (`wr-cycle-close`의 커밋 경로와, 기록만 하는 머지 요청 경로)

| 파일 | 경로 | 응답 코드 | 무엇 |
|---|---|---|---|
| `close-01-commit.json` | 커밋 | 201 | 기본 브랜치에 `Closes #{iid}` 세 줄을 든 커밋을 API로 만든 응답 |
| `close-02-commit-cycle.json` | 커밋 | 200 | 열 초 뒤 사이클 이슈 — `closed` |
| `close-03-commit-intake.json` | 커밋 | 200 | 같은 때의 흡수한 외부 이슈 — `closed` |
| `close-04-commit-preclosed.json` | 커밋 | 200 | 미리 닫아 둔 이슈 — 닫힌 시각이 커밋 전과 같다 |
| `close-05-mr.json` | 머지 요청 | 201 | 본문에 `Closes` 두 줄을 둔 머지 요청 |
| `close-06-mr-closes-before.json` | 머지 요청 | 200 | 머지 전 `closes_issues` — 빈 목록 |
| `close-07-mr-merge-first.json` | 머지 요청 | 406 | 첫 머지 — `Branch cannot be merged`(머지 가능 여부 계산 중) |
| `close-08-mr-merge-second.json` | 머지 요청 | 200 | 다시 부른 머지 |
| `close-09-mr-closes-after.json` | 머지 요청 | 200 | 머지 뒤 `closes_issues` — 두 이슈 |
| `close-10-mr-cycle.json` | 머지 요청 | 200 | 머지 뒤 사이클 이슈 — `closed` |
| `close-11-mr-other.json` | 머지 요청 | 200 | 머지 뒤 그 사이클이 흡수한 이슈 — `closed` |
| `close-12-cycle-doc.json` | `rd-cycle-doc` | 200 | 닫힌 뒤의 사이클 목록 — 닫힌 사이클 둘이 각각 `- released:` 줄을 든다 |

## 토큰 범위 (`read_api`만 가진 토큰)

같은 계정의 `read_api` 범위 토큰으로 판별 · 읽기 표의 명령과 쓰기 하나를 돌렸다. 프로젝트 조회(`td-reach`)는 본문을 버리는 꼴이라 응답 코드 200만 남았고 파일은 없다.
읽기 다섯 파일은 `api` 범위 토큰으로 같은 질의를 한 응답과 이슈 번호 · 상태 · 제목 · 본문이 같았다.

| 파일 | 자리 | 응답 코드 | 무엇 |
|---|---|---|---|
| `scope-01-readapi-version.json` | `td-remote` | 200 | `/version` — `version` 14.9.3 |
| `scope-02-readapi-cycles.json` | `rd-cycle-latest` · `rd-cycle-doc` · `rd-cycle-all` | 200 | 사이클 목록 |
| `scope-03-readapi-epics.json` | `rd-epic-open` | 200 | 열린 에픽 목록 |
| `scope-04-readapi-epic-links.json` | `rd-epic-open` | 200 | 에픽 링크 |
| `scope-05-readapi-intake-open.json` | `rd-intake-open` | 200 | 선별 전 외부 이슈 |
| `scope-06-readapi-intake-backlog.json` | `rd-intake-backlog` | 200 | 보류 이슈 |
| `scope-07-readapi-note.json` | `wr-verdict-note` | 403 | `insufficient_scope` — 댓글이 생기지 않았다(`api` 토큰으로 댓글 목록을 읽어 확인) |

## 판별 (대역 서버 — GitLab이 아니다)

판별 절차 표의 `td-remote` 명령(`/version`)을 로컬 대역 서버에 돌린 본문이다. 네 경우 모두 `curl`은 0으로 끝났다.

| 파일 | 응답 코드 | 무엇 |
|---|---|---|
| `detect-01-200-html.txt` | 200 | HTML 본문 — `version` 필드가 없다 |
| `detect-02-200-json.txt` | 200 | `version`이 없는 JSON |
| `detect-03-502.txt` | 502 | 프록시가 낸 꼴의 오류 화면 |
| `detect-04-503.txt` | 503 | 응답하지 않는 인스턴스의 꼴 |

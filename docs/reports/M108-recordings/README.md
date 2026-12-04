# M108 실측 기록 (정제본)

실증 레포는 M107이 준비한 새 비공개 GitHub 레포이고, 연결 설정은 `.tide/tracker`의 `github`이다. 이 디렉터리는 그 레포에서 설치본 2.69.1의 tide 스킬로 사용자가 대본 없이 돌린 실사용 기록이다. 사이클은 셋(M1 · M2 · M3)이고, 셋 다 릴리즈(v0.1.0 · v0.2.0 · v0.3.0)까지 갔다.
대조표는 `docs/reports/M108-impl.md`가 든다. 보관 절차의 이름은 `docs/conventions-tracker.md`의 `tracker-record-steps:` 선언이 든다. 스캔 항목과 양성 통제는 `docs/reports/M107-impl.md` T03의 스캔 표 아홉 행이다.

실사용 날짜는 2026-12-03(시각은 UTC)이다. 세션은 Windows 11의 Claude Code 하나이고, 컨텍스트 압축이 네 번 있었다. 서브에이전트는 열둘이다. 상태 스냅숏은 2026-12-04에 `gh api` 읽기로 받았다. 실증 레포에는 아무것도 쓰지 않았다.

## 파일

| 파일 | 무엇 |
|---|---|
| `session-main-excerpt.txt` | 주 세션 발췌다. 줄 머리 `L{n}`은 원본 jsonl의 줄 번호이고 대조표가 이 번호로 가리킨다. 실리는 줄은 사용자 커맨드(`CMD`) · 불린 스킬과 설치본 버전(`SKILL`) · 압축(`COMPACT`) · 서브에이전트 반환(`HANDBACK`)이다. 도구 호출(`TOOL`)은 `gh` · `.tide/phase` · git 쓰기 · `tracker`가 든 셸 명령과 질문 · 스킬 · 서브에이전트 호출만 싣는다. 결과(`RES`)는 앞 1200자, 질문 결과는 3000자까지 싣는다. 산문(`SAY`)은 커맨드마다 마지막 출력만 3000자까지 싣는다 |
| `session-subagents-excerpt.txt` | 서브에이전트 열둘(`sa-01`~`sa-12`, 시작 순)의 머리 줄이다. 머리 줄은 종류 · 설명 · 시작과 끝 · 줄 수를 든다. 그 아래 `gh` · `.tide/phase` · git 쓰기 호출과 결과 앞부분, 마지막 산문을 싣는다 |
| `probe-git.txt` | 실증 레포의 `git log --oneline`과 `git log --stat`(계획 디렉터리 둘), 기본 브랜치의 `docs/` 트리, 릴리즈 · 문서 커밋의 변경 파일 |
| `state-01-issues.json` | 이슈 목록(`state=all` · PR 포함 7건) |
| `state-02-labels.json` | 라벨 목록 |
| `state-03-pulls.json` | PR 목록(`state=all`) |
| `state-04-releases.json` | 릴리즈 목록 |
| `state-05-tags.json` | 태그 목록 |
| `state-06-workflows.json` | Actions 워크플로 목록(0건) |
| `state-07-issue-edits-graphql.json` | 이슈마다 본문 편집 시각 · 댓글마다 편집 수(GraphQL — 본문 diff는 받지 않았다) |
| `state-issue1-comments.json` · `state-issue3-comments.json` · `state-issue5-comments.json` · `state-issue6-comments.json` | 이슈마다 댓글(판정 댓글 · 흡수 댓글) |
| `state-issue1-timeline.json` · `state-issue3-timeline.json` · `state-issue5-timeline.json` · `state-issue6-timeline.json` | 이슈마다 타임라인(라벨 · 닫힘 · 교차 참조) |
| `state-pr2-checks.json` · `state-pr4-checks.json` · `state-pr7-checks.json` | 릴리즈 PR 머리 커밋의 체크 런(셋 다 0건) |
| `user-memo.txt` | 사용자가 실사용 중에 적은 메모를 줄여 옮긴 것. 사람 이름 · 메일은 원래 없었고, 원문의 차단 설명 두 개는 한 줄로 줄였다 |

## 보관 절차를 어떻게 밟았는가

- **`rc-raw`** — API 응답(`state-*`)은 받은 문자열 그대로 두고 문자열 치환으로만 정제했다. 치환 전후에 파일마다 최상위 꼴(객체 · 배열과 그 길이)이 같은지 대조했고, 22개 파일 가운데 JSON 열여덟이 모두 같았다. 세션 발췌는 jsonl에서 줄 종류마다 뽑았다. 값 안의 CR은 지웠고 줄바꿈은 `⏎`로 바꿨다. 시스템 줄 · 첨부 줄(훅이 낸 문장과 도구 목록이 여기 든다) · 파일 읽기 · 쓰기 도구의 결과는 뽑지 않았다.
- **`rc-scan`** · **`rc-ids`** · **`rc-control`** — 항목마다 정제 전(뽑은 직후)과 정제본의 건수, 합성 양성 통제의 건수를 따로 적는다. 바꿀 값은 원본 응답(`gh api user`) · 실증 레포의 커밋 작성자 · 세션 파일 이름 · 서브에이전트 파일 이름에서 읽었고, 스크립트 본문에 적지 않았다. 스크립트는 이 세션의 scratchpad에만 있다.

| 스캔 항목 | 무엇을 찾는가 | 정제 전 | 정제본 | 양성 통제 | 바꾼 값 |
|---|---|---|---|---|---|
| 토큰 값 | `gh[pousr]_` 접두 꼴 · `github_pat_` | 0 | 0 | 1(합성) | `TOKEN-MASKED` |
| 키 이름 꼴 | 이름에 `token` · `secret` · `password` · `passwd` · `private_key` · `api_key`가 든 JSON 키의 비어 있지 않은 문자열 값 | 0 | 0 | 1(합성) | `TOKEN-MASKED` |
| 계정 이름 · 표시 이름 · 커밋 작성자 이름 · 계정 숫자 ID | 응답의 `login` · `name` · 사용자 객체의 `id`, `git log`의 작성자 이름 | 1982(작성자 이름은 `probe-git.txt`에서 1) | 0 | 1(합성) | `placeholder-user` · `Placeholder One` · `1` |
| 노드 ID | `node_id` 값과 그 꼴(`I_kw` · `PR_kw` · `MDQ6` 등 접두) | 153 | 0 | 1(합성) | `NODE-ID` |
| 메일 · 아바타 URL | 커밋 작성자 메일 · `avatars.githubusercontent.com` | 100 | 0 | 1(합성) | `placeholder1@example.invalid` · `https://avatars.example/u` |
| 비공개 레포의 소유자 · 이름 | 레포 전체 이름과 이름 단독 | 1038 | 0 | 1(합성) | `placeholder-user/실증레포` · `실증레포` |
| 사용자의 로컬 폴더 이름 | 실증 레포의 로컬 경로와 세션 디렉터리 이름 | 122 | 0 | 1(합성) | 레포 이름 치환으로 `실증레포` |
| 세션 ID · 임시 경로 해시 | UUID 꼴 · 임시 디렉터리의 16자리 해시 · 서브에이전트 ID · 도구 호출 ID | 53 | 0 | 1(합성) | `SESSION-UUID` · `TMPHASH` · `sa-01`~`sa-12` · `TOOLU` |
| 주간보고 · 사내 시스템 문장 | 주간보고 훅 문장 · 사내 업무 시스템 도구 이름 | 0 | 0 | 1(합성) | (뽑을 때 버림) |

- **원본에서 양성이 0인 항목이 셋이다** — 토큰 값 · 키 이름 꼴 · 주간보고 문장이다. 토큰 값과 키 이름 꼴은 원본 jsonl에도 없었다. `gh auth status`의 출력은 `gho_` 뒤를 별표로 이미 가렸고, 그 꼴도 `TOKEN-MASKED`로 바꿨다. 주간보고 문장은 원본 jsonl에 있었다(「주간보고」 30건 · 사내 업무 시스템 도구 이름 2150건). 모두 시스템 줄 · 첨부 줄에 있어 발췌가 뽑지 않았다. 그래서 정제 전 건수가 0이고, 세 항목이 무엇을 잡는지는 합성 문자열로만 확인했다.
- 같은 정제본을 다른 도구(PowerShell `Select-String`)로 다시 훑었다. 찾은 값은 계정 이름 · 레포 이름 · 커밋 작성자 이름 둘 · 메일 앞부분 · 메일 도메인 · 세션 ID 앞부분 · 임시 경로 해시 앞부분 · 사내 업무 시스템 도구 접두 · `avatars.githubusercontent` · `gho_` · `toolu_` · 「주간보고」이고, 모두 0건이었다. JSON 열여덟도 모두 파싱된다.
- **더 바꾼 것**(사용자 확인 2026-12-04) — 댓글 · 이벤트 · 체크 런 · 릴리즈의 숫자 ID와 URL 속 그 ID는 `1`로, 커밋 SHA(40자와 짧은 꼴)는 `<sha>`로 바꿨다. 병합 커밋의 커미터 이름 `GitHub`은 공개 봇 이름이라 바꾸지 않았다.
- **남긴 것**(사용자 확인 2026-12-04) — 이슈 · PR 번호 #1~#7, 사이클 번호 M1~M3, 버전 v0.1.0~v0.3.0, 실증 레포의 회고 행 키(`rf-01`~`rf-13`), 이슈 · PR 제목과 본문(게임 내용), 원본 jsonl 줄 번호, 시각, 라벨 이름과 색, 로컬 경로의 Windows 사용자 폴더 이름(`USER`), 플러그인 설치 경로(`plugins/cache/tide/tide/2.69.1`)다.
- **세션 발췌의 범위** — 판단의 근거는 도구 호출(명령)과 그 결과다. 결과는 앞부분만 실으므로 긴 출력의 뒷부분(템플릿 · 규약 본문 읽기)은 없다. 산문 출력은 다음 커맨드 · 알림 문구가 잰 대상인 칸의 근거로 싣는다.
- **받지 못한 기록 없음** — 세션 jsonl 하나 · 서브에이전트 기록 열둘(메타 파일 포함) · 사용자 메모 · `gh` 응답 · `git` 탐침을 모두 받았다. 서브에이전트 하나(`sa-09`)의 반환은 hand-back 메시지가 아니라 대기열 줄로 들어와 주 세션 발췌에 `HANDBACK` 줄이 없다(원본 L2918). 그 기록은 `session-subagents-excerpt.txt`에 있다.

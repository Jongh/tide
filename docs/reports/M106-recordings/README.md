# M106 실측 기록 (정제본)

M106에서 M104 · M105와 같은 자체 호스팅 GitLab 14.9.3 CE의 비공개 시험 프로젝트를 클론한 연결 레포(`.tide/tracker`는 `gitlab`)에서, 설치본 2.68.0의 tide 스킬을 사용자가 측정 세션 셋으로 돌린 기록이다.
대조표는 `docs/reports/M106-impl.md`가 든다. 보관 절차의 이름은 `docs/conventions-tracker.md`의 `tracker-record-steps:` 선언이 든다.

날짜는 2026-12-03이고, 측정 세션은 Windows 11의 Claude Code(Git Bash 도구)다. 토큰은 시험 프로젝트 하나의 프로젝트 액세스 토큰(봇 · Maintainer)과, 권한 없음 확인용 토큰(시험 프로젝트에 404)이다. 값은 명령 줄 · 파일 · 출력에 쓰지 않았다.

## 파일

| 파일 | 무엇 |
|---|---|
| `session-a-cycle-excerpt.txt` | 세션 A(토큰 있음) — `status` · `kickoff` · `milestone` · `impl` · `review` · `release v0.6.0` · 자동 회고 · `cycle` · `release v0.6.1`. 사용자 커맨드(`CMD`), 불린 스킬과 설치본 버전(`SKILL`), 도구 호출(`TOOL`), 결과 앞부분(`RES` — 1200자까지), 산문 출력(`SAY` — 3000자까지) |
| `session-b-unauth-excerpt.txt` | 세션 B(토큰 없음) — `status` · `milestone` · `release v0.9.9` |
| `session-c-denied-excerpt.txt` | 세션 C(권한 없음 토큰) — `status` · `milestone` |
| `local-forced-retro-notice-excerpt.txt` | 이 저장소(`.tide/tracker`가 `local`)의 릴리즈 마무리 두 번(v2.64.0 · v2.68.0) — 사용자 커맨드, 회고 스킬 호출, 「로컬 문서 모드(설정으로 고정)」가 든 출력의 앞뒤 |
| `probe-git.txt` | 연결 레포의 `git log --stat`(계획 디렉터리 둘) · 기본 브랜치 트리 · 릴리즈 커밋 메시지 둘 |
| `state-01-issues-before.json` | 측정 전(바탕 이슈를 만든 직후) 이슈 목록(`state=all`) |
| `state-02-labels-before.json` | 측정 전 라벨 목록 |
| `state-03-issues-before-unauth.json` | 세션 B 직전 이슈 목록 |
| `state-04-issues-after-unauth.json` | 세션 B 직후 이슈 목록 |
| `state-05-issues-after-denied.json` | 세션 C 직후 이슈 목록 |
| `state-06-labels-after-denied.json` | 세션 C 직후 라벨 목록 |
| `state-07-diff.txt` | 세션 B · C 앞뒤로 받은 21개 응답(이슈 · 라벨 · 태그 · 이슈 #14~#22의 댓글과 링크)의 바이트 비교 결과 |
| `remark-01-issue22-before.json` | 표지를 손으로 넣기 전의 M7 사이클 이슈 |
| `remark-02-issue22-after.json` | `- released: v0.7.0`을 넣은 뒤의 M7 사이클 이슈(「릴리즈 중단」 상태를 만든 것 — 스킬이 쓴 것이 아니다) |

## 보관 절차를 어떻게 밟았는가

- **`rc-raw`** — API 응답(`state-*` · `remark-*`)은 받은 문자열 그대로 두고 문자열 치환으로만 정제했다. 세션 발췌는 jsonl에서 줄 종류마다 뽑은 것이고, 값 안의 CR은 접고 줄바꿈은 `⏎`로 바꿨다. 발췌는 주간보고 확인 훅이 낸 문장(사내 업무 시스템의 프로젝트 이름이 든다)을 뽑을 때 버렸다 — 그래서 아래 「주간보고 문장」 항목은 원본에서도 0건이다. 버린 것은 그 산문 블록의 앞줄이라, 같은 블록의 나머지가 시각 · `SAY` 접두 없이 남은 줄이 셋 있다(세션 A 21행 · B 19행 · C 23행 — 앞 두 세션의 `status` 출력과 그 끝 `다음:` 줄이 그 안에 든다). 파일 읽기 · 쓰기 도구의 결과와 MCP 도구 호출은 싣지 않았다. 세션 A가 띄운 서브에이전트 넷의 기록도 싣지 않았다 — 원본에서 `curl`을 쓴 것은 하나이고 시험 프로젝트의 M7 사이클 이슈를 읽기만 했다(리뷰의 반증 패스가 원본으로 확인).
- **`rc-scan`** · **`rc-ids`** · **`rc-control`** — 스캔 항목마다 정제 전(뽑은 직후)과 정제본의 건수, 합성 양성 통제의 건수를 따로 적는다. 바꿀 값은 원본 응답의 사용자 객체와 연결 레포의 커밋 작성자에서 읽었고 스크립트에 적지 않았다.

| 스캔 항목 | 무엇을 찾는가 | 정제 전 | 정제본 | 양성 통제 | 바꾼 값 |
|---|---|---|---|---|---|
| 값 패턴 | `glpat-` 토큰 꼴과 GitLab 러너 등록 토큰 꼴 | 0 | 0 | 2 | `TOKEN-MASKED` |
| 키 이름 꼴 | 이름에 `token` · `secret` · `password` · `passwd` · `private_key` · `api_key`가 든 JSON 키의 비어 있지 않은 문자열 값 | 0 | 0 | 1 | `TOKEN-MASKED` |
| 계정 이름 | 사람 계정 · 봇 계정의 이름과 표시 이름, 커밋 작성자 이름 | 697 | 0 | 1 | `placeholder-user` · `placeholder-bot` · `Placeholder One` |
| 계정 숫자 ID | 사용자 객체의 `id`와 `author_id` 꼴 | 158 | 0 | 1 | `1` |
| 메일 주소 | 커밋 작성자 메일 · 봇의 메일 | 0 | 0 | 1 | `placeholder1@example.invalid` |
| 아바타 URL | `gravatar.com/avatar/{해시}` | 158 | 0 | 1 | `https://avatars.example/u` |
| 사내 호스트 | 인스턴스의 IP 주소 | 642 | 0 | 1 | `gitlab.example` |
| 사내 프로젝트 경로 | 시험 프로젝트의 네임스페이스와 이름 | 529 | 0 | 2 | `placeholder1/project` · `project` |
| 세션 ID · 임시 경로 해시 | UUID 꼴과 임시 디렉터리의 16자리 해시 | 69 | 0 | 1 | `SESSION-UUID` · `TMPHASH` |
| 주간보고 문장 | 주간보고 훅의 문장 표지 | 0 | 0 | 1 | (뽑을 때 버림) |

- **값 패턴 · 키 이름 꼴 · 메일 주소는 정제 전에도 0건이다** — 세션의 프로젝트 조회는 본문을 버리거나 필드 둘만 출력했고, 발췌는 커밋 작성자 메일을 싣지 않는다. 그래서 세 항목이 무엇을 잡는지는 합성 문자열로만 확인했다.
- 같은 정제본을 다른 도구(PowerShell `Select-String`)로 사람 계정 이름 · 메일 앞부분 두 개 · 메일 도메인 · IP 앞자리 · 시험 프로젝트 이름 · 봇 이름 · 봇 표시 이름 · 커밋 작성자 이름 · `gravatar` · 업무 시스템 프로젝트 이름의 낱말 · `PMS` · `glpat-` · `runners_token`으로 다시 훑어 모두 0건이었다.
- **남긴 것** — 이슈 번호(`iid`)와 전역 ID, 라벨 ID와 색, 시험 프로젝트의 커밋 해시, 생성 · 수정 · 닫힘 시각, 이 저장소의 공개 GitHub 릴리즈 URL, 로컬 경로의 Windows 사용자 폴더 이름(`USER`), 파이썬 설치 경로다. 연결 레포의 로컬 폴더 이름은 시험 프로젝트 이름과 같아 프로젝트 경로 치환으로 `project`가 되었다.
- **세션 발췌의 범위** — 판단의 근거는 도구 호출(명령)과 그 결과다. 결과는 1200자에서 자르므로 긴 출력의 뒷부분(템플릿 · 규약 본문 읽기)은 없다. 산문 출력은 다음 커맨드 · 알림 문구가 잰 대상인 칸의 근거로 싣는다.

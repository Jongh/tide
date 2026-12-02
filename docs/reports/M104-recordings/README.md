# M104 실측 기록 (정제본)

M104-T04에서 자체 호스팅 GitLab 14.9.3 CE의 비공개 시험 프로젝트에 손으로 만든 이슈를 GitLab 어댑터 표의 명령으로 읽고, 판별 갈래를 한 번씩 밟은 결과다.
읽기 항목 대조표 · 판별 표 · 근거 대조표는 `docs/reports/M104-impl.md`가 든다. 보관 절차의 이름은 `docs/conventions-tracker.md`의 `tracker-record-steps:` 선언이 든다.

실측 환경은 Windows 11 · Git Bash · curl 8.15.0(Schannel)이고 날짜는 2026-12-01이다. 토큰은 사용자 범위 환경변수에서 셸 변수로만 읽었고 명령 줄 · 파일 · 출력에 값을 쓰지 않았다.

## 보관 절차를 어떻게 밟았는가

- **`rc-raw`** — 응답 본문과 응답 헤더를 `curl -o` · `-D`로 파일에 바로 받고, 응답 코드는 `-w`의 형식 `%{http_code}`로 받았다(판별 표의 명령과 같은 코드를 낸다 — 표는 본문을 파일에 옮기지 않는다). JSON을 읽어 다시 쓰지 않았고 정제는 바이트 단위 문자열 치환으로만 했다(텍스트 모드로 읽지 않았다 — M102 라운드 0). 치환 전후에 JSON 파일마다 최상위 꼴(객체 · 배열과 그 길이)이 같음을 대조했다.
- **`rc-scan`** · **`rc-ids`** · **`rc-control`** — 스캔 항목마다 정제 전 원본(보관한 26개 파일)에서의 건수(양성 통제)와 정제본에서의 건수를 따로 적는다.

| 스캔 항목 | 무엇을 찾는가 | 정제 전 원본 | 정제본 | 바꾼 값 |
|---|---|---|---|---|
| 값 패턴 | `glpat-` 토큰 꼴과 GitLab 러너 등록 토큰 꼴(`GR1348941…`) | 1 | 0 | `TOKEN-MASKED` |
| 키 이름 꼴 | 이름에 `token` · `secret` · `password` · `passwd` · `private_key` · `api_key`가 든 JSON 키의 비어 있지 않은 문자열 값 | 1 | 0 | `TOKEN-MASKED` |
| 계정 이름 | 계정 이름(대소문자 무시)과 표시 이름 | 94 | 0 | `placeholder1` · `Placeholder One` |
| 계정 숫자 ID | 사용자 객체(`author` · `owner` · `closed_by`)의 `id` · `creator_id` · 개인 네임스페이스의 `id` | 16 | 0 | `1` · `2` |
| 아바타 URL | `gravatar.com/avatar/{해시}` | 15 | 0 | `https://avatars.example/u` |
| 사내 호스트 | 인스턴스의 IP 주소 | 91 | 0 | `gitlab.example` |
| 사내 프로젝트 경로 | 시험 프로젝트 이름 | 50 | 0 | `project`(경로는 `placeholder1/project`) |

- 일곱 항목 모두 원본에서 1건 이상 잡혔다. 같은 스캔을 항목마다 한 줄씩 심은 합성 문자열에도 돌려 각각 1건을 확인했다.
- **값 패턴 · 키 이름 꼴의 1건은 같은 값이다** — 프로젝트 조회 응답(`detect-03-project-ok.json`)이 스스로 싣는 `runners_token`이다. 판별이 부르는 `GET /projects/{경로}`가 프로젝트 관리자의 토큰에는 러너 등록 토큰을 돌려준다 — 판별 응답을 그대로 보관하면 비밀이 저장소에 들어간다(M97과 같은 꼴).
- **남긴 것**(2026-12-01 사용자 확인) — GitLab 버전, 포트(웹 `7000` · SSH `7002`), 프로젝트 숫자 ID, 이슈 번호(`iid`)와 전역 ID, 라벨 ID, 생성 · 수정 시각, 응답 헤더의 요청 ID · Etag다.
- **가짜 어댑터 입력으로 쓸 때 알아 둘 것** — 계정 ID 자리의 `1` · `2`는 실제 ID 공간 안의 값이다. 응답 헤더 파일은 줄 끝이 CRLF다(HTTP 원문 그대로).

## 판별 (판별 절차 표의 요청을 응답 코드 · 헤더 · 본문을 파일로 받는 꼴로)

| 파일 | 갈래 | 요청과 결과 |
|---|---|---|
| `detect-01-version-expired.json` · `detect-01-version-expired.hdr.txt` | `td-remote` | 만료된 토큰으로 `GET /version` — 401, 본문과 `Www-Authenticate` 헤더가 「Token is expired」를 든다 |
| `detect-02-version-ok.json` | `td-remote` | 유효한 토큰으로 `GET /version` — 200, `version` 14.9.3 |
| `detect-03-project-ok.json` | `td-reach` | 권한 있는 토큰으로 `GET /projects/{경로}` — 200. `ssh_url_to_repo`의 포트(7002)가 `web_url`의 포트(7000)와 다르다 |
| `detect-04-version-badtoken.json` | `td-remote` | 틀린 토큰으로 `GET /version` — 401 `401 Unauthorized` |
| `detect-05-version-notoken.json` | `td-remote` | 토큰 없이 `GET /version` — 401 `401 Unauthorized` |
| `detect-06-version-noaccess.json` | `td-remote` | 관리자가 아니고 그 프로젝트의 멤버가 아닌 계정의 토큰으로 `GET /version` — 200 |
| `detect-07-project-noaccess.json` | `td-reach` | 같은 토큰으로 `GET /projects/{경로}` — 404 `404 Project Not Found` |
| `detect-08-issues-noaccess.json` | `td-reach` | 같은 토큰으로 사이클 목록 질의 — 404 `404 Project Not Found` |
| `detect-09-project-missing.json` | `td-reach` | 권한 있는 토큰으로 없는 프로젝트 — 404 `404 Project Not Found` |
| `detect-10-project-missing-noaccess.json` | `td-reach` | 권한 없는 계정의 토큰으로 없는 프로젝트 — 404 `404 Project Not Found` |
| `detect-11-no-origin.err.txt` | `td-remote` | 원격이 없는 레포에서 `git remote get-url origin` — 종료 코드 2 |
| `detect-12-unreachable.err.txt` | `td-remote` | 열리지 않은 포트로 `GET /version` — curl 종료 코드 7 |
| `detect-13-unresolvable.err.txt` | `td-remote` | 풀리지 않는 호스트 이름 — curl 종료 코드 6 |
| `detect-14-github-host.txt` | `td-remote` | GitHub 호스트에 `GET /api/v4/version` — 404, 본문 `Not Found` |
| `detect-15-origin-forms.out.txt` | `td-explicit` | `origin` 꼴 넷(HTTP · HTTPS 하위 그룹 · SSH URL · SCP 꼴)에 기준 URL · 프로젝트 경로 파생 규칙을 적용한 결과 |

## 읽기 (어댑터 표의 질의 그대로 — 본문 · 헤더는 파일로 받았다)

| 파일 | 읽기 항목 | 명령과 상태 |
|---|---|---|
| `read-01-cycles.json` | `rd-cycle-latest` · `rd-cycle-doc` · `rd-cycle-all` | `issues?labels=tide:cycle&state=all&per_page=100` — 사이클 이슈 셋(닫힘 `M1` · 열림 `M2` · 구획 하나가 빠진 열림 `M3`) |
| `read-02-cycles-page1.json` · `read-02-cycles-page1.hdr.txt` | 쪽 나누기 | 같은 질의를 `per_page=2`로 — 첫 쪽 둘, 헤더 `X-Next-Page: 2` · `X-Total: 3` |
| `read-02-cycles-page2.json` · `read-02-cycles-page2.hdr.txt` | 쪽 나누기 | 둘째 쪽 하나, 헤더 `X-Next-Page`가 비었다 |
| `read-03-epics-open.json` | `rd-epic-open` | `issues?labels=tide:epic&state=opened&per_page=100` — 본문 체크리스트가 `#4`를 든다 |
| `read-04-epic-links.json` | `rd-epic-open` | `issues/7/links` — 링크된 이슈는 `#5` 하나(`relates_to`) |
| `read-05-intake-open.json` | `rd-intake-open` | `issues?state=opened&not[labels]=tide:epic,tide:cycle,tide:backlog&per_page=100`(`curl -g`) — `#1`(`bug` 라벨) · `#2`. `#2`는 열린 사이클 `M2`가 흡수했다 |
| `read-06-intake-backlog.json` | `rd-intake-backlog` | `issues?labels=tide:backlog&state=opened&per_page=100` — `#3` |

## 쓰기 준비에서 본 것

| 파일 | 무엇 |
|---|---|
| `write-00-title-arg-nonascii.txt` | 실측 준비(이슈 만들기)에서 한글이 든 제목을 Windows `curl`의 명령 줄 인자(`--data-urlencode "title=…"`)로 넘기자 400 `Bad Request`였다. 같은 값을 파일로 넘기자(`title@{파일}`) 201이었다 — 다음 사이클(GitLab 쓰기)의 쓰는 법이 본문뿐 아니라 제목도 파일로 넘겨야 하는 근거다 |

# M105 완료보고서 (impl)

## 개요

M105의 태스크 여덟을 마쳤습니다. GitLab 쓰기 표 아홉 행을 「아직 없다」에서 쓰는 법으로 채웠고, 판별의 5xx · `version` 없는 200 두 칸을 옮겼으며, 그 명령을 M104와 같은 시험 프로젝트에서 손으로 돌려 M104 읽기 표로 되읽었습니다.
닫힘은 기본 브랜치 커밋과 머지 요청 두 경로에서 사이클 이슈와 흡수한 이슈가 함께 닫히는 것을 쟀습니다. 응답은 보관 절차대로 정제해 `docs/reports/M105-recordings/`에 두었고, 하니스에는 쓰기 표의 `curl` 행이 토큰 환경변수 이름을 드는지 묻는 케이스 둘(`F179` · `F180`)을 더하고 토큰 값 스캔에 러너 등록 토큰 꼴을 더했습니다. `skills/` · `hooks/`는 바꾸지 않았습니다.
토큰 범위는 같은 계정의 `read_api` 토큰으로 쟀습니다 — 판별 · 읽기 여섯은 200이고 쓰기는 403이라, 조각에 「판별과 읽기는 `read_api`, 쓰기는 `api`」를 적었습니다.
태스크가 모두 같은 조각이나 하니스 파일을 고쳐 파일 집합이 겹쳤으므로 서브에이전트 없이 메인이 차례로 했습니다(T01 → T02 · T03 → T04 → T06 → T05 → T07 → T08).

재작업 라운드(rework): 0

## 태스크별 수행 내용

- **M105-T01 — 조사**(결과 표는 아래 「테스트 결과」의 조사 표 다섯)
  - 근거 문서는 시험 인스턴스가 스스로 내는 14.9 문서(`/help/api/issues.md` · `/help/api/notes.md` · `/help/api/issue_links.md` · `/help/api/labels.md` · `/help/api/projects.md` · `/help/user/project/issues/managing_issues.md`)입니다 — 판과 문서가 어긋나지 않게 인스턴스의 것을 읽었습니다. 받은 문서는 작업 트리 밖 scratchpad에 두었습니다.
  - 문서가 말하지 않은 것: 없는 라벨을 만들기의 `labels`에 줄 때 라벨이 생기는지 14.9 문서에는 문장이 없었습니다 — T04 실측으로만 정했습니다.
  - 문서가 더한 것: 「기존 저장소의 첫 push에는 자동 닫기를 하지 않는다」는 문장이 닫힘 문서에 있었습니다. 실측의 커밋은 API로 만들어 그 갈래를 재지 않았고, 조각 「M105 실측이 정한 것」과 「M105의 판정이 묻지 않는 것」에 적었습니다.
- **M105-T02 — 쓰기 표 · 본문 쓰기 꼴 · 닫힘 확인**
  - `<!-- tracker-write:gitlab -->` 표 아홉 행을 채웠습니다. 표 소개에 파일 인자(`--data-urlencode "{필드}@{파일}"` · 제목 파일은 끝 개행 없음)와 응답 코드(만들기 · 링크 · 댓글 201, 고쳐 쓰기 · 라벨 · 닫기 200, 그 밖은 알리고 멈춤)를 적었습니다.
  - 라벨: GitLab은 없는 라벨을 그 자리에서 만들어 따로 만들지 않고, 쓰기 전에 라벨 목록을 읽어 새로 생길 라벨을 알리게 적었습니다.
  - 「행이 「아직 없다」인 어댑터」 문단은 플랫폼 이름 없는 규칙 「행이 비어 있는 쓰기 표」로 남기고, 「닿지 않을 때」의 M104 문장에 「지금 이 갈래에 드는 어댑터는 없다」를 더했습니다. 「닫힘 줄」 문단에 GitLab의 상태 읽는 법을 더하고, 그 확인이 `pr` 모드 마무리에만 있어 GitLab에서는 지금 닿는 실행이 없다는 것을 함께 적었습니다(T07에서 찾았습니다).
  - 본문을 고쳐 쓰는 항목의 끝 개행 규칙에 GitLab 칸(JSON의 `description`이라 더해진 개행이 없고, 저장할 때 끝 개행을 벗긴다)을 더했습니다.
  - 구현 중 찾은 것: 표 행에 `curl` 명령을 넣을 때 파일 인용과 따옴표 구획이 한 줄에 오지 않게 했습니다(Part G `G1`의 함정). 한 번에 넣은 뒤 pwsh 전수가 초록이었습니다.
- **M105-T03 — 판별 두 칸과 토큰 범위의 자리**
  - 판별 표의 `td-remote` GitLab 칸에서 5xx를 `tl-no-response`로 옮기고, `version` 없는 200은 `tl-unsupported`에 「GitLab이 아닌 서버」로 적었습니다. 두 사유의 정의 줄도 같은 편집에서 고쳤습니다. 사유 집합은 늘리지 않았습니다.
  - 토큰 범위 문장은 `tracker-token-env:` 선언 아래에 T04가 잰 값만으로 적었습니다(판별 · 읽기 `read_api` · 쓰기 `api`). `docs/commands.md`에도 쓰기에 `api`가 필요하다는 한 줄을 적었습니다.
- **M105-T04 — GitLab 실측**(시험 프로젝트 `placeholder1/project`(보관본과 같은 자리표시자) · 14.9.3 CE · 2026-12-02)
  - 쓰기 아홉 · 셸 셋의 만들기 · 라벨 · 링크 종류 · 고쳐 쓰기의 다시 읽기 · 닫힘 두 경로 · 미인증 쓰기를 쟀습니다. 대조표는 아래 「테스트 결과」에 있습니다.
  - 5xx · `version` 없는 200은 실제 GitLab에서 만들 수 없어 로컬 대역 서버 넷(HTML 200 · `version` 없는 JSON 200 · 502 · 503)에 판별 표의 `td-remote` 명령을 그대로 돌렸습니다. 네 경우 모두 `curl`은 0으로 끝났습니다.
  - **토큰 범위** — 사용자가 만든 `read_api`만 가진 토큰(같은 계정)을 사용자 범위 환경변수 `GITLAB_TOKEN_READAPI`에서 셸 변수로만 읽어 판별(`/version` · 프로젝트 조회) · 읽기 표의 질의 다섯 · 댓글 쓰기 하나를 돌렸습니다. 판별 · 읽기는 200이고 `api` 토큰이 읽은 것과 번호 · 상태 · 제목 · 본문이 같았습니다. 쓰기는 403 `insufficient_scope`였고, `api` 토큰으로 댓글 목록을 읽어 댓글이 생기지 않은 것을 확인했습니다.
  - git push는 재지 않았습니다 — impl 단계에서는 가드가 git push를 막습니다. 기본 브랜치 경로는 API로 커밋을 만들어 쟀습니다(아래 완료 기준 5 · 후속 메모 3).
  - **실측 중의 사고** — 첫 고쳐 쓰기 스크립트가 Windows에서 파이썬 명령 줄 인자의 한글과 콘솔 인코딩 때문에 편집 단계에서 실패했는데, 그 뒤의 `printf`가 개행 하나뿐인 파일을 만들었고 그 파일이 `PUT`으로 넘어가 사이클 이슈 `#8`의 본문이 비었습니다. 원본 본문 파일로 되돌린(200) 뒤 한글을 소스에 두고 UTF-8 모드로 도는 편집 스크립트로 다시 쟀습니다. 그 실패 실행이 남긴 다른 쓰기(댓글 · 라벨 · 링크 · 만든 이슈 `#10`)는 모두 같은 시험 프로젝트 안에 있습니다. 이 사고는 조각 「M105 실측이 정한 것」의 「고쳐 쓰기는 본문 전체를 바꾼다」로 남겼습니다.
  - **PowerShell의 출력 받기** — 두 PowerShell에서 만든 이슈의 만들기 응답을 변수로 받아 파일에 쓰자 한글이 깨졌습니다(셸이 `curl.exe`의 출력을 콘솔 코드 페이지로 디코드합니다). 서버의 이슈는 온전했습니다 — Git Bash로 다시 읽어 제목이 넘긴 파일과 같음을 확인했습니다. 보관은 그 다시 읽은 응답으로 했고, 조각의 GitLab 읽기 표 소개에 「PowerShell에서는 응답을 `-o {파일}`로 받는다」를 더했습니다.
- **M105-T05 — 정제와 근거 대조**
  - 보관 절차 넷을 밟았습니다(`scratchpad/m105/san.py`). 바꿀 값은 원본 응답의 사용자 객체에서 읽었고 스크립트에 적지 않았습니다. 스캔 항목 여덟(값 패턴 · 키 이름 꼴 · 계정 이름 · 계정 숫자 ID · 메일 주소 · 아바타 URL · 사내 호스트 · 사내 프로젝트 경로)이 정제본에서 0건이고, 항목마다 심은 합성 한 줄에서 각각 1건입니다.
  - 값 패턴 · 키 이름 꼴은 원본에서도 0건이었습니다 — 쓰기 응답은 프로젝트 조회와 달리 `runners_token`을 싣지 않습니다. 두 항목은 합성 통제로만 받쳐져 있고 README에 그대로 적었습니다.
  - 같은 정제본을 PowerShell `Select-String`으로 다시 훑어(계정 이름 · IP 앞자리 · 메일 도메인 · 프로젝트 이름 · `gravatar` · 표시 이름의 글자 · `"namespace"`) 모두 0건이었습니다.
  - 남기는 식별자 목록(README의 「남긴 것」)을 보관 전에 사용자에게 보이고 「이대로 보관」을 받았습니다(2026-12-02). 정제 전 원본(`scratchpad/m105/raw`)은 그 뒤 지웠습니다.
  - `tracker-record-dirs:`에 `docs/reports/M105-recordings`를 더했습니다. 기록 파일 43개와 README가 든 이름이 같은 집합입니다(`F131` 초록).
- **M105-T06 — 하니스**
  - **`F179`(본 검사)** — `tracker-token-env:`에 대응이 있는 어댑터마다, 그 쓰기 표에서 첫 칸이 `wr-`로 시작하고 `curl`이 든 행마다 첫 대응의 이름이 글자 그대로 드는지 셉니다(`TwBad` · `tw_bad`). 「행마다」가 아니라 「`curl`이 든 행마다」인 까닭은 쓰기 표에 API를 부르지 않는 행(`wr-cycle-close` — 커밋 메시지의 줄)과 다른 행의 명령을 가리키는 행이 있기 때문입니다 — README에 적었습니다.
  - **`F180`(통제)** — 이름을 든 첫 행에서 이름을 지운 사본 · `curl`이 없던 첫 `wr-` 행에 `curl`을 더한 사본에서 어긋남이 하나씩 느는지 차이로 묻습니다. 둘째 갈래는 「`curl`이 든 행만 묻는다」는 거름이 실제로 거르는지를 봅니다.
  - **`F177` · `F178`** — 토큰 값 꼴에 GitLab 러너 등록 토큰 꼴(`GR1348941`과 같은 글자 스무 자 이상)을 더했습니다(M104 후속 3). 통제 `F178`에 그 꼴의 조각 사본 · 기록 디렉터리 두 갈래를 더해 넷이 되었습니다. 합성 값은 두 러너 모두 조립합니다 — 저장소에 토큰 꼴 글자를 두지 않습니다.
  - 「아직 없다」의 기계 대조는 두지 않았습니다 — 다음 플랫폼이 다시 쓸 규칙이라서입니다. 조각 「M105의 판정이 묻지 않는 것」에 적었습니다.
  - `tests/**/*.ps1`은 ASCII만 썼습니다(삽입 스크립트가 파일 전체의 비-ASCII 0을 확인했습니다). `run.sh`의 CR은 0입니다. 케이스 수는 `tests/discover/README.md`의 `cases:` 한 줄과 Part F 머리 · 합만 고쳤습니다.
- **M105-T07 — 스킬 문장의 갈래 대조**(결과 표는 아래 「테스트 결과」) — 고칠 자리가 없었습니다. 다만 「닫힘 줄」의 확인이 `pr` 모드 마무리에만 있어 GitLab에서는 닿지 않는 것을 찾았고, 스킬이 아니라 조각에 그 사실을 적었습니다(위 T02).
- **M105-T08 — 서술 갱신**
  - 조각: 머리의 소비 서술 · 「M105 실측이 정한 것」 · 「M105가 더한 판정」 · 「M105의 판정이 묻지 않는 것」을 더하고, 「M104의 판정이 묻지 않는 것」에서 M105가 잰 칸(Windows PowerShell 5.1의 만들기 · 쓰기 표의 환경변수 이름 · 러너 등록 토큰 꼴)에 「M105가 쟀다 · 더했다」를 적었습니다. 「단계별 쓰기 범위」의 「GitHub은 M101이 쟀다」에 GitLab(M105)을 더했습니다.
  - `docs/epics/E5.md`에 「M105 결과」를 더하고 「사이클 배분」 넷째를 고쳤습니다. `docs/commands.md`의 연결 설정 항목에서 「읽기만」을 걷고 GitLab의 다른 점 둘(push-only 릴리즈와 닫는 줄 · 라벨)을 적었습니다. `docs/project-context.md`의 조각 행을 고쳤습니다. 이 저장소의 `.tide/tracker`는 `local`입니다.

## 완료 기준 대조

| 기준 | 판정 | 근거 |
|---|---|---|
| 1 | 충족 | 아래 「테스트 결과」의 조사 표 다섯(쓰기 API · 파일 인자 · 라벨 · 응답 필드 · 닫힘 설정). 쓰기 API 표의 행마다 인스턴스 14.9 문서의 엔드포인트 · 인자 근거가 있습니다. 라벨 자동 생성은 문서에 문장이 없어 「문서 없음 — 실측」으로 적었습니다 |
| 2 | 충족 | 조각의 GitLab 쓰기 표 아홉 행(`tracker-write-items:` 아홉)에 「아직 없다」가 없습니다 — 표 바깥의 「아직 없다」는 규칙 문단 · 과거 서술 · 「묻지 않는 것」의 서술입니다(리뷰가 바로잡음 — 처음에는 두 곳뿐이라고 적었으나 일곱 줄입니다). 만들기 · 고쳐 쓰기 · 댓글 행은 `@{파일}`로 넘깁니다. 「닫힘 줄」에 GitLab의 `state` 읽기가 있고, 「닿지 않을 때」에 「지금 이 갈래에 드는 어댑터는 없다」가 있습니다. 행 수는 `F152`가 묻고 초록입니다 |
| 3 | 충족 | 판별 표의 GitLab 칸이 5xx를 `tl-no-response`로, `version` 없는 200을 `tl-unsupported`로 받고, 근거는 대역 서버 넷의 응답(`detect-01`~`04`)과 「실제 GitLab의 5xx는 재지 않음」입니다. 토큰 범위 문장(`tracker-token-env:` 아래)은 T04가 잰 값(`scope-01`~`07`)만 적습니다 |
| 4 | 충족 | 아래 쓰기 대조표 — 아홉 항목마다 쓴 것을 읽기 표의 명령으로 되읽은 같음/다름과 「표의 명령을 손으로 돌렸다」. 한글 · 특수 문자 제목과 본문은 Git Bash · Windows PowerShell 5.1 두 셸에서 만들었고, PowerShell 7은 한글 제목 하나만 만들었습니다. 끝 개행 · 다시 읽기(같음 · 다름 둘) · 에픽 링크 합(`#5` · `#8`)의 기록이 있습니다 |
| 5 | 부분 | 아래 닫힘 대조표 — 두 경로 모두 사이클 이슈와 흡수한 이슈가 닫혔고, 닫힌 뒤 `rd-cycle-doc`이 `closed`와 `- released:`를 냈으며, 먼저 닫힌 `#13`의 닫힌 시각이 그대로였습니다. **기본 브랜치 경로는 git push가 아니라 API로 만든 커밋입니다** — impl 단계에서 가드가 git push를 막습니다. 기준의 「기본 브랜치 push」를 글자 그대로는 재지 않았습니다(후속 메모 3) |
| 6 | 충족 | `read_api` 토큰의 판별 `/version` 200 · 프로젝트 조회 200 · 읽기 질의 다섯 200 · 댓글 쓰기 403 `insufficient_scope`(`scope-01`~`07` · 쓰기 뒤 댓글 0건)와, 미인증 쓰기(토큰 없음 · 틀린 토큰)가 401로 끝나고 쓰지 않은 기록(`write-19` · `write-20`)이 있습니다. 재지 못한 칸(git push · 첫 push · 권한 없는 프로젝트의 쓰기 · 실제 GitLab의 5xx)은 조각 「M105의 판정이 묻지 않는 것」에 있습니다 |
| 7 | 충족 | `docs/reports/M105-recordings/README.md`에 스캔 항목 여덟의 원본 · 정제본 건수와 항목별 합성 통제가 있고, 그 디렉터리가 `tracker-record-dirs:`에 있습니다. 정제본은 여덟 모두 0, 합성 통제는 각각 1입니다. 원본에서 0인 항목 둘(값 패턴 · 키 이름 꼴)은 README가 그 사실을 적습니다. 아래 근거 대조표에 0인 행이 없고, 표 위에 세는 명령과 검색 루트가 있습니다 |
| 8 | 부분 | `git diff --stat -- skills hooks`가 빈 출력입니다. 아래 T07 표에 검색 패턴 · 대상 파일 집합(`skills/*/SKILL.md` 열두 줄과 `docs/commands.md` 여섯 자리) · 검색 루트(저장소 루트)와 문장마다의 갈래 · 성립이 있습니다. 리뷰가 반례 후보 하나를 찾았습니다 — `release` 17의 ⑶ 갈래(아래 T07 표 · 후속 메모 8). 고치지 않았습니다 |
| 9 | 충족 | 아래 「마지막 측정」 — `tests/discover` pwsh 7.7.0 · Windows PowerShell 5.1 전수가 FAIL 0이고 총계가 `cases:` 1009와 같습니다. Git Bash `bash`는 Part F만 돌렸습니다. `sh` 축 전수(`dash` · `bash`)는 측정 배당대로 릴리즈 단계의 PR CI `posix` 레그가 판정합니다 |
| 10 | 충족 | 아래 되돌림 표 — 교란마다 그 판정의 케이스가 pwsh · bash 각각 붉었습니다 |
| 11 | 충족 | 조각 머리가 「GitLab을 적은 레포도 계획을 이슈에서 읽고 이슈에 쓴다(M104 읽기 · M105 쓰기)」이고 「M105 실측이 정한 것」 소절이 있습니다. E5에 「M105 결과」가 있고 완료 신호 2의 쓰기 쪽 결론(스킬 변경 0 · 반례 0)과 다음 사이클이 이어받는 것이 있습니다. `docs/commands.md`의 연결 설정 항목이 GitLab의 읽기 · 쓰기와 push-only 릴리즈를 적습니다. `.tide/tracker`는 `local`입니다 |

## 변경 파일 요약

| 구분 | 파일 |
|---|---|
| 추가 | `docs/reports/M105-recordings/README.md`와 기록 43파일 · `docs/reports/M105-impl.md` |
| 수정 | `docs/conventions-tracker.md` · `tests/discover/run.sh` · `tests/discover/run.ps1` · `tests/discover/README.md` · `docs/epics/E5.md` · `docs/commands.md` · `docs/project-context.md` |
| 삭제 | 없음 |

`docs/milestones/M105.md`와 `docs/epics/E5.md`의 M105 등재 줄은 직전 `/tide:milestone`의 미커밋 산출물입니다.

## 테스트 결과

| 축 | 값의 출처 | 값 |
|---|---|---|
| 로컬에서 잰 값 | `axis-valued-locally` (pwsh 7.7.0 · Windows PowerShell 5.1 전수 · Git Bash `bash`의 Part F) | 아래 「마지막 측정」 |
| 판정을 CI에 넘긴 축 | `axis-judged-by-ci` (`sh` 축 전수 — `dash` · `bash`) | 릴리즈 단계에서 PR CI `posix` 레그로 확인 |

**마지막 측정**(이 보고서를 쓴 뒤의 트리)

| 실행 환경 | 명령 | 결과 |
|---|---|---|
| pwsh 7.7.0 | `pwsh -NoProfile -File tests/discover/run.ps1` (전수) | PASS=1009 FAIL=0 |
| Windows PowerShell 5.1 | `powershell.exe -NoProfile -File tests/discover/run.ps1` (전수) | PASS=1009 FAIL=0 (5.1.26100.9818) |
| Git Bash `bash` | `bash tests/discover/run.sh F` (작업 트리 · Part F) | PASS=185 FAIL=0 |

캐시가 아님의 확인: 하니스는 빌드 캐시가 없고 매 실행이 문서를 다시 읽습니다. 실행마다 결과 줄의 총계가 이 보고서를 쓰기 전(1008/1 — `U6` 하나)과 달라진 것(`U6` 초록)으로 이 트리를 읽었음을 확인했습니다.

**조사 표 1 — 쓰기 API**(근거: 인스턴스 `/help/api/*.md` 14.9 문서)

| 쓰기 항목 | 메서드 · 엔드포인트 | 인자 | 문서 근거 |
|---|---|---|---|
| `wr-cycle-create` | `POST /projects/:id/issues` | `title` · `description` · `labels` | issues 문서 「New issue」 |
| `wr-epic-attach` · `wr-intake-defer`의 링크 | `POST /projects/:id/issues/:issue_iid/links` | `target_project_id` · `target_issue_iid` · `link_type` | issue_links 문서 — `link_type`은 `relates_to` · `blocks` · `is_blocked_by`, 기본 `relates_to` |
| `wr-task-check` · `wr-release-mark` | `PUT /projects/:id/issues/:issue_iid` | `description` | issues 문서 「Edit issue」 |
| `wr-verdict-note` · `wr-intake-absorb` · `wr-intake-close`의 댓글 | `POST /projects/:id/issues/:issue_iid/notes` | `body` | notes 문서 「Create new issue note」 |
| `wr-intake-defer`의 라벨 | `PUT /projects/:id/issues/:issue_iid` | `add_labels` | issues 문서 「Edit issue」 — 「Comma-separated label names to add to an issue」 |
| `wr-intake-close`의 닫기 | `PUT /projects/:id/issues/:issue_iid` | `state_event=close` | issues 문서 「Edit issue」 |
| `wr-cycle-close` | API가 아니다 — 커밋 메시지의 `Closes #{iid}` | — | managing_issues 문서 「Closing issues automatically」 |

**조사 표 2 — 파일로 넘기는 인자**

| 셸 | 명령 | 결과 |
|---|---|---|
| Git Bash · curl 8.15.0 | `curl --data-urlencode "title@{파일}" --data-urlencode "description@{파일}"` | 201 — 제목(한글 · `&` · `#` · `+` · `=` · `%`)과 본문(줄바꿈 · `#` · `&`)이 넘긴 파일과 같다(끝 개행만 벗겨짐) |
| Windows PowerShell 5.1 | `curl.exe`에 같은 인자 배열(`@args`) | 201 — 제목(따옴표 · `&` · `%` · `#`)이 같다. 응답을 변수로 받으면 한글이 깨진다(서버의 값은 온전) |
| PowerShell 7.7.0 | 같다 | 201 — 한글 제목이 같다. 응답의 한글은 같은 꼴로 깨진다 |
| 토큰 | 셸 변수로 헤더에 싣는다(`$GITLAB_TOKEN` · `$env:GITLAB_TOKEN`) — M104 읽기 표와 같은 꼴 | 명령 문자열에 값이 들지 않는다 |

**조사 표 3 — 라벨이 없을 때**

| 물음 | 문서 | 실측 |
|---|---|---|
| 없는 라벨을 만들기의 `labels`에 주면 | 14.9 issues · labels 문서에 문장이 없다 | 201 — 라벨이 생겼다(색 `#6699cc` · 설명 비어 있음 — `write-05` · `write-06`) |
| GitHub처럼 먼저 만들어야 하나 | — | 아니다. 쓰기 전에 `labels?per_page=100`으로 새로 생길 라벨을 알린다(조각에 적었다) |

**조사 표 4 — 응답에서 받을 필드**(M97 기록 · 이번 기록)

| 돌려줄 것 | 필드 |
|---|---|
| 만든 이슈의 번호 | 만들기 응답의 `iid` |
| 링크 종류(조용한 바뀜 확인) | 링크 응답의 `link_type` |
| 고쳐 쓴 본문 | 고쳐 쓰기 응답 · 이슈 읽기의 `description` |
| 닫힘 | 이슈 읽기의 `state`(`closed`) · `closed_at` |
| 머지 요청이 닫을 이슈 | `merge_requests/:iid/closes_issues`의 `iid` 배열 |

**조사 표 5 — 닫힘의 설정**

| 설정 | 자리 | 시험 프로젝트의 값 |
|---|---|---|
| 자동 닫기 | 프로젝트 `autoclose_referenced_issues`(projects 문서 — 「Set whether auto-closing referenced issues on default branch」) | `true`(T04 준비에서 프로젝트 조회로 읽었다) |
| 닫힘 패턴 | 인스턴스 관리자 설정 — 문서의 기본 패턴은 `Close` · `Fix` · `Resolve` 계열과 그 활용형 | 읽지 않았다(관리자 화면의 값). `Closes`가 기본 패턴에 든다 |
| 첫 push 예외 | managing_issues 문서 — 「automatic issue closing is disabled for the very first push from an existing repository」 | 재지 않았다(실측은 API 커밋) |

**쓰기 대조표**(표의 명령을 손으로 돌렸다 — 스킬을 돌린 것이 아니다)

| 쓰기 항목 | 쓴 것 | 되읽은 것(읽기 표의 명령) | 같음 |
|---|---|---|---|
| `wr-cycle-create`(Git Bash) | `#8` 「M4 — 쓰기 실측: 한글 & 특수 #문자 + 더하기 = 100%」 · 쓰기 꼴 본문 · `tide:cycle` | 번호로 읽기와 목록(`rd-cycle-all`) 모두 바로 `#8`이 있고 제목 · 본문이 같다(끝 개행만 벗겨짐 · CR 없음) | 같음 |
| `wr-cycle-create`(PowerShell 5.1 · 7) | `#12` 「M5 — PowerShell 5.1 만들기: "따옴표" & 100% #태그」 · `#11` 한글 제목 | Git Bash로 다시 읽은 제목이 넘긴 파일과 같다 | 같음 |
| `wr-epic-attach` | 에픽 `#7` → `#8` `relates_to` | 링크 응답 `link_type` `relates_to` · `rd-epic-open`의 합 `#5` · `#8` | 같음 |
| `wr-epic-attach`(`blocks` 시험) | `#7` → `#6` `link_type=blocks` | 201인데 응답 `link_type`이 `relates_to` | 다름(조용히 바뀜 — 표는 `relates_to`만 넘긴다) |
| `wr-task-check` | 다시 읽기 같음 확인 뒤 `M4-T01` 체크 | `- [x] M4-T01: …` · 길이 232 → 232(끝 개행을 두고 써도 쌓이지 않음) | 같음 |
| `wr-task-check`(사이의 편집) | 첫 읽기 뒤 사람 몫으로 `기반 버전` 줄을 바꿈 | 다시 읽기가 첫 읽기와 달라 쓰지 않음 | 같음(규칙대로 멈춤) |
| `wr-release-mark` | `## 메타데이터` 끝에 `- released: v0.4.0` | 목록 읽기에 그 줄과 체크된 `T01`이 있다 | 같음 |
| `wr-verdict-note` | `#8`에 판정 한 줄 댓글 | 201 · 응답 `body`가 넘긴 파일과 같다 | 같음 |
| `wr-intake-absorb` | 외부 `#2`에 흡수 댓글 | 201 · `body` 같음 | 같음 |
| `wr-intake-defer` | 외부 `#1`에 `add_labels=tide:backlog` · 에픽 `#7` → `#1` 링크 | `labels`가 `bug` · `tide:backlog` · 링크 `relates_to` | 같음 |
| `wr-intake-close` | 외부 `#10`에 사유 댓글 뒤 `state_event=close` | `state` `closed` | 같음 |
| 미인증 | 토큰 없음 · 틀린 토큰으로 댓글 | 둘 다 401 `401 Unauthorized` — 댓글이 생기지 않았다 | 같음 |

**닫힘 대조표**

| 경로 | 닫힘 줄 | 사이클 이슈 | 흡수한 이슈 | 먼저 닫힌 이슈 | 닫힌 뒤 `rd-cycle-doc` |
|---|---|---|---|---|---|
| 기본 브랜치 커밋(API로 만듦) | 커밋 메시지 `Closes #8` · `Closes #2` · `Closes #13` | `#8` 열 초 안에 `closed` | `#2` `closed` | `#13` 닫힌 시각 그대로(13:10:12.820) | `#8` `closed` · `- released: v0.4.0` |
| 머지 요청 | 본문 `Closes #12` · `Closes #11` | `#12` 머지 뒤 `closed` | `#11` `closed` | — | `#12` `closed` · `- released: v0.5.0` |

머지 요청의 `closes_issues`는 만든 직후 빈 배열이었고 머지 뒤에 `#12` · `#11`이었습니다. 첫 머지 요청은 406 `Branch cannot be merged`(머지 가능 여부 계산 중)였고 다시 부르자 200이었습니다. tide는 GitLab 원격에서 머지 요청을 만들지 않으므로 이 경로는 기록만 합니다.

**판별 두 칸**(로컬 대역 서버 — GitLab이 아니다)

| 대역 서버의 응답 | `curl` 종료 | `version` 필드 | 결론 |
|---|---|---|---|
| 200 HTML(`detect-01`) | 0 | 없음 | `tl-unsupported` |
| 200 `version` 없는 JSON(`detect-02`) | 0 | 없음 | `tl-unsupported` |
| 502(`detect-03`) | 0 | — | `tl-no-response` |
| 503(`detect-04`) | 0 | — | `tl-no-response` |
| 실제 GitLab의 5xx · 점검 화면 | 재지 않음 — 실험 인스턴스에서 만들 수 없었다 | — | 조각 「M105의 판정이 묻지 않는 것」 |

**근거 대조표**(T05 — `python -I -X utf8 scratchpad/m105/evidence.py docs/reports/M105-recordings` · 검색 루트 `docs/reports/M105-recordings/`의 기록 43파일(`README.md` 제외) · 문자열 부분일치 건수의 합)

| 근거 자리 | 근거 문자열 | 보관본 건수 |
|---|---|---|
| write-01 | `"title":"M4 — 쓰기 실측: 한글 & 특수 #문자 + 더하기 = 100%"` | 9 |
| write-02 | `"title":"M5 — PowerShell 5.1 만들기: \"따옴표\" & 100% #태그"` | 4 |
| write-03 | `"title":"Feature: 내보내기 형식 추가 (pwsh 만들기)"` | 3 |
| write-01 | `기반 버전: v0.3.0\n\n## 흡수한 이슈\n\n- #2"` | 5 |
| write-04 | `"iid":8` | 9 |
| write-05 · 06 | `tide:m105-newlabel` | 2 |
| write-06 | `"color":"#6699cc"` | 2 |
| write-07 · 08 · 09 · 16 | `"link_type":"relates_to"` | 5 |
| write-10 · 11 | `- [x] M4-T01: 첫 태스크 & 특수 #문자` | 5 |
| write-11 | `기반 버전: v0.3.1` | 4 |
| write-12 · close-12 | `- released: v0.4.0` | 3 |
| write-13 | `판정 가능 · 추천 v0.4.0` | 1 |
| write-14 | `사이클 #8 이 흡수했습니다` | 1 |
| write-15 | `"labels":["bug","tide:backlog"]` | 2 |
| write-17 | `범위 밖이라 닫습니다` | 1 |
| write-18 · close-* | `"state":"closed"` | 14 |
| write-19 · 20 | `401 Unauthorized` | 2 |
| close-01 | `Closes #8\nCloses #2\nCloses #13` | 1 |
| close-04 | `"closed_at":"2026-12-02T13:10:12.820+09:00"` | 1 |
| close-06 | 파일 전체가 `[]`인 기록 | 1 |
| close-07 | `Branch cannot be merged` | 1 |
| close-08 | `"state":"merged"` | 1 |
| close-12 | `- released: v0.5.0` | 4 |
| detect-01 | `Welcome to nginx!` | 1 |
| detect-02 | `{"status":"ok"}` | 1 |
| detect-03 | `502 Bad Gateway` | 1 |
| detect-04 | `GitLab is not responding` | 1 |
| scope-01 | `"version":"14.9.3"` | 1 |
| scope-07 | `insufficient_scope` | 1 |

0인 행이 없습니다. `close-06` 행은 `[]`이 다른 파일의 빈 배열에도 들어(부분일치 47) 파일 전체가 그 값인 기록의 수로 셌습니다.

**T07 — 조각의 쓰기 규칙에 기대는 문장의 갈래 대조**

검색 패턴: `` `wr-[a-z-]+` `` · `본문을 고쳐 쓰는` · `닫힘 줄` · `릴리즈 표지와 닫힘의 차례` · `닿지 않을 때` · `쓰다가 끊겼을 때` · `「번호」` · `유입 선별` · `트래커 미연결` · `아직 없다`(`LC_ALL=C grep -nE`). 대상 파일 집합: `skills/*/SKILL.md`(히트 열두 줄 — `cycle` 38 · 91, `impl` 11, `milestone` 18 · 57 · 61 · 62 · 63, `release` 17 · 18 · 19, `review` 14)와 `docs/commands.md`의 연결 레포 서술(66 · 81 · 99 · 113 · 134행과 연결 설정 항목). 검색 루트: 저장소 루트. 갈래는 판별이 `gitlab`으로 끝난 레포에서 그 문장이 기대는 절차의 갈래입니다.

| 자리 | 문장이 기대는 것 | 갈래 | 성립 |
|---|---|---|---|
| `milestone` 18 | `wr-cycle-create` · `wr-epic-attach` · 「번호」 · 「닿지 않을 때」 · 「쓰다가 끊겼을 때」 | ⑴ 판별이 닿음 → 쓰기 표 행이 있어 만든다 ⑵ 닿지 않음 → 멈춘다 ⑶ 쓰기 표가 「아직 없다」 → 멈춘다 | ⑴ 성립(표 두 행 · `iid`가 번호) ⑵ 성립(M104와 같다) ⑶ 지금 드는 어댑터 없음 — 조건이 거짓일 뿐이다 |
| `milestone` 57 · 61 · 62 · 63 | 「유입 선별」 · `wr-intake-*` 셋의 차례 | 결론마다(흡수 · 보류 · 닫음 · 승격 · debug) | 성립 — 흡수 · 보류 · 닫음 행이 서고, 승격 · debug는 쓰는 것이 없다. 차례(만들기가 번호를 돌려준 뒤)는 플랫폼과 무관하다 |
| `impl` 11 | `wr-task-check` · 「본문을 고쳐 쓰는 항목」 | ⑴ 순차 ⑵ 병렬 레벨 뒤 메인이 차례로 ⑶ 멈춤 | ⑴ ⑵ 성립(고쳐 쓰기 행 · 다시 읽기 규칙이 GitLab에서 같음/다름 둘 다 쟀다) ⑶ 위와 같다 |
| `review` 14 | `wr-verdict-note` | ⑴ 쓴다 ⑵ 멈춤 | 성립 |
| `cycle` 38 | 단계 스킬의 쓰기 규칙 · 멈춤 | ⑴ 이어 도는 단계가 쓴다 ⑵ 멈춤 | 성립 — 쓰기 항목을 들지 않고 단계 스킬로 넘긴다 |
| `cycle` 91 | 유입을 보이기만 한다 | 하나 | 성립(쓰기 없음) |
| `release` 17 | `wr-release-mark` · `wr-cycle-close`(커밋 메시지와 PR 본문) · 「닫힘 줄」의 `pr` 마무리 확인 · 「릴리즈 표지와 닫힘의 차례」 | 게시 모드 해석의 갈래: ⑴ 모드 인자 · `.tide/release-mode`가 `pr` 또는 `release` ⑵ 모드 없음 ⑶ 바꾸는 갈래(표지가 있던 경우) | ⑴ 게시 축(`gh repo view`)이 GitLab 원격에서 실패 → 파일 편집 전에 멈춘다 — 표지 · 닫힘 쓰기 없음, 성립 ⑵ 「`gh` 부재 · 검증 실패면 push-only」 → 표지를 쓰고 커밋 메시지에 닫는 줄, PR 본문은 없다 — 성립. 다만 `pr` 마무리의 닫힘 확인에는 닿지 않는다(조각에 적었다) ⑶ 「그 버전의 릴리즈 PR 조회」의 「없음」은 문면이 「`gh`가 없어 조회하지 못한 경우」만 든다 — `gh`가 없는 GitLab 레포는 성립, `gh`가 있고 GitLab 원격이라 조회가 실패하는 갈래는 문면에 없다(리뷰가 바로잡음 — 반례 후보) |
| `release` 18 | 흡수한 이슈의 닫힘 줄과 `pr` 마무리의 확인 | 위 ⑵ | 닫힘 줄은 성립(커밋 메시지에 흡수한 이슈마다 한 줄 — 실측의 `#2`). 마무리 확인은 GitLab에 없다 |
| `release` 19 | 멈춤(「트래커 미연결」 · 「아직 없다」) | 위 `milestone` 18의 ⑵ · ⑶ | 성립 |
| `docs/commands.md` 66 · 81 · 99 · 113 | 「GitHub에 연결한 레포에서」 | GitLab 레포 | 연결 설정 항목이 「위 줄들이 GitLab에도 그대로 맞는다」를 적었다 — 만들기 · 체크 · 판정 댓글 · 이어 돌기는 GitLab 표로 같다 |
| `docs/commands.md` 134 | 「GitHub에 연결한 레포에서」 릴리즈의 표지와 PR 본문 닫힘 줄 | GitLab 레포 | 그 줄은 GitHub 서술이다. GitLab의 다름(push-only · 커밋 메시지에만)은 연결 설정 항목에 적었다 |
| `docs/commands.md` 연결 설정 항목 | GitLab 「읽기만」 · 「아직 없어 멈춥니다」 | — | 고쳤다(T08) |

**생명주기 상태표**(`lifecycle-state-table`) — 새 판정은 `F179`(본 검사)와 `F180`(통제)이고, `F177` · `F178`은 판정 조건(토큰 꼴)이 넓어졌습니다. 판정이 읽는 입력은 조각 `docs/conventions-tracker.md`와 `tracker-record-dirs:`가 든 디렉터리의 파일입니다.
- 전이 표의 전이 가운데 이 입력을 바꾸는 것은 없습니다 — 마일스톤 · 보고서 · CHANGELOG · 버전 파일 · 회고 · `.tide/`만 바뀝니다. 조각과 보관 기록은 구현 단계가 고치는 입력이고, 그 편집은 되돌림 표가 덮습니다.

| 상태 | 사본에서 만든 방법 | 기대 | 실제 (pwsh · bash) |
|---|---|---|---|
| ⑴ 사이클 중(`tr-draft` `tr-impl`) | 이 사이클의 편집을 마친 작업 트리 | 초록 | 아래 「마지막 측정」 |
| ⑵ · ⒇ · `st-fail-then-draft` | 해당 없음(리뷰 보고서 · 다음 마일스톤만 늘어난다 — 판정이 읽지 않는 입력) | — | ⑴과 같다 |
| ⑶ · ⑷ · ⑾ · ⒂ · ⒃ · ⒄ | 해당 없음(버전 파일 · CHANGELOG · 릴리즈 표지 · 태그만 바뀐다) | — | ⑴과 같다 |
| ⑸ · ⒀ · ⒁ | 해당 없음(회고 문서 · 이월 원장만 바뀐다) | — | ⑴과 같다 |
| ⑹ · ⑺ · ⑻ | 해당 없음(마일스톤 문서 · 에픽 등재만 바뀐다) | — | ⑴과 같다 |
| ⑼ · ⑽ · ⒆ | 해당 없음(debug 보고서 · `.tide/` · 버전 파일만 바뀐다) | — | ⑴과 같다 |
| ⑿ 파트 선택 실행(`tr-part-select`) | 되돌림 행마다 `run.ps1 F` · `run.sh F`로 돌렸습니다 | 행마다 기대 케이스가 붉음 | 아래 되돌림 표 |
| ⒅ 대상 레포에서 처음 도는 릴리즈(`tr-downstream`) | 사본을 만들지 않았습니다 — 하니스는 이 저장소에서만 돕니다 | 대상 레포에서 이 판정이 도는 값은 없습니다 | 해당 없음 |
| 목록 밖 — 새 보관 디렉터리를 선언에 더함 | 이 트리(`docs/reports/M105-recordings` 추가) | `F177`이 새 디렉터리를 읽고 초록 | ⑴과 같다 |
| 목록 밖 — 대응이 없는 어댑터의 쓰기 표에 `curl` 행 | 해당 없음(GitHub 쓰기 표는 `gh`를 쓰고 `tracker-token-env:`에 대응이 없다 — `F179`는 대응이 있는 어댑터만 읽는다) | — | ⑴과 같다 |

## 되돌림 실측

각 행은 작업 트리 밖 사본(`scratchpad/m105/rev/{행}` — `.git`을 뺀 저장소 전체를 복사)에 교란 하나를 넣고 `pwsh -NoProfile -File tests/discover/run.ps1 F` · `bash tests/discover/run.sh F`(Git Bash)를 차례로 돌린 값입니다(`scratchpad/m105/rev.py`). 행마다 새 사본에서 시작하고 끝나면 지웁니다. 기준 행은 사본이 아니라 작업 트리의 「마지막 측정」입니다.

<!-- reversal-table:start -->
<!-- reversal-table-main: F177 F179 -->

| 행 이름 | 깬 것 | 축 | 붉은 케이스 | 결과 |
|---|---|---|---|---|
| r-base | 교란 없음(작업 트리) | broken | — | pwsh 전수 1009/0 · Windows PowerShell 5.1 전수 1009/0 · bash F 185/0 |
| r-tw-dropname | GitLab 쓰기 표 `wr-verdict-note` 행(`curl`이 든 행)에서 `GITLAB_TOKEN`을 지움 | broken | F179 | pwsh F 184/1 · bash F179만 |
| r-gl-droprow | GitLab 쓰기 표의 `wr-epic-attach` 행을 지움 | broken | F152 | pwsh F 184/1 · bash F152만 |
| r-gl-dropwmark | GitLab 쓰기 표지 줄을 지움 | broken | F151, F152, F180 | pwsh F 182/3 · bash 같음 |
| r-tv-fragrunner | 조각에 합성 러너 등록 토큰 꼴(`GR1348941`과 x 스물) 한 줄을 넣음 | adversarial | F177 | pwsh F 184/1 · bash F177만 |
| r-tv-recrunner | 보관 기록 `write-13-verdict-note.json` 끝에 같은 합성 값 한 줄 | adversarial | F177 | pwsh F 184/1 · bash F177만 |

<!-- reversal-table:end -->

- **`r-gl-dropwmark`의 `F180`** — 표지가 없으면 통제의 사본이 고칠 쓰기 표를 찾지 못해 두 갈래 모두 차이가 0이 되어 붉습니다. 이때 `F179`는 읽을 표가 없어 초록이지만, 같은 교란을 `F151` · `F152`가 뭅니다 — 표지가 사라진 것은 본 검사가 잡고 통제는 「재지 못했다」를 붉음으로 드러냅니다.
- **`adversarial` 행 둘** — 실측 중 토큰 값이 조각이나 기록에 새어 드는 경로를 흉내 냈습니다(M104에서는 판별 응답에 러너 등록 토큰이 실제로 들어 있었습니다). 나머지는 표 · 표지 · 이름을 지운 것입니다.

## 미해결·후속 메모

1. **`read_api` 토큰은 남아 있습니다** — 사용자 범위 환경변수 `GITLAB_TOKEN_READAPI`와 그 토큰은 사용자 몫입니다. 스킬은 `tracker-token-env:`의 `GITLAB_TOKEN` 하나만 읽으므로 이 변수는 실측 전용입니다.
2. **정제 전 원본은 지웠습니다** — 사용자 확인(2026-12-02) 뒤 `scratchpad/m105/raw`를 지웠습니다. 그 안에는 실제 계정 이름 · 메일 · 사내 호스트가 들어 있었고 토큰 꼴은 없었습니다.
3. **기본 브랜치 경로는 git push로 재지 않았습니다** — impl 단계에서 가드가 git push를 막아 API로 커밋을 만들었습니다. 14.9 문서의 「기존 저장소의 첫 push에는 자동 닫기를 하지 않는다」도 재지 않았습니다. 스킬로 도는 연결 레포 실측(릴리즈 단계에서 실제 push가 난다)이 받습니다.
4. **GitLab에서는 릴리즈 뒤 닫힘 확인이 없습니다** — 「닫힘 줄」의 확인은 `pr` 모드 마무리에만 있고 GitLab 원격은 `pr` 모드가 서지 않습니다. GitHub push-only와 같은 처지이고 이 사이클은 조각에 그 사실만 적었습니다. 자동 닫기를 끈 프로젝트에서는 사이클 이슈가 열린 채 남아도 알림이 없습니다 — 다음 사이클 후보입니다.
5. **시험 프로젝트와 토큰 정리는 사용자 몫입니다** — 시험 프로젝트에 이번 실측의 이슈(`#8`~`#13`) · 댓글 · 라벨 `tide:m105-newlabel` · 머지 요청 하나 · 커밋 둘(기본 브랜치 · `release/v0.5.0` 브랜치)이 남았습니다. 다음 사이클(스킬 실측)에 다시 쓸 수 있어 지우지 않았습니다.
6. **`GITLAB_TOKEN`의 계정은 인스턴스 관리자입니다** — 토큰 범위를 확인하려고 부른 토큰 목록 API가 인스턴스 전체 토큰의 메타데이터를 돌려줬습니다(값은 없음 · 저장하지 않았습니다). 쓰기 실측에는 관리자 권한이 필요 없으므로, 스킬 실측 사이클에서는 프로젝트 멤버 권한만 가진 계정의 토큰으로 도는 편이 범위 주장과 맞습니다.
7. **고쳐 쓰기의 빈 본문 방지는 규칙이 아닙니다** — 실측 중 사고처럼 편집이 실패한 채 쓰면 다시 읽기 규칙은 통과하고 본문을 잃습니다. 「본문을 고쳐 쓰는 항목」은 「읽은 본문에서 그 줄만 바꿔」를 요구하지만, 쓰기 직전에 고친 본문이 읽은 본문과 한 줄만 다른지 확인하는 규칙은 없습니다. 조각 「M105의 판정이 묻지 않는 것」에 적었고, 규칙으로 세울지는 다음 사이클이 정합니다.
8. **반례 후보 — `release` 스킬의 표지 바꾸는 갈래** — 그 버전의 태그가 없을 때 릴리즈 PR 조회의 「없음」을 「`gh`가 없어 조회하지 못한 경우 포함」으로만 적어, `gh`가 설치된 GitLab 레포에서 조회가 실패하는 갈래가 문면에 없습니다. 이 사이클은 스킬을 고치지 않으므로 반례로 남깁니다 — 스킬 실측 사이클이 「조회하지 못한 경우」로 넓힐지 정합니다.
9. **PowerShell에서 `-o`로 받는 꼴은 재지 않았습니다** — 조각의 읽기 표 소개가 그 꼴을 정했지만, 실측은 변수로 받은 응답이 깨진 것까지입니다. `-o`로 받을 때 `-w`의 응답 코드 줄이 표의 「마지막 줄」 규칙과 맞는지도 다음 실측이 봅니다.

# M104 완료보고서 (impl)

## 개요

M104의 태스크 여덟을 마쳤습니다. GitLab을 셋째 어댑터로 세웠습니다 — 판별 절차의 GitLab 칸 · 읽기 표 · 행마다 「아직 없다」인 쓰기 표 · 토큰 환경변수 선언(`tracker-token-env:`) · 버전 하한(14.9)이 조각 `docs/conventions-tracker.md`에 섰습니다.
자체 호스팅 GitLab 14.9.3 CE의 비공개 시험 프로젝트에서 판별 갈래와 읽기 항목 여섯을 표의 명령으로 쟀고, 응답은 보관 절차대로 정제해 `docs/reports/M104-recordings/`에 두었습니다. 하니스에는 토큰 환경변수와 토큰 값을 묻는 케이스 여덟(`F171`~`F178`)을 더했습니다. `hooks/`는 바꾸지 않았고, `skills/`는 재작업 라운드 1에서 멈춤 문장 다섯 줄을 고쳤습니다.
태스크가 모두 같은 조각(`docs/conventions-tracker.md`)이나 하니스 파일을 고쳐 파일 집합이 겹쳤으므로 서브에이전트 없이 메인이 차례로 했습니다(T01 → T03 · T02 → T06 → T07 → T04 → T05 → T08).

재작업 라운드(rework): 1

**재작업 라운드 1**(2026-12-02) — 리뷰 라운드 0이 `불가`였습니다(차단 1 · 권장 4 · 사소 5 — 리뷰 보고서는 라운드마다 덮어쓰므로 그 라운드의 목록은 이 절이 듭니다). 차단은 쓰기 표가 「아직 없다」인 GitLab 연결에서 스킬 다섯의 멈춤 조건이 「트래커 미연결」 알림에만 걸려 판별 직후에 멈추지 않는다는 것이었고, 사용자가 (가) 스킬의 멈춤 문장을 넓히는 방향을 골랐습니다. 그래서 이번 사이클은 `skills/`를 고쳤고 완료 기준 3은 「부분」입니다(아래 「재작업 라운드 1」 태스크 항목).

## 태스크별 수행 내용

- **M104-T01 — 조사**(결과 표는 아래 「테스트 결과」의 조사 표 다섯)
  - **이름 하나를 더할 때 붉는 판정**: 작업 트리 밖 사본(`%TEMP%\m104\probe`)에서 `tracker-adapters:`에 `gitlab`만 더하고 pwsh로 파트 전부를 돌렸습니다. 붉은 것은 Part F의 넷(`F92` · `F126` · `F151` · `F152`)뿐이고 G · S · N · O · C · I · L · M · P · E · W는 초록이었습니다. 넷 모두 「어댑터 이름마다 표가 있다」는 기존 판정이라 T03이 표를 세우면 닫히는 것이고, T06이 판정을 새로 세울 일은 없었습니다.
  - **HTTP 클라이언트**: `curl` 8.15.0(Schannel)으로 정했습니다. pwsh 7에는 `curl` 별칭이 없고 Windows PowerShell 5.1에서는 `curl`이 `Invoke-WebRequest`의 별칭이라 `curl.exe`로 불러야 합니다(두 셸에서 `curl.exe`가 같은 401을 냈습니다). 토큰은 셸 변수로 헤더에 실어 명령 문자열에 값이 들지 않게 했습니다. 응답 코드는 `-w '%{http_code}'`, 헤더는 `-D`로 받습니다. 연결 실패는 종료 코드 7, 이름 풀이 실패는 6입니다.
  - **조사 중에 찾은 것**: 이 세션이 물려받은 `GITLAB_TOKEN`이 만료돼 있었습니다 — `/version`이 401과 「Token is expired」를 냈고, 이 응답을 판별 실측의 한 칸(`detect-01`)으로 썼습니다. 사용자가 토큰 둘을 새로 발급했고, 이 세션은 사용자 범위 환경변수에서 값을 셸 변수로만 읽었습니다(`%TEMP%\m104\env.sh`).
  - **`origin`의 꼴 · 쪽 나누기 · 필드**: M97 기록(`gitlab-03a-cycle1.json` · `gitlab-03e-epic-links.json` · `gitlab-07a-open-untagged-notlabels.json`)에서 이슈 번호가 `iid`, 본문이 `description`, 상태가 `opened` · `closed`, 링크 종류가 `link_type`임을 읽었습니다. 쪽 나누기와 `origin` 꼴은 T04에서 실물로 쟀습니다.
- **M104-T02 — 연결 설정 꼴 · 토큰 환경변수 · 판별 칸**
  - `td-explicit`: 값이 `gitlab`이면 같은 줄에 공백 하나를 두고 기준 URL을 적을 수 있게 했습니다. 처음에는 둘째 줄로 적었으나, 규약 본체(`docs/conventions.md` 356행)와 `skills/kickoff/SKILL.md`가 `.tide/tracker`를 「한 줄」로 적고 있어 둘째 줄은 스킬 문면을 고쳐야 했습니다 — 완료 기준 3(스킬 불변)을 지키려고 한 줄 꼴로 바꿨습니다. 기준 URL을 적지 않으면 `origin`이 HTTP(S)일 때 그 스킴 · 호스트 · 포트를 쓰고, SSH일 때는 파생하지 않습니다(T04가 SSH 7002 · 웹 7000으로 근거를 냈습니다).
  - `tracker-token-env:` gitlab=GITLAB_TOKEN을 세웠습니다. 토큰은 `{어댑터}={환경변수 이름}`이고 GitHub은 `gh`의 인증을 쓰므로 없습니다. 버전 하한 소절(14.9 — 첫 두 마디를 정수로 견준다)을 더했습니다.
  - 판별 절차 표는 행을 늘리지 않고 `td-explicit` · `td-remote` · `td-reach` 칸에 GitLab 갈래를 적었습니다. 사유 집합(`tracker-local-reasons:`)은 늘리지 않았습니다 — 환경변수 없음 · 401은 `tl-unauth`, 기준 URL 미정 · 401 아닌 다른 코드 · 하한 미달은 `tl-unsupported`, 프로젝트 404 · 403은 `tl-denied`, `curl`의 0 아닌 종료 코드는 `tl-no-response`입니다. `tl-unsupported`의 정의에 GitLab 갈래 둘을 더했습니다.
  - 구현 중 찾은 것: 처음 `td-reach` 칸에 따옴표로 감싼 `curl` 명령을 넣자 Part G의 `G1`이 붉었습니다. 같은 줄의 `docs/conventions-release.md` 인용 뒤에 따옴표 구획이 와서 인용 해소가 그것을 절 이름으로 읽었습니다(메모리에 적어 둔 함정). 그 칸은 「`td-remote`와 같은 꼴로 부른다」로 바꿨습니다.
- **M104-T03 — 읽기 표 · 본문 꼴 · 멈추는 쓰기 표**
  - `<!-- tracker-adapter:gitlab -->` 표에 읽기 항목 여섯의 행을 두었습니다. 목록은 `per_page=100`으로 읽고 `X-Next-Page`가 빌 때까지 `page`를 올립니다. 대괄호가 든 유입 질의는 `curl -g`로 글롭을 끕니다. 본문은 GitHub과 같은 「사이클 이슈 본문의 읽기 꼴」을 가리키고 다시 적지 않았습니다. 에픽의 속한 사이클은 링크(`/links`)와 본문 체크리스트 참조의 합입니다.
  - `<!-- tracker-write:gitlab -->` 표는 아홉 행 모두 「아직 없다 — 쓰기 항목을 부르는 스킬은 판별 다음에 멈춘다」이고, 표 아래에 멈춤 문구 한 줄을 정했습니다. 「닿지 않을 때」 문단에 「판별은 닿았지만 쓰기 표가 「아직 없다」인 실행도 같이 멈춘다」 한 줄을 더했습니다 — 스킬은 그 문단을 이름으로 가리키므로 문면을 고치지 않았습니다. 판별이 `gitlab`을 `tl-unsupported`로 끝내는 안은 읽기를 세우지 않는 것과 같아 고르지 않았습니다.
- **M104-T04 — GitLab 실측**(시험 프로젝트 `placeholder1/project`(보관본과 같은 자리표시자) · 14.9.3 CE)
  - 준비: 라벨 넷(`tide:` 셋 · `bug`)과 이슈 일곱(외부 `#1`(`bug`) · `#2` · 보류 `#3` · 사이클 `M1` `#4`(닫힘 · 표지) · `M2` `#5`(`#2` 흡수) · `M3` `#6`(`## 완료 기준` 없음) · 에픽 `E1` `#7`(체크리스트 `#4` · 링크 `#5`))을 손으로 만들었습니다. 스킬의 쓰기가 아닙니다.
  - 준비 중 찾은 것: 한글 제목을 Windows `curl`의 명령 줄 인자로 넘긴 만들기 넷이 400 `Bad Request`였고, 제목을 파일로 넘기자(`title@{파일}`) 201이었습니다. 쓰기 사이클이 받을 근거로 기록(`write-00`)을 남겼습니다.
  - 읽기 여섯 · 쪽 나누기 · 판별 갈래는 아래 「테스트 결과」의 표가 듭니다.
- **M104-T05 — 정제와 근거 대조**
  - 보관 절차 넷(`rc-raw` · `rc-scan` · `rc-ids` · `rc-control`)을 바이트 단위로 밟았습니다(`%TEMP%\m104\sanitize.py`). 스캔 항목 일곱(값 패턴 · 키 이름 꼴 · 계정 이름 · 계정 숫자 ID · 아바타 URL · 사내 호스트 · 사내 프로젝트 경로)이 정제본에서 0건이고 원본에서 각각 1건 이상, 합성 한 줄에서 각각 1건입니다. JSON 열아홉 파일의 최상위 꼴이 앞뒤로 같습니다. 항목별 수는 `docs/reports/M104-recordings/README.md`가 듭니다.
  - **값 패턴 · 키 이름 꼴의 1건은 실제 비밀이었습니다** — 판별의 프로젝트 조회 응답이 프로젝트 관리자 토큰에 러너 등록 토큰(`runners_token`)을 돌려줬습니다. 키 이름 꼴 스캔이 잡아 `TOKEN-MASKED`로 바꿨고, 조각 「M104 실측이 정한 것」에 「판별은 응답 코드만 쓰고 응답을 옮기지 않는다」를 적었습니다.
  - 남기는 식별자는 보관 전에 사용자에게 보이고 「이대로 보관」을 받았습니다(2026-12-01). 근거 대조표는 아래 「테스트 결과」에 있습니다.
- **M104-T06 — 하니스**
  - 등록표 행 셋(`F171` 줄 수 · `F172` 꼬리 금지 구분자 · `F173` 토큰 유일)과 손 케이스 다섯을 두 러너에 넣었습니다. `F174` 추출 positive-control · `F175` 대응 본 검사(꼴 · 선언된 어댑터 · 대문자 이름 · 어댑터마다 서로 다른 이름 하나 · 대응이 하나인 어댑터의 읽기 표에서 `rd-` 행마다 이름이 듦) · `F176` 그 통제(갈래 다섯) · `F177` 토큰 값 스캔 본 검사 · `F178` 그 통제(조각 사본 · 기록 디렉터리)입니다. 케이스 수는 999 → 1007(Part F 176 → 184)이고 `tests/discover/README.md`의 `cases:` 줄과 Part F 머리 · 내역 · 설명을 고쳤습니다.
  - 구현 중 고친 것 둘: ⑴ `F175`가 처음에 표의 머리 행 · 구분 행까지 물어 두 러너 모두 2로 붉었습니다 — `rd-` 행만 묻게 했습니다. ⑵ 똑같은 토큰을 두 번 적으면 `F173`과 `F175`가 함께 붉어 `F173`이 단독으로 붉을 수 없었습니다 — `F175`가 어댑터마다 서로 다른 이름으로 세게 했습니다(`F169`의 「서로 다른 값으로 센다」와 같은 처분).
  - `tests/**/*.ps1`은 ASCII만 썼습니다(삽입 스크립트가 파일 전체의 비-ASCII 0을 확인했습니다). README를 `sed -i`로 한 번 고친 자리에서 CRLF가 LF로 바뀌어 바로 되돌렸습니다(CR 2598 = 줄 수 2598).
- **M104-T07 — `rf-134`**
  - `docs/orchestration.md` 38행의 「5버킷 교차 요약」과 괄호 안의 버킷 이름 다섯을 지우고, 교차 요약의 버킷과 고정 형식은 `docs/conventions.md`의 "advisory 계획 규칙" 절이 정한다는 포인터로 바꿨습니다. 그 파일은 사이트가 인클루드하므로 사이트 빌드 출력은 릴리즈의 스캔이 봅니다.
- **M104-T08 — 서술 갱신**
  - 조각: 머리의 소비 서술 · `td-explicit` · 판별 표 · 「M104 실측이 정한 것」 · 「M104가 더한 판정」 · 「M104의 판정이 묻지 않는 것」 · `tracker-record-dirs:`(M104 기록 디렉터리)를 고쳤습니다.
  - `docs/epics/E5.md`에 「M104 결과」 소절을 더하고 「사이클 배분」 넷째에 나눈 사실을 적었습니다. `docs/commands.md`의 연결 설정 항목에 GitLab 두 줄을, `docs/project-context.md`의 조각 행에 M104 구절을 더했습니다. 이 저장소의 `.tide/tracker`는 `local`입니다.
- **재작업 라운드 1 — 리뷰 반환 처리**
  - **차단 1(완료 신호 2의 반례)**: `skills/milestone` · `impl` · `review` · `release` · `cycle`의 `SKILL.md`에서 멈춤 문장의 조건을 「판별이 닿지 못해 로컬 문서 모드로 끝났거나(알림이 「트래커 미연결」로 시작한다) 판별이 정한 어댑터의 쓰기 표가 「아직 없다」이면」으로 넓혔습니다(다섯 파일 각 한 줄). 문장 뒤쪽(무엇을 하지 않고 멈추는가)과 「닿지 않을 때」 포인터는 그대로입니다. 조건에 플랫폼 이름이 없어, 다음 플랫폼을 읽기만 먼저 세울 때는 다시 고치지 않습니다. 조각의 「닿지 않을 때」에 이 갈래를 스킬이 함께 든다는 문장과 처음 처분이 실패한 까닭을, E5 「M104 결과」의 완료 신호 2 줄에 반례를 적었습니다. 리뷰 전에는 `impl`이 태스크를 마친 뒤(`wr-task-check`), `release`가 버전 파일과 CHANGELOG를 고친 뒤(`wr-release-mark`)에야 멈췄을 자리입니다.
  - **권장 2**: 판별 표의 `td-remote` 명령에 `-w`로 응답 코드를 본문 뒤 마지막 줄로 받는 꼴을 넣고, `td-reach`의 프로젝트 조회는 본문을 버리고(`-o`) 코드만 받게 적었습니다(응답에 러너 등록 토큰이 든다). 버전 하한의 「넘는지」를 「이상인지」로 고쳤습니다. 보관본 README의 「명령 그대로」 두 제목을 실측의 꼴(`-D` · `-o` · `-w`)대로 고쳤습니다.
  - **권장 3**: 이 보고서의 시험 프로젝트 경로와 프로젝트 ID를 보관본과 같은 자리표시자로 바꿨습니다. 그때의 리뷰 보고서에 든 같은 식별자 세 곳도 서술어로 바꿨습니다(그 파일은 다음 라운드 리뷰가 덮어씁니다).
  - **권장 4**: `docs/commands.md`의 「범위 `read_api` 이상」을 걷었습니다 — 실측이 토큰 범위를 기록하지 않았습니다(후속 메모 1).
  - **권장 5**: 정제 전 원본 디렉터리 `%TEMP%\m104\raw`를 지웠습니다. 지우기 전에 `%TEMP%\m104` 아래 전부와 세션 scratchpad에서 러너 등록 토큰 꼴(`GR1348941` 뒤 여덟 자 이상)을 찾아 그 디렉터리의 두 파일만 실제 값을 든 것을 확인했습니다(다른 히트는 패턴 문자열).
  - **사소 6~10**: `run.sh`의 합성 토큰을 `printf`로 조립하게 바꿨습니다(저장소에 토큰 꼴 글자 0). `F175`의 경계(명령 없이 산문에만 이름이 든 행도 초록)와 러너 등록 토큰 꼴을 `tests/discover/README.md`와 조각 「M104의 판정이 묻지 않는 것」에 적었습니다. 완료 기준 4 · 9의 근거를 좁히고 범위 밖 한 건을 적었습니다(아래 대조표). E5의 「판정을 새로 세우지 않았다」를 「어댑터별 표 판정은」으로 좁혔습니다.
  - 구현 중 찾은 것: 판별 표 칸에 넣은 `\n`이 bash heredoc을 지나며 실제 줄바꿈이 되어 표 행이 갈라졌고 `F127` · `F128`이 붉었습니다(메모리의 heredoc 백슬래시 함정). 바이트 치환으로 되돌린 뒤 초록입니다.

## 완료 기준 대조

| 기준 | 판정 | 근거 |
|---|---|---|
| 1 | 충족 | 아래 「테스트 결과」의 조사 표 다섯(붉는 판정 · HTTP 클라이언트 · `origin` 꼴 · 쪽 나누기 · 필드)입니다. 붉는 판정 표는 `gitlab`만 더한 사본을 pwsh 7.7.0으로 파트마다 돌린 값이고, 붉은 넷(`F92` · `F126` · `F151` · `F152`)은 모두 T03(읽기 · 쓰기 표)이 받습니다 |
| 2 | 충족 | 조각에 `tracker-adapters:`의 `gitlab` · `tracker-token-env:` · GitLab 읽기 표(행 6 = `tracker-read-items:` 6) · GitLab 쓰기 표(행 9 = `tracker-write-items:` 9) · 판별 표의 GitLab 칸 · 멈춤 문구가 있습니다. 행 수는 `F92` · `F152`가 이 트리에서 초록으로 묻습니다. 토큰 값 0은 `F177`(조각과 `tracker-record-dirs:` 다섯 디렉터리의 파일 전부 — 패턴 `glpat-[A-Za-z0-9_-]{20,}`)이 0입니다 |
| 3 | 부분 | 반례가 하나 있습니다 — 쓰기 표가 「아직 없다」인 어댑터에서 멈추려면 스킬 다섯(`milestone` · `impl` · `review` · `release` · `cycle`)의 멈춤 문장이 그 갈래를 들어야 했습니다(리뷰 라운드 0 차단 1). 사용자가 스킬을 고치는 방향을 골라 그 다섯 줄을 고쳤고 `git diff -- skills`는 다섯 파일 각 한 줄, `hooks`는 0줄입니다. 반례는 E5 「M104 결과」와 조각 「닿지 않을 때」에 적었습니다. 그 밖에 한 번 나온 자리(`.tide/tracker`의 둘째 줄 — `skills/kickoff/SKILL.md`가 「한 줄」로 적는다)는 설정을 한 줄 꼴로 바꿔 스킬을 고치지 않았습니다(T02). 읽기 쪽만 보면 스킬 변경은 0입니다 |
| 4 | 충족 | 아래 읽기 대조표 — 읽기 여섯이 손으로 만든 이슈와 같습니다. 구획이 빠진 `M3`(`#6`)이 `rd-cycle-latest`의 답이고 그 본문에 `## 완료 기준`이 없음을 보관본(`read-01-cycles.json`)이 받칩니다. 「알리고 멈춘다」는 그 본문에 읽기 꼴의 규칙을 적용한 결과(`%TEMP%\m104\judge.py`)이고 스킬이 낸 출력을 관측한 것이 아닙니다(스킬로 도는 실측은 뒤 사이클). `per_page=2`로 사이클 셋을 두 쪽으로 읽어 합친 목록이 한 쪽 읽기와 같습니다(`read-02` 헤더 `X-Next-Page: 2` → 빈 값) |
| 5 | 충족 | 아래 판별 표 — 갈래 일곱 칸마다 결론과 사유가 있습니다. 「권한 없는 프로젝트」는 관리자 아닌 계정 토큰으로 `/version` 200 · 프로젝트 조회 404 `404 Project Not Found`이고 없는 프로젝트의 응답과 글자까지 같습니다(`tl-denied`). 「환경변수 없음」 칸은 규칙상 요청을 하지 않는 갈래라 요청이 없는 결론이고, 같은 사유(`tl-unauth`)를 내는 토큰 없는 요청의 401을 함께 적었습니다. 재지 못한 칸(버전 하한 미달 · 기준 URL을 적은 판별 · 인증서 실패)은 조각 「M104의 판정이 묻지 않는 것」에 있습니다 |
| 6 | 충족 | `docs/reports/M104-recordings/README.md`에 스캔 항목 일곱의 원본 · 정제본 건수(정제본 모두 0, 원본 1 · 1 · 94 · 16 · 15 · 91 · 50)와 합성 통제(각 1)가 있습니다. 근거 대조표(아래)의 근거 문자열 스물다섯이 보관본에서 모두 1건 이상이고, 세는 명령과 검색 루트를 그 표 위에 적었습니다 |
| 7 | 충족 | 아래 「마지막 측정」 — `tests/discover` pwsh 7.7.0 · Windows PowerShell 5.1 전수가 FAIL 0이고 총계가 `cases:` 1007과 같습니다(`F1`). sh 축 전수는 측정 배당대로 릴리즈 PR의 CI `posix` 레그가 판정합니다 |
| 8 | 충족 | 아래 되돌림 표 — 교란마다 그 판정의 케이스가 pwsh · bash 각각 붉었습니다 |
| 9 | 충족 | `docs/orchestration.md`가 버킷 수 · 이름을 적지 않고 `docs/conventions.md`의 "advisory 계획 규칙" 절을 가리킵니다. 옛 수 검색 — 패턴 `5버킷` · `5 버킷` · `다섯 버킷` · `5종` · 대상 `README.md` · `docs/*.md` · `site/docs/*.md` · `skills/*/SKILL.md` · 루트 저장소 루트 · 대조 항목 「fleet 교차 요약의 버킷 수」. 히트 넷 가운데 고친 것은 `docs/orchestration.md` 38행 하나이고, `docs/conventions.md` 677행의 「사이클 position 5종」은 debug 둘을 뺀 사이클 position의 수라 맞으며, `docs/project-context.md` 308 · 425행의 「5종」은 다른 것(완주 플래그 · git 쓰기)의 수입니다. 이력 문서(`docs/milestones/` · `docs/reports/`)는 시점 기록이라 뺐습니다. 대상 집합 밖에 같은 패턴이 하나 있습니다 — `tests/fleet/README.md` 43행 「교차 요약 5버킷」은 픽스처 레포 다섯의 수라 고치지 않았습니다(리뷰 라운드 0 사소 9) |
| 10 | 충족 | 조각 머리에 GitLab 한 줄, `td-explicit`의 「GitLab 어댑터가 서는 사이클이 더한다」와 판별 표의 「GitLab 판정은 아직 없다」가 실제 규칙으로 바뀌었습니다(`grep` 0건). `docs/epics/E5.md`에 「M104 결과」(완료 신호 2의 읽기 쪽 결론 · 뒤 사이클이 이어받는 것)가 있고, `docs/commands.md`에 GitLab 연결 설정 · `GITLAB_TOKEN` 두 줄이 있습니다. `.tide/tracker`는 `local`입니다 |

## 변경 파일 요약

| 구분 | 파일 |
|---|---|
| 추가 | `docs/reports/M104-recordings/README.md`와 기록 26파일 · `docs/reports/M104-impl.md` |
| 수정 | `docs/conventions-tracker.md` · `tests/discover/run.sh` · `tests/discover/run.ps1` · `tests/discover/README.md` · `docs/orchestration.md` · `docs/epics/E5.md` · `docs/commands.md` · `docs/project-context.md` · `skills/milestone/SKILL.md` · `skills/impl/SKILL.md` · `skills/review/SKILL.md` · `skills/release/SKILL.md` · `skills/cycle/SKILL.md`(재작업 라운드 1 — 멈춤 문장 한 줄씩) |
| 삭제 | 없음 |

기준선은 이 단계 시작 시점의 워킹트리입니다. `docs/milestones/M104.md`와 `docs/epics/E5.md`의 M104 한 줄은 직전 마일스톤 단계의 미커밋 산출물입니다.

## 테스트 결과

| 축 | 값의 출처 | 값 |
|---|---|---|
| 로컬에서 잰 값 | `axis-valued-locally` (pwsh 7.7.0 · Windows PowerShell 5.1 전수 · Git Bash `bash`의 Part F) | 아래 「마지막 측정」 |
| 판정을 CI에 넘긴 축 | `axis-judged-by-ci` (`sh` 축 전수 — `dash` · `bash`) | 릴리즈 단계에서 PR CI `posix` 레그로 확인 |

**마지막 측정**(재작업 라운드 1 — 이 보고서를 고친 뒤의 작업 트리, 2026-12-02):

| 실행 환경 | 명령 | 결과 |
|---|---|---|
| pwsh 7.7.0 | `pwsh -NoProfile -File tests/discover/run.ps1` (전수) | PASS=1007 FAIL=0 |
| Windows PowerShell 5.1 | `powershell.exe -NoProfile -File tests/discover/run.ps1` (전수) | PASS=1007 FAIL=0 (5.1.26100.9818) |
| Git Bash `bash` | `bash tests/discover/run.sh F` (작업 트리 · Part F) | PASS=183 FAIL=0 |

캐시가 아님(`measure-not-cached`) — 하니스는 빌드 캐시가 없는 스크립트이고, 결과 줄의 총계가 `tests/discover/README.md`의 `cases:` 선언(1007)과 같은지 `F1`이 이 실행에서 대조했습니다.

**조사 표 ⑴ 이름 하나를 더할 때 붉는 판정**(사본 `tracker-adapters:` local github gitlab · 표 없음 · pwsh 7.7.0)

| 파트 | 결과 | 붉은 케이스 | 받는 태스크 |
|---|---|---|---|
| F | 171/4 | `F92`(읽기 표 행 6 없음) · `F126`(어댑터 표지 없음) · `F151`(쓰기 표지 없음) · `F152`(쓰기 표 행 9 없음) | T03 |
| G · S · N · O · C · I · L · M · P · E · W | 모두 FAIL 0 | — | — |

**조사 표 ⑵ HTTP 클라이언트**

| 물음 | 값 |
|---|---|
| 두 셸에서 같은 명령이 도는가 | Git Bash의 `curl`과 pwsh 7 · Windows PowerShell 5.1의 `curl.exe`가 같은 401을 냈습니다. pwsh 7에는 `curl` 별칭이 없고 5.1의 `curl`은 `Invoke-WebRequest`입니다 |
| 토큰이 명령 기록에 남지 않는 꼴 | 셸 변수(`$GITLAB_TOKEN` · `$env:GITLAB_TOKEN`)로 헤더에 싣습니다 — 명령 문자열에는 변수 이름만 듭니다 |
| 응답 코드와 헤더 | `-w '%{http_code}'` · `-D {파일}` |
| 실패의 종료 코드 | 연결 실패 7 · 이름 풀이 실패 6(`detect-12` · `detect-13`). 인증서 실패는 재지 않았습니다(시험 인스턴스가 `http`) |

**조사 표 ⑶ `origin`의 꼴**(`detect-15` — 빈 git 레포에 `origin`만 붙여 규칙을 적용)

| `origin` | 기준 URL | 프로젝트 경로 |
|---|---|---|
| `http://{호스트}:7000/{계정}/{프로젝트}.git` | `http://{호스트}:7000` | `{계정}/{프로젝트}` |
| `https://gitlab.example.com/group/sub/proj` | `https://gitlab.example.com` | `group/sub/proj`(하위 그룹 그대로) |
| `ssh://git@{호스트}:2222/{계정}/{프로젝트}.git` | 파생하지 않음 → `.tide/tracker`에 적거나 `tl-unsupported` | `{계정}/{프로젝트}` |
| `git@{호스트}:{계정}/{프로젝트}.git` | 같음 | `{계정}/{프로젝트}` |

시험 인스턴스의 프로젝트 응답은 `ssh_url_to_repo`가 7002, `web_url`이 7000이었습니다(`detect-03`) — SSH에서 기준 URL을 파생하면 틀린 포트가 나옵니다.

**조사 표 ⑷ 쪽 나누기**

| 질의 | 쪽 | 헤더 | 이슈 |
|---|---|---|---|
| `labels=tide:cycle&state=all&per_page=100` | 1 | `X-Next-Page` 빈 값 · `X-Total: 3` | `#4` `#5` `#6` |
| 같은 질의 `per_page=2` | 1 · 2 | `X-Next-Page: 2` → 빈 값 · `X-Total: 3` | `#6` `#5` · `#4` — 합집합이 위와 같음 |

**조사 표 ⑸ 필드**

| 돌려줄 것 | 필드 |
|---|---|
| 번호 | `iid`(프로젝트 안 번호 — 전역 `id`가 아니다) |
| 제목 · 본문 · 상태 | `title` · `description` · `state`(`opened` · `closed`) |
| 라벨 · 만든 날 | `labels`(이름 배열) · `created_at` |
| 에픽의 링크된 이슈 | `GET /issues/{iid}/links` 응답의 `iid` · `link_type` |

**읽기 대조표**(기록 `read-01`~`read-06` · 규칙 적용은 `%TEMP%\m104\judge.py`)

| 읽기 항목 | 표의 명령이 낸 것 | 손으로 만든 이슈 | 같음 |
|---|---|---|---|
| `rd-cycle-latest` | `M3` · `#6` · 「M3 — 구획이 빠진 시험 사이클」 | 사이클 셋 가운데 가장 큰 번호 `M3` | 같음 |
| `rd-cycle-doc`(`M2`) | 구획 넷 있음 · 태스크 둘(`[x]` · `[ ]`) · 표지 없음 · 흡수 `#2` | 그대로 | 같음 |
| `rd-cycle-doc`(`M3`) | `## 완료 기준` 없음 → 읽기 꼴의 「알리고 멈춘다」 | 그 구획을 빼고 만듦 | 같음 |
| `rd-cycle-all` | `M1`(`closed` · `- released: v0.1.0`) · `M2` · `M3` | 그대로 | 같음 |
| `rd-epic-open` | `E1` `#7` — 체크리스트 `#4` + 링크 `#5`(`relates_to`) = `#4` · `#5` | 체크리스트에 `#4`, 링크로 `#5` | 같음 |
| `rd-intake-open` | 질의 `#1`(`bug`) · `#2` → 열린 사이클 `M2`의 흡수 `#2`를 빼 `#1` | 라벨 없는 `#2` · `bug`만 있는 `#1` · 흡수 `#2` | 같음 |
| `rd-intake-backlog` | `#3`(`tide:backlog`) | 그대로 | 같음 |

설명은 모두 LF였습니다(`description`의 CR 0). 웹 화면에서 고친 본문은 재지 않았습니다.

**판별 표**(기록 `detect-01`~`detect-15`)

| 갈래 칸 | 요청과 응답 | 결론 · 사유 |
|---|---|---|
| 설정 `gitlab` · 닿는 프로젝트 | `/version` 200 `14.9.3` · `/projects/{경로}` 200 | GitLab 어댑터로 읽는다 |
| 환경변수 없음 | 규칙이 요청을 하지 않는다 — 같은 사유의 토큰 없는 `/version`은 401 `401 Unauthorized`(`detect-05`) | `tl-unauth` |
| 틀린 토큰 · 만료된 토큰 | `/version` 401 `401 Unauthorized`(`detect-04`) · 401 「Token is expired」(`detect-01`) | `tl-unauth` |
| 권한 없는 프로젝트 | 관리자 아닌 계정 토큰: `/version` 200 · `/projects/{경로}` 404 `404 Project Not Found` · 이슈 목록 404 같은 문구 | `tl-denied` |
| 없는 프로젝트 | 두 토큰 모두 404 `404 Project Not Found` — 권한 없는 프로젝트와 글자까지 같음 | `tl-denied`(가르지 않는다) |
| `origin` 없음 | `git remote get-url origin` 종료 코드 2 「No such remote 'origin'」 | `tl-unsupported` |
| 닿지 않는 호스트 | 닫힌 포트 curl 종료 7 · 풀리지 않는 이름 6 | `tl-no-response` |
| (더 잰 칸) GitHub 호스트에 `gitlab` 설정 | `https://github.com/api/v4/version` 404 `Not Found` | `tl-unsupported`(401 아닌 다른 코드) |
| 재지 않음 | 버전 하한 미달(인스턴스가 14.9.3 하나) · `.tide/tracker`에 기준 URL을 적은 판별 · 인증서 실패 | 조각 「M104의 판정이 묻지 않는 것」 |

**근거 대조표**(T05 — `python -I %TEMP%\m104\evidence.py docs/reports/M104-recordings` · 검색 루트 `docs/reports/M104-recordings/`의 기록 26파일(`README.md` 제외) · 문자열 부분일치 건수의 합)

| 근거 자리 | 근거 문자열 | 보관본 건수 |
|---|---|---|
| detect-02 · 06 | `"version":"14.9.3"` | 2 |
| detect-01 | `Token is expired` | 2 |
| detect-04 · 05 | `401 Unauthorized` | 3 |
| detect-07~10 | `404 Project Not Found` | 4 |
| detect-03 | `ssh://git@gitlab.example:7002` | 1 |
| detect-03 | `http://gitlab.example:7000/placeholder1/project` | 14 |
| detect-11 | `No such remote 'origin'` | 1 |
| detect-12 | `curl: (7) Failed to connect` | 1 |
| detect-13 | `curl: (6) Could not resolve host` | 1 |
| detect-14 | `Not Found` | 5 |
| detect-15 | `base=(none: SSH)` | 2 |
| read-01 | `"title":"M3 — 구획이 빠진 시험 사이클"` | 2 |
| read-01 | `"state":"closed"` | 2 |
| read-01 | `- released: v0.1.0` | 2 |
| read-01 | `## 흡수한 이슈\n\n- #2` | 3 |
| read-01 | `- [x] M1-T01: 첫 태스크` | 2 |
| read-02 | `X-Next-Page: 2` | 1 |
| read-02 | `X-Total: 3` | 2 |
| read-03 | `- [ ] #4` | 1 |
| read-04 | `"link_type":"relates_to"` | 1 |
| read-04 | `"iid":5` | 3 |
| read-05 | `"labels":["bug"]` | 1 |
| read-06 | `"labels":["tide:backlog"]` | 1 |
| write-00 | `Bad Request` | 1 |

0인 행이 없습니다. `"version":"14.9.3"`은 detect-02와 detect-06이 함께 드는 문자열이라 한 행으로 적었습니다.

**생명주기 상태표**(`lifecycle-state-table`) — 새 판정은 등록표 행 셋과 손 케이스 다섯(`F171`~`F178`)입니다. 판정이 읽는 입력은 조각 `docs/conventions-tracker.md`와 `tracker-record-dirs:`가 든 디렉터리의 파일입니다.
- 전이 표의 전이 가운데 이 입력을 바꾸는 것은 없습니다 — 마일스톤 · 보고서 · CHANGELOG · 버전 파일 · 회고 · `.tide/`만 바뀝니다. 조각과 보관 기록은 구현 단계가 고치는 입력이고 그 편집은 되돌림 표의 행들이 덮습니다.

| 상태 | 사본에서 만든 방법 | 기대 | 실제 (pwsh · bash) |
|---|---|---|---|
| ⑴ 사이클 중(`tr-draft` `tr-impl`) | 이 사이클의 편집을 마친 작업 트리 | 초록 | 아래 되돌림 기준 행과 「마지막 측정」 |
| ⑵ · ⒇ · `st-fail-then-draft` | 해당 없음(리뷰 보고서 · 다음 마일스톤만 늘어난다 — 판정이 읽지 않는 입력) | — | ⑴과 같다 |
| ⑶ · ⑷ · ⑾ · ⒂ · ⒃ · ⒄ | 해당 없음(버전 파일 · CHANGELOG · 릴리즈 표지 · 태그만 바뀐다) | — | ⑴과 같다 |
| ⑸ · ⒀ · ⒁ | 해당 없음(회고 문서 · 이월 원장만 바뀐다) | — | ⑴과 같다 |
| ⑹ · ⑺ · ⑻ | 해당 없음(마일스톤 문서 · 에픽 등재만 바뀐다) | — | ⑴과 같다 |
| ⑼ · ⑽ · ⒆ | 해당 없음(debug 보고서 · `.tide/` · 버전 파일만 바뀐다) | — | ⑴과 같다 |
| ⑿ 파트 선택 실행(`tr-part-select`) | 되돌림 행과 기준 사본 모두 `run.ps1 F` · `run.sh F`로 돌렸습니다 | 기준 초록 · 행마다 기대 케이스가 붉음 | 아래 되돌림 표 |
| ⒅ 대상 레포에서 처음 도는 릴리즈(`tr-downstream`) | 사본을 만들지 않았습니다 — 하니스는 이 저장소에서만 돕니다 | 대상 레포에서 이 판정이 도는 값은 없습니다. 스킬은 대상 레포에 조각이 없으면 설치본의 조각을 읽으므로 토큰 환경변수 이름은 설치본의 `GITLAB_TOKEN`이 됩니다 | — |
| 목록 밖 — 새 보관 디렉터리를 선언에 더함 | 이 트리(`docs/reports/M104-recordings` 추가) | `F177`이 새 디렉터리를 읽고 초록 | ⑴과 같다(`F177` 0) |

## 되돌림 실측

각 행은 작업 트리 밖 사본(`%TEMP%\m104\rev` — 저장소 전체를 복사)에 교란 하나를 넣고 `pwsh -NoProfile -File tests/discover/run.ps1 F` · `bash tests/discover/run.sh F`를 차례로 돌린 값입니다. 행마다 조각과 기록 파일을 작업 트리 원본에서 다시 복사해 깨끗한 기준선에서 시작했고(교란 스크립트 `%TEMP%\m104\mut.py`), 기준 행을 먼저 쟀습니다. 결과 칸의 총계는 pwsh의 Part F 값이고, bash는 붉은 케이스 목록이 pwsh와 같았습니다.

<!-- reversal-table:start -->
<!-- reversal-table-main: F173 F175 F177 -->

| 행 이름 | 깬 것 | 축 | 붉은 케이스 | 결과 |
|---|---|---|---|---|
| r-base | 교란 없음(기준 사본) | broken | — | pwsh F 183/0 · bash FAIL 0 |
| r-te-dup | `tracker-token-env:` 끝에 같은 토큰 `gitlab=GITLAB_TOKEN`을 한 번 더 | broken | F173 | pwsh F 182/1 · bash F173만 |
| r-te-dropname | GitLab 읽기 표 `rd-cycle-all` 행에서 `GITLAB_TOKEN`을 지움 | broken | F175 | pwsh F 182/1 · bash F175만 |
| r-tv-frag | 조각에 합성 토큰 꼴(`glpat-`과 x 스물) 한 줄을 넣음 | adversarial | F177 | pwsh F 182/1 · bash F177만 |
| r-tv-rec | 보관 기록 `detect-14-github-host.txt` 끝에 같은 합성 값 한 줄 | adversarial | F177 | pwsh F 182/1 · bash F177만 |
| r-gl-droprow | GitLab 읽기 표의 `rd-epic-open` 행을 지움 | broken | F92 | pwsh F 182/1 · bash F92만 |
| r-gl-dropwmark | GitLab 쓰기 표지 줄을 지움 | broken | F151, F152 | pwsh F 181/2 · bash 같음 |
| r-gl-undeclare | `tracker-adapters:`에서 `gitlab`을 지우고 표는 둠 | broken | F92, F126, F151, F152, F175, F176 | pwsh F 177/6 · bash 같음 |
| r-decl-dupline | `tracker-token-env:` 선언 줄을 한 줄 더 적음 | broken | F25, F171 | pwsh F 181/2 · bash 같음 |

<!-- reversal-table:end -->

- **`adversarial` 행 둘** — 실측 중 토큰 값이 기록이나 조각에 새어 드는 경로를 흉내 냈습니다(M104에서 실제로 러너 등록 토큰이 응답에 들어 있었습니다). 나머지는 표 · 선언을 지우거나 겹치게 한 편집입니다.
- **`r-gl-undeclare`의 `F176`** — 선언에서 어댑터를 지우면 `gitlab=GITLAB_TOKEN`이 「선언 밖 어댑터의 대응」이 되어 `F175`가 붉고, 통제의 갈래 가운데 그 어댑터의 행을 바꾸는 둘(`dupadapter` · `dropname`)은 행 검사에 닿지 않아 차이가 0이 됩니다. 통제가 기준선의 그 어긋남을 따라 움직인 것이고, 선언과 표가 함께 깨진 교란이라 그대로 둡니다.
- **처음 측정에서 고친 것** — 첫 9행 측정에서 `r-te-dup`이 bash만 `F175` · `F176`을 함께 붉혔고(`te_bad`가 같은 이름 두 줄을 한 값으로 넘겨 행 비교가 깨짐), `r-te-dropname`이 두 러너 모두 `F176`을 함께 붉혔습니다(대응이 둘인 어댑터에서 행 검사를 건너뛰어, 이미 빠진 행이 가려짐). 두 러너 모두 「대응이 둘이어도 첫 이름으로 행을 묻는다」로 고친 뒤 영향받는 네 행(기준 · 두 `te` 행 · `r-gl-undeclare`)을 다시 쟀고 위 값이 그 재측정입니다. 나머지 다섯 행은 `TeBad` · `te_bad`를 거치지 않아 첫 측정 값입니다.
- **재작업 라운드 1** — 판정 코드는 고치지 않았고, `run.sh`의 `tv_fixture`가 합성 값을 글자 대신 `printf`로 조립하게만 바꿨습니다. 그 통제 `F178`이 Git Bash `bash`의 Part F에서 `1|1`로 초록이라 조립한 값이 판정에 잡힙니다. 위 아홉 행의 교란은 `%TEMP%\m104\mut.py`가 사본에 직접 넣으므로 이 변경을 거치지 않아 다시 재지 않았습니다. 스킬 다섯의 멈춤 문장은 기계 판정이 아니라 되돌림 행이 없습니다(후속 메모 7).

## 미해결·후속 메모

1. **GitLab 쓰기는 다음 사이클이다** — 쓰기 표 아홉 행 · 흡수한 이슈의 MR · push 함께 닫힘(M97은 사이클 이슈 하나만 쟀다) · 한글 제목을 파일로 넘기는 쓰는 법(`write-00`) · 스킬로 도는 연결 레포 실측(`rf-130` · M103 `status` 갈래 재측정 · 미인증 알림 문구 · 결론 질문 나눠 묻기)이 남았습니다(E5 「M104 결과」).
2. **재지 않은 판별 칸 셋** — 버전 하한 미달 인스턴스 · `.tide/tracker`에 기준 URL을 적은 판별 · 인증서 실패(`tl-no-response`로 받지만 문구는 「응답 없음」)는 조각 「M104의 판정이 묻지 않는 것」에 있습니다.
3. **판별 응답을 옮기지 않는 규칙은 기계가 묻지 않습니다** — 프로젝트 조회 응답에 러너 등록 토큰이 듭니다. 보관본은 키 이름 꼴 스캔(사람이 도는 절차)이 잡고, 하니스 `F177`은 `glpat-` 꼴만 봅니다. 러너 등록 토큰 꼴(`GR1348941…`)을 `F177`에 더할지는 리뷰가 판단할 자리입니다.
4. **시험 프로젝트와 토큰 정리는 사용자 몫입니다** — 시험 프로젝트(`placeholder1/project`)의 라벨 넷 · 이슈 일곱, 그리고 토큰 둘(`GITLAB_TOKEN` · `GITLAB_TOKEN_NOACCESS`)은 그대로 있습니다. 다음 사이클(GitLab 쓰기)의 실측에 다시 쓸 수 있습니다.
5. **이 세션의 사용자 범위 환경변수** — 사용자가 토큰을 새로 등록한 뒤에도 이 세션은 옛 값을 물려받고 있어, 실측 스크립트가 사용자 범위에서 값을 셸 변수로 읽었습니다(`%TEMP%\m104\env.sh`). 스킬이 도는 실측에서는 새 세션이 필요합니다.
6. **토큰 범위는 재지 않았습니다** — 읽기에 필요한 최소 범위(`read_api`로 충분한가)를 실측이 기록하지 않아 `docs/commands.md`에서 범위 주장을 걷었습니다. 쓰기 사이클이 쓰는 토큰의 범위와 함께 재서 적을 자리입니다.
7. **스킬의 멈춤이 실제로 판별 직후에 나는지는 스킬로 재지 않았습니다** — 재작업 라운드 1은 문장을 고쳤을 뿐이고, 연결된 GitLab 레포에서 쓰기 단계를 불러 보는 실측은 스킬 실측 사이클(위 1)이 받습니다. 그 문장에 「아직 없다」 갈래가 드는지도 기계가 묻지 않습니다(조각 「M104의 판정이 묻지 않는 것」).
8. **정제 전 원본은 지웠습니다** — `%TEMP%\m104\raw`(러너 등록 토큰 원문을 든 두 파일 포함)를 재작업 라운드 1에서 지웠습니다. `%TEMP%\m104`의 나머지는 정제본 · 스크립트 · 되돌림 사본입니다.

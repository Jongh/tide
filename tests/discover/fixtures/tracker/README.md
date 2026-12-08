# 트래커 가짜 어댑터 픽스처 (M110)

`tests/discover`의 Part X가 읽는 녹화 픽스처다. 계약은 `docs/conventions-tracker.md`의 "가짜 어댑터" 절이고, 이 디렉터리는 그 절의 `tracker-fake-dir:` 선언이 가리킨다.
두 러너(`run.sh` · `run.ps1`)의 참조 구현이 상태마다 결론을 내고 아래 `expect` 줄과 견준다. 무엇을 묻고 무엇을 묻지 않는지는 `tests/discover/README.md`의 Part X 절이 든다.

## 꼴

상태 하나가 파일 하나(`{상태}.txt`)이고 ASCII만 쓴다. 줄마다 `{열쇠}: {값}`이다(첫 `:` 앞이 열쇠, 그 뒤 공백 하나를 벗긴 나머지가 값). 줄 끝 CR은 벗기고 읽는다.

| 열쇠 | 쓰는 종류 | 뜻 |
|---|---|---|
| `kind` | 둘 다 | 첫 줄이다. `detect` 또는 `convert` |
| `origin` | 둘 다 | 정확히 한 줄. `synthetic`(손으로 만든 상태) 또는 옮겨 온 녹화의 레포 상대 경로(그 파일이 있어야 한다) |
| `setting` | 둘 다 | 연결 설정 `.tide/tracker`의 첫 줄 그대로. `-`는 파일이 없다는 뜻이다 |
| `token` | `detect` | GitLab 토큰 환경변수(`tracker-token-env:`가 든 이름)가 `set`인지 `empty`인지 |
| `call` | 둘 다 | `call: {호출 이름} exit={종료 코드}` — 녹화한 명령 하나. 뒤따르는 `out` 줄이 그 명령의 표준 출력이다 |
| `out` | 둘 다 | 표준 출력 한 줄 원문(`rc-raw` — 읽어서 다시 직렬화하지 않는다). 빈 줄은 `out:` 하나 |
| `err` | 둘 다 | 표준 오류 한 줄 원문. 참조 구현은 읽지 않는다 — 녹화와의 대응을 남기는 자리다 |
| `adapter` | `convert` | 변환이 쓰는 어댑터(인자 또는 연결 설정) |
| `local-epic` | `convert` | `{키} open|closed pointer={#번호 또는 -} {제목 줄}` — 로컬 에픽 문서 하나. 제목 줄은 문서 첫 줄의 `# ` 뒤 전체이고, `pointer`는 옮긴 로컬 문서의 한 줄 `<!-- tracker: #{번호} -->` |
| `local-cycle` | `convert` | `{키} released|unreleased epic={에픽 키 또는 -} pointer={#번호 또는 -} {제목 줄}` — 로컬 마일스톤 문서 하나. `released`는 메타데이터의 `- released:` 줄이 있다는 뜻 |
| `expect-adapter` · `expect-trail` · `expect-reason` | `detect` | 기대 — 결론 어댑터 · 돈 갈래의 차례 · 사유(트래커로 결론 나면 `-`) |
| `expect-stop` | `convert` | 기대 멈춤 — `-` 또는 `{결론 이름} {키 …}` |
| `expect` | `convert` | 기대 계획 — `{키} {결론 이름}` 한 줄씩, 옮길 대상의 차례(에픽 → 사이클, 번호 차례)대로. 멈추는 상태에는 두지 않는다 |
| `expect-attach` | `convert` | 기대 매달기 — `-` 또는 `{사이클 키}>{에픽 키}`를 공백으로 가른 목록(사이클 번호 차례) |
| `after` | `convert` | 이 상태의 계획을 적용한 뒤의 상태 이름 또는 `-`. 멱등 판정이 이 짝을 읽는다 |

**호출 이름** — 판별은 `git-remote`(`git remote get-url origin`) · `gh-version` · `gh-auth-status` · `gh-repo-view` · `gl-version`(`{API}/version` — 본문 뒤 마지막 줄이 응답 코드) · `gl-project`(`{API}/projects/{P}` — 응답 코드 한 줄)이다.
변환은 `list-epic` · `list-cycle`(라벨 목록 — 평평한 JSON 배열 한 줄) · `view-{번호}`(옮긴 로컬 문서의 한 줄이 가리키는 이슈의 직접 읽기) · `sub-issues-{에픽 이슈 번호}`(그 에픽에 매달린 이슈 번호 한 줄씩)다.
명령의 꼴은 조각의 판별 절차 표와 쓰기 · 읽기 표가 든다 — 여기서는 이름으로만 가리킨다.

**거친 갈래(`expect-trail`)** — 선언 차례대로 돈 갈래다. 트래커로 결론 나면 `td-reach`에서 끝나고, 로컬 문서 모드로 끝나면 사유를 낸 갈래 뒤에 `td-local`이 온다(`td-local`이 사유를 받아 알림을 낸다 — 판별 절차 표의 그 행).
설정이 없거나 `local`이면 `td-explicit`이 사유를 내고 곧바로 `td-local`로 간다.

## 상태

판별 23 · 변환 13 — 합성 13(판별 9 · 변환 4), 녹화를 원천으로 둔 것 23(판별 14 · 변환 9)이다. 판별 14는 녹화의 응답을 옮겼고, 변환 9는 그 녹화의 응답 꼴로 상태를 다시 적었다 — 목록 배열의 항목 수와 내용은 녹화와 다르다(아래 「정제 스캔」의 「값만 바꿨다」).

| 파일 | 원천 | 재현하는 것 | 기대 |
|---|---|---|---|
| `d-unset.txt` | 합성 | 연결 설정 없음 | `local` · `tl-unset` |
| `d-forced.txt` | 합성 | 설정이 `local` | `local` · `tl-forced` |
| `d-bad-value.txt` | 합성 | 설정 값이 어댑터 이름이 아니다 | `local` · `tl-unsupported`(`td-explicit`) |
| `d-gh-ok.txt` | `docs/reports/M99-recordings/detect-04-repo-view-ok.out.txt`(원격 · 버전 · 인증은 같은 디렉터리의 detect-01 · 02 · 03) | GitHub에 닿음 | `github` |
| `d-gh-no-origin.txt` | `docs/reports/M99-recordings/detect-10-remote-url-none.err.txt` | `origin`이 없다 | `tl-unsupported`(`td-remote`) |
| `d-gh-wrong-host.txt` | 합성 | 설정은 `github`인데 `origin` 호스트가 GitHub이 아니고 `gh auth status`에도 없다 | `tl-unsupported`(`td-remote`) |
| `d-gh-listed-host.txt` | 합성 | `github.com`이 아닌 호스트가 `gh auth status`에 있다 | `github` |
| `d-gh-no-gh.txt` | 합성 | `gh`가 없다 | `tl-no-response`(`td-reach`) |
| `d-gh-unauth.txt` | `docs/reports/M99-recordings/detect-05-auth-none.err.txt` | 미인증 | `tl-unauth`(`td-reach`) |
| `d-gh-denied.txt` | `docs/reports/M99-recordings/detect-09-repo-view-missing.err.txt` | 저장소 조회 실패 | `tl-denied`(`td-reach`) |
| `d-gl-ok.txt` | `docs/reports/M104-recordings/detect-02-version-ok.json` | GitLab 14.9.3에 닿음(기준 URL은 HTTP `origin`에서) | `gitlab` |
| `d-gl-ssh-base.txt` | `docs/reports/M104-recordings/detect-15-origin-forms.out.txt` | SSH `origin` · 설정이 기준 URL을 적음 | `gitlab` |
| `d-gl-ssh-nobase.txt` | `docs/reports/M104-recordings/detect-15-origin-forms.out.txt` | SCP 꼴 `origin` · 기준 URL 없음 | `tl-unsupported`(`td-remote`) |
| `d-gl-no-token.txt` | 합성 | 토큰 환경변수가 비었다 | `tl-unauth`(`td-remote`) |
| `d-gl-401.txt` | `docs/reports/M104-recordings/detect-04-version-badtoken.json` | `/version` 401 | `tl-unauth`(`td-remote`) |
| `d-gl-502.txt` | `docs/reports/M105-recordings/detect-03-502.txt` | `/version` 5xx | `tl-no-response`(`td-remote`) |
| `d-gl-unreachable.txt` | `docs/reports/M104-recordings/detect-12-unreachable.err.txt` | `curl` 종료 코드 7 | `tl-no-response`(`td-remote`) |
| `d-gl-200-html.txt` | `docs/reports/M105-recordings/detect-01-200-html.txt` | `/version` 200에 `version` 필드 없음 | `tl-unsupported`(`td-remote`) |
| `d-gl-github-host.txt` | `docs/reports/M104-recordings/detect-14-github-host.txt` | 설정은 `gitlab`인데 GitHub 호스트 — `/version` 404 | `tl-unsupported`(`td-remote`) |
| `d-gl-old-version.txt` | 합성 | 버전 하한(14.9) 미만 | `tl-unsupported`(`td-reach`) |
| `d-gl-project-404.txt` | `docs/reports/M104-recordings/detect-07-project-noaccess.json` | 프로젝트 조회 404 | `tl-denied`(`td-reach`) |
| `d-gl-project-403.txt` | 합성 | 프로젝트 조회 403 | `tl-denied`(`td-reach`) |
| `d-gl-no-origin.txt` | `docs/reports/M104-recordings/detect-11-no-origin.err.txt` | `origin`이 없다 | `tl-unsupported`(`td-remote`) |
| `c-first.txt` | `docs/reports/M109-recordings/m4.txt` | 빈 트래커(첫 변환) | 넷 모두 `cv-create` · `M3>E2` · after `c-full` |
| `c-interrupted.txt` | `docs/reports/M109-recordings/m5.txt` | 에픽 하나를 만든 뒤 끊긴 트래커 | `E1` `cv-exists` · 나머지 `cv-create` · after `c-full` |
| `c-full.txt` | `docs/reports/M109-recordings/m9.txt` | 모두 옮긴 뒤 다시 돌림 | 넷 모두 `cv-exists` · 매달 것 없음 |
| `c-attach-missing.txt` | 합성 | 모두 옮겼는데 사이클이 에픽에 매달리지 않았다 | 넷 모두 `cv-exists` · `M3>E2` |
| `c-pointer-lag.txt` | `docs/reports/M109-recordings/m10-listoff.txt` | 라벨 목록이 `M3`을 싣지 않았고 한 줄이 짝을 세운다 | 넷 모두 `cv-exists` |
| `c-pointer-bad.txt` | 합성 | 한 줄이 가리키는 이슈의 머리가 다르다(`M3`) · 읽지 못한다(`M4`) · 로컬에 문서가 없는 키(`M9`)가 함께 선다 | `cv-pointer-bad M3 M4`(포인터 멈춤이 전제 검사보다 앞이다) |
| `c-unpaired.txt` | `docs/reports/M109-recordings/m3.txt` | 로컬에 문서가 없는 키 | `cv-unpaired M9` |
| `c-title-diff.txt` | `docs/reports/M109-recordings/m21.txt` | 키는 같고 제목이 다르다(릴리즈된 사이클) | `cv-title-diff M2` |
| `c-title-same.txt` | 합성 | 릴리즈된 사이클이 같은 제목으로 트래커에 있다 · 그 이슈 하나가 두 라벨 목록에 함께 실린다 | 멈추지 않음(번호가 하나라 같은 머리 둘이 아니다) · 넷 모두 `cv-create` |
| `c-connected-beyond.txt` | `docs/reports/M109-recordings/m17.txt` | 연결된 레포 · 로컬 최대보다 큰 트래커 전용 사이클 `M5` | 멈추지 않음 · 넷 모두 `cv-exists` |
| `c-unconnected-beyond.txt` | `docs/reports/M109-recordings/m17b-unconnected.txt` | 같은 트래커 · 연결 설정이 `local` | `cv-unpaired M5` |
| `c-dup-head.txt` | `docs/reports/M109-recordings/m7-dup.txt` | 같은 머리가 둘(`E2`) | `cv-dup-head E2` |
| `c-stop-order.txt` | 합성 | 로컬에 문서가 없는 키와 같은 머리 둘이 함께 선다 | `cv-unpaired M9`(앞의 이름으로 멈춘다) |

변환 상태의 로컬 쪽은 모두 같은 계획이다 — 열린 에픽 `E1` · `E2`, 닫힌 에픽 `E3`, 표지 전의 `M1`, 표지가 있는 `M2`(도입 번호 2 — `ms-min-mark`), 미릴리즈 `M3`(`E2`) · `M4`(닫힌 `E3`).
그래서 옮길 대상은 `E1` · `E2` · `M3` · `M4`이고, `M4`는 매달 에픽 이슈가 없어 매달지 않는다.

## 녹화에서 옮길 때 바꾼 것

- **값만 바꿨다** — 제목 · 계정 · 레포 이름 · 이슈 번호를 ASCII로 합성했다. 필드 이름 · 차례(`number` · `state` · `title`) · 배열의 꼴 · 응답 코드 · 종료 코드는 녹화 그대로다. M109의 드라이버 로그는 출력의 앞 300자만 남겨 배열이 잘려 있다 — 픽스처는 그 꼴로 상태 전체를 다시 적었다.
- **한글 제목**은 `{키} - {영어 구절}`로 바꿨다(원 제목의 `—`도 `-`로). **`gh auth status`의 체크 표시**(U+2713)는 `+`로 바꿨다.
- **레포 이름**(`docs/reports/M99-recordings/`의 저장소 이름 · `docs/reports/M109-recordings/`의 `시험레포`)은 `project`로, M109의 계정 자리 `placeholder-user`는 쓰지 않았다(계정은 M99 · M104 보관본의 자리표시자 `placeholder1`).

## 정제 스캔 (`rc-scan` · `rc-ids` · `rc-control`)

정제 전은 `origin`이 가리킨 녹화 22개 파일, 픽스처는 이 디렉터리의 상태 파일 전부, 양성 통제는 꼴마다 한 줄씩 심은 합성 문자열이다(2026-12-07).

| 꼴 | 정제 전 | 픽스처 | 합성 양성 통제 |
|---|---|---|---|
| 인쇄 가능 ASCII 밖의 글자(한글 제목 · 체크 표시) | 1669 | 0 | 1 |
| 여섯 자리 이상의 숫자열 | 0 | 0 | 1 |
| 토큰 꼴(`ghp_` 등 · `github_pat_` · `glpat-` · `runners_token`) | 0 | 0 | 1 |
| 노드 ID · 아바타 URL | 0 | 0 | 1 |
| 시험 레포 이름 | 34 | 0 | 1 |
| M109 계정 자리표시자 | 23 | 0 | 1 |

앞의 넷은 하니스가 매 실행에 다시 묻는다(Part X의 위생 케이스와 그 통제). 뒤의 둘은 이 표를 만들 때 한 번 잰 것이다.

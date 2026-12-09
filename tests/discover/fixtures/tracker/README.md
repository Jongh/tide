# 트래커 가짜 어댑터 픽스처 (M110 · M111 · M112)

`tests/discover`의 Part X가 읽는 녹화 픽스처다. 계약은 `docs/conventions-tracker.md`의 "가짜 어댑터" 절이고, 이 디렉터리는 그 절의 `tracker-fake-dir:` 선언이 가리킨다.
두 러너(`run.sh` · `run.ps1`)의 참조 구현이 상태마다 결론을 내고 아래 `expect` 줄과 견준다. 무엇을 묻고 무엇을 묻지 않는지는 `tests/discover/README.md`의 Part X 절이 든다.

## 꼴

상태 하나가 파일 하나(`{상태}.txt`)이고 ASCII만 쓴다. 줄마다 `{열쇠}: {값}`이다(첫 `:` 앞이 열쇠, 그 뒤 공백 하나를 벗긴 나머지가 값). 줄 끝 CR은 벗기고 읽는다.

| 열쇠 | 쓰는 종류 | 뜻 |
|---|---|---|
| `kind` | 모두 | 첫 줄이다. `detect` · `convert` · `intake`(M112) 가운데 하나 |
| `origin` | 둘 다 | 정확히 한 줄. `synthetic`(손으로 만든 상태) 또는 옮겨 온 녹화의 레포 상대 경로(그 파일이 있어야 한다) |
| `setting` | 모두 | 연결 설정 `.tide/tracker`의 첫 줄 그대로. `-`는 파일이 없다는 뜻이다. `local {유입 어댑터}`는 섞인 꼴이다(M112 — 조각 「유입만 연결」) |
| `token` | `detect` | GitLab 토큰 환경변수(`tracker-token-env:`가 든 이름)가 `set`인지 `empty`인지 |
| `call` | 둘 다 | `call: {호출 이름} exit={종료 코드}` — 녹화한 명령 하나. 뒤따르는 `out` 줄이 그 명령의 표준 출력이다 |
| `out` | 둘 다 | 표준 출력 한 줄 원문(`rc-raw` — 읽어서 다시 직렬화하지 않는다). 빈 줄은 `out:` 하나 |
| `err` | 둘 다 | 표준 오류 한 줄 원문. 참조 구현은 읽지 않는다 — 녹화와의 대응을 남기는 자리다 |
| `adapter` | `convert` | 변환이 쓰는 어댑터(인자 또는 연결 설정). **응답의 꼴도 이 열쇠가 고른다**(M111) — `github`이면 GitHub 칸, `gitlab`이면 GitLab 칸의 꼴로 읽는다(조각 「변환」의 「변환의 읽기 표」 · 아래 「호출 이름」). 이름은 `tracker-adapters:`의 자리로 견준다 |
| `local-epic` | `convert` | `{키} open|closed pointer={#번호 또는 -} {제목 줄}` — 로컬 에픽 문서 하나. 제목 줄은 문서 첫 줄의 `# ` 뒤 전체이고, `pointer`는 옮긴 로컬 문서의 한 줄 `<!-- tracker: #{번호} -->` |
| `local-cycle` | `convert` · `intake` | `{키} released|unreleased epic={에픽 키 또는 -} pointer={#번호 또는 -} {제목 줄}` — 로컬 마일스톤 문서 하나. `released`는 메타데이터의 `- released:` 줄이 있다는 뜻 |
| `local-absorb` | `intake` | `{키} #{번호} …` — 그 키의 로컬 마일스톤 문서 끝 「흡수한 이슈」 구획이 든 번호(M112). 그 키의 `local-cycle` 줄이 `unreleased`일 때만 후보에서 뺀다 |
| `expect-adapter` · `expect-trail` · `expect-reason` | `detect` | 기대 — 결론 어댑터 · 돈 갈래의 차례 · 사유(트래커로 결론 나면 `-`) |
| `expect-intake` | `detect` · `intake` | 기대(M112) — `detect`: 유입 어댑터의 결론(닿으면 그 어댑터 이름 · 닿지 못하면 사유 · 유입 어댑터가 없으면 `-` — 없으면 `-`로 읽는다). `intake`: 남는 후보 번호를 작은 차례로 공백으로 가른 목록 · 남는 것이 없으면 `-` · 목록을 읽지 못하면 `tracker-intake-alerts:`의 둘째 이름 |
| `expect-stop` | `convert` | 기대 멈춤 — `-` 또는 `{결론 이름} {키 …}` |
| `expect` | `convert` | 기대 계획 — `{키} {결론 이름}` 한 줄씩, 옮길 대상의 차례(에픽 → 사이클, 번호 차례)대로. 멈추는 상태에는 두지 않는다 |
| `expect-attach` | `convert` | 기대 매달기 — `-` 또는 `{사이클 키}>{에픽 키}`를 공백으로 가른 목록(사이클 번호 차례) |
| `expect-pointer` | `convert` | 기대 한 줄 쓰기(M111) — 이번 실행이 옮긴 로컬 문서의 한 줄을 더할 문서의 키를 공백으로 가른 목록(옮길 대상의 차례) 또는 `-`. 멈추는 상태에는 두지 않고, 없으면 `-`로 읽는다 |
| `after` | `convert` | 이 상태의 계획을 적용한 뒤의 상태 이름 또는 `-`. 멱등 판정이 이 짝을 읽는다 |

**호출 이름** — 유입은 `tracker-intake-items:`의 첫 이름(`rd-intake-open`)이 후보 목록 호출이다 — 꼴은 GitHub 표의 그 행(`gh issue list --json number,title,labels,createdAt`)의 표준 출력 한 줄이고, 라벨은 안쪽 객체다(M112). 판별은 `git-remote`(`git remote get-url origin`) · `gh-version` · `gh-auth-status` · `gh-repo-view` · `gl-version`(`{API}/version` — 본문 뒤 마지막 줄이 응답 코드) · `gl-project`(`{API}/projects/{P}` — 응답 코드 한 줄)이다.
변환은 `list-epic` · `list-cycle`(짝 목록) · `view-{번호}`(옮긴 로컬 문서의 한 줄이 가리키는 이슈의 직접 읽기) · 매달림 읽기다. 꼴은 `adapter`가 고른다.

- **`github`** — 짝 목록은 평평한 JSON 배열 한 줄(번호는 `number`) · `view-{번호}`는 JSON 객체 한 줄 · 매달림은 `sub-issues-{에픽 이슈 번호}`(그 에픽에 매달린 이슈 번호 한 줄씩)다.
- **`gitlab`**(M111) — 짝 목록은 `curl -sS -D -`의 출력 그대로다: 첫 줄이 상태 줄(`HTTP/1.1 200 OK`), 그 뒤 헤더 줄들, 빈 줄(`out:` 하나), 본문(평평한 JSON 배열 · 번호는 `iid`). 헤더 `X-Next-Page`의 값이 비지 않으면 다음 쪽이 `{호출 이름}-page{그 값}`(예: `list-cycle-page2`)이다.
  `view-{iid}`와 매달림 `links-{에픽 iid}`(그 에픽의 이슈 링크 배열 — 항목의 `iid`)는 `curl -sS -w "\n%{http_code}"`의 꼴로 본문 줄 뒤 마지막 줄이 응답 코드다.

짝 목록의 호출이 없거나 종료 코드가 0이 아니거나 위 꼴로 읽지 못하면 참조 구현은 `cv-list-failed`로 멈춘다.
명령의 꼴은 조각의 판별 절차 표와 쓰기 · 읽기 표가 든다 — 여기서는 이름으로만 가리킨다.

**거친 갈래(`expect-trail`)** — 선언 차례대로 돈 갈래다. 트래커로 결론 나면 `td-reach`에서 끝나고, 로컬 문서 모드로 끝나면 사유를 낸 갈래 뒤에 `td-local`이 온다(`td-local`이 사유를 받아 알림을 낸다 — 판별 절차 표의 그 행).
설정이 없거나 `local`이면 `td-explicit`이 사유를 내고 곧바로 `td-local`로 간다.

## 상태

판별 33 · 변환 24 · 유입 4 — 합성 28(판별 15 · 변환 12 · 유입 1), 녹화를 원천으로 둔 것 33(판별 18 · 변환 12 · 유입 3)이다. 변환 가운데 GitLab 꼴은 여덟이다 — 셋(`c-gl-first` · `c-gl-rerun` · `c-gl-unpaired`)은 M111 T08의 정제 녹화가 원천이고(M112 · `rf-153`), 다섯은 녹화가 만들지 않은 상태라 합성이다(아래 「GitLab 합성으로 남긴 까닭」). 판별 18은 녹화의 응답을 옮겼다. 변환 가운데 GitHub 꼴 9는 그 녹화의 응답 꼴로 상태를 다시 적었다 — 목록 배열의 항목 수와 내용은 녹화와 다르다(아래 「정제 스캔」의 「값만 바꿨다」). GitLab 꼴 3은 녹화의 항목 수 · 번호 · 상태를 그대로 두고 필드만 줄였고(아래 「GitLab 합성으로 남긴 까닭」), 유입 3은 녹화의 번호 · 라벨을 그대로 두고 제목만 바꿨다(M112 리뷰 — `i-absorb-filter`의 로컬 문서 조각은 합성이다).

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
| `d-mixed-gh-ok.txt` | `docs/reports/M99-recordings/detect-04-repo-view-ok.out.txt` | 섞인 꼴 `local github` · 유입 어댑터가 닿음(M112) | `local` · `tl-forced` · 유입 `github` |
| `d-mixed-gh-unauth.txt` | `docs/reports/M99-recordings/detect-05-auth-none.err.txt` | 섞인 꼴 · 유입 어댑터 미인증 | `local` · `tl-forced` · 유입 `tl-unauth` |
| `d-mixed-gl-ok.txt` | `docs/reports/M104-recordings/detect-02-version-ok.json` | 섞인 꼴 `local gitlab` · 기준 URL은 HTTP `origin`에서 | `local` · `tl-forced` · 유입 `gitlab` |
| `d-mixed-gl-base.txt` | `docs/reports/M104-recordings/detect-15-origin-forms.out.txt` | 섞인 꼴 · SSH `origin` · 셋째 낱말이 기준 URL | `local` · `tl-forced` · 유입 `gitlab`(셋째 낱말을 읽지 않으면 `tl-unsupported`) |
| `d-mixed-bad-word.txt` | 합성 | `local` 뒤 둘째 낱말이 어댑터 이름이 아니다 | `local` · `tl-unsupported` · 유입 `-` |
| `d-mixed-local-local.txt` | 합성 | `local` 뒤 둘째 낱말이 `local`이다 | `local` · `tl-unsupported` · 유입 `-` |
| `d-extra-word.txt` | 합성 | `github` 뒤에 남는 낱말 | `local` · `tl-unsupported`(`td-explicit`) |
| `d-gl-extra.txt` | 합성 | `gitlab {URL}` 뒤에 남는 낱말(M112 재작업 2) | `local` · `tl-unsupported`(`td-explicit`) |
| `d-mixed-gh-extra.txt` | 합성 | 섞인 꼴 `local github` 뒤에 남는 낱말(M112 재작업 2) | `local` · `tl-unsupported` · 유입 `-` |
| `d-mixed-gl-extra.txt` | 합성 | 섞인 꼴 `local gitlab {URL}` 뒤에 남는 낱말(M112 재작업 2) | `local` · `tl-unsupported` · 유입 `-` |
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
| `c-list-failed.txt` | 합성 | 에픽 라벨 목록 읽기가 종료 코드 1(M111 · `rf-148`) | `cv-list-failed`(빈 목록으로 넘기면 넷 모두 `cv-create`가 된다) |
| `c-nothing-pointer.txt` | 합성 | 모두 옮기고 매달렸는데 `E1` · `M4` 문서에 한 줄이 없다 — 목록으로만 짝이 선다(M111 · `rf-147`) | 넷 모두 `cv-exists` · 매달 것 없음 · 한 줄 `E1 M4` |
| `c-gl-first.txt` | `docs/reports/M111-recordings/t08-sequence.txt` | GitLab 첫 변환 — 옛 라벨을 뗀 뒤 두 목록이 빈 상태(s2의 `count=0`) · 로컬 계획은 T08의 셋(M112 · `rf-153`) | 셋 모두 `cv-create` · `M8>E2 M9>E2` · 한 줄 셋 · after `c-gl-rerun` |
| `c-gl-rerun.txt` | `docs/reports/M111-recordings/t08-s4-rerun-cycle.json`(에픽 목록 · 링크는 `docs/reports/M111-recordings/t08-s4-rerun-epic.json` · `docs/reports/M111-recordings/t08-s4-rerun-links-23.json`) | GitLab 다시 돌림 — 셋을 옮기고 한 줄을 쓴 뒤 · 링크 둘(M112) | 셋 모두 `cv-exists` · 매달 것 없음 · 한 줄 없음 |
| `c-gl-full.txt` | 합성 | GitLab 모두 옮긴 뒤 다시 돌림 — 사이클 목록이 두 쪽(`X-Next-Page`) · 매달림은 `relates_to` 링크 | 넷 모두 `cv-exists` · 매달 것 없음 · 한 줄 없음 |
| `c-gl-unpaired.txt` | `docs/reports/M111-recordings/t08-s1-history-cycle.json`(에픽 목록은 `docs/reports/M111-recordings/t08-s1-history-epic.json`) | GitLab 시험 프로젝트의 옛 이력 — 로컬에 문서가 없는 닫힌 사이클 일곱과 에픽 `E1` 둘(열림 · 닫힘)(M112 · `rf-153` — 그전에는 합성 `M9` 하나) | `cv-unpaired E1 M1 M2 M3 M4 M5 M6 M7`(같은 머리 둘 `E1`보다 앞이다) |
| `c-gl-list-failed.txt` | 합성 | GitLab 에픽 목록이 401(종료 코드는 0) | `cv-list-failed` |
| `c-gl-pointer-bad.txt` | 합성 | GitLab 한 줄이 가리키는 이슈가 404(`M3`)이거나 제목 머리가 다르다(`M4`) — 직접 읽기의 응답 코드 · 제목(M111 리뷰) | `cv-pointer-bad M3 M4` |
| `c-gl-attach-missing.txt` | 합성 | GitLab 모두 옮겼는데 에픽 `E2`의 링크에 `M3`의 `iid`가 없다(다른 이슈의 링크만 있다 · M111 리뷰) | 넷 모두 `cv-exists` · `M3>E2` · 한 줄 없음 |
| `c-attach-read-failed.txt` | 합성 | 모두 옮겼는데 매달림 읽기(`sub-issues-2`)가 종료 코드 1(M112 · `rf-150`) | `cv-attach-failed M3`(「매달리지 않음」으로 넘기면 `M3>E2`) |
| `c-gl-attach-read-failed.txt` | 합성 | GitLab 모두 옮겼는데 링크 읽기(`links-2`)가 500(M112 · `rf-150`) | `cv-attach-failed M3` |
| `i-open-all.txt` | `docs/reports/M112-recordings/t07-intake-open.json` | 이 저장소의 열린 외부 이슈 아홉 · tide 라벨 없음 · 흡수 구획 없음(M112) | `71 72 73 74 75 86 87 92 94` |
| `i-absorb-filter.txt` | `docs/reports/M101-recordings/intake-10-open-list-after.json` | M101 시험 레포의 열린 이슈 열셋 — tide 라벨 이슈(사이클 · 에픽 · `tide:backlog`, `#11`은 `bug` 뒤 둘째 라벨이 `tide:backlog`) · 로컬은 합성: 릴리즈된 `M5`의 흡수(`#9`) · 미릴리즈 `M6`의 흡수(`#10`) · 문서가 없는 `M9`의 흡수(`#12`)(M112 리뷰) | `9 12 15 16` |
| `i-list-failed.txt` | `docs/reports/M112-recordings/t07-intake-unauth.err.txt` | 틀린 토큰의 후보 목록 — 종료 코드 1 | `ia-list-failed` |
| `i-not-array.txt` | 합성 | 후보 목록이 종료 코드 0인데 JSON 배열이 아니다 | `ia-list-failed` |

변환 상태의 로컬 쪽은 모두 같은 계획이다 — 열린 에픽 `E1` · `E2`, 닫힌 에픽 `E3`, 표지 전의 `M1`, 표지가 있는 `M2`(도입 번호 2 — `ms-min-mark`), 미릴리즈 `M3`(`E2`) · `M4`(닫힌 `E3`).
그래서 옮길 대상은 `E1` · `E2` · `M3` · `M4`이고, `M4`는 매달 에픽 이슈가 없어 매달지 않는다.

유입 상태의 로컬 쪽은 상태마다 다르다 — 각 파일의 `local-cycle` · `local-absorb` 줄이 전부다.

**GitLab 합성으로 남긴 까닭**(M112 · `rf-153`) — `c-gl-full`은 사이클 목록의 두 쪽(`X-Next-Page`)을 묻는데 T08 녹화의 목록은 모두 한 쪽이었다. `c-gl-list-failed`(401) · `c-gl-pointer-bad`(직접 읽기 404 · 머리 다름) · `c-gl-attach-missing`(링크에 사이클 없음) · `c-gl-attach-read-failed`(링크 500)는 실패 · 어긋남 상태라 실측이 만들지 않았다.
녹화에서 옮긴 셋은 녹화 객체의 필드 가운데 `id` · `iid` · `project_id` · `title` · `state` · `labels`(링크는 더해 `issue_link_id` · `link_type`)를 녹화의 차례대로 남겼다 — 본문(`description`)과 중첩 객체(`author` · `time_stats` · `_links` 등)는 뺐다. `c-gl-rerun`의 직접 읽기(`view-23` 등)는 녹화에 없어 같은 목록 객체에 응답 코드 줄을 붙여 다시 적었다.

## 녹화에서 옮길 때 바꾼 것

- **값만 바꿨다** — 제목 · 계정 · 레포 이름 · 이슈 번호를 ASCII로 합성했다. 필드 이름 · 차례(`number` · `state` · `title`) · 배열의 꼴 · 응답 코드 · 종료 코드는 녹화 그대로다. M109의 드라이버 로그는 출력의 앞 300자만 남겨 배열이 잘려 있다 — 픽스처는 그 꼴로 상태 전체를 다시 적었다.
- **한글 제목**은 `{키} - {영어 구절}`로 바꿨다(원 제목의 `—`도 `-`로). M112의 유입 이슈 제목은 키가 없어 영어 구절만 적었다. 라벨 객체의 `id`는 녹화가 이미 `LA_MASKED`로 가렸다. **`gh auth status`의 체크 표시**(U+2713)는 `+`로 바꿨다.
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

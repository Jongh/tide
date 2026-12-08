# M110 완료보고서 (impl)

## 개요

M110의 여덟 태스크를 구현했습니다. T01(계약)과 T05(제목 넘김)는 메인이 직접 했습니다. 의존이 없는 T06(시험 레포 실측)은 서브에이전트 하나에 맡기고, 그동안 T02~T04와 T07의 하니스 쪽을 다른 서브에이전트 하나에 맡겼습니다. 두 에이전트의 변경 파일은 겹치지 않았습니다(T06은 `docs/reports/M110-recordings/`만 · 하니스 쪽은 `tests/discover/`와 조각의 「가짜 어댑터」 소절만). 하니스 쪽 에이전트는 세션이 끝나며 보고 없이 멈췄습니다. 남긴 산출물과 측정 기록을 메인이 이어받아 다시 쟀고, T07의 문서 쪽과 T08을 메인이 했습니다.

가짜 어댑터는 하니스 안의 참조 구현입니다(사용자 결정 2026-12-07). `tests/discover`에 Part X(30 케이스)를 새로 세웠습니다. 녹화한 응답 서른여섯 상태를 두 러너의 참조 구현에 먹여, 판별 · 대체 · 변환의 멱등을 네트워크 없이 묻습니다. 스킬은 `skills/convert/SKILL.md`의 이름 두 자리 말고는 바꾸지 않았습니다. 이것으로 E5 완료 신호 6이 섰습니다.

재작업 라운드(rework): 0

## 태스크별 수행 내용

- **M110-T01 계약** — `docs/conventions-tracker.md`에 「가짜 어댑터」 소절을 「유입 선별」 앞에 새로 두었습니다. 실행 단위(하니스 안의 참조 구현 · 스킬 불변), 픽스처 자리 선언 `tracker-fake-dir:`, 픽스처의 꼴, 참조 구현의 범위(판별과 변환 — 읽기 항목과 유입은 범위 밖 · 표지 도입 번호는 `ms-min-mark`만), 변환의 결론 이름 선언 `tracker-convert-results:`(여섯 · 정의 항목과 멈춤 차례), 묻는 것과 묻지 않는 것을 적었습니다.
  - 「변환」 소절의 전제 검사 갈래 ⑴ · ⑵는 `cv-unpaired` · `cv-title-diff`로 이름을 바꿨습니다. 그 둘을 재서술한 `skills/convert/SKILL.md` 5단계와 `docs/epics/E5.md` 「M109 결과」의 `rf-137` 줄을 같은 편집에서 고쳤습니다.
  - 「변환」 끝의 「가짜 어댑터가 없다」 문장을 「M110부터 하니스가 네트워크 없이 묻는다」로 바꿨습니다.
  - 하니스 쪽 에이전트가 픽스처의 열쇠 이름(`setting` · `token` · `adapter` · `local-epic` · `local-cycle` · 기대 열쇠)을 정하면서, 픽스처의 꼴 문단 끝에 「그 밖의 열쇠는 디렉터리 README가 정한다」는 문장을 더했습니다.
- **M110-T02 녹화 픽스처** — `tests/discover/fixtures/tracker/`에 서른여섯 상태를 두었습니다(판별 23 · 변환 13). 녹화를 원천으로 둔 것이 23(M99 · M104 · M105 · M109의 보관본)이고 **합성이 13**입니다(판별 9 · 변환 4). 원천을 둔 23 가운데 판별 14는 응답을 옮겼고, 변환 9는 M109 녹화의 응답 꼴로 상태를 다시 적어 목록의 항목 수가 녹화와 다릅니다(리뷰에서 고친 서술 — `docs/reports/M110-review.md`).
  - 판별 상태는 `tracker-detect-steps:`의 갈래 넷과 `tracker-local-reasons:`의 사유 여섯을 GitHub · GitLab 양쪽에서 덮습니다.
  - 변환 상태는 완료 기준 4의 일곱(빈 트래커 `c-first` · 끊긴 트래커 `c-interrupted` · 모두 옮긴 트래커 `c-full` · 로컬에 문서가 없는 키 `c-unpaired` · 제목 다름 `c-title-diff` · 연결된 레포의 로컬 최대 초과 `c-connected-beyond` · 같은 머리 둘 `c-dup-head`)에, 여섯을 더했습니다. 더한 것은 포인터 불량 `c-pointer-bad`, 목록 지연을 포인터가 메우는 `c-pointer-lag`(M109의 지연 교훈), 멈춤 차례 `c-stop-order`, 매달기 누락 `c-attach-missing`, 같은 제목 `c-title-same`, 연결 전 같은 트래커 `c-unconnected-beyond`입니다.
  - 상태마다의 원천 · 기대와 정제 표(꼴마다 정제 전 · 픽스처 0 · 합성 양성 통제 1)는 디렉터리의 `README.md`가 단일 원본입니다.
  - 모자란 상태를 시험 레포에서 새로 녹화하지는 않았습니다. 보관본에 없는 상태는 합성으로 두고 `origin: synthetic`으로 표시했습니다.
- **M110-T03 참조 구현 ⑴ 판별 · 대체** — `run.sh`의 awk 프로그램 `FK_AWK`의 `detect()`와 `run.ps1`의 `FkDetect`입니다. 판별 절차 표의 칸과 함수의 대응은 `tests/discover/README.md` Part X 절의 표가 적습니다.
  - 갈래 · 사유 · 어댑터 이름은 선언에서 자리 차례로 읽습니다. 러너에 이름 목록은 없습니다.
  - 표가 조건을 적지 않은 칸 셋은 구현이 정했고, 그 결정도 같은 절에 있습니다.
- **M110-T04 참조 구현 ⑵ 변환** — `FK_AWK`의 변환 함수와 `FkConvert`입니다. 「변환」 소절의 문장을 차례대로 옮겼습니다 — 옮길 대상 · 짝(라벨 목록의 제목 머리 · 포인터 읽기) · 전제 검사(연결된 레포의 예외 포함) · 멈춤 넷의 차례(선언 차례) · 계획 · 매달기.
  - 멱등은 `after:` 짝으로 묻습니다. 첫 변환(`c-first`)과 끊긴 변환(`c-interrupted`)의 만듦 키 집합이 뒤 상태(`c-full`)의 목록에 새로 생긴 키 집합과 같은지를 봅니다.
- **M110-T05 제목 넘김(`rf-143`)** — GitHub 쓰기 표의 이슈를 만드는 세 행(`wr-cycle-create` · `wr-epic-create` · `wr-cycle-convert`)을 `gh api repos/{owner}/{repo}/issues -F title=@{제목 파일} -F body=@{본문 파일} -f "labels[]=…" --jq .number`로 바꿨습니다. 표 위의 문장도 「제목도 파일로 넘긴다」로 고쳤습니다.
  - 시험 레포에서 백틱 · `$HOME` · 큰따옴표가 든 제목으로 쟀습니다. 새 꼴은 글자 그대로 돌아왔고, 옛 꼴(큰따옴표 안의 `--title`)은 백틱 구간을 지우고 `$HOME`을 펼쳤습니다(`docs/reports/M110-recordings/t05-title.txt`).
  - T06이 끝 개행을 둔 제목 파일은 그 개행이 제목에 남는다는 것을 찾았습니다. 그 실측을 「끝 개행을 두지 않는다」 문장의 근거로 같은 자리에 적었습니다.
- **M110-T06 시험 레포 실측(`rf-144`)** — 설치본 2.71.0의 `skills/convert/SKILL.md` · `skills/status/SKILL.md`를 모델이 하듯 단계마다 손으로 따랐습니다. 드라이버는 쓰지 않았고, 5단계의 제목 견줌만 작은 셸 반복이 읽기를 도왔습니다.
  - 사본은 `ca25682`의 `docs` · `.tide`이고, 연결 설정은 `github`, E7 문서를 하나 더했습니다.
  - 경우 1 — 릴리즈된 키(M109)의 이슈 제목이 로컬과 같으면 멈추지 않고 「만들 것 없음」이었습니다(쓴 것 0).
  - 경우 2 — 제목을 바꾸면 5단계에서 `cv-title-diff`의 알림 한 줄로 멈췄습니다(쓴 것 0).
  - 두 경우 모두 이슈가 라벨 목록에 실린 것을 폴링으로 확인한 뒤에 돌렸습니다.
  - 연결 뒤 `/tide:status`는 기대한 `/tide:impl`이 아니었습니다. 트래커의 최신 사이클 이슈(M109 재작업 2 때 손으로 만든 흉내 이슈)의 본문에 필수 구획이 없어, 읽기 꼴 규칙대로 알리고 멈췄습니다. 다음 커맨드 판단 규칙에 이 갈래가 없습니다(아래 후속 메모).
  - 기록 여덟과 README가 `docs/reports/M110-recordings/`에 있습니다. 그 디렉터리를 `tracker-record-dirs:`에 더했습니다.
- **M110-T07 하니스** — Part X 30 케이스(`X1`~`X19` 본 검사 · `X20`~`X30` 통제)를 두 러너에 같은 ID · 차례로 두고, `tests/discover/README.md`에 Part X 절과 `cases:` 줄(1009 → 1039)을 적었습니다.
  - 새 선언 둘의 등록표 행(줄 수 · 꼬리 금지 구분자 · 이름 유일 · 정의)은 `X1`~`X8`이 겸합니다. 그래서 `F27`도 초록이 됐습니다.
  - 되돌림은 아래 표, 생명주기 상태표는 `## 테스트 결과`에 있습니다.
- **M110-T08 E5 · 회고 행** — `docs/epics/E5.md`에 「M110 결과」를 두고 완료 신호 6을 「충족(범위는 판별과 변환까지)」으로 적었습니다.
  - 「M100 결과」의 「완료 신호 6은 그때까지 열려 있다」 끝에 M110이 닫았다는 포인터를 더했습니다.
  - 「사용자 판단」에 2026-12-07의 결정 셋을 적었습니다 — 실행 단위, 줄기를 닫는 것을 가장 앞에 두는 차례 넷, ③을 건너뛰지 않음.
  - 「속한 마일스톤」 블록에 M110이 있습니다.
  - `rf-136`의 처분 근거는 아래 후속 메모 1입니다.

## 완료 기준 대조

| 기준 | 판정 | 근거 |
|---|---|---|
| 1 | 충족 | `docs/conventions-tracker.md` 「가짜 어댑터」 소절에 실행 단위 · `tracker-fake-dir:` · 픽스처의 꼴 · 참조 구현의 범위 · `tracker-convert-results:`(정의 여섯과 멈춤 차례) · 묻는 것 · 묻지 않는 것이 있습니다. 「변환」 소절 끝은 「M110부터 하니스가 네트워크 없이 묻는다」입니다. 등록표 판정 `X1`~`X8`과 `F27`이 초록입니다. |
| 2 | 충족 | 픽스처 36(판별 23 · 변환 13) · 합성 13(판별 9 · 변환 4)이고, 수는 `grep -l '^kind: …'`와 `^origin: synthetic`로 셌습니다(`tests/discover/fixtures/tracker/*.txt`). 갈래 넷 · 사유 여섯을 모두 결론으로 덮는 것은 `X13` · `X14`가 참조 구현이 **낸** 결론에서 셉니다(초록). 정제 표는 디렉터리 `README.md`의 「정제 스캔」 절이고, 꼴마다 정제 전 · 픽스처 0 · 합성 양성 통제 1을 적습니다. 픽스처 위생(ASCII · 여섯 자리 숫자 · 토큰 · 노드 ID · 아바타)은 `X11`이 매 실행 묻습니다. |
| 3 | 충족 | 판별 23 상태마다 어댑터 · 갈래 차례 · 사유가 기대와 같습니다(`X12` 초록). 이름은 선언에서 읽습니다 — 조각 사본에서 선언의 첫 이름을 바꾸면 결론이 따라 바뀌어 붉고(통제 `X25` · `X26`), 그 배선을 끄는 되돌림 `x25-nowire` · `x26-nowire`가 두 러너에서 각자 붉었습니다. |
| 4 | 충족 | 변환 13 상태(기준의 일곱 포함)마다 계획 · 멈춤 사유 · 매달기가 기대와 같습니다(`X15` 초록). `c-full`은 넷 모두 `cv-exists`라 만듦 0입니다. `c-first` · `c-interrupted`의 만듦 키 집합이 `c-full` 목록에 새로 생긴 키 집합과 같습니다(`X17` 초록 · 짝 읽기의 양성 통제 `X18`). |
| 5 | 충족 | 보고서를 쓴 뒤의 마지막 측정(아래 표)에서 pwsh 7 · Windows PowerShell 5.1 전수가 FAIL 0이고 총계가 `cases:` 1039와 같습니다(`F1`). Git Bash `bash`는 Part X · Part F를 돌렸고, dash · bash 전수는 CI `posix` 레그에 넘깁니다(`axis-judged-by-ci`). |
| 6 | 충족 | 되돌림 33행(`broken` 30 · `adversarial` 3)이 아래 표에 있고, 두 러너에서 각자 붉었습니다. 예외 하나는 `a3`입니다 — `run.ps1`에만 넣은 교란이라 ps1만 붉은 것이 기대입니다. 생명주기 상태표는 `## 테스트 결과`에 있습니다. 단독으로 붉는 행이 없는 본 검사 여섯은 목록 줄에서 뺐고, 사유는 표 아래에 적었습니다. |
| 7 | 충족 | GitHub 쓰기 표에서 제목을 넘기는 행 셋(`wr-cycle-create` · `wr-epic-create` · `wr-cycle-convert`)이 모두 `-F title=@{제목 파일}` 꼴입니다(`docs/conventions-tracker.md` GitHub 쓰기 표 — `grep -n -- '--title "' docs/conventions-tracker.md`는 1건이고 그 1건은 표의 행이 아니라 옛 꼴의 해를 설명하는 173행의 산문이다 — 표의 행에 남은 것 0). 실측과 옛 꼴 통제의 훼손 기록은 `docs/reports/M110-recordings/t05-title.txt`입니다. |
| 8 | 충족 | `docs/reports/M110-recordings/`의 `t06-c1-convert.txt`(같은 제목 → 멈추지 않음) · `t06-c2-convert.txt`(다른 제목 → 쓰기 전 멈춤) · `t06-status.txt`(연결 뒤 status)와 준비 · 정리 기록이 있습니다. 라벨 목록에 실린 것을 확인한 폴링은 `t06-c1-setup.txt` · `t06-c2-setup.txt`에 있습니다. 정제는 그 디렉터리 README의 꼴 표(꼴 14 · 보관본 0 · 양성 통제)이고, 시험 레포 이름은 저장소 전체에 0건입니다(`grep -rIl` · `.git` 제외). 한정 하나 — 「스킬을 돌렸다」는 설치본 스킬 문면을 모델이 손으로 따른 것이고, 슬래시 커맨드를 부른 것은 아닙니다. |
| 9 | 충족 | `docs/epics/E5.md`에 「M110 결과」(완료 신호 6 — 충족 · 범위는 판별과 변환까지)가 있고, 「속한 마일스톤」 마커 블록에 M110이 있습니다. `rf-136`의 처분 근거는 아래 후속 메모 1입니다(수용 · 사용자 승인 2026-12-07). |

## 변경 파일 요약

| 구분 | 파일 |
|---|---|
| 추가 | `docs/reports/M110-impl.md` · `docs/reports/M110-recordings/README.md` · `docs/reports/M110-recordings/t05-title.txt` · `docs/reports/M110-recordings/t06-setup.txt` · `docs/reports/M110-recordings/t06-c1-setup.txt` · `docs/reports/M110-recordings/t06-c1-convert.txt` · `docs/reports/M110-recordings/t06-c2-setup.txt` · `docs/reports/M110-recordings/t06-c2-convert.txt` · `docs/reports/M110-recordings/t06-status.txt` · `docs/reports/M110-recordings/t06-cleanup.txt` · `tests/discover/fixtures/tracker/README.md` · `tests/discover/fixtures/tracker/` 아래 픽스처 서른여섯(`d-*.txt` 23 · `c-*.txt` 13) |
| 수정 | `docs/conventions-tracker.md` · `docs/epics/E5.md` · `skills/convert/SKILL.md` · `tests/discover/README.md` · `tests/discover/run.sh` · `tests/discover/run.ps1` |
| 삭제 | 없음 |

`docs/milestones/M110.md`는 직전 milestone 단계의 미커밋 산출물이라 git 기준으로는 신규 파일입니다. `docs/epics/E5.md`의 「속한 마일스톤」 한 줄도 그 단계의 것입니다.

## 테스트 결과

| 축 | 값의 출처 | 값 |
|---|---|---|
| 로컬에서 잰 값 | `axis-valued-locally` (pwsh 7.7.0 · Windows PowerShell 5.1 전수 · Git Bash `bash`의 Part X · Part F) | 아래 「마지막 측정」 |
| 판정을 CI에 넘긴 축 | `axis-judged-by-ci` (`sh` 축 전수 — `dash` · `bash`) | 릴리즈 단계에서 PR CI `posix` 레그로 확인 |

**마지막 측정**(이 보고서를 쓴 뒤의 작업 트리, 2026-12-07):

| 실행 환경 | 명령 | 결과 |
|---|---|---|
| pwsh 7.7.0 | `pwsh -NoProfile -File tests/discover/run.ps1` (전수) | PASS=1039 FAIL=0 (16:23:54 → 16:25:55) |
| Windows PowerShell 5.1 | `powershell.exe -NoProfile -File tests/discover/run.ps1` (전수) | PASS=1039 FAIL=0 (5.1.26100.9818 · 16:26:04 → 16:28:45) |
| Git Bash `bash` | `bash tests/discover/run.sh X` · `bash tests/discover/run.sh F` (작업 트리) | Part X PASS=30 FAIL=0 (16:28:45 → 16:29:34) · Part F PASS=185 FAIL=0 (16:29:34 → 16:41:37 — Part F 186 가운데 하나는 전수에서만 돈다 · pwsh의 Part F 부분 실행도 185) |

실제 실행 확인(`measure-not-cached`) — 하니스는 캐시가 없는 스크립트이고, 매 실행 결과 줄의 총계와 실행 시간(시작 · 끝 시각)을 보고 그 실행이 이 트리에서 돈 것을 확인했습니다. 보고서를 쓰기 전 같은 트리의 pwsh 전수는 PASS=1038 FAIL=1이었습니다(`U6` — 이 보고서가 없었다 · 진행 신호).

**구현 중 발견 · 수정한 것**
- **Part X의 sh 실행이 멈췄다.** awk 호출 셋이 파일 목록을 `BEGIN`에서 `ARGV`로 더하는데, 목록이 비거나 그 전에 표준 입력을 열면 표준 입력을 기다렸습니다. 백그라운드 실행이 95분 동안 멈춰 있었습니다(CPU 약 7초). 목록이 비면 일찍 돌아가고 awk에 `< /dev/null`을 주도록 고쳤습니다. 그 뒤 `run.sh X`는 표준 입력을 막은 실행에서 50초에 끝났습니다.
- **저장소 루트의 `.tmp`** — 통제 `X21`의 사본 편집이 경로가 빈 채 돌았을 때 남긴 24바이트 파일입니다. 지웠고, `fk_edit`은 빈 경로면 아무것도 하지 않습니다.

**생명주기 상태표**(`lifecycle-state-table`) — 새 판정은 Part X 30 케이스입니다. 판정이 읽는 입력은 다섯입니다.
- 조각 `docs/conventions-tracker.md`(선언 넷 · 판별 절차 표 · `tracker-convert-results:`).
- 픽스처 디렉터리와 그 `README.md`.
- 픽스처의 `origin:`이 가리키는 보관 기록.
- `skills/convert/SKILL.md`(`X19`).
- 하니스 실행 경로.

전이 표에서 이 입력을 바꾸는 전이는 `tr-part-select` 하나입니다. 나머지 전이가 바꾸는 입력(마일스톤 문서 · 보고서 · 버전 파일 · `CHANGELOG.md` · 회고 · 릴리즈 표지 · 에픽 등재 · `.tide/`)은 이 판정이 읽지 않습니다. 그래서 판정별 격자는 목록 밖 상태를 내지 않고(빈 격자), 목록의 상태는 대부분 같은 트리로 묶입니다(파생 규칙 4 ⓑ). 그래도 대표 네 상태는 사본으로 만들어 두 러너로 쟀습니다. 사본은 작업 트리를 `.git` 없이 통째로 복사한 것입니다(scratchpad `life/{상태}`).

| 상태 | 사본에서 만든 방법 | 기대 | 실제 (sh Part X · ps1 Part X) |
|---|---|---|---|
| ⑴ 사이클 중 — `tr-draft` `tr-impl` | 작업 트리 그대로 | 초록 | 30/0 · 30/0 |
| ⑵ 리뷰 뒤 릴리즈 전 — ⑴ + `tr-review` | 해당 없음(입력 항등 — 리뷰 보고서는 Part X 입력이 아니다 · ⑴과 같은 트리로 묶음) | 초록 | ⑴의 값 |
| ⑶ 릴리즈 커밋 — ⑵ + `tr-release-commit` | 버전 파일 둘을 2.72.0으로 · `M110.md`에 `- released: v2.72.0` | 초록 | 30/0 · 30/0 |
| ⑷ 태그 뒤 후처리 전 — ⑶ + `tr-tag` | 해당 없음(트리가 ⑶과 같다 — 하니스는 git을 읽지 않는다) | 초록 | ⑶의 값 |
| ⑸ 태그 뒤 후처리 후 — ⑷ + `tr-retro` | 해당 없음(입력 항등 — 회고 문서는 Part X 입력이 아니다) | 초록 | ⑶의 값 |
| ⑹ ⑵에서 다음 마일스톤 초안 — ⑵ + `tr-draft` | `docs/milestones/M111.md` 초안을 더함 | 초록 | 30/0 · 30/0 |
| ⑺ ⑶에서 다음 마일스톤 초안 — ⑶ + `tr-draft` | ⑶의 사본에 M111 초안을 더함 | 초록 | 30/0 · 30/0 |
| ⑻ ⑷에서 다음 마일스톤 초안 — ⑷ + `tr-retro-skip` + `tr-draft` | 해당 없음(트리가 ⑺과 같다) | 초록 | ⑺의 값 |
| ⑼ debug 릴리즈 커밋 | 해당 없음(입력 항등 — debug 보고서 · 버전 파일 · CHANGELOG는 Part X 입력이 아니다) | 초록 | ⑶의 값 |
| ⑽ 후처리를 건너뛴 뒤 debug 릴리즈 커밋 | 해당 없음(같은 사유) | 초록 | ⑶의 값 |
| ⑾ 강행 릴리즈 커밋 — ⑴ + `tr-forced` | 해당 없음(트리가 ⑶과 같은 꼴 · 입력 항등) | 초록 | ⑶의 값 |
| ⑿ 파트 선택 실행 — `tr-part-select` | 같은 트리에서 `run.sh X` · `run.ps1 X` 부분 실행과 전수 실행을 견줌 | 초록 · 같은 30 | 부분 30/0 · 30/0, 전수에서도 Part X 30/0 |
| ⒀ ⑴·⑵에서 debug 릴리즈 태그 뒤 후처리 후 | 해당 없음(입력 항등) | 초록 | ⑶의 값 |
| ⒁ ⑹에서 debug 릴리즈 태그 뒤 후처리 후 | 해당 없음(입력 항등) | 초록 | ⑹의 값 |
| ⒂ ⑹에서 직전 마일스톤만 강행 릴리즈 | 해당 없음(⑺과 같은 꼴 · 입력 항등) | 초록 | ⑺의 값 |
| ⒃ ⑹에서 다음 사이클까지 마친 뒤 함께 릴리즈 | 해당 없음(입력 항등 — 표지 수를 읽지 않는다) | 초록 | ⑺의 값 |
| ⒄ 다음 마일스톤 impl 뒤 직전 강행 릴리즈 | 해당 없음(입력 항등) | 초록 | ⑺의 값 |
| ⒅ 대상 레포에서 새 규칙이 처음 도는 릴리즈 — ⑵ + `tr-downstream` + `tr-release-commit` | 문면 — 대상 레포에는 `tests/discover`가 없어 이 판정이 돌지 않습니다. 계약이 바꾼 스킬 문면은 결론 이름 둘(`cv-unpaired` · `cv-title-diff`)뿐이고, 값을 이 저장소의 선언에서 물려받는 규칙은 새로 생기지 않았습니다. | 해당 없음 | 해당 없음 |
| ⒆ 진행 중인 사이클에 debug 세션이 열린 채 | 해당 없음(입력 항등 — `.tide/debug-session`과 debug 보고서는 Part X 입력이 아니다) | 초록 | ⑴의 값 |
| ⒇ 리뷰 판정 `불가`인 채 재작업 전 | 해당 없음(입력 항등) | 초록 | ⑴의 값 |
| `st-fail-then-draft` | 해당 없음(입력 항등) | 초록 | ⑹의 값 |

## 되돌림 실측

기준선은 Part X 30/0(sh · ps1 모두)입니다. 행마다 원본 바이트를 경로 키로 백업하고 교란을 넣은 뒤 `run.sh X`와 `run.ps1 X`를 돌렸습니다. 끝나면 백업으로 되돌리고 바이트를 대조했습니다. 드라이버는 scratchpad의 `mut.py`이고 저장소에 두지 않았습니다.

측정 뒤 `run.sh`에 바뀐 것은 awk 넷의 표준 입력 막음(`< /dev/null`)과 빈 목록의 이른 돌아감뿐이고, 판정 문장은 그대로입니다. 그 뒤 트리에서 교란 앵커 33개가 모두 정확히 한 번씩 그대로 있는 것을 확인했습니다(`x28`은 대체 문자열이 `:`라 흔해서 잔재 대조에서만 걸렸고, 앵커는 있었습니다).

<!-- reversal-table:start -->
<!-- reversal-table-main: X2 X3 X4 X5 X6 X7 X8 X10 X11 X12 X13 X15 X19 -->

| 행 이름 | 깬 것 | 축 | 붉은 케이스 | 결과 |
|---|---|---|---|---|
| x1-decl-gone | `tracker-fake-dir:` 선언 줄의 백틱 키를 지움 | broken | X1;X9;X10;X13;X14;X16;X18;X20;X21;X22;X23;X24;X25;X26;X27;X30 | sh 14/16 · ps1 14/16 |
| x2-tail-tab | `tracker-fake-dir:` 줄 끝에 탭 | broken | X2 | sh 29/1 · ps1 29/1 |
| x3-decl-dup | `tracker-convert-results:` 선언 줄을 한 번 더 | broken | X3 | sh 29/1 · ps1 29/1 |
| x4-tail-tab | `tracker-convert-results:` 줄 끝에 탭 | broken | X4 | sh 29/1 · ps1 29/1 |
| x5-name-dup | 결론 이름 `cv-create`를 끝에 한 번 더 | broken | X5 | sh 29/1 · ps1 29/1 |
| x6-def-gone | `cv-pointer-bad` 정의 항목의 굵은 백틱을 벗김 | broken | X6 | sh 29/1 · ps1 29/1 |
| x7-def-orphan | 선언에 없는 `cv-zz` 정의 항목을 더함 | broken | X7 | sh 29/1 · ps1 29/1 |
| x8-def-swap | `cv-dup-head` · `cv-pointer-bad` 정의 차례를 맞바꿈 | broken | X8 | sh 29/1 · ps1 29/1 |
| x9-dir-wrong | `tracker-fake-dir:` 값을 없는 디렉터리로 | broken | X9;X10;X13;X14;X16;X18;X20;X21;X22;X23;X24;X25;X26;X27;X30 | sh 15/15 · ps1 15/15 |
| x10-readme-name | 픽스처 README의 `d-unset.txt` 백틱을 벗김 | broken | X10 | sh 29/1 · ps1 29/1 |
| x11-digits | `d-gh-ok.txt`에 일곱 자리 숫자 줄 | broken | X11 | sh 29/1 · ps1 29/1 |
| x12-gate-off | 참조 구현의 GitLab 버전 하한 갈래를 끔(두 러너) | broken | X12 | sh 29/1 · ps1 29/1 |
| x13-step-added | `tracker-detect-steps:` 끝에 `td-zz` | broken | X13 | sh 29/1 · ps1 29/1 |
| x14-reason-added | `tracker-local-reasons:` 끝에 `tl-zz` | broken | X14;X22 | sh 28/2 · ps1 28/2 |
| x15-titlediff-off | 참조 구현의 제목 견줌을 끔(두 러너) | broken | X15;X16 | sh 28/2 · ps1 28/2 |
| x16-result-added | `tracker-convert-results:` 끝에 `cv-zz` | broken | X16;X6 | sh 28/2 · ps1 28/2 |
| x17-after-key-gone | `c-full`의 목록에서 `M4` 항목을 지움 | broken | X17;X23 | sh 28/2 · ps1 28/2 |
| x18-no-after | `c-first` · `c-interrupted`의 `after:`를 `-`로 | broken | X18;X23 | sh 28/2 · ps1 28/2 |
| x19-names-wrong | `X19`가 읽는 이름 선언을 `tracker-fake-dir:`로 바꿈(두 러너) | broken | X19 | sh 29/1 · ps1 29/1 |
| x20-noflip | 통제 `X20`의 기대 뒤집기를 끔 | broken | X20 | sh 29/1 · ps1 29/1 |
| x21-noflip | 통제 `X21`의 기대 뒤집기를 끔 | broken | X21 | sh 29/1 · ps1 29/1 |
| x22-norm | 통제 `X22`의 픽스처 지우기를 끔 | broken | X22 | sh 29/1 · ps1 29/1 |
| x23-noadd | 통제 `X23`의 에픽 더하기를 끔 | broken | X23 | sh 29/1 · ps1 29/1 |
| x24-nowire | 통제 `X24`의 조각 사본(결론 이름 바꿈)을 쓰지 않음 | broken | X24 | sh 29/1 · ps1 29/1 |
| x25-nowire | 통제 `X25`의 조각 사본(갈래 이름 바꿈)을 쓰지 않음 | broken | X25 | sh 29/1 · ps1 29/1 |
| x26-nowire | 통제 `X26`의 조각 사본(사유 이름 바꿈)을 쓰지 않음 | broken | X26 | sh 29/1 · ps1 29/1 |
| x27-nodrop | 통제 `X27`의 선언 지우기를 끔 | broken | X27 | sh 29/1 · ps1 29/1 |
| x28-notoken | 통제 `X28`의 선언 밖 토큰 더하기를 끔 | broken | X28 | sh 29/1 · ps1 29/1 |
| x29-onebad | 통제 `X29`의 위생 위반 픽스처 더하기를 끔 | broken | X29 | sh 29/1 · ps1 29/1 |
| x30-noextra | 통제 `X30`의 README 밖 픽스처 더하기를 끔 | broken | X30 | sh 29/1 · ps1 29/1 |
| a1-stop-order-swap | 참조 구현의 멈춤 차례를 거꾸로(두 러너) | adversarial | X15 | sh 29/1 · ps1 29/1 |
| a2-connected-exception-off | 연결된 레포의 예외를 끔(두 러너) | adversarial | X15 | sh 29/1 · ps1 29/1 |
| a3-ps1-only-pointer-off | `run.ps1`에서만 포인터의 머리 확인을 끔 | adversarial | X15 | sh 30/0 · ps1 29/1(기대 — ps1에만 넣은 교란) |

<!-- reversal-table:end -->

**목록 줄에서 뺀 본 검사 여섯**(단독으로 붉는 행이 없다)
- **`X1` · `X9`** — 하지 않았습니다. 두 케이스는 다른 케이스 전부가 읽는 입력(선언 줄 · 그 디렉터리)의 추출 판정입니다. 그 입력을 깨면 기대는 「뒤따르는 케이스도 함께 붉음」이고, 위 두 행이 그렇게 나왔습니다. 「구조상 단독 불가」를 주장하지는 않습니다 — 단독 교란을 찾지 않았을 뿐입니다.
- **`X14` · `X16` · `X17` · `X18`** — 하지 않았습니다(사유: 시간). 각 행이 통제 하나와 함께 붉었습니다. 단독으로 붉힐 교란은 있을 것으로 봅니다 — 예를 들어 `X14`는 한 사유만 내는 픽스처를 지우고 README의 그 줄도 함께 지우는 교란입니다. 재지는 않았습니다.

## 미해결·후속 메모

1. **`rf-136` 처분 근거 — 수용(사용자 승인 2026-12-07).** 이 행은 GitLab 원격에서 릴리즈 뒤 사이클이 닫혔는지 확인하는 자리가 없다는 것입니다. 「닫힘 줄」 확인은 `pr` 모드 마무리에만 있습니다. M106이 git push 닫힘을 쟀고 두 릴리즈 모두 닫혔습니다. 남은 것은 자동 닫기를 끈 프로젝트뿐이고, 그런 프로젝트를 재지도 쓰지도 않았습니다. 확인 한 줄을 더하면 GitLab push-only 경로에 조회 하나가 늘어납니다. 사용 사례가 생기기 전에 그 비용을 두지 않기로 하고 수용합니다. 회고가 이 행을 `처분`으로 옮기고 이월 원장에 한 줄을 남깁니다(impl은 회고 표를 고치지 않습니다).
2. **`status` 다음 커맨드 갈래가 하나 더 필요하다(E5 완료 신호 5).** 연결 뒤 최신 사이클 이슈 본문을 읽기 꼴로 읽지 못하면, 읽기 규칙은 「알리고 멈춘다」인데 다음 커맨드 판단 규칙에 그 갈래가 없습니다(T06 실측 · `t06-status.txt`). 앞 사이클이 찾은 둘(릴리즈 PR이 열린 동안 · 최신 사이클이 이미 릴리즈된 뒤)과 함께 다음 사이클(E5 남은 몫)이 넣습니다.
3. **「만들 것 없음」 변환은 짝이 선 문서에 포인터 한 줄을 쓰지 않는다.** 「변환」 소절은 짝 지은 문서에 그 한 줄이 생긴다고 적는데, 스킬 6단계는 만들 것과 매달 것이 0이면 7단계(쓰기)를 건너뜁니다(T06 실측). 문면을 맞출지(소절을 좁히거나 스킬이 그 경우에도 한 줄을 쓰게) 다음 사이클이 정합니다. 참조 구현은 포인터 쓰기를 묻지 않습니다(계약 범위 밖).
4. **단독 되돌림이 없는 본 검사 여섯**(위 되돌림 절) — 리뷰가 단독 교란을 요구하면 `X14` · `X16` · `X17` · `X18`부터 찾습니다.
5. **시험 레포 상태** — #17은 로컬 M109 제목으로 되돌린 뒤 「not planned」로 닫았습니다. 열린 이슈는 #3~#6 · #11 · #13 · #14 · #15입니다. #14(M111 흉내 이슈)의 본문이 읽기 꼴이 아니어서, 다음 실측의 `status`도 같은 자리에서 멈춥니다. 다음 실측 전에 고칠지 닫을지 정해야 합니다.
6. **이 저장소의 열린 외부 이슈 여덟**(`Jongh/tide` #71~#75 · #86 · #87 · #92)은 E5를 닫은 뒤 「유입만 트래커」 사이클에서 흡수합니다(위 E5 「사용자 판단」 2026-12-07). 이 사이클은 그 이슈들에 아무것도 쓰지 않았습니다.

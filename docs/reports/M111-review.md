# M111 리뷰보고서 (review)

## 비판점

### 차단 (0건)

차단 등급으로 매긴 이슈는 없다. 판례 부류(`vacuous-pass`)에 드는 지적 하나(아래 1)는 권장으로 내렸고, 그 사유를 `다음 단계`의 부인 기록에 남겼다.

### 권장 (5건)

1. **GitLab 직접 읽기와 매달림 읽기를 하니스가 묻지 못했다** — 조각 「변환」은 「M111부터 GitLab 응답의 꼴(아래 표)도 묻는다」고 적고, 그 표에는 「한 줄의 이슈」 · 「매달림」 행이 있다.
   - 그런데 GitLab 픽스처는 두 읽기의 긍정 방향만 두었다. `c-gl-full`은 직접 읽기가 모두 200이고 제목이 맞으며, 링크에 사이클이 이미 있다.
   - 그래서 참조 구현의 `linked()` · `FkLinked`를 늘 참으로 바꿔도 Part X가 32/0 초록이었다(반증 패스 — sh · ps1 사본).
   - 되돌림 표의 `gl-as-gh`는 목록 읽기만 교란했다.
2. **「목록이 막 만든 이슈를 늦게 싣는다」 규칙이 본문을 싣지 않는 명령을 가리켰다** — 그 문단은 직접 읽기 명령을 「변환의 읽기 표」 「한 줄의 이슈」 행과 같다고 적었다.
   - 그 표의 GitHub 칸 `gh issue view {번호} --json number,title,state`에는 `body`가 없다.
   - 연결된 GitHub 레포에서 `/tide:cycle`이 문면대로 그 명령으로 읽으면, 읽기 꼴이 구획을 찾지 못해 멈춘다.
   - `rd-cycle-doc`의 GitHub 행은 `body`를 싣는다.
3. **완료 기준 9의 「충족」이 사실보다 넓었다** — 기준은 「연결 뒤 `status`의 기록」을 요구한다. 그런데 기록(`t08-sequence.txt` s5)은 `status`를 돌린 것이 아니라 읽기 꼴을 응답에 손으로 적용한 것이다.
   - 녹화 README도 그 한정을 스스로 적었다.
   - T03의 「T08 실측에서 연결 뒤 `status`의 출력을 대조한다」도 하지 않았다.
4. **T06 하위 요구 — 녹화가 생겼는데 GitLab 픽스처는 합성인 채다** — 마일스톤 T06은 「T08에서 녹화한 응답이 있으면 그것으로 바꾸고 `origin:`을 고친다」고 적었다. 녹화 `t08-s4-rerun-*.json`은 있다.
   - impl은 이를 후속 4로 미뤘고 사유를 적지 않았다.
   - 반증 패스는 참조 구현이 실제 녹화(중첩 `author` · `_links`)에서도 머리와 `iid`를 바르게 뽑는 것을 확인했다. 옮기지 못할 기술적 까닭은 없다.
5. **사용자 문서의 재서술 자리 하나가 낡았다** — `site/docs/getting-started.md`의 `/tide:convert` 줄이 「이슈 트래커(지금은 GitHub)」로 남았다.

### 사소 (4건)

6. **녹화 정제 표의 「프로젝트 숫자 ID 18 → 0」이 사실과 달랐다** — `project_id`는 바꿨는데, 같은 값이 `_links`의 `/api/v4/projects/{숫자}` 경로에 64곳 남았다.
   - 토큰 꼴 · 계정 이름 · 사내 호스트 · 네임스페이스 경로 · 메일 · IP는 0건이었다(반증 패스와 리뷰의 grep).
7. **T07이 요구한 시험 레포 #14(흉내 이슈) 처리가 보고서에 없었다** — 마일스톤은 「어느 쪽인지 보고서에 적는다」고 요구했다.
8. **수치 둘이 기록과 어긋났다** — 녹화 README의 「`M9105` 이상」은 실제로 run1의 `M9101`부터다.
   - 조각 · E5 · 녹화 README의 「2~6초 뒤에 실렸다」의 하한 2초는 잰 값이 아니다. 시각을 잰 셋은 4.1~6.2초째에 처음 보였다.
9. **`X31` 불가 주장 ⑶이 틀렸다** — 「GitLab 짝의 존재는 `X17`도 묻는다」고 적었는데, 같은 표의 `x31-input`에서 `X17`은 초록이었다.
   - 또 `X31`은 짝의 `after`가 같은 어댑터의 픽스처를 가리키는지 묻지 않는다.

## 수정 내용

- **이슈 1**: GitLab 합성 픽스처 둘(`tests/discover/fixtures/tracker/c-gl-pointer-bad.txt` · `tests/discover/fixtures/tracker/c-gl-attach-missing.txt`)을 더했다.
  - `c-gl-pointer-bad.txt` — `M3`의 직접 읽기가 404이고 `M4`는 제목 머리가 다르다. 기대는 `cv-pointer-bad M3 M4`다.
  - `c-gl-attach-missing.txt` — 에픽 `E2`의 링크에 다른 이슈만 있다. 기대는 넷 모두 `cv-exists`이고 `M3>E2`다.
  - 픽스처 README의 상태 표와 수(변환 21 · 합성 21 · GitLab 꼴 여섯), `tests/discover/README.md` Part X 절의 픽스처 목록, E5 「M111 결과」 완료 신호 6, impl 보고서의 신호 6 · 기준 6 행을 같은 편집에서 고쳤다.
  - 직접 읽기의 응답 코드 검사만 따로 빼는 교란은 오류 응답 본문에 제목이 없어 결론이 같다. 그래서 묻지 않는 것으로 조각과 README에 적었다. 같은 자리에 `X31`이 같은 어댑터의 짝인지 묻지 않는다는 것도 적었다.
  - 케이스 수는 그대로다 — 픽스처는 `X15` · `X16`이 훑는 입력이다.
- **이슈 2**: 조각의 지연 문단을 고쳤다. 직접 읽기는 그 번호를 바로 넣은 `rd-cycle-doc`의 읽기다.
  - GitHub은 `gh issue view {이슈 번호} --json number,title,body,state`, GitLab은 `/issues/{iid}`(응답이 `description`을 싣는다)다.
  - 변환의 GitHub 칸은 `body`를 싣지 않아 이 읽기에 쓰지 못한다는 것을 적었다.
- **이슈 3**: impl 보고서 완료 기준 9를 「부분」으로 고치고 남은 조각을 근거 열에 적었다(리뷰에서 고침이라고 표시).
- **이슈 5**: `site/docs/getting-started.md`를 「이슈 트래커(GitHub · GitLab)」로 고쳤다.
- **이슈 6**: 녹화 JSON 일곱의 `/api/v4/projects/{숫자}`를 `1`로 바꿨다(64건). 녹화 README 정제 표의 그 행을 「`project_id`와 `_links` 경로 · 82 → 0」으로 고쳤고, impl 기준 9 근거에도 적었다.
- **이슈 7**: impl 보고서 T07에 #14를 라벨을 단 채 두었다는 것과 그 까닭을 적었다(리뷰에서 더함이라고 표시).
- **이슈 8**: 녹화 README의 번호를 `M9101`로 고쳤다. 조각 · E5 · 녹화 README의 지연 서술은 「몇 초 뒤 — 시각을 잰 셋은 4.1~6.2초째」로 고쳤다.
- **이슈 9**: impl 보고서 되돌림 절의 `X31` 불가 주장 ⑶을 사실대로 고쳤다.
- **이슈 4는 고치지 않았다** — 녹화 응답을 픽스처로 옮기려면 비-ASCII 제목을 다시 적고 상태를 새로 짜야 한다. 이슈 1의 합성 픽스처가 같은 꼴을 묻는다. impl 후속 4로 넘긴다.
- **E5 머리**: E5는 `status: done`인 채 본문 한 문장(「M111 결과」 완료 신호 6 · 라벨 목록 지연)을 고쳤다. 마일스톤 T10이 허용한 경로다 — 아직 릴리즈되지 않은 사이클 안의 일이고, 머리는 `done` 그대로다.

## 검증

**재검증 결과 (re-verify)** — 수정 뒤 작업 트리에서 다시 돌렸다(2026-12-08).

| 실행 환경 | 명령 | 결과 |
|---|---|---|
| pwsh 7.7.0 | `pwsh -NoProfile -File tests/discover/run.ps1` (전수) | PASS=1041 FAIL=0 (13:23:25 → 13:25:23) |
| Windows PowerShell 5.1 | `powershell.exe -NoProfile -File tests/discover/run.ps1` (전수) | PASS=1041 FAIL=0 |
| Git Bash `bash` | `bash tests/discover/run.sh X < /dev/null` | Part X PASS=32 FAIL=0 |
| pwsh 7.7.0 | `pwsh -NoProfile -File tests/fleet/run.ps1` | PASS=52 FAIL=0 |
| pwsh 7.7.0 | `pwsh -NoProfile -File tests/site-includes/run.ps1` | PASS=57 FAIL=0 |

- 총계 1041은 `tests/discover/README.md`의 `cases:` 선언과 같다.
- `dash` · `bash` 전수는 CI 축(`axis-judged-by-ci`)이다. 반증 패스가 `.git` 없는 사본에서 bash 전수를 돌렸으나 Part F 도중에 로그가 끊겼다. 그래서 그 축의 로컬 값은 없고, 릴리즈 PR CI의 `posix` 레그로 확인한다.
- 이슈 1의 되돌림 — `run.sh` · `run.ps1`의 GitLab 매달림 읽기를 늘 참으로 바꾸면(sh는 직접 읽기의 응답 코드 검사도 함께 뺐다) 두 러너 모두 Part X 31/1, `X15`(`c-gl-attach-missing`)가 붉었다. 원본은 scratchpad 백업에서 되돌렸고 md5 대조가 OK였다.

**검증 범위 선언**(`scope-declared`)

| 점검 | 검색 패턴 | 대상 파일 집합 | 대조 항목 | 검색 루트 |
|---|---|---|---|---|
| 낡은 `status` 보고 형식 재서술 | `마일스톤 문서 없음\|마지막 줄에 다음\|보고 형식: 위 항목` · `열린 에픽 없음\|외부 이슈 없음` | `*.md`(`docs/reports` · `docs/milestones` 제외 — 이력 문서라 고치지 않는다) | 옛 문장이 남은 자리 | 저장소 루트 |
| 지연 수치 | `2~6초` | `docs` · `skills` · `site/docs` | 기록과 다른 수치 | 저장소 루트 |
| 낡은 변환 범위 | `지금은 GitHub` | `site/docs` · `docs` · `skills` | GitLab 변환 뒤 낡은 문장 | 저장소 루트 |
| 녹화 식별자 | `tide-probe…` · IPv4 · `glpat-…` · 봇 계정 꼴 · 메일 로컬부 · 회사 도메인 · `projects/{숫자}` | `docs/reports/M111-recordings/*` · `docs/reports/M111-impl.md` · `docs/epics/E5.md` · `c-gl-*.txt` | 정제되지 않은 식별자 | 저장소 루트 |

- 반증 패스가 축 일곱(되돌림 공허 · 러너 갈림 · 미이행 · CLAUDE.md 함정 · 넓은 주장 · `status` 표 모순 · 정제)을 따로 훑었다. 그 범위와 결과는 패스의 반환이고, 성립한 것은 위 비판점에 편입했다.
- 정제 점검에서 `E5.md`의 공개 레포 이름 세 곳은 기존 문장이라 대상 밖이다.

**불가 주장 대조**(`infeasible-evidenced`)
- impl의 `X18` 입력 교란 불가 주장 — 세 요소가 README Part X 절에 있다.
- `X31` 불가 주장 — ⑶ 덮는 자리가 사실과 달라 고쳤다(이슈 9).

**기대는 주장 대조**(`lean-branches-stated`)
- 조각 「목록이 막 만든 이슈를 늦게 싣는다」는 「아래 표의 명령과 같다」에 기댔다. GitHub 갈래가 거짓이어서(본문 없음) 고쳤다(이슈 2).
- `rf-145` 경계 유지는 「회고가 태그마다 돌아 이미 후속 표에 옮겨 두었다」에 기댄다. 수동 회고 · 회고 실패 갈래는 그 문단의 「빠지는 것」이 선언 재대조로 적어 갈래별 성립이 있다.

## 릴리즈 판정

**가능** — 추천 버전: **v2.73.0 (minor)**

계측: in-review 수정 차단 0/권장 4/사소 4 · 반증 시도 수행 성립 9건 · 연속 폴백(fallback-streak) 0 · 부인 기록(precedent-waiver) 1건 · 연속 부인(waiver-streak) 3 · 재작업 라운드(rework) 0

- 판정 근거: 완료 기준 1~8 · 10은 충족이다. 9는 리뷰가 「부분」으로 고쳤고, 남은 조각(`status`를 커맨드로 잰 기록)은 E5 「못 무는 것」의 첫 항목과 같은 몫이다. 차단은 0건이다.
- 버전: `status` 다음 커맨드 갈래 · 출력 형식, GitLab 변환 쓰기 행, 변환 결론 `cv-list-failed`의 가산이고, 기존 동작을 깨지 않으므로 minor다.
- 반증 시도: 수행 — 성립 9건. 모두 위 비판점에 편입했다.

## 다음 단계

- `/tide:release v2.73.0`
- 릴리즈 뒤 후속:
  - GitLab 변환 픽스처를 T08 녹화로 옮긴다(이슈 4 · impl 후속 4).
  - 매달림 읽기가 실패할 때 규칙(멈춤)과 참조 구현(「매달리지 않음」)이 어긋난다(impl 후속 1).
  - 새 `status` 갈래와 출력 형식을 연결된 레포에서 커맨드로 잰다(impl 후속 3).
- **부인 기록 (precedent-waiver)**: 이슈 1 — 문서가 하니스의 집행 범위를 넓게 주장한 `vacuous-pass` 부류다. 그러나 공허가 드러나는 트리거는 참조 구현(하니스 자신의 검사 코드)을 고치는 편집뿐이고 산출물(스킬 · 조각)의 정상 편집으로는 닿지 않아(`reachability-weighting`), 권장으로 내리고 픽스처 둘로 닫았으며 남은 경계를 조각과 README에 적었다.
  - 이슈 3은 집행력 주장이 아니라 기준 대조의 판정 칸이라 부류에 넣지 않았다.

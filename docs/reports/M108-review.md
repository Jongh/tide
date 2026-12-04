# M108 리뷰보고서 (review)

리뷰 라운드 1 — 라운드 0(판정 불가 · 차단 1)의 재작업을 리뷰했다. 라운드 0의 비판점과 처리는 `docs/reports/M108-impl.md` 개요의 「재작업 라운드 1」 문단과 같은 보고서 T05가 옮겨 적었고, 이 보고서는 라운드 1의 것으로 다시 쓴다.

## 비판점

### 차단 (0건)

라운드 0의 차단 1(`rf-133` 갈래가 경로 유무만 보아 진행 중 사이클의 debug 릴리즈 뒤 재작업한 사이클을 「이미 나갔다」로 가름)은 닫혔다.
- 기준이 「마지막 릴리즈 태그의 트리에 있고 그 태그 뒤 바뀌지 않았다」(`git diff --quiet {태그} -- {경로}`)로 좁혀졌다.
- 픽스처 `marks/unmarked-rewritten`이 그 상태를 든다 — 「불가」판을 담은 트리 태그와 「가능」판 작업 트리다.
- 조건만 지운 되돌림(`r108-fleet-pathonly`)이 그 케이스 하나를 세 환경에서 붉힌다. 반증 패스도 별도 사본에서 같은 결과(51/1)를 다시 냈다.
- 반환 목록 셋(기준 좁히기와 재서술 · 픽스처와 되돌림 · 상태표 ⑾ 행)이 모두 이행됐다.

### 권장 (0건)

### 사소 (7건 — 리뷰 중 수정)

1. **E5의 재서술이 새 조건을 빠뜨렸다** — `docs/epics/E5.md` 「M108 결과」의 「고친 것」이 「마지막 릴리즈 태그의 트리로 『이미 나갔다』를 가린다」로만 적었다. 「그 뒤의 변경」과 라운드 0 차단의 사실을 더했다. impl 보고서 T05 재작업 검색의 대상 집합에 `docs/epics/`가 없어 놓친 자리다.
2. **두 러너의 픽스처 주석이 옛 기준을 적었다** — `tests/fleet/run.sh` · `tests/fleet/run.ps1`의 rf-133 픽스처 머리 주석에 「그 뒤 바뀌지 않았으면」을 더했다.
3. **`tests/fleet/README.md`의 만드는 법 문장이 「debug 규칙의 미릴리즈 기준과 같다」를 남겼다**(반증 성립) — 새 기준은 그 기준에 「바뀌지 않았다」를 더한 것이다(`skills/status/SKILL.md`가 그렇게 적는다). 고쳐 적고 `unmarked-rewritten`을 만드는 법을 더했다.
4. **impl 보고서 생명주기 상태표의 총계가 라운드 0의 51로 남았다**(반증 성립) — ⑴ 행과 ⑼ · ⑽ · ⒆ 행을 52/0으로 고쳤다.
5. **impl 보고서 T05 재작업 검색의 뺀 히트가 빠짐없지 않았다**(`scope-exhaustive`) — 선언한 패턴 `마지막 릴리즈 태그`가 `skills/release/SKILL.md`의 표지 쓰기 조건과 `docs/conventions.md`의 같은 조건에 걸리는데, 뺀 목록에 없었다. 둘은 status 갈래의 재서술이 아니지만 같은 꼴(경로 유무)이다. 뺀 목록에 더하고 사유와 후속을 적었다.
6. **후속 9가 영향을 넓게 적었다**(반증 성립) — 표지 쓰기의 경로 조건은 `ms-first-mark` 갈래(표지가 하나도 없는 레포의 첫 표지)에만 걸린다. 그 범위로 좁혀 적었다.
7. **후속 9가 같은 정의를 쓰는 자리를 다 들지 않았다**(반증 성립) — `pf-verdict`의 릴리즈 여부 판정(b)과 정오표 절의 「기존 기준을 그대로 쓴다 · 새 기준을 만들지 않는다」도 리뷰 보고서에 경로 유무 정의를 쓴다. 이 사이클의 status 갈래가 그 정의에서 갈라졌다는 사실과 함께 후속 9의 범위에 넣었다.
   - status의 고침은 이 갈림으로 깨지지 않는다 — `pf-verdict` c는 대상 마일스톤의 리뷰 보고서를 늘 근거로 넣는다.
   - 정오표 절의 「새 기준을 만들지 않는다」를 status가 어긴 것은 아니다. 그 절은 정오표를 붙일지 가르는 자리이고, status 갈래는 다음 커맨드를 가르는 자리다. 다만 같은 보고서에 「릴리즈됐다」가 둘이 되는 것은 사실이라 기록한다.

## 수정 내용

- **이슈 1**: `docs/epics/E5.md` 「고친 것」 한 문장.
- **이슈 2**: `tests/fleet/run.sh` · `tests/fleet/run.ps1` 주석 한 줄씩(ps1은 ASCII 유지).
- **이슈 3**: `tests/fleet/README.md` 픽스처 절 끝 문장.
- **이슈 4 · 5 · 6 · 7**: `docs/reports/M108-impl.md` — 상태표 두 행의 총계, T05 재작업 검색의 뺀 히트, 후속 9를 「리뷰 보고서의 『릴리즈됐다』 정의가 둘로 갈렸다」로 다시 썼다(`next:` · `kin: rf-133`).

impl 보고서를 고치는 중에 Git Bash `sed -i`가 줄바꿈을 LF로 바꿨다. 같은 자리에서 CRLF로 되돌렸다(269줄 · CR 269).

## 검증

**재검증 결과 (re-verify)** — 수정 7건 뒤에 다시 돌렸다.

| 실행 환경 | 명령 | 결과 |
|---|---|---|
| PowerShell 7.7.0 Core | `pwsh -NoProfile -File tests\discover\run.ps1` | PASS=1009 FAIL=0 |
| Windows PowerShell 5.1 | `powershell -NoProfile -ExecutionPolicy Bypass -File tests\discover\run.ps1` | PASS=1009 FAIL=0 |
| PowerShell 7.7.0 Core | `pwsh -NoProfile -File tests\fleet\run.ps1` | PASS=52 FAIL=0 |
| Windows PowerShell 5.1 | `powershell -NoProfile -ExecutionPolicy Bypass -File tests\fleet\run.ps1` | PASS=52 FAIL=0 |
| Git Bash | `bash tests/fleet/run.sh` | PASS=52 FAIL=0 |

dash · bash의 `tests/discover/run.sh`와 dash의 `tests/fleet/run.sh`는 로컬에서 돌리지 않았다. 미검증 잔여 리스크이고 CI `posix` 레그가 판정한다. 라운드 1에서 sh에 닿은 것은 `run.sh`의 조건 한 줄(줄 이음 뒤 `&& git diff --quiet`)과 픽스처 셋 줄이다. 반증 패스가 줄 이음의 POSIX 꼴을 확인했고, Git Bash에서는 52/0이다.

**검증 범위 선언**
- **재서술 검색**
  - 검색 패턴: `마지막 릴리즈 태그`
  - 대상 파일 집합: `docs/`(과거 마일스톤 · 보고서 포함) · `skills/` · `tests/fleet/` · `README.md` · `AGENTS.md` · `site/`
  - 검색 루트는 이 저장소, 대조 항목은 「`rf-133` 갈래를 다시 적은 자리가 『바뀌지 않았다』를 함께 적는가」다.
  - 고친 히트는 이슈 1 · 2다.
  - 뺀 히트의 사유
    - 릴리즈된 마일스톤 · 보고서(M29 · M30 · M31 · M46 · M59 · M70 · M87)는 고치지 않는 기록이다.
    - `site/_build/`는 생성물이다.
    - 커버리지 체크와 debug 보고서 미릴리즈 판정(`skills/debug/SKILL.md` · `skills/status/SKILL.md` debug 규칙 · `docs/conventions.md` "debug 세션" 절)은 debug 보고서의 기준이다.
    - 표지 쓰기 조건 · `pf-verdict` b · 정오표 절은 이슈 5 · 7로 후속 9에 넣었다.
  - 반증 패스는 `docs/` · `skills/` · `tests/` · `README.md` · `AGENTS.md` · `docs/project-context.md`에서 남은 자리를 이슈 3 하나로 보고했다.
- **`git diff --quiet {태그} -- {경로}`의 의미** — 반증 패스가 scratchpad의 시험 레포에서 쟀다.
  - 같다고 나오는 경우(맞다): `core.autocrlf=true`에서 LF 태그와 CRLF 작업 트리, 내용 그대로 시각만 바뀐 파일.
  - 다르다고 나오는 경우(안전 측): 경로를 인덱스에서 지웠을 때 — `release`로 간다.
  - 거짓 「바뀌었다」는 `core.autocrlf=false`에 LF 태그와 CRLF 작업 트리의 조합 하나다. 그 경우도 종전 동작(`release` 권함)으로 떨어진다. 경계로 기록한다.
  - 주석 달린 태그도 벗겨 읽는다.
- **완료 기준 대조** — `docs/milestones/M108.md` `## 완료 기준` 1~8을 impl 보고서 「완료 기준 대조」와 행마다 맞췄다.
  - 기준 5: 고친 판정을 붉히는 되돌림이 셋(drop · anytag · pathonly)이고, 세 환경 결과가 표에 있다.
  - 기준 7: fleet 총계 52가 `cases:` 선언과 같다.
  - 기준 8: `hooks/` 변경 0 · `tests/**/*.ps1` 비-ASCII 0 · `.tide/tracker` `local`. 반증 패스가 따로 확인했다.

**기대는 주장 대조**
- `skills/status/SKILL.md`의 새 갈래는 「위 debug 규칙의 미릴리즈 판정에 『바뀌지 않았다』를 더한 기준」이라고 적는다. 기대는 절차는 debug 규칙의 판정이다. 그 갈래(태그 없음 · 트리에 없음 · 트리에 있음)에 「태그 뒤 다시 쓰였다」를 하나 더했고, 문면이 네 갈래를 모두 든다. 라운드 0에서 성립하지 않던 갈래(다시 쓰인 리뷰 보고서)가 이제 문면 안에 있다.

## 릴리즈 판정

**가능** — 추천 버전: **v2.70.0 (minor)**

계측: in-review 수정 차단 0/권장 0/사소 7 · 반증 시도 수행 성립 4건 · 연속 폴백(fallback-streak) 0 · 부인 기록(precedent-waiver) 0건 · 연속 부인(waiver-streak) 0 · 재작업 라운드(rework) 1

- 완료 기준 1~8을 모두 충족한다. 라운드 0의 차단 1은 닫혔고 반환 목록 셋이 모두 이행됐다.
- 추천 버전은 `status` · `retro` · `release` 스킬의 동작이 바뀌므로 minor다.
- 반증 시도: 수행(서브에이전트) — 성립 4건, 모두 위 사소에 편입했다(3 · 4 · 6 · 7).

## 다음 단계

- `/tide:release v2.70.0`
- 릴리즈 뒤 회고가 다룰 것
  - 새 회고 행 후보 셋 — impl 보고서 후속 1(보완 태스크의 쓰기 항목) · 2(`status`의 「없음」 줄) · 9(리뷰 보고서의 「릴리즈됐다」 정의가 둘로 갈렸다).
  - `rf-137`은 `- retro-rows:`에 있으나 닫지 않았다. `retro-row-claimed` 규칙대로 `미결`로 옮기고, 다음 행동(변환 사이클에서 이력 있는 트래커 연결 상태를 다룬다)을 `next:`에 적는다.
  - `rf-133` · `rf-138` · `rf-130`은 이 사이클이 고쳤다.
- 경계로 남긴 것 — 표지 없이 나간 사이클의 리뷰 보고서를 릴리즈 뒤 손으로 고친 경우, `core.autocrlf=false`의 CRLF 작업 트리. 둘 다 `/tide:release`를 권하는 종전 동작으로 떨어진다.

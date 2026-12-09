# M113 리뷰보고서 (review)

리뷰 라운드 1(2026-12-09)이다. 라운드 0의 판정은 `불가`(차단 1 — 가드 절이 「`tests/multi-repo`가 집행한다」고 적은 `stash` 갈래 일부에 케이스가 없었다)였고, 권장 2 · 사소 3과 함께 impl로 반환했다. 이 보고서는 재작업 1을 대상으로 다시 썼다.

**라운드 0 반환 항목의 처리 대조**

| 반환 항목 | 재작업 1의 처리 | 확인 |
|---|---|---|
| 차단 1 — `create` · 폴백 정규식 · `-u` · `save` · `clear` · `branch` 케이스 없음 | 시나리오 12에 여섯 케이스(45 → 51), 집행 문장은 잰 케이스를 열거하고 `store`는 케이스가 없다고 밝힘 | 두 러너 51/0 · 단독 되돌림 넷(`create` · 정규식 × sh · ps1) 각각 50/1을 impl 보고서 되돌림 표에서 확인했고, 반증이 sh 정규식 되돌림을 사본에서 따로 재현했다 |
| 권장 2 — 안정 계약 · 재서술 자리가 commit/tag/push만 적음 · minor 사유 없음 | 계약 항목(규약 · README)에 stash 확장과 minor 사유, 가드 절 두 자리 · 머리 주석 · 소개 문서 세 자리 고침 | 문면을 읽어 대조했다. 남긴 자리 표에 빠진 둘은 아래 사소 3 |
| 권장 3 — Git Bash 파트 선택 기준 없음 | 보고서 측정 표 밑에 기준 | 읽어 대조했다 |
| 사소 4 — `apply` 사유 불일치 | 「stash 왕복」으로 하나로 맞춤 | 읽어 대조했다 |
| 사소 5 — 사이트 스캔 재실행의 단일 원본 없음 | `pf-site-scan` 정의 · 「릴리즈 빌드 출력 검증」 표 ① 행 | 읽어 대조했다 |
| 사소 6 — 두 사본의 갈림 | 경계 문장 | 두 사본에 직접 먹여 쟀다 — 좁게 적힌 자리는 아래 사소 2 |

## 비판점

### 차단 (0건)

없음.

### 권장 (0건)

없음.

### 사소 (3건 — 모두 리뷰 중 수정)

1. **sh 가드 판정 주석의 verb 목록에 `stash`가 없다** — `hooks/tide-guard.sh`의 「git 쓰기/읽기 판정」 주석이 「verb(commit·tag·push)는 git 서브커맨드 위치에서만 본다」로 남아 있었다. 같은 주석 블록 아래 줄은 stash 판정을 적고, 코드도 stash를 서브커맨드 위치에서 본다. 동작에는 영향이 없다.
2. **두 사본의 갈림 경계를 좁게 적었다** — 규약 가드 절은 「두 사본이 갈리는 입력이 둘 있다」고 적고 JSON `\t`를 stash로만 적었다. 두 사본에 직접 먹여 잰 결과(`jq` 없음), `git` 탭 `commit`도 sh 0 · ps1 2였다(HEAD의 옛 가드도 sh 0). sed 경로는 JSON 이스케이프를 하나도 풀지 않아서 `echo hi` 줄바꿈 `git stash` · `\r\n`로 이은 명령도 sh 0 · ps1 2다(반증 성립 1). 함께 impl 보고서 후속 7은 sh 사본에서만 재현한 채 여러 줄 우회를 적었다. 반증이 두 사본에서 다시 쟀다 — 첫 줄이 git 읽기면 두 사본 모두 통과하고, 첫 줄이 git이 아니거나 `git stash` 자체면 ps1은 막는다.
3. **재서술 조사 표에서 남긴 자리 둘이 빠졌다** — `docs/conventions.md` 327행(「git commit/tag/push는 오직 `release`에서만 일어난다」)과 `AGENTS.md` 19행(「다른 단계에서 commit·tag·push를 시도하면 훅이 exit 2로 막는다」 — 반증 성립 2)이다. 둘 다 문장은 참이라 고칠 문면은 없고, 처분 행만 빠졌다(`scope-exhaustive`).

## 수정 내용

- **이슈 1**: `hooks/tide-guard.sh` 주석을 「verb(commit·tag·push·stash)」로 고쳤다(주석 한 줄 · 코드 무변경).
- **이슈 2**: `docs/conventions.md` 가드 절의 경계 문장을 「두 부류」로 고치고, sed 경로가 JSON 이스케이프(`\t` · `\n` · `\r`)를 풀지 않아 생기는 갈림 부류와 두 사본이 모두 통과시키는 꼴(첫 줄이 git 읽기인 여러 줄 · 괄호 서브셸)을 갈라 적었다. 뒤의 것은 impl 보고서 후속 7을 가리킨다. impl 보고서 후속 7도 같은 실측으로 고쳤다.
- **이슈 3**: `docs/reports/M113-impl.md` 「재서술 자리」 표의 남긴 자리 행에 `docs/conventions.md` 327행을 더하고, `AGENTS.md` 19행 행을 새로 두었다(둘 다 「남김 — 참」).

## 검증

**재검증 결과 (re-verify)** — 사소 3건을 고친 뒤 다시 돌렸다(2026-12-09).

| 실행 환경 | 명령 | 결과 |
|---|---|---|
| pwsh 7.7.0 | `pwsh -NoProfile -File tests/discover/run.ps1` (전수) | PASS=1066 FAIL=0 (16:30:13 → 16:32:14) |
| Windows PowerShell 5.1 | `powershell -NoProfile -ExecutionPolicy Bypass -File tests/discover/run.ps1` (전수) | PASS=1066 FAIL=0 (16:32:14 → 16:35:10) |
| Git Bash `bash` | `bash tests/discover/run.sh R < /dev/null` (가드 경계와 같은 파트 — 이번 수정이 바꾼 것은 규약 문면 · 주석 · 보고서다) | PASS=8 FAIL=0 |
| Git Bash `bash` · pwsh 7.7.0 | `tests/multi-repo/run.sh` · `run.ps1` | sh 51/0 · pwsh 51/0 |
| pwsh 7.7.0 | `tests/site-includes/run.ps1` | PASS=57 FAIL=0 |

`dash` · `bash` 전수는 impl 보고서와 같이 CI `posix` 레그가 낸다(`axis-judged-by-ci`) — 릴리즈 단계에서 확인한다.

**두 사본에 직접 먹인 측정** — 일회용 git 레포(phase `impl`)를 `CLAUDE_PROJECT_DIR`과 JSON `cwd`로 가리키고 `sh hooks/tide-guard.sh` · `pwsh -File hooks/tide-guard.ps1`에 같은 JSON을 먹였다(`jq` 없음). `git STASH pop` · `git COMMIT -m x` · `git` 탭 `stash pop` · `git stash` 탭 `pop` · `git` 탭 `commit -m x` · `echo hi` 줄바꿈 `git stash`는 sh 0 · ps1 2, `git stash store abc` · `git stash apply`는 2 · 2였다. `git STASH list`는 git이 「not a git command」로 거절한다(Windows git).

**검증 범위 선언**(`scope-declared`) — 재서술 자리는 다음 범위로 다시 보았다.
- 검색 패턴: `commit/tag/push` · `commit·tag·push` · `` `commit`·`tag`·`push` ``
- 대상 파일 집합: `docs/*.md` · `site/docs/*.md` · `README.md` · `skills/*/SKILL.md` · `hooks/tide-guard.*`, 그리고 반증이 더 본 `AGENTS.md` · `CLAUDE.md`
- 대조 항목: 「가드가 막는 집합을 commit/tag/push로만 적어 stash 확장과 어긋나는가」
- 검색 루트: 저장소
- 대상 밖으로 뺀 것: `docs/milestones` · `docs/reports`(시점 기록이라 고치지 않는다), `CHANGELOG.md`(옛 릴리즈 노트)

**불가 주장 대조**(`infeasible-evidenced`) — 경계 문장의 「앞 부류는 git 자신이 대문자 서브커맨드를 받지 않아 실행되지 않는다」는 위 측정(`git STASH list` 거절)이 근거로 있고, 반증도 `git STASH push` · `git COMMIT`으로 따로 확인했다.

## 릴리즈 판정

**가능** — 추천 버전: **v2.75.0 (minor)**

계측: in-review 수정 차단 0/권장 0/사소 3 · 반증 시도 수행 성립 2건 · 연속 폴백(fallback-streak) 0 · 부인 기록(precedent-waiver) 0건 · 연속 부인(waiver-streak) 0 · 재작업 라운드(rework) 1

- 완료 기준 11개를 impl 보고서 대조표로 확인했다. 라운드 0이 반환한 차단 1은 위 처리 대조대로 닫혔다 — 집행 문장이 열거하는 꼴마다 두 러너의 케이스가 있고, 새 케이스 둘은 단독 되돌림으로 붉는다.
- minor 근거: 가드는 막지 않던 단계를 새로 막지 않고 「상태 파일 부재 시 무차단」도 바꾸지 않는다. 막는 작업(stash 왕복)은 단계 규약이 이미 금지한 git 작업이다. 계약 항목에 이 사유가 적혀 있다.
- 반증 시도: 수행(서브에이전트) — 성립 2건. 둘 다 사소로 위 비판점 2 · 3에 편입했다.

## 다음 단계

- `/tide:release v2.75.0` — 흡수한 외부 이슈 넷(#86 · #74 · #71 · #73)의 닫힘 줄이 릴리즈 커밋 메시지에 든다(트래커 계약 절 `wr-cycle-close`).
- **사용자 판단 대기**: 여러 줄 명령(첫 줄이 git 읽기)과 괄호 서브셸이 두 가드 사본을 모두 지나는 기존 결함(impl 보고서 후속 7). 회고 후속 행이나 외부 이슈로 넘길지는 릴리즈 뒤 회고에서 정한다.
- 참고: `tests/multi-repo/run.ps1`은 작업 트리에서 LF다(재작업 중 `sed -i`가 CRLF를 벗겼다). `core.autocrlf=true`라 커밋되는 blob은 같고 하니스도 초록이다.

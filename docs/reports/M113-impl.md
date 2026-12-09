# M113 완료보고서 (impl)

## 개요

M113의 여섯 태스크를 메인이 순차로 구현했습니다. T01 · T03 · T04가 `skills/release/SKILL.md`와 `docs/conventions*.md`를 함께 고치고, T02 · T03이 `tests/` 러너를 함께 고쳐서 병렬 디스패치를 하지 않았습니다(파일 충돌 안전장치의 겹침 폴백).

이 저장소가 트래커에서 처음 받은 외부 이슈 넷을 고쳤습니다.
- #86: `/tide:release`가 버전 파일 · CHANGELOG · 표지를 고친 뒤, 스테이징 전에 테스트를 한 번 더 돕니다.
- #74: `tide-guard`가 `git stash`의 쓰기 꼴을 막습니다.
- #71: 스킬 문면의 규약 폴백이 「그 파일이나 가리킨 절 · 선언이 없으면」으로 도달 규칙과 같아졌고, 하니스가 옛 꼴을 막습니다.
- #73: 문서 커밋이 선언 밖 변경으로 멈출 때 `docs-commit-paths:`로 허용 경로를 넓히는 길을 함께 알립니다.

섞인 꼴(`local github`)의 스킬 경로와 `status`의 읽기 꼴 멈춤 갈래도 기록했습니다(`rf-154` · `rf-152`).

재작업 라운드 1(2026-12-09)은 리뷰 라운드 0의 판정 `불가`(`docs/reports/M113-review.md`)에서 돌려받은 여섯 항목을 처리했습니다.
- 차단 1은 가드 절이 「`tests/multi-repo`가 집행한다」고 적은 `stash` 갈래 가운데 `create`(읽기)와 폴백 정규식의 `stash`에 케이스가 없던 것입니다. 시나리오 12에 여섯 케이스를 더했고(51), 둘을 따로 지우는 단독 되돌림을 두 사본에서 쟀습니다. 가드 절의 집행 문장은 잰 케이스를 열거하고, 케이스가 없는 `store`를 밝힙니다.
- 권장 2는 안정 계약 · 가드 절 · 가드 머리 주석 · 소개 문서가 `commit/tag/push`만 적던 것입니다. 모두 고쳤고, 계약 문면에 이번 확장을 minor로 내는 사유(이미 금지한 작업을 더 보는 견고화 · 3.0 후보와 갈리는 까닭)를 적었습니다.
- 권장 3(Git Bash 파트 선택 기준)과 사소 셋(stash 차단 사유 · 사이트 스캔 재실행의 단일 원본 · 두 사본의 갈림 경계)도 처리했습니다.
- 반증 패스가 관측한 기존 결함(여러 줄 명령 · 괄호 서브셸이 가드를 지난다)은 고치지 않았습니다 — 사용자 판단 대기이고 후속 7에 적었습니다.

재작업 라운드(rework): 1

## 태스크별 수행 내용

- **M113-T01 `pf-tests`와 편집 뒤 측정(#86)** — 두 가지를 바꿨습니다.
  - 고친 자리: `skills/release/SKILL.md`, `docs/conventions.md`의 `pf-tests` 정의 항목, `docs/commands.md`의 release 절.
  - 무엇을: `pf-tests`가 「마지막 측정을 겸한다」던 문장을 「편집 **전**의 트리를 잰다」로 고쳤습니다. 그리고 3단계 끝에 「편집 뒤 측정」 단락을 두었습니다.
    - 자리는 2 · 3의 편집을 마친 뒤, 4의 스테이징 전입니다. 같은 명령을 같은 축 배당으로 다시 돌고, `measure-after-artifacts`의 마지막 측정은 이 실행입니다.
    - 바뀐 파일이 사이트에 인클루드되면 `pf-site-scan`과 같은 스캔도 다시 돕니다.
    - 붉으면 git 작업 없이 멈추고, 편집한 파일이 작업 트리에 남았다고 목록으로 보고합니다. 되돌리지는 않습니다(기준 2).
  - 프리플라이트로 넣지 않은 까닭: `release-preflights:`의 집합 · 순서 · 처분은 규약이 불변으로 적고(`docs/conventions.md` 2248 · 2260 · 3250행 근처), Part S가 그 차례를 묻습니다. 그래서 이 측정은 프리플라이트가 아니라고 세 자리에 함께 적었습니다.
  - 측정하지 않는 경우와 남긴 것: `pr` 모드의 마무리 · 대기 · 중단은 편집이 없어 돌지 않습니다. 리뷰 재검증과 같은 트리를 다시 도는 비용(#86의 둘째 제안 · 트리 식별자 재사용)은 다루지 않았다고 문면에 적었습니다.
- **M113-T02 가드의 `stash`(#74)** — 기본안(쓰기 꼴 차단)대로 했습니다.
  - 가드 두 사본: `hooks/tide-guard.sh`의 `seg_is_write`와 `hooks/tide-guard.ps1`의 `Test-GitWriteSegment`가 `stash`를 하위 서브커맨드로 가릅니다. `list` · `show` · `create`는 읽기입니다(`create`는 객체만 쓰고 ref를 쓰지 않습니다). 인자가 없거나 옵션으로 시작하거나(push의 생략형) 그 밖이면 쓰기입니다.
  - 함께 바꾼 것: 파싱 폴백 정규식에 `stash`를 더했고, 차단 메시지에 「stash 쓰기」를 넣었습니다.
  - 규약: `docs/conventions.md` "tide-guard hook" 절에 처분과 사유(#73의 우회 사례)를 적었습니다. `restore` · `checkout -- {경로}` · `clean`은 범위 밖이라고 적었습니다. 셋은 작업 트리만 바꿔 Edit/Write와 같은 층이기 때문입니다(기준 4).
  - 하니스: `tests/multi-repo` 시나리오 12에 여덟 케이스를 두었습니다(차단 다섯 · 통과 셋 — 기준 3의 열거 그대로). `cases:`는 37 → 45입니다.
  - 재작업 1: 같은 시나리오에 여섯을 더했습니다 — `git stash create` 통과, `git stash -u` · `save x` · `clear` · `branch b` 차단, 파싱 불가 원시 입력 `git stash` 차단(폴백 정규식). `cases:`는 45 → 51입니다. 막는 사유를 「stash 왕복(넣기 · 꺼내기 · 정리)」으로 하나로 맞췄습니다 — `apply`는 ref를 옮기지 않지만 왕복의 한쪽이라 막고, `restore` · `checkout --` · `clean`은 짝이 없는 단발 조작이라 범위 밖입니다(리뷰 사소 4).
  - 재작업 1: 두 사본이 갈리는 입력 둘(대문자 서브커맨드 · sed 경로의 탭)을 가드 절에 경계로 적었습니다(리뷰 사소 6). 고치지 않은 까닭 — 앞의 것은 git 자신이 대문자 서브커맨드를 받지 않아 실행되지 않고, 뒤의 것은 `jq`가 있는 경로에서는 풀립니다.
- **M113-T03 폴백 문면(#71)** — 일반 치환 스물세 자리와 개별 셋을 고쳤습니다.
  - 일반 치환: 「그 파일이 없으면」을 「그 파일이나 가리킨 절 · 선언이 없으면」으로 바꿨습니다. 스물셋은 `skills/*/SKILL.md` 열 파일의 스물둘과 `docs/conventions.md` 494행(도달 규칙 자신)입니다.
  - 개별 셋은 줄을 넘긴 꼴 둘과 다른 낱말 하나입니다. `skills/retro/SKILL.md` 51–52행과 `skills/fleet-cycle/SKILL.md` 46–47행은 줄을 넘긴 꼴이고, `docs/conventions-tracker.md` 67행은 「이 조각이 없으면」입니다.
  - 하니스: `tests/discover` Part R에 `R6`(새 꼴 positive-control) · `R7`(본 검사 — 옛 꼴 줄 수 0) · `R8`(릴리즈 스킬 사본에 옛 꼴 한 줄을 심은 통제)을 더했습니다.
    - 대상 집합: `skills/*/SKILL.md` · `skills/*/template.md` · `docs/*.md` · `site/docs/*.md` · `README.md`입니다.
    - ps1 사본은 두 구절을 코드포인트로 적었습니다.
    - `cases:`는 1063 → 1066입니다(Part R 5 → 8).
  - 조사 범위 — 패턴 `그 파일이 없으면`(고정 문자열), 대상 위 집합, 루트 저장소, 대조 항목 「옛 꼴 폴백 문장인가」입니다. 고친 뒤 히트는 0입니다.
    - 그 밖의 「파일이 없으면」 꼴 일곱 줄은 폴백 문장이 아니어서 남겼습니다. 그 줄들은 연결 설정 · `.tide/phase` · 상태 파일 · `autonomy`의 부재 의미를 말합니다: `skills/cycle/SKILL.md:12` · `skills/release/SKILL.md:220` · `docs/commands.md:203` · `docs/conventions-release.md:288` · `docs/conventions.md:220` · `:361` · `:408`.
    - 남긴 자리가 하나 더 있습니다. `docs/project-context.md:107`의 「상태 파일이 없으면 차단하지 않음」은 가드 개념 블록의 다른 뜻입니다.
- **M113-T04 문서 커밋 중단 안내(#73)** — 고친 자리는 `skills/release/SKILL.md` 문서 커밋 경로 4단계와 `docs/conventions-release.md`의 `dc-changes-declared` 정의입니다.
  - 어겨서 멈출 때 한 줄을 함께 냅니다. 대상 레포가 자기 규약에 `docs-commit-paths:`(와 `docs-commit-parts:`)를 선언하면 허용 경로를 넓힐 수 있고, 설치본의 선언은 그 선언이 없을 때만 쓴다는 내용입니다.
  - 스킬에는 「선언 밖 경로를 빼려고 git으로 트리를 조작하라고 권하지 않는다」를 적었습니다.
  - 규약에는 부분 스테이징 갈래를 세우지 않는 사유를 적었습니다. 그 갈래를 세우면 「작업 트리 = 커밋되는 트리」가 깨져 프리플라이트가 잰 트리와 커밋 트리가 갈립니다(기준 6).
- **M113-T05 실측 기록(`rf-154` · `rf-152`)** — `docs/reports/M113-recordings/`(README와 기록 열하나)를 두고 `tracker-record-dirs:`에 더했습니다. `docs/conventions-tracker.md`의 「유입만 연결」 끝에 「M113 실측이 정한 것」 문단도 더했습니다.
  - 섞인 꼴(`rf-154`)은 스킬을 돌린 것입니다. 사용자가 부른 `/tide:milestone` 실행의 차례를 세션 기록에서 옮겼고, 이슈 여덟의 현재 상태를 `gh issue view` 원 응답으로 보관했습니다.
  - **발견**: 그 실행은 계획 쪽 판별 알림(`tl-forced` — 「로컬 문서 모드(설정으로 고정)」)을 그대로 내지 않고 보고에서 풀어 썼습니다. 후속 1입니다.
  - `status`(`rf-152`)는 설치본 2.74.0 문면을 손으로 따른 재현입니다(`rf-144`와 같은 꼴).
    - 연결 시험 레포를 `origin`으로 둔 빈 사본에서 돌았고, 판별은 `github`로 닿았습니다.
    - `rd-cycle-latest`가 #14(M111)를 골랐습니다. 본문에 `## 목표` · `## 완료 기준` · `## 메타데이터`가 없어 읽기 꼴 멈춤 갈래로 갔습니다.
    - 출력 차례는 상태 표 → 열린 줄기 → 고칠 자리 → 「다음: 계획을 바로잡은 뒤 /tide:status」입니다. 열린 줄기 줄의 「속한 마일스톤 마지막 항목」은 이 재현에서 읽지 않았습니다(sub_issues 미조회 — 기록에 적었습니다).
- **M113-T06 재서술 자리와 마지막 측정** — 아래 「재서술 자리」 표와 「테스트 결과」입니다.

**재서술 자리**(기준 11) — 범위는 이렇습니다.
- 패턴은 `pf-tests` · `마지막 측정` · `stash` · `그 파일이 없으면` · `docs-commit-paths` · `commit·태그 생성/삭제·push`이고, 재작업 1에서 `commit/tag/push` · `` `commit`·`tag`·`push` `` · `commit·tag·push`를 더했습니다(라운드 0이 이 표기를 보지 못했습니다 — 리뷰 권장 2). 재작업 1은 `hooks/tide-guard.*`도 대상에 넣었습니다.
- 대상은 `skills/*/SKILL.md` · `docs/*.md`(`docs/milestones` · `docs/reports` 제외 — 시점 기록) · `site/docs/*.md` · `README.md`이고, 루트는 저장소입니다.
- 대조 항목은 「바뀐 규칙을 다시 적는가」입니다.

| 자리 | 처분 |
|---|---|
| `skills/release/SKILL.md` `pf-tests` 단계 · 3단계 끝 · 문서 커밋 4단계 | 고침(T01 · T04) |
| `skills/release/SKILL.md` PR CI 확인 문장의 `pf-tests`(CI에 넘긴 축) | 남김 — 배당 규칙의 재서술이고 이번에 바뀌지 않았다 |
| `skills/impl/SKILL.md` 101행 「마지막 측정」 | 남김 — impl 보고서의 측정 규율이고 release와 무관하다 |
| `docs/conventions.md` `pf-tests` 정의 · 가드 절 · 도달 규칙 494행 | 고침(T01 · T02 · T03) |
| `docs/conventions.md` 1203행 `pf-tests`(CI 레그 판정) | 남김 — 같은 사유(배당) |
| `docs/conventions-release.md` 131행 `pf-tests` | 남김 — 같은 사유 |
| `docs/conventions-release.md` `dc-changes-declared` 정의 | 고침(T04) |
| `docs/commands.md` release 절 프리플라이트 문장 | 고침(T01 — 편집 뒤 측정 한 줄) |
| `docs/commands.md` 162행 `docs-commit-paths:` | 남김 — 허용 경로를 선언이 정한다는 문장이고 거짓이 되지 않았다 |
| `docs/project-context.md` 개념 블록 tide-guard(103 · 107행) | 고침(T02) |
| `docs/project-context.md` 101행 `docs-commit-paths:` · 296행 이월 원장(M28) | 남김 — 101행은 경로 소개이고 296행은 시점 기록이다 |
| `site/docs/getting-started.md` 57행 · `README.md` 40행 「테스트 통과」 | 남김 — 소개 문서의 프리플라이트 요약이고 「마지막 측정」을 주장하지 않는다 |
| `CHANGELOG.md` 1146행 `commit·태그 생성/삭제·push` | 남김 — 옛 릴리즈 노트(시점 기록) |
| `tests/discover/README.md` · `tests/multi-repo/README.md` | 고침(케이스 · `cases:`) |
| `docs/conventions.md` 안정 계약 절 「`.tide/phase`·tide-guard 계약」 · `README.md` 같은 항목 | 고침(재작업 1 — stash 쓰기 차단과 minor 사유) |
| `docs/conventions.md` 가드 절 서브커맨드 위치 판정 · 범위 항목 | 고침(재작업 1) |
| `hooks/tide-guard.sh` · `.ps1` 머리 주석 | 고침(재작업 1) |
| `README.md` 원칙 절(「git commit/tag/push 명령을 차단합니다」) · `site/docs/concepts.md` · `site/docs/index.md`의 가드 문장 | 고침(재작업 1) |
| `docs/conventions.md` 327행 · `README.md` 34행 · `site/docs/concepts.md` 9행 · `site/docs/index.md` 30행 · `docs/project-context.md` 100행 · `skills/cycle/SKILL.md` 106행의 「commit/tag/push는 release에서만」 | 남김 — 부수효과 분리 규칙의 문장이고 가드의 차단 집합을 적지 않는다 |
| `docs/commands.md` · 스킬들의 「금지: git commit·tag·push」 | 남김 — 단계의 금지 목록이고 가드의 차단 집합이 아니다 |
| `docs/conventions.md`의 오케스트레이션 · fleet 문장(535 · 563 · 569 · 736 · 785 · 791 · 2469 · 2470행 근처) · `docs/orchestration.md` · `skills/fleet-*` | 남김 — cross-repo 자동화 금지와 git-verb 가드레일(통합 훅 명령의 토큰 점검)이고 가드의 차단 집합이 아니다. 535행은 「commit/tag/push는 계속 차단된다」로 참이다 |
| `docs/conventions-release.md` 175행 「commit/tag/push가 일어났는지」 | 남김 — 게시 실패 보고의 문장 |
| `AGENTS.md` 19행 「다른 단계에서 commit·tag·push를 시도하면 훅이 exit 2로 막는다」 | 남김 — 참이다(막는 집합의 일부를 말한다 · 리뷰 라운드 1에서 더함) |
| `CLAUDE.md` 18행 「다른 단계의 commit·tag·push는 훅이 exit 2로 막는다」 | 남김 — 참이고(막는 집합의 일부를 말한다), 사용자의 지시 파일이라 이 사이클이 고치지 않는다 |

## 완료 기준 대조

| 기준 | 판정 | 근거 |
|---|---|---|
| 1 | 충족 | `skills/release/SKILL.md`의 `pf-tests` 문장은 「편집 전의 트리를 잰다」입니다. 3단계 끝 「편집 뒤 측정」은 2 · 3의 편집 뒤, 4의 스테이징 전에 같은 명령을 돌고, `measure-after-artifacts`의 마지막 측정이 그 실행이라고 적습니다. `docs/conventions.md`의 `pf-tests` 정의와 `docs/commands.md`가 같은 차례를 적습니다. Part S는 프리플라이트 창 · 이름 차례를 묻는데, 새 단락은 창 끝(「프리플라이트 통과 후」) 뒤라 그 판정에 들지 않습니다. 마지막 측정의 Part S는 초록입니다(아래 표) |
| 2 | 충족 | 같은 단락: 「붉으면 git 작업 없이 멈추고, 편집한 파일이 작업 트리에 남았음을 목록으로 보고한다(되돌리지 않는다)」 |
| 3 | 충족 | `tests/multi-repo` 시나리오 12의 여덟 케이스(차단: `git stash` · `git stash push -m x` · `git stash pop` · `git stash drop` · `git -C . stash apply` / 통과: `git stash list` · `git stash show` · `git log --grep=stash`, phase `impl`)와 재작업 1이 더한 여섯(`create` 통과 · `-u` · `save` · `clear` · `branch` · 원시 입력 폴백 차단)이 두 러너에서 51/0입니다(아래 표). phase 값마다의 판정은 생명주기 상태표에 있습니다(idle · impl · review · debug는 차단, release · 상태 파일 없음은 통과 — sh와 Windows PowerShell 5.1이 같음) |
| 4 | 충족 | `docs/conventions.md` "tide-guard hook" 절 — 동작 줄, 메시지, stash 읽기/쓰기 문단(사유: M113 · #74 · #73의 우회), 범위 항목(`restore` · `checkout -- <경로>` · `clean`은 되돌릴 짝이 없는 단발 작업 트리 조작이라 Edit/Write와 같은 층이고 넣지 않는다 · `stash apply`는 왕복의 한쪽이라 막는다 — 재작업 1에서 사유를 하나로 맞춤). 안정 계약 절에 확장의 minor 사유도 있습니다(재작업 1) |
| 5 | 충족 | 대상 집합(`skills/*/SKILL.md` · `skills/*/template.md` · `docs/*.md` · `site/docs/*.md` · `README.md`)에서 옛 꼴 「그 파일이 없으면」이 0줄이고 `R7`이 초록입니다. `R8`(사본에 심은 한 줄)이 1을 냅니다. 되돌림 `r7-old-plant`가 실물에 심었을 때 `R7`만 붉힙니다. 고치지 않은 자리는 없습니다. 같은 패턴 밖의 「파일이 없으면」 일곱 줄 · 한 줄은 T03에 목록과 사유가 있고(폴백 문장이 아니다), 줄을 넘긴 꼴은 하니스가 보지 못한다고 README Part R이 적습니다 |
| 6 | 충족 | `skills/release/SKILL.md` 문서 커밋 4단계와 `docs/conventions-release.md`의 `dc-changes-declared` 정의에 「대상 레포가 `docs-commit-paths:`(와 `docs-commit-parts:`)를 선언하면 넓힐 수 있다」가 있습니다. 같은 정의에 부분 스테이징 갈래를 세우지 않는 사유가 있습니다 |
| 7 | 충족 | `docs/reports/M113-recordings/`의 README와 기록 열하나입니다. README는 섞인 꼴이 스킬 실행이고 `status`가 문면을 손으로 따른 재현이라고 적습니다. 스캔 다섯 항목(토큰 값 · 키 이름 · 노드 ID · 계정 이름 · 여섯 자리 이상 숫자열)은 정제본에서 모두 0이고, 항목마다 합성 양성 통제가 1입니다. 정제 전 값: 노드 ID 13 · 계정 8 · 숫자 4 |
| 8 | 충족 | `t05-status.txt` — 연결된 사본에서 판별 → `rd-cycle-latest` → `rd-cycle-doc` → 읽기 꼴 판정 → 다른 항목 순서로 명령과 출력을 적고, 끝에 출력 형식 표에서 끌어낸 줄 차례를 적었습니다. 시험 레포에 닿았습니다. 커맨드를 시험 레포 세션에서 부른 것이 아니라 문면을 손으로 따른 재현입니다(README에 적음) |
| 9 | 충족 | `docs/milestones/M113.md` 끝 `## 흡수한 이슈`가 #86 · #74 · #71 · #73을 듭니다. `t05-absorb-*.json`은 네 이슈의 흡수 댓글 하나씩을 싣고, `t05-defer-*.json`은 보류 넷의 `tide:backlog` 라벨을 싣습니다(2026-12-09 `gh issue view` 읽기) |
| 10 | 충족 | 아래 「마지막 측정」 — `tests/discover` pwsh 7 · Windows PowerShell 5.1 전수 1066/0, Git Bash 파트 넷(R · S · F · X — 고른 기준은 아래 표 밑), `tests/multi-repo` 두 러너 51/0, `tests/site-includes`입니다. `dash` · `bash` 전수는 `axis-judged-by-ci`로 CI `posix` 레그에 넘겼고 릴리즈 단계에서 확인합니다 |
| 11 | 충족 | 위 「재서술 자리」 표 — 범위(패턴 아홉 · 대상 · 루트 · 대조 항목)와 자리마다의 처분 · 남긴 사유. 재작업 1이 라운드 0의 패턴 빈자리(`commit/tag/push` 표기)를 메웠습니다 |

## 변경 파일 요약

| 구분 | 파일 |
|---|---|
| 추가 | `docs/reports/M113-impl.md` · `docs/reports/M113-recordings/README.md` · `docs/reports/M113-recordings/t05-milestone-run.txt` · `docs/reports/M113-recordings/t05-status.txt` · `docs/reports/M113-recordings/t05-absorb-86.json` · `docs/reports/M113-recordings/t05-absorb-74.json` · `docs/reports/M113-recordings/t05-absorb-71.json` · `docs/reports/M113-recordings/t05-absorb-73.json` · `docs/reports/M113-recordings/t05-defer-94.json` · `docs/reports/M113-recordings/t05-defer-87.json` · `docs/reports/M113-recordings/t05-defer-75.json` · `docs/reports/M113-recordings/t05-defer-92.json` · `docs/reports/M113-recordings/t05-label-backlog.json` |
| 수정 | `hooks/tide-guard.sh` · `hooks/tide-guard.ps1` · `skills/release/SKILL.md` · `skills/convert/SKILL.md` · `skills/cycle/SKILL.md` · `skills/fleet/SKILL.md` · `skills/fleet-cycle/SKILL.md` · `skills/impl/SKILL.md` · `skills/milestone/SKILL.md` · `skills/retro/SKILL.md` · `skills/review/SKILL.md` · `skills/status/SKILL.md` · `docs/conventions.md` · `docs/conventions-release.md` · `docs/conventions-tracker.md` · `docs/commands.md` · `docs/project-context.md` · `README.md` · `site/docs/concepts.md` · `site/docs/index.md` · `tests/discover/run.sh` · `tests/discover/run.ps1` · `tests/discover/README.md` · `tests/multi-repo/run.sh` · `tests/multi-repo/run.ps1` · `tests/multi-repo/README.md` |
| 삭제 | 없음 |

`docs/milestones/M113.md`와 `docs/epics/E2.md`의 M113 줄은 직전 `/tide:milestone`의 미커밋 산출물이라 git 기준으로는 이 단계의 변경처럼 보입니다.

## 테스트 결과

| 축 | 값의 출처 | 값 |
|---|---|---|
| 로컬에서 잰 값 | `axis-valued-locally` (pwsh 7.7.0 · Windows PowerShell 5.1 · Git Bash `bash`) | 아래 「마지막 측정」 |
| 판정을 CI에 넘긴 축 | `axis-judged-by-ci` (`sh` 축 전수 — `dash` · `bash`) | 릴리즈 단계에서 PR CI `posix` 레그로 확인 |

**마지막 측정**(이 보고서를 쓴 뒤의 작업 트리, 2026-12-09):

| 실행 환경 | 명령 | 결과 |
|---|---|---|
| pwsh 7.7.0 | `pwsh -NoProfile -File tests/discover/run.ps1` (전수) | PASS=1066 FAIL=0 (14:20:18 → 14:22:21) |
| Windows PowerShell 5.1 | `powershell -NoProfile -ExecutionPolicy Bypass -File tests/discover/run.ps1` (전수) | PASS=1066 FAIL=0 (14:22:26 → 14:25:16) |
| Git Bash `bash` | `bash tests/discover/run.sh {R · S · F · X} < /dev/null` (파트 넷 — 아래 기준) | R 8/0 · S 73/0 · X 54/0 (14:25:21 → 14:27:46) · F 185/0 (14:27:49 → 14:35:14) |
| Git Bash `bash` · pwsh 7.7.0 | `tests/multi-repo/run.sh` · `run.ps1` | sh 51/0 · pwsh 51/0 |
| pwsh 7.7.0 | `tests/site-includes/run.ps1` | PASS=57 FAIL=0 |

**Git Bash 파트 넷을 고른 기준**(재작업 1 · 리뷰 권장 3) — 이 사이클이 케이스나 판정 코드를 바꾼 파트(R)와, 이 사이클이 만든 산출물을 직접 입력으로 읽는 파트입니다: S(release 스킬의 프리플라이트 창 · 문서 커밋 선언), F(하니스 README의 `cases:` 선언 · 기록 디렉터리 README), X(트래커 조각 · 기록 디렉터리 선언). 고친 스킬 · 규약은 C · D · E · G · N · O · P · W 등 다른 파트도 읽습니다. 그 파트들의 `bash` 값은 이 표에 없고 CI `posix` 레그의 전수가 냅니다 — 로컬에서 그 입력을 잰 값은 pwsh 7 · Windows PowerShell 5.1 전수입니다.
라운드 0의 마지막 측정(2026-12-09): pwsh 7 · Windows PowerShell 5.1 전수 1066/0, Git Bash R 8/0 · S 73/0 · F 185/0 · X 54/0, multi-repo 45/0 두 러너, site-includes 57/0.

실제 실행 확인(`measure-not-cached`) — 하니스는 캐시가 없는 스크립트입니다. 매 실행의 결과 줄 총계와 시작 · 끝 시각을 보고, 그 실행이 이 트리에서 돈 것을 확인했습니다.

**구현 중 발견 · 수정한 것**
- **치환 스크립트의 경로 구분자** — 첫 치환 실행에서 Windows `glob`가 `skills\retro\SKILL.md`꼴을 내서 개별 치환 셋의 경로 비교가 빗나갔습니다(일반 치환은 됐습니다). 경로를 `/`로 정규화해 다시 돌렸고, 개별 셋은 단언(정확히 한 번)과 함께 들어갔습니다.
- **보고서 전 전수에서 붉은 셋** — 보고서 전 pwsh 전수가 1063/3이었습니다. `F1` · `F22`는 `cases:` 선언이 Part R의 새 케이스를 아직 세지 않은 것이고, 선언을 1066 · Part R 8로 고쳤습니다. `U6`은 이 보고서가 없던 것입니다(진행 신호).

**생명주기 상태표**(`lifecycle-state-table`) — 새로 선 판정은 `R6` · `R7` · `R8`과 가드의 `stash` 판정입니다.

`R6`~`R8`이 읽는 입력은 스킬 본문 · 템플릿 · `docs/*.md` · `site/docs/*.md` · `README.md`입니다. 전이 가운데 이 입력을 바꾸는 것은 `tr-retro`(이월 원장 처분 행 한 줄이 `docs/project-context.md`에 들 수 있다)와 `tr-downstream`뿐입니다. 마일스톤 문서 · 보고서 · `CHANGELOG.md` · 버전 파일은 대상 집합 밖입니다(`docs/*.md`는 한 단계 깊이). 회고의 처분 행은 폴백 문장을 쓰지 않으므로 기대가 바뀌지 않습니다.

가드는 `.tide/phase` 값과 명령을 입력으로 읽습니다. 그래서 가드 쪽 행은 phase 값마다 사본 레포(`git init`만 한 빈 레포)에서 sh와 Windows PowerShell 5.1 사본을 함께 돌렸습니다.

| 상태 | 사본에서 만든 방법 | 기대 | 실제 |
|---|---|---|---|
| ⑴ 사이클 중 — `tr-draft` `tr-impl` | 작업 트리 그대로 | `R6`~`R8` 초록 | 아래 마지막 측정의 Part R 초록 |
| ⑵ 리뷰 뒤 릴리즈 전 — ⑴ + `tr-review` | 해당 없음(입력 항등 — 리뷰 보고서는 대상 집합 밖) | 초록 | ⑴의 값 |
| ⑶ 릴리즈 커밋 — ⑵ + `tr-release-commit` | 해당 없음(입력 항등 — 버전 파일 · CHANGELOG · 표지는 대상 집합 밖) | 초록 | ⑴의 값 |
| ⑷ 태그 뒤 후처리 전 — ⑶ + `tr-tag` | 해당 없음(트리가 ⑶과 같다) | 초록 | ⑴의 값 |
| ⑸ 태그 뒤 후처리 후 — ⑷ + `tr-retro` | 해당 없음(회고 문서는 대상 밖이고, 원장 처분 행은 폴백 문장을 쓰지 않는다 — 회고 스킬의 원장 쓰기는 사유 한 줄이다) | 초록 | ⑴의 값 |
| ⑹ ⑵에서 다음 마일스톤 초안 — ⑵ + `tr-draft` | 해당 없음(마일스톤 문서 · 에픽은 `docs/*.md`가 아니다) | 초록 | ⑴의 값 |
| ⑺ ⑶에서 다음 마일스톤 초안 | 해당 없음(같은 사유) | 초록 | ⑴의 값 |
| ⑻ ⑷에서 다음 마일스톤 초안 | 해당 없음(같은 사유) | 초록 | ⑴의 값 |
| ⑼ debug 릴리즈 커밋 | 해당 없음(debug 보고서는 대상 밖) | 초록 | ⑴의 값 |
| ⑽ 후처리를 건너뛴 뒤 debug 릴리즈 커밋 | 해당 없음(같은 사유) | 초록 | ⑴의 값 |
| ⑾ 강행 릴리즈 커밋 | 해당 없음(입력 항등) | 초록 | ⑴의 값 |
| ⑿ 파트 선택 실행 — `tr-part-select` | 같은 트리에서 `run.sh R` · `run.ps1 R`과 전수를 견줌 | 초록 · 같은 8 | 부분 sh 8/0 · ps1 8/0, 전수에서도 Part R 초록 |
| ⒀ ~ ⒄ debug · 강행 · 함께 릴리즈의 조합 | 해당 없음(입력 항등 — 바뀌는 입력이 모두 대상 집합 밖) | 초록 | ⑴의 값 |
| ⒅ 대상 레포에서 새 규칙이 처음 도는 릴리즈 — `tr-downstream` | 문면 — 대상 레포에는 `tests/discover`가 없어 `R6`~`R8`이 돌지 않습니다. 새 문면은 대상 레포에서 「파일이 있어도 가리킨 절 · 선언이 없으면 설치본」으로 읽히고, 그것이 #71이 바란 값입니다. 가드는 대상 레포에서도 같은 사본이 돕니다(아래 가드 행) | — | 문면 확인 |
| ⒆ 진행 중인 사이클에 debug 세션이 열린 채 | 해당 없음(입력 항등) | 초록 | ⑴의 값 |
| ⒇ 리뷰 판정 `불가`인 채 재작업 전 | 해당 없음(입력 항등) | 초록 | ⑴의 값 |
| `st-fail-then-draft` | 해당 없음(입력 항등) | 초록 | ⑴의 값 |
| 가드 — phase `idle` · `impl` · `review` · `debug`(사이클 중 · 리뷰 · 디버그 · 그 사이) | 사본 레포에 그 값을 쓰고 `git stash` · `git stash pop` · `git stash list`를 넣음 | 차단 2 · 차단 2 · 통과 0 | 네 값 모두 sh 2 · 2 · 0, Windows PowerShell 5.1 2 · 2 · 0 |
| 가드 — phase `release`(`tr-release-commit` · `tr-pr-create` · 문서 커밋) | 같음 | 통과 0 · 0 · 0 | sh 0 · 0 · 0, Windows PowerShell 5.1 0 · 0 · 0 |
| 가드 — 상태 파일 없음(tide를 쓰지 않는 레포 · 대상 레포 첫 실행) | `.tide/phase`를 지움 | 통과 0 · 0 · 0 | sh 0 · 0 · 0, Windows PowerShell 5.1 0 · 0 · 0 |

## 되돌림 실측

각 행은 깨끗한 기준선(위 작업 트리 — multi-repo 45/0 · Part R 8/0)에서 시작했고, 행마다 백업(경로 키)으로 복원한 뒤 바이트 대조(`cmp` · 해시)로 확인했습니다.

<!-- reversal-table:start -->
<!-- reversal-table-main: R7 -->

| 행 이름 | 깬 것 | 축 | 붉은 케이스 | 결과 |
|---|---|---|---|---|
| r7-old-plant | `skills/review/SKILL.md`의 새 꼴 한 자리를 옛 꼴 「그 파일이 없으면」으로 되돌림 | broken | R7 | sh Part R 7/1 · ps1 Part R 7/1 |
| mr-stash-off-sh | `hooks/tide-guard.sh`의 `stash)` 갈래와 폴백 정규식의 `stash`를 지움(종전 가드) | broken | multi-repo:stash-noargs;multi-repo:stash-push;multi-repo:stash-pop;multi-repo:stash-drop;multi-repo:stash-C-apply | sh multi-repo 40/5 |
| mr-stash-off-ps1 | `hooks/tide-guard.ps1`의 `stash` 블록과 폴백 정규식의 `stash`를 지움 | broken | multi-repo:stash-noargs;multi-repo:stash-push;multi-repo:stash-pop;multi-repo:stash-drop;multi-repo:stash-C-apply | pwsh multi-repo 40/5 |
| mr-create-off-sh | `hooks/tide-guard.sh`의 읽기 목록에서 `create`만 지움(재작업 1) | broken | multi-repo:stash-create | sh multi-repo 50/1 |
| mr-create-off-ps1 | `hooks/tide-guard.ps1`의 읽기 비교에서 `create`만 지움(재작업 1) | broken | multi-repo:stash-create | pwsh multi-repo 50/1 |
| mr-regex-off-sh | `hooks/tide-guard.sh` 폴백 정규식의 `stash`만 지움(갈래는 그대로 · 재작업 1) | broken | multi-repo:raw-stash | sh multi-repo 50/1 |
| mr-regex-off-ps1 | `hooks/tide-guard.ps1` 폴백 정규식의 `stash`만 지움(재작업 1) | broken | multi-repo:raw-stash | pwsh multi-repo 50/1 |
| mr-stash-all-write | `hooks/tide-guard.sh`에서 `list` · `show` · `create`를 읽기로 보는 줄을 지움(모든 stash를 쓰기로 보는 그럴듯한 과잉 구현) | adversarial | multi-repo:stash-list;multi-repo:stash-show | sh multi-repo 43/2 |

<!-- reversal-table:end -->

- **`R6` · `R8`은 목록 줄에 없습니다** — 통제입니다. `R7`만 본 검사이고 단독 행 `r7-old-plant`가 있습니다.
- **multi-repo 행의 케이스 이름은 `tests/multi-repo`의 케이스를 가리키는 짧은 이름입니다** — 그 하니스의 케이스는 ID가 없는 설명 줄이라 위 이름은 시나리오 12의 차례대로 붙인 것입니다(`stash-noargs` = 「git stash 차단 (인자 없음=push)」 · … · `stash-show` = 「git stash show 통과」 · 재작업 1의 `stash-create` = 「git stash create 통과」 · `raw-stash` = 「원시 입력(파싱 불가) git stash 차단」).
- **`adversarial` 행은 하나입니다** — 가드의 그럴듯한 오구현은 「쓰기를 덜 막는 것」(종전 가드 = broken 행)과 「읽기까지 막는 것」 둘이고, 후자를 골랐습니다. `R7` 쪽의 그럴듯한 오구현(옛 꼴을 다른 낱말로 다시 쓰기)은 이 검사가 보지 않는다고 README Part R이 적는 경계라 행으로 세우지 않았습니다.
- **ps1 쪽 `mr-stash-all-write`는 재지 않았습니다** — sh 행이 같은 교란의 판정 구조(시나리오 12의 통과 두 케이스)를 보였고, 두 사본의 판정 같음은 생명주기 표의 phase 행(sh · 5.1 같음)과 기준선 45/0이 보입니다.

## 미해결·후속 메모

1. **판별 알림을 문구 그대로 내지 않았다(`rf-154`의 발견)** — 섞인 꼴의 `/tide:milestone` 실행이 `tl-forced` 문구 「로컬 문서 모드(설정으로 고정)」를 내지 않고 보고에서 풀어 썼습니다. 조각은 「알림 문구를 그대로 내는가」를 기계가 묻지 않는 것으로 적고, 이번 실측이 그 빈자리가 실제로 난 것을 보였습니다. 스킬 문면(「그 절이 정한 알림 한 줄을 낸다」)을 출력 형식처럼 자리 · 차례로 고정할지는 다음 사이클 후보입니다. 같은 부류는 `rf-140`(status의 「없음」 줄 — 출력 형식 표로 닫음)입니다.
2. **후보 빼기는 아직 공허하다** — 이번 선별은 뺄 것이 없었습니다. 흡수 넷이 미릴리즈 문서의 구획에 든 지금 `/tide:milestone`을 부르면 처음으로 빼는 단계가 실제로 돕니다. M113 릴리즈 전에 그 실행이 있으면 기록할 자리입니다.
3. **닫힘 줄과 실제 닫힘** — 이 사이클의 릴리즈가 처음 잽니다. M113 「흡수한 이슈」의 번호마다 `Closes #86` · `Closes #74` · `Closes #71` · `Closes #73`을 커밋 본문 끝(트레일러 앞)과 `pr` 모드의 PR 본문에 넣고, 결과는 회고가 받습니다.
4. **편집 뒤 측정의 비용** — tide 저장소에서는 `pf-tests`와 편집 뒤 측정이 같은 전수를 두 번 돕니다. #86의 둘째 제안(리뷰 재검증과 같은 트리면 값을 재사용 · 트리 식별자)은 이번 범위 밖으로 남겼습니다. 다음 릴리즈가 두 측정의 시간을 재면 그 값이 후보의 근거가 됩니다.
5. **`status` 재현의 한계(`rf-152`)** — 슬래시 커맨드를 시험 레포의 세션에서 부른 것이 아니라 문면을 손으로 따랐습니다. 열린 줄기 줄의 「속한 마일스톤 마지막 항목」도 읽지 않았습니다. 시험 레포 #14는 여전히 읽기 꼴이 아니라서, 다른 갈래(정상 사이클)를 재려면 정리가 먼저입니다.
6. **줄을 넘긴 옛 꼴은 하니스가 보지 못한다** — 이번에 손으로 고친 두 자리(`retro` · `fleet-cycle`)와 같은 꼴이 다시 생기면 `R7`은 초록입니다(README Part R의 경계).
7. **여러 줄 명령과 괄호 서브셸이 가드를 지난다(리뷰 라운드 0의 관측 · 기존 결함)** — `git status` 줄바꿈 `git stash`, `git add -A` 줄바꿈 `git commit -m x`, `(git commit -m y)`가 phase `impl`에서 두 사본 모두 통과합니다(`jq` 없음 — 리뷰 라운드 1의 반증이 두 사본에서 다시 쟀습니다). 첫 줄이 git이 아니거나 `git stash` 자체면 ps1은 막고 sh만 통과시킵니다. sh sed 경로가 JSON의 `\n`을 풀지 않고, ps1이 `[&|;]`로만 세그먼트를 가르며, `(git`이 git 토큰 꼴에 맞지 않기 때문입니다. HEAD의 옛 가드도 같습니다. Claude Code가 여러 줄 명령을 흔히 보내므로 #74의 목적을 깎는 자리입니다. 이번 재작업은 고치지 않았습니다 — 리뷰가 사용자 판단으로 넘긴 항목이고, 회고 후속 행이나 외부 이슈 후보입니다.

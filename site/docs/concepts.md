# 개념

이 페이지는 tide를 떠받치는 설계 원칙을 정리합니다. 여기서는 "왜 이렇게 동작하는가"를 설명하고,
형식과 규칙의 세부는 [규약](conventions.md)에 있습니다.

## 부수효과 분리

부수효과 분리는 tide의 핵심 원칙입니다. **`impl`·`review`는 절대 git 작업을 하지 않습니다.**
두 단계는 코드와 보고서만 남깁니다. git commit/tag/push는 오직 `release`에서만 일어납니다.
impl/review가 남긴 보고서는 다음 `release` 커밋에 함께 포함됩니다.

이 분리가 있어 구현·리뷰 중에 의도치 않은 커밋이 끼어들지 않습니다. 또한 "무엇이 언제 배포됐는가"가
release 커밋 하나로 모입니다. 해당 원칙은 프롬프트 지시에 더해 아래 tide-guard hook으로 기계적으로 강제됩니다.

## 상태 파일 `.tide/phase`

- 위치는 `.tide/phase`이며, 현재 단계명 한 줄이 들어갑니다
  (`milestone` / `impl` / `review` / `release` / `debug` / `convert` / `idle`).
- phase 기록 커맨드 7종(`milestone`·`impl`·`review`·`release`·`debug`·`cycle`·`convert`)은 자기 단계명을 기록하고,
  최종 보고 직전에 `idle`로 되돌립니다. 기록 시점은 각 커맨드의 절차가 정합니다. 전제조건을 먼저
  검사하는 커맨드는 그 검사를 통과한 뒤에 기록하므로, 검사에서 중단되면 phase가 기록되지 않습니다.
  어느 커맨드가 어느 시점에 쓰는지는 해당 SKILL이 단일 원본입니다.
- 나머지 6종은 이 저장소의 phase를 쓰지 않습니다. `status`·`fleet`은 읽기 전용이고, `retro`는 회고
  문서와(`처분`이 생겼을 때) 이월 원장의 처분 행, 사용자가 승인한 에픽 승격이 있을 때 그 에픽 본문 한 줄만 씁니다. `fleet-verify`는 verification-only이고,
  `kickoff`는 `.gitignore` 항목만 손댑니다. `fleet-cycle`은 자식 저장소의 phase만 씁니다.
- `.gitignore` 대상은 `.tide/phase`와 `.tide/debug-session` 두 파일입니다. `.tide/` 전체가 대상이
  아니므로 `.tide/deps`·`.tide/release-mode`·`.tide/tracker`는 커밋됩니다.

## tide-guard hook

tide-guard hook은 `.tide/phase` 상태를 보고 git 작업을 기계적으로 막는 PreToolUse hook입니다.
동작 방식은 아래와 같습니다.

- 제공 방식: 플러그인이 직접 제공합니다. `hooks/hooks.json`이
  `${CLAUDE_PLUGIN_ROOT}/hooks/tide-guard.sh`를 등록하므로, 플러그인 설치만으로 활성화되고
  프로젝트별 설치 절차는 없습니다.
- 동작: `.tide/phase`가 `release`가 아닌 동안 `git commit` / `git tag` /
  `git push` 패턴의 셸 명령을 차단합니다(exit 2 + 안내 메시지).
- 상태 파일이 없을 때: 아무것도 차단하지 않습니다. 따라서 tide를 쓰지 않는 프로젝트나
  사용자의 수동 git 작업에는 영향을 주지 않습니다.
- fresh clone 창(고지 후 수용): `.tide/phase`는 커밋되지 않습니다. 이 때문에
  **fresh clone·신규 머신·플러그인 설치 직후에는 보호가 0**입니다. 해당 창은 위 phase 기록 커맨드 7종 중
  하나가 실제로 phase를 기록할 때 닫히며, 호출만으로는 닫히지 않습니다. 나머지 6종은 phase를 쓰지 않습니다
  (`kickoff`·`status`가 여기 들어갑니다). 또한 기록 시점이 커맨드마다 다르므로, 전제조건을 먼저 검사하는
  커맨드가 그 검사에서 중단되면 phase가 기록되지 않아 창이 그대로 열려 있습니다.
  추가로 hook 매처가 `Bash|PowerShell`이라 파일 조작 도구 경로도 훅을 타지 않습니다.
  상세와 수용 근거는 `docs/conventions.md`의 "tide-guard hook" 절에 있습니다.
- `idle`에서도 차단됩니다(`git stash`의 쓰기도 함께 막습니다). tide 도입 후에는 Claude를 통한 git commit/tag/push가
  항상 `/tide:release`로만 일어나도록 되어 있습니다. tide 사이클 밖에서 Claude에게 git 작업을
  시키시려면 `.tide/phase` 파일을 삭제해 가드를 해제하시면 됩니다.

!!! note "Windows"
    가드 스크립트 원본은 `hooks/tide-guard.sh` 한 곳입니다. `tide-guard.ps1`은 `sh`를 쓸 수 없는
    환경을 위한 보조 사본입니다. Windows에서는 Git for Windows의 `sh`로 실행됩니다.

## 전제조건 · 프리플라이트

각 단계는 시작 전에 전제조건을 검사합니다. 조건이 충족되지 않으면 작업 없이 안내한 뒤 멈춥니다.

| 커맨드 | 시작 전 검사 | 실패 시 |
|---|---|---|
| `/tide:impl` | 대상 마일스톤 문서 존재 | 구현 없이 `/tide:milestone` 안내 후 중단 |
| `/tide:review` | `docs/reports/M{N}-impl.md` 존재 | 리뷰 없이 `/tide:impl` 안내 후 중단 |
| `/tide:release` | review 판정 "가능" · 테스트 통과 · 사이트 빌드 출력 제외 용어 0건(사이트가 있는 경우) | git 작업 없이 사유 보고 후 중단 |

추가로 `release`의 판정 검사는 사용자가 버전 인자와 함께 강행 의사를 명시한 경우에만 경고 후
통과할 수 있습니다.
워킹트리 확인은 중단 조건이 아닙니다. 이번 사이클과 무관해 보이는 변경이 있으면 목록을 보여드리고 확인을 받은 뒤 진행합니다. `.tide/autonomy`가 `continuous`이면 확인 없이 목록만 보고하고 진행합니다.
커버리지 체크도 중단 조건이 아닙니다. 이번 태그에 실릴 파일 가운데 어떤 보고서도 설명하지 않는 것이 있으면 경고만 드립니다.
프리플라이트의 이름과 순서는 `docs/conventions.md`의 `release-preflights:` 선언이 정합니다.

## 프로젝트 컨텍스트

`/tide:kickoff`는 대상 저장소가 신규인지 진행 중인지 판별합니다(커밋 이력·기존 산출물·소스 규모 기준).
진행 중인 저장소라면 코드베이스를 조사해 `docs/project-context.md`(스택·디렉터리 구조·진입점·도메인 개념)를
만듭니다. 이 문서가 있어 이후 `/tide:milestone`·`/tide:impl`이 매번 재조사하지 않고 기존 구조를 참조합니다.
신규(빈) 프로젝트라면 이 문서는 만들지 않고 골격만 세웁니다.

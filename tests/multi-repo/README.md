# 멀티 레포 라이브 실증 (tests/multi-repo)

repo-root 인식 tide-guard와 멀티 레포 격리(M13)를 재현 가능하게 검증하는 하니스다.
tide에는 자동 테스트 러너가 없으므로(도그푸딩 검증) **자기완결형 러너 스크립트**로 대신한다.

**현재 케이스 수 (cases: 129)** — `run.sh` @ **dash**(우분투 `/bin/sh`) · `run.sh` @ **bash**(Git
Bash) · `run.ps1` @ **Windows PowerShell 5.1** · `run.ps1` @ **pwsh 7** — **네 실행 환경 모두**
같은 수, FAIL 0. `run.ps1`은 아래 "지원 기동 맥락"을 함께 읽는다.

> 이 한 줄이 **케이스 수의 유일한 선언처**다(규약: `docs/conventions.md`의 "문서 자기서술 정합").
> 러너가 종료 직전 `cases` 토큰으로 이 값을 **추출해 자기 실제 실행 수와 대조**하므로, 케이스를
> 더하거나 빼고 이 줄을 안 고치면 **양 셸이 FAIL한다**. 선언을 **못 읽는 경우**(파일 없음·토큰
> 없음)도 FAIL이다 — 못 읽어서 건너뛰고 통과하는 경로는 두지 않는다. 다른 문서·이 파일의 다른
> 줄은 이 수를 옮겨 적지 않는다.

## 무엇을 검증하나

마일스톤 M13의 세 토대 중 **기계적으로 강제되는 핵심(가드의 repo-root 인식·격리·폴백)** 을
실제로 실행해 확인한다. 러너는 임시 상위 폴더 아래 자식 레포 2개(+하위 디렉터리·비-레포
디렉터리)를 만들고, 수정된 가드 스크립트를 **합성 훅 입력 JSON**으로 직접 호출해 exit 코드를
대조한 뒤 정리한다.

> 가드는 stdin으로 JSON을 받는다. `.sh`는 `sh guard < fixture.json`, `.ps1`은
> `Start-Process -RedirectStandardInput`으로 주입하고 실제 종료 코드를 확인한다.
> 자식 레포는 `git init`만 하면 되고 **commit은 불필요**하다(`rev-parse --show-toplevel`는
> 빈 레포에서도 동작).

### 시나리오 (sh·ps1 동일)

| # | 상황 | 기대 exit | 확인하는 것 |
|---|---|---|---|
| 1 | 자식 A `phase=impl` + commit/tag | 2 (차단) | 비-release 차단(기존 계약 유지) |
| 2 | 자식 A `phase=release` + commit | 0 (통과) | release에서만 허용 |
| 3 | A=release인 같은 시점에 B `phase=impl` + commit | 2 (차단) | **레포별 격리** — A의 release가 B를 풀어주지 않음 |
| 4 | cwd=A의 하위 디렉터리 `phase=impl` | 2 (차단) | 하위 dir에서도 **레포 루트** phase로 해석 |
| 5 | A `phase=impl` + `git status` | 0 (통과) | 차단 대상(commit/tag/push) 외 명령 무영향 |
| 6 | cwd 필드 없음 + `CLAUDE_PROJECT_DIR`=A(impl) | 2 (차단) | **폴백** — cwd 못 얻으면 기존 경로 사용 |
| 7 | non-repo cwd + phase 파일 없음 | 0 (통과) | 무차단(안전 측 — 누수 아님) |
| 8 | cwd=A 루트 (impl/release 각각) | 2 / 0 | **단일 레포 회귀** — 현행 동작과 동일 |
| 9 | 선두 UTF-8 BOM 입력 (impl/release 각각) | 2 / 0 | 가드의 **선두 BOM 내성** (판정이 BOM에 좌우되지 않음) |
| 9b | **뭉갠 BOM**(가드가 형태로 아는 어느 것도 아닌 선두 바이트, impl/release 각각) | 2 / 0 | 가드의 **선두 잡음 내성**(M42) — 형태 열거가 통하지 않던 부류 |
| 9c | **파싱 불가 입력**(JSON 아님 · 첫 `{`가 명령 한가운데) + 쓰기 / 읽기 | 2 / 0 | **보수적 폴백이 원본을 본다**(M42 재작업 1) — 정규화가 폴백의 시야를 좁히면 여기서 과소 차단이 난다 |
| 9d | 폴백 루트(CPD)에 **비-release phase가 있는** 구성 + cwd=release 레포 (잡음 없음 / 뭉갠 BOM) | 0 / 0 | **cwd가 폴백을 이긴다** — 멀티 레포 격리 규약의 답이고, 잡음이 그 답을 바꾸지 못한다 |
| 12 | A `phase=impl` + `git stash` 쓰기 꼴(인자 없음 · `push` · `pop` · `drop` · `-C . stash apply` · `-u` · `save` · `clear` · `branch`) / 읽기 꼴(`list` · `show` · `create`) · 옵션 값 속 낱말(`--grep=stash`) · 파싱 불가 원시 입력의 `git stash` | 2 / 0 / 0 / 2 | **stash의 읽기/쓰기 구분**(M113 · #74) — stash 왕복(넣기 · 꺼내기)과 목록 지우기는 쓰기다. 원시 입력 케이스는 폴백 정규식이 `stash`를 보는지 묻는다(M113 재작업 1) |
| 13 | A `phase=impl` + 여러 줄 · 서브셸 · JSON 이스케이프 — 줄바꿈으로 이은 쓰기 셋(첫 줄 `git status` · `git add -A` · `echo hi`), CRLF로 이은 `push`, 탭으로 가른 `commit`, `(git commit …)` · `$(git stash)` · 백틱 치환 · `{ git push; }`, 이스케이프된 따옴표 뒤의 `commit`, 재작업 1의 `x=$(git stash)` · `git log --format=$(git stash)` · `echo "$(git stash)"` · `cat <(git stash)` · `git status\u000agit stash`(ps1은 원시 JSON 픽스처), 재작업 2의 서브커맨드 앞 옵션 값 치환 넷(`-C $(pwd) push` · ``-C `pwd` stash`` · `-c user.name=$(whoami) commit` · 공백 든 `$(git rev-parse …)` 뒤 `commit`) · 꼬리 글자 붙은 `x=$(git stash)y` · 줄 잇기 · `\git push` · 테두리만 남는 토큰 `git -C {} push` · `xargs -I{} git -C {} push` · `git tag {}` · 비ASCII 이스케이프 든 태그 이름 · `-c` 값 뒤 CR 하나 뒤 push · 따옴표 안 닫히지 않은 치환 머리 뒤 commit · 치환 안 변수와 `&&` 뒤 바깥 push, 재작업 5의 단어 안 제어 문자 여섯(CR · `\u000d` · FF · BS · VT · NBSP)을 든 `-c` 값 뒤 commit · `git pu` CR `sh` · 짝수 역슬래시 줄 끝 뒤 commit · 단어 가운데 줄 잇기 `git com\` 줄바꿈 `mit` · CR 하나뿐인 `-c` 값 뒤 push, 재작업 6의 줄 끝 `\`인 주석 줄 · PowerShell 경로 뒤 push · PowerShell 낱말 규칙의 NBSP · VT · FF · U+2028로 가른 push · CR 문장 끝 뒤 push · 백틱 줄 잇기 push, 재작업 7의 git 꼴 토큰 뒤의 쓰기 다섯(따옴표 든 `GIT_DIR` 접두 뒤 push · `env` 같은 꼴 뒤 commit · case 패턴 `(git)` 뒤 push · `X=C:\git` 뒤 push · PowerShell `Test-Path` 경로 뒤 push) · PowerShell `@(git push)` · `[void](git push)` · 다음 줄의 `list`와 갈린 `git stash`(줄바꿈 분리가 문다) · 중괄호 확장 tag 인자 `git tag {-d,v1}` · `git tag {--force,v1}`(테두리를 벗겨야 옵션 꼴이 되는 인자는 위치 인자 — 리뷰 라운드 7 차단 1) · 테두리 머리 붙은 `stash` 하위 명령 `git stash {list}`(v2.75.0처럼 원문 토큰으로 가른다 — 재작업 8) · `git tag -l` 다음 줄의 `git tag v2`(tag 인자 갈래는 세그먼트마다 새로 쌓는다 — 리뷰 라운드 7 차단 2) · 테두리 안 리다이렉트 tag 둘(`git tag {>x} -d v1` · `git tag {2>&1}` — 벗겨야 리다이렉트 꼴인 인자는 위치 인자 · 리뷰 라운드 8 차단 1) · `git -C git push`(옵션 값이 git 꼴이어도 바깥 git의 서브커맨드를 본다 — 리뷰 라운드 8 차단 2의 회귀 닻) · `git.exe push`(재작업 10 — ps1 git 토큰 앞검사의 `.exe` 꼴) · 세그먼트 끝 CR 붙은 `git tag v1 -l` CR `;echo`(재작업 10 — sh 판정 awk 앞에서 CR을 바꿔 두지 않으면 Git Bash gawk가 세그먼트 끝 CR을 지워 `-l`을 목록 옵션으로 읽는다) / 통제: 여러 줄 읽기만 · `(git status)` · `x=$(git status)` · `git -C $(pwd) status` · `git log --format={} -1` · `-c` 값 뒤 CR 하나 뒤 `status` · 단어 안 CR 든 `-c` 값 뒤 `status` · NBSP로 가른 `git status`·`log` · 따옴표 든 `GIT_DIR` 접두 뒤 `status` · `@(git status)` · 두 줄의 tag 읽기(`git tag -l` 줄바꿈 `git tag --contains HEAD` — tag 인자 갈래를 세그먼트마다 한 번 쌓는 판정의 과잉 차단 통제 · 리뷰 라운드 7 차단 2) · `git tag -l {>x}`(테두리 안 리다이렉트를 위치 인자로 보는 판정의 과잉 차단 통제 · 리뷰 라운드 8 차단 1) · `git tag 2>/dev/null`(재작업 10 — ps1 tag 인자 빠른 길이 숫자 머리 리다이렉트를 위치 인자로 보면 붉다) | 2 / 0 | **세그먼트 · 테두리 · 이스케이프**(M114 · `rf-155`) — 줄마다 따로 판정하고, 치환(`$(…)` · `<(…)` · `>(…)` · 백틱 쌍)은 바깥 명령에서 자리표시로 걷어 그 안을 따로 판정하며(리뷰 차단 1 · 라운드 1 차단 1 — 머리를 구분자로 쓰던 판본은 바깥 명령을 잘랐다), 서브셸 · 묶음 테두리를 판정이 읽는 토큰에서만 벗기고 옵션 값은 원문으로 건너뛰며(리뷰 라운드 2 차단 1 — 먼저 벗겨 빈 토큰을 버린 판본은 뒤 인자가 당겨졌다), jq 없는 추출이 jq와 같은 토큰 경계로 이스케이프를 푼다. 토큰 구분자는 공백 · 탭 · 줄바꿈뿐이고 CR은 토큰 글자이며, CR이 있으면 CR을 모두 지운 명령도 읽는다(리뷰 라운드 4 차단 1 · 권장 2 — CR · FF · BS를 공백으로 읽던 판본은 v2.75.0이 막던 쓰기를 지나보냈다). 걷지 않은 원문의 줄과 줄로 가르지 않은 원문도 판정한다(리뷰 라운드 3 차단 2). 한 세그먼트의 git 토큰은 모두 차례로 판정하고, PowerShell 묶음 머리 `@(` · 캐스트 `[형](`도 테두리로 벗긴다(리뷰 라운드 6 차단 1 · 권장 2 — 첫 git만 판정하던 판본은 테두리를 벗겨 git 꼴이 된 명령 아닌 토큰 뒤의 쓰기를 지나보냈다). 닫는 따옴표가 없는 `command` 값(이스케이프 포함)은 jq 없는 추출이 빈 값을 내 원문 폴백 스캔이 막는다(M115 — 풀어 낸 앞 조각을 먼저 내는 판본이 이 케이스에서만 붉었다). sh는 `chk2`로 기본 경로와 폴백을 함께 잰다(아래 비고) |

## 실행

```sh
# POSIX / Git Bash (Windows 기본 실행 경로 — 설치된 가드가 .sh로 동작)
sh tests/multi-repo/run.sh
```

```powershell
# Windows PowerShell (.ps1 보조 사본 검증) — 네이티브 PowerShell/pwsh 호스트에서 띄운다
powershell.exe -File tests\multi-repo\run.ps1   # Windows PowerShell 5.1
pwsh           -File tests\multi-repo\run.ps1   # PowerShell 7
```

각 러너는 모든 시나리오 통과 시 exit 0, 하나라도 실패 시 exit 1을 반환한다.

### 지원 기동 맥락 (`run.ps1`, M38-T05 → M42에서 재판정)

`run.ps1`은 **어느 호스트에서 띄워도 같은 판정을 낸다**(M42). Git Bash 호스트 금지는 **해제됐고**,
러너는 여전히 첫 단언 전에 **자기 채널을 탐침**하되 **묻는 것이 달라졌다**.

- **원래 왜 갈렸나(M38 실측 — 이력)**: 이 하니스는 가드에 훅 입력을 **stdin으로** 넣고, 그때 가드는
  `[Console]::In`으로 읽었다. 그 디코딩은 **콘솔 입력 코드페이지**를 따르고 자식 프로세스는 그것을
  띄운 호스트에서 물려받는다 — 네이티브 PowerShell 호스트는 CP **65001**(BOM 3바이트가 UTF-8
  디코더에 흡수), Git Bash 호스트는 CP **949**라 `EF BB`가 한 글자(U+7664)가 되고 `BF`가 뒤따르는
  `{`까지 삼켜 **여는 중괄호 자체가 사라졌다**(M42-T01 재실측 — M38이 적은 것보다 한 단계 더
  나빴다). `ConvertFrom-Json`이 throw하고 `cwd`가 비어 폴백으로 **통과**해, 시나리오 9만 뒤집혀
  **29/1**이었다. 원인은 BOM도 `$OutputEncoding`도 아닌 **기동 맥락**이었다.
- **M42가 (a)를 택했다**: 가드가 stdin을 **원시 바이트로 읽고 UTF-8로 직접 디코드**하도록 바꿔
  **디코딩 축 자체를 없앴다**(그 다음 첫 `{` 앞은 무엇이든 버린다). M38이 (a)를 미룬 사유 둘은
  둘 다 소멸했다 — 훅 무접촉 불변은 M42가 해제했고, 러너가 **공유 콘솔의 코드페이지를 고쳐 쓰는**
  경로는 애초에 택하지 않았다(그것이 가드의 실제 취약성을 가린다는 판단은 지금도 유효하다).
- **실측(M42 — 이 하니스 기준, 재작업 1에서 재측정)**: Git Bash 호스트에서 `pwsh` 자식으로 돌려
  **37/0**. 같은 호스트·같은 하니스에 **M42 이전 가드**를 놓으면 **34/3**이고, 붉는 것은 시나리오
  9·9b(`got 0, want 2` — 선두 BOM·뭉갠 BOM에서 차단이 통과로 뒤집힌다)와 9d의 잡음 케이스
  (`got 2, want 0` — 잡음이 `cwd` 추출을 깨 폴백이 판정을 가로챈다)다. 즉 이 케이스들은 공허하지
  않고, 가드가 되돌아가면 **조용히 통과하는 대신 큰 소리로 실패한다**.
- **탐침은 남긴다(묻는 것만 바뀌었다)**: 러너는 같은 `Start-Process` stdin 경로로 `EF BB BF` + `{}`를
  보내 **바이트가 그대로 도착했는지**를 본다(예전에는 "선두가 가드가 아는 형태로 **디코드**됐는지"를
  봤다). 가드가 바이트를 읽는 이상 채널이 바이트를 흘리면 어떤 판정도 의미가 없기 때문이다. 지원
  밖이면 케이스를 하나도 돌리지 않고 `# UNSUPPORTED LAUNCH CONTEXT …` + 코드페이지 진단을 찍고
  **exit 1**한다 — 조용히 다른 판정을 내지 않는다. 탐침은 **행위 기반**이지 코드페이지
  화이트리스트가 아니다(`65001`을 하드코딩하면 오늘 정당하게 초록인 CI 레그를 붉게 만든다).
- **CI**: `.github/workflows/tests.yml`의 PowerShell 잡은 호스트 셸을 `pwsh`로 두고 **자식
  프로세스만** 매트릭스로 바꾼다 — 그 파일의 주석 4번이 같은 사실을 적고 있고, 이제 러너가
  그것을 기계로 문다.
- **탐침의 CI 거동은 아직 실증되지 않았다(고지)**: GitHub windows 러너의 자식 콘솔 입력 코드페이지가
  UTF-8 계열이 아니면 이 러너는 케이스 0건·exit 1을 내고 `powershell` 잡 **두 레그가 붉어진다** —
  M38 이전에는 초록이던 잡이다. 위험은 낮다고 본다: v2.11.0의 성공 실행에서 `powershell (powershell)`·
  `powershell (pwsh)`가 둘 다 초록이었고 그 안에 **시나리오 9(선두 BOM)** 가 들어 있다. 그 케이스가
  통과했다는 것은 BOM이 **가드가 strip하는 형태로 도착했다**는 뜻이고, 그것이 곧 탐침의 통과
  조건이다. 그래도 **첫 실증은 실제 푸시의 CI**다(`pr` 모드로 릴리즈하면 `release/vX.Y.Z` 브랜치의
  PR CI, 아니면 기본 브랜치 push 이후의 CI). **M40이 그 조회를 `pr` 모드 마무리에 배선했다** —
  태그 전에 PR 체크를 조회해 사용자 확인을 받는다(게이트가 아니다). push-only·`release` 모드는
  PR도 머지 전 CI도 없어 그 경로에서는 여전히 닫히지 않으며, 근거와 잔여의 단일 원본은
  `docs/conventions.md`의 "실행 환경 축" 절이다. **push 자체가 불가능한 환경에서는 세 경로 어디에도
  CI가 없다** — 그 종료 상태는 `docs/conventions-release.md`의 "게시 불가 종료 (push 축)" 절이 정한다.

실행 환경 축의 단일 원본은 `docs/conventions.md`의 "실행 환경 축" 절이며 이 절은 그 표의
**기동 맥락** 행이 가리키는 집행처다.

> **활성 가드 주의**: 차단 동사(commit/tag/push) 문자열은 러너 **내부 픽스처**에만 둔다.
> 러너를 호출하는 명령줄에는 차단 패턴이 없어야 활성 tide-guard가 그 호출을 막지 않는다
> (가드는 도구 호출의 command 문자열만 검사하고, 스크립트 내부 서브프로세스는 보지 않는다).

## 자동화로 못 덮는 부분 — 세션 레벨 수동 절차

산출물 앵커링·cwd 규율은 **에이전트 행위 규약**(스킬 프롬프트)이라 스크립트 단위 테스트로
강제되지 않는다. 상위 폴더 단일 세션에서 실제로 다음을 수동 확인한다:

1. 상위 폴더에서 세션을 띄우고 자식 레포 A에 대해 `/tide:milestone`→`/tide:impl`을 지시한다.
2. `docs/milestones/`·`docs/reports/`·`.tide/phase`가 **자식 레포 A 안**에만 생기고, 상위
   폴더에는 tide 산출물이 생기지 않음을 확인한다(앵커링).
3. 자식 A에 대해 `/tide:release vX.Y.Z`를 지시하면 그 레포의 실제 기본 브랜치·remote로
   commit/tag/push가 통과함을 확인한다(가드가 A의 `phase=release`를 읽으므로).
4. 같은 시점에 자식 B는 비-release 상태에서 git이 차단됨을 확인한다(격리).

상세 규약은 `docs/conventions.md`의 "멀티 레포 / 대상 레포" 절이 단일 원본이다.

## 비고

- 이 환경에는 `jq`가 없어 `.sh`는 **폴백 경로**(`cwd`는 sed, `command`는 awk — M114)로 실증되었다. `jq`가 있으면 `jq -r '.cwd'`
  경로(자동 이스케이프)로 동작한다 — 동일 결과가 기대된다. 시나리오 13은 이 기대를 케이스로 묻는다 — `chk2`가 같은 입력을
  기본 경로와 `TIDE_GUARD_EXTRACT=sed`(jq가 있어도 폴백)로 두 번 먹여 둘 다 기대와 같을 때만 통과로 센다. jq가 있는 셸(CI
  ubuntu · macOS)에서는 두 경로를, 없는 셸(Git Bash)에서는 폴백을 두 번 잰다 — 케이스 수는 경로 수와 무관하게 같다.
  M114 impl은 jq를 흉내 낸 심(가드가 쓰는 두 필터만)을 PATH 앞에 두고 Git Bash에서 jq 경로도 쟀다(impl 보고서).
- Windows 경로의 백슬래시 JSON 이스케이프 해제는 `.sh`의 sed 폴백이 처리한다(`\\`→`\`,
  `\/`→`/`). 이 러너의 샌드박스 cwd는 실행 셸의 경로 형식을 그대로 쓴다.

# debug-3 세션 보고서 (debug)

## 개요

v2.77.0 릴리즈 PR #101의 CI가 macOS 레그에서 붉어 연 세션이다(2026-12-18 · 브랜치 `release/v2.77.0`). 항목은 둘이다 — 하나는 M116의 sh 계획 입력 디코더가 macOS의 awk에서 이슈 본문의 줄바꿈을 잃는 결함으로 고쳤고(수정함), 하나는 리뷰가 태그 전에 확인하라고 남긴 sh 되돌림 배치의 실측이다(확인함). 미해결은 없고, 수정이 macOS에서 초록인지는 PR CI가 판정한다.

## 항목별 기록

### 1. macOS의 sh 하니스에서 녹화 렌더 케이스 다섯이 pi-form으로 붉다 — **수정함**

- **증상**: v2.77.0 릴리즈 PR #101의 CI `posix (macos-latest)` 레그(이미지 `macos-26-arm64`)에서 `tests/discover`의 X62 · X63 · X64 · X67 · X68이 기대와 무관하게 모두 `pi-form`을 냈다. 같은 실행의 ubuntu(mawk) · Windows PowerShell · `pwsh` 레그는 초록이었고, 렌더를 거치지 않는 X61 · X65 · X66 · X69~X72는 macOS에서도 초록이었다.
- **재현**: 로컬에 macOS의 awk(BWK)가 없어 재현하지 못했다. 소스를 받아 빌드하는 다운로드는 이 세션의 권한 검사가 막았다. 같은 이미지의 앞선 실행이 모두 초록이었으므로 러너가 아니라 이번 코드의 결함으로 좁혔다.
- **원인**: `tests/lib/plan-input.sh`의 JSON 디코더(`decode`)는 `\\`를 `\001`로 잠시 바꿨다가 끝에서 `split(s, p, "\001")`로 되돌린다. BWK awk의 `split`은 구분자가 한 글자일 때 **줄바꿈에서도 자른다**(gawk · mawk는 자르지 않는다). 그래서 macOS에서는 디코딩한 이슈 본문의 줄바꿈이 전부 역슬래시로 바뀌어 본문이 한 줄이 되고, 렌더가 `## 목표` 등 필수 구획을 찾지 못해 `pi-form`이 난다. 본문은 늘 `\n`을 들어 디코더를 지나므로 렌더를 거치는 케이스가 모두 붉었다 — 붉은 다섯과 초록인 일곱의 갈림이 이 원인과 맞는다. BWK의 이 동작은 실행해 확인하지 못했다(위 재현) — 원인은 실패 모양과의 일치로 세운 추론이다.
- **수정**: 되돌림을 `split` 대신 `index` · `substr` 반복으로 바꿨다(바로 위 `\u` 디코딩과 같은 꼴). 쓰지 않게 된 지역 변수 `n` · `p`를 함수 머리에서 뺐다. 같은 파일과 `tests/discover/run.sh`의 M116 코드에서 다른 `split`은 줄바꿈 없는 값(선언 꼬리 · TSV 한 줄 · 합성기의 문서 한 줄)만 자른다. ps1 사본은 이 결함과 무관하다.
- **검증**: 역슬래시와 줄바꿈이 섞인 응답(`a\\ b\nc\\\\d\ne`)을 `pi_json`에 먹여 본문이 `a\ b` · `c\\d` · `e` 세 줄로 나오는 것을 Git Bash gawk에서 확인했다. 수정 뒤 `sh tests/discover/run.sh X`(Git Bash · gawk)가 PASS=72 FAIL=0이고 X62~X68이 모두 기대값이다(로그를 파일로 받아 케이스 줄 72개를 셌다 — 캐시가 없는 셸 실행이다). macOS에서 실제로 초록이 되는지는 로컬에서 잴 수 없고 PR CI의 macOS 레그가 판정한다 — 그 전까지 이 수정은 macOS에서 미검증이다.

### 2. 되돌림 표의 sh 열을 전수로 쟀다 — **확인함**

- **증상**: 해당 없음
- **재현**: 해당 없음
- **원인**: 해당 없음
- **수정**: 해당 없음
- **검증**: M116 리뷰가 태그 전에 확인하라고 남긴 sh 되돌림 배치(작업 트리 밖 사본마다 `sh tests/discover/run.sh X` · Git Bash)가 끝났다. 18행 중 17행이 ps1과 같은 케이스 하나만 붉혔다(`setting-gitlab` X61 · `x55-dup`~`x60-tab` 각 X55~X60 · `sub-off` X62 · `ptr-lose` X63 · `del-keep-epics` X64 · `rc-ignored` X65 · `json-lenient` X66 · `overlap-wins` X67 · `pointer-any` X68 · `section-off` X69 · `setting-any` X70 · `direct-read` X71). 남은 `cr-keep`(사이클 렌더의 CR 벗기기를 끔)은 sh에서 72/0 초록이었다 — Git Bash의 gawk가 CRLF를 읽을 때 CR을 먼저 벗겨 그 변이가 이 환경에서 보이지 않기 때문이고, 같은 변이를 ps1에서는 X62 · X67 · X68이 붉혔다. 이 행의 sh 값은 CR을 벗기지 않는 awk(CI ubuntu · macOS)에서만 잴 수 있어 로컬에서 재지 않았다. `drop-base` 행은 배치에 넣지 않았다. 배치는 이 세션의 수정 전 사본으로 돌았고, 수정이 바꾼 디코더 되돌림은 변이 자리 밖이다.

## 변경 파일 요약

| 구분 | 파일 |
|---|---|
| 추가 | `docs/reports/debug-3.md` |
| 수정 | `tests/lib/plan-input.sh` |
| 삭제 | 없음 |

## 미해결·후속

1. 수정의 macOS 값은 PR CI의 `posix (macos-latest)` 레그가 낸다 — 붉으면 원인 추론(BWK `split`의 줄바꿈 자르기)이 틀린 것이니 이 항목을 다시 연다.
2. 하니스가 BWK awk의 이 동작을 로컬에서 묻는 케이스는 두지 않았다 — 로컬 sh 축(Git Bash gawk · dash가 부르는 awk)에 BWK가 없어 붉을 수 없다. macOS 레그가 유일한 측정 자리다. `cr-keep` 되돌림의 sh 값도 같은 까닭(CR 선벗김)으로 CI 축에서만 잰다.

## 릴리즈 판정

**가능** — 추천 버전: **v2.77.0 (아직 태그되지 않은 v2.77.0 릴리즈에 함께 싣는다 · 하니스 내부 수정이라 사용자 동작 변화 없음)**

- 미해결 차단급 항목 없음. 로컬 sh Part X 72/0, 디코더 직접 확인 통과. macOS 값은 PR CI가 판정한다.
- 수정을 릴리즈 PR #101(`release/v2.77.0`)에 더해 CI를 다시 받은 뒤 머지하고 `/tide:release v2.77.0`으로 마무리한다.

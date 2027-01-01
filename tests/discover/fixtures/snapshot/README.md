# 계획 스냅숏 녹화 픽스처 (M116 · M122)

`tests/discover`의 Part X(`X62` · `X65`~`X70` · `X73`~`X79` · `X88`)가 읽는 녹화 원천이다. 규칙은 `docs/conventions-tracker.md`의 "하니스 계획 입력" 절이고, 렌더 · 합치기 · 실패 판정의 코드는 `tests/lib/plan-input.sh` · `tests/lib/plan-input.ps1`이다.
무엇을 묻고 무엇을 묻지 않는지는 `tests/discover/README.md`의 Part X 절이 든다.

## 꼴

녹화 디렉터리 하나가 받기 명령 한 벌의 응답이다. 파일 이름이 호출 이름이다.

| 파일 | 대신하는 명령 | 꼴 |
|---|---|---|
| `cycles.json` | `gh issue list --label tide:cycle --state all --limit 1000 --json number,title,state,body` | 표준 출력 그대로 — 객체의 배열, 필드는 이름 차례 |
| `epics.json` | 같은 명령의 `tide:epic` 라벨 | 같다 |
| `sub-{에픽 이슈 번호}.json` | `gh api repos/{owner}/{repo}/issues/{에픽 이슈 번호}/sub_issues` | 표준 출력 그대로 — 이슈 객체의 배열(중첩 객체 · 배열을 든다) |
| `{호출 이름}.rc` | — | 있으면 그 호출의 종료 코드(숫자만 읽는다). 없으면 0이다. 응답 파일이 없으면 종료 코드 1로 읽는다 |

라벨 이름은 `tracker-labels:`의 첫째(에픽) · 둘째(사이클)다. 응답은 손으로 만든 합성이고 실제 `gh` 응답의 꼴(필드 이름 · 차례 · 배열)을 따른다 — 실제 응답에서 뜬 것이 아니라 정제할 토큰 · 숫자 ID가 없다.
러너는 `base/`를 녹화 디렉터리에 옮긴 뒤 갈래 디렉터리의 파일을 그 위에 덮어쓴다.

## 디렉터리

| 디렉터리 | 재현하는 것 | 기대 |
|---|---|---|
| `base/` | 사이클 둘(닫힌 `M1` · 열린 `M2` — 본문에 큰따옴표 · 역슬래시 · `\u003c` 이스케이프 · CRLF 줄 끝 · 태스크 목록 밖의 체크리스트) · 에픽 하나(`E1` — 블록에는 `M1`만 있고 sub-issue가 `M2`를 든다) | 렌더가 `expect/`와 바이트 단위로 같다(`X62`) |
| `expect/` | `base/`를 빈 로컬 트리 위에 받은 결과(`milestones/M1.md` · `milestones/M2.md` · `epics/E1.md`) | — |
| `bad-rc/` | 사이클 목록 받기의 종료 코드 1 | `pi-fetch`(`X65`) |
| `not-json/` | 사이클 목록 응답이 JSON이 아니다(`gh`의 인증 오류 문면) | `pi-json`(`X66`) |
| `no-section/` | `M2` 본문에 필수 구획 「완료 기준」이 없다 | `pi-form`(`X69`) |
| `empty/` | 사이클 · 에픽 목록이 둘 다 빈 배열(받기는 성공) | 자식 실행이 초록이다(`X74`) |
| `checklist/` | 에픽 본문의 체크리스트만 `#22`를 든다(블록에는 `M1`만 · sub-issue 응답은 빈 배열) | `expect/` 위에 `expect-checklist/`를 덮은 것과 같다(`X75`) |
| `checklist-closed/` | `checklist/`와 같고 참조 줄이 체크됐다(`- [x] #22`) | `expect/` 위에 `expect-checklist-closed/`를 덮은 것과 같다(`X88`) |
| `no-block/` | 에픽 본문에 블록도 체크리스트도 없다(sub-issue가 `M2`를 든다) | `expect/` 위에 `expect-no-block/`을 덮은 것과 같다(`X76`) |
| `expect-checklist/` · `expect-checklist-closed/` · `expect-no-block/` | 위 세 갈래에서 `expect/`와 다른 문서(`epics/E1.md`)만 | — |

겹침 · 짝 번호 · 설정 값의 갈래(`X67` · `X68` · `X70`)와 받은 이슈에 없는 번호의 짝 줄(`X77`~`X79`)은 녹화가 아니라 사본 루트의 로컬 문서 · 연결 설정을 바꿔 만든다 — 녹화는 `base/` 그대로다.

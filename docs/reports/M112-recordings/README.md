# M112 실측 기록 (정제본)

M112 T07의 실측 기록이다 — 이 저장소의 연결 설정을 `local github`(유입만 연결)로 바꾸며 유입 어댑터의 후보 목록 읽기를 쟀다. 대조는 `docs/reports/M112-impl.md`가 든다. 보관 절차의 이름은 `docs/conventions-tracker.md`의 `tracker-record-steps:` 선언이 든다.

날짜는 2026-12-08이고, 측정 세션은 Windows 11의 Claude Code(Git Bash 도구)다. **스킬을 돌린 것이 아니다** — GitHub 읽기 표의 `rd-intake-open` 행 명령을 손으로 불렀다 — 다만 `--limit`은 표의 1000이 아니라 100으로 불렀다(`gh issue list --state open --limit 100 --json number,title,labels,createdAt`). 열린 이슈가 아홉이라 결과는 같다(M112 리뷰). 스킬 경로의 실측은 설치본이 v2.74.0 이상이 된 뒤 M113의 `/tide:milestone`이 첫 사례다. 토큰 값은 명령 줄 · 파일 · 출력에 쓰지 않았다.

| 파일 | 무엇 |
|---|---|
| `t07-intake-open.json` | 저장된 인증으로 부른 후보 목록 — 열린 외부 이슈 아홉(#71~#75 · #86 · #87 · #92 · #94). `tide:` 라벨이 붙은 열린 이슈는 없다(라벨은 `bug` · `enhancement`뿐). 이 저장소의 로컬 마일스톤 문서에 흡수 구획이 아직 없어 뺄 번호도 없다 — 아홉이 그대로 후보다 |
| `t07-intake-unauth.out.txt` | 같은 명령을 `GH_TOKEN`에 틀린 값을 두고 부른 표준 출력 — 비었다 |
| `t07-intake-unauth.err.txt` | 그 표준 오류 — `HTTP 401: Bad credentials` 한 줄과 안내 한 줄, 종료 코드 1. 조용히 빈 목록으로 성공하지 않는다 — `ia-list-failed`의 자리다 |

| 스캔 항목 | 무엇을 찾는가 | 정제 전 | 정제본 | 양성 통제 | 바꾼 값 |
|---|---|---|---|---|---|
| 값 패턴 | GitHub 토큰 꼴(`ghp_` · `gho_` · `ghu_` · `ghs_` · `ghr_` · `github_pat_`) | 0 | 0 | 1 | `TOKEN-MASKED` |
| 라벨 노드 ID | 라벨 객체의 `id` 값(`LA_`로 시작하는 GraphQL 노드 ID) | 6 | 0 | 1 | `LA_MASKED` |

- **남긴 것** — 이슈 번호 · 제목 · 생성 시각 · 라벨 이름 · 설명 · 색이다. 작성자 필드는 명령이 요청하지 않아 응답에 없다.
- 가짜 어댑터 픽스처 디렉터리(`tracker-fake-dir:`)의 `i-open-all` · `i-list-failed`가 이 기록을 원천으로 둔다(제목은 ASCII 영어 구절로 바꿨다 — 픽스처 README의 「녹화에서 옮길 때 바꾼 것」).

# 가드 지연 측정 (tests/guard-latency) — 하니스가 아니다

이 디렉터리는 **하니스가 아니다** — 케이스 수 선언 줄도, `run.sh` · `run.ps1`도 없다. 시간 값은 기계마다 달라
통과/실패 판정을 두지 않고, 재기만 한다. 그래서 CI의 하니스 발견(`tests/*/run.sh` · `run.ps1`)에 잡히지 않는다.

`hooks/tide-guard.sh`가 jq 없이 명령을 읽는 길(폴백)의 지연을 명령 크기별로 잰다(M115 · `rf-157`).
잰 값과 그 해석은 `docs/conventions.md`의 "tide-guard hook" 절에 있고, 사이클의 표는 `docs/reports/M115-impl.md`에 있다.
다음 판정 변경이 같은 측정을 다시 돌릴 수 있게 방법을 여기 둔다.

## 드라이버

```sh
sh tests/guard-latency/measure.sh GUARD [FORMS] [SIZES]
```

- `GUARD` — 잴 가드 파일. 작업 트리 판은 `hooks/tide-guard.sh`, 기준선은 `git show v2.76.0:hooks/tide-guard.sh > /tmp/g.sh`로 뽑은 사본.
- `FORMS` — 꼴 이름(빈칸으로 가름). 생략하면 여섯 모두.
- `SIZES` — 명령 크기(바이트, 빈칸으로 가름). 생략하면 64KB · 128KB · 256KB · 512KB · 1MB.
- 한 칸마다 한 줄 `{awk}|{꼴}|{바이트}|{rc}|{초}`를 낸다. 바이트는 가드가 읽는 명령(JSON 이스케이프를 푼 것)의 길이, 초는 벽시계 시간(소수 둘째 자리)이다.
  rc가 기대와 다르면 줄 끝에 `(want N)`이 붙는다.
- 환경 변수: `GUARD_LATENCY_AWK`(꼬리표를 직접 정한다) · `GUARD_LATENCY_SH`(가드를 돌릴 셸, 기본 `sh`) · `GUARD_LATENCY_TIMEOUT`(초 — `timeout`이 있으면 칸을 끊고 rc를 `timeout`으로 적는다).

## 꼴 (여섯으로 고정)

| 꼴 | 명령 | 기대 rc |
|---|---|---|
| `push-tail` | `git push ` + `x `×N | 2 |
| `git-run` | `git status ` + `git `×N + `push` | 2 |
| `x-lines` | `x` 줄 N개 뒤 `git push`(JSON에서는 `x\n`의 반복) | 2 |
| `tag-list` | `git tag -l ` + `x `×N — 쓰기 없음 | 0 |
| `subst-tail` | `git push ` + `$(x) `×N | 2 |
| `cont-crlf` | `x \` CR LF 줄 N개 뒤 `git push`(JSON에서는 `x \\\r\n`의 반복) | 2 |

앞의 넷은 분리 단계가 따로 다루는 글자(치환 · 괄호 · 역슬래시 · CR · VT · FF · 유니코드 공백)가 없어, 가드가 awk 없이 `printf` · `tr`로 가르는 셸 빠른 길을 탄다.
뒤의 둘은 분리 awk의 글자 길을 탄다 — BusyBox awk에서 가장 느린 길이다(M115 리뷰). `cont-crlf`는 리뷰가 잰 글자 길 꼴 가운데 가장 느린 꼴이다.

## jq를 피하는 법

드라이버는 칸마다 `TIDE_GUARD_EXTRACT=sed`를 준다 — 가드 자신의 손잡이로, jq가 있어도 폴백 경로를 탄다(M114). jq가 있는 셸에서
손잡이 없이 재고 싶으면 `PATH`에서 jq가 든 디렉터리를 뺀다(예: `PATH=$(printf '%s' "$PATH" | tr ':' '\n' | grep -v "$(dirname "$(command -v jq)")" | paste -sd: -)`).
Docker `alpine:latest` · `ubuntu:24.04`에는 jq가 없다.

## 재는 환경과 명령

- **BusyBox awk** — `docker run --rm --network none -v "$PWD:/repo:ro" alpine:latest sh /repo/tests/guard-latency/measure.sh /repo/hooks/tide-guard.sh`
- **dash + mawk** — 같은 명령을 `ubuntu:24.04`에서(`sh`가 dash, `awk`가 mawk다).
- **Git Bash gawk** — 저장소 루트에서 `sh tests/guard-latency/measure.sh hooks/tide-guard.sh`.
- **macOS awk** — 이 저장소의 Windows 기계에서는 잴 수 없어 CI `posix` 잡의 macOS 레그가 512KB까지 잰다(`.github/workflows/tests.yml`의 「guard latency on the macOS awk」 단계 —
  값은 로그에만 남고, rc가 기대와 다르거나 칸이 24개가 아니면 실패한다). 값은 PR CI 로그에서 읽는다.
- 기준선은 칸이 600초를 넘을 수 있어 `GUARD_LATENCY_TIMEOUT=900`을 준다.
- 칸 사이의 간섭을 줄이려고 환경은 하나씩 차례로 잰다(같은 기계에서 Docker 측정을 겹쳐 돌리면 값이 오른다).

## 시계

`date +%s%N`(GNU) → `/proc/uptime`(BusyBox의 `date`는 `%N`을 내지 않는다) → `perl`의 `Time::HiRes`(macOS) 순으로 고른다. 셋 다 없으면 재지 않고 끝난다.

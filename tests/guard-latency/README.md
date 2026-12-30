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
- `FORMS` — 꼴 이름(빈칸으로 가름). 생략하면 스물셋 모두.
- `SIZES` — 명령 크기(바이트, 빈칸으로 가름). 생략하면 64KB · 128KB · 256KB · 512KB · 1MB.
- 한 칸마다 한 줄 `{awk}|{꼴}|{바이트}|{rc}|{초}`를 낸다. 바이트는 가드가 읽는 명령(JSON 이스케이프를 푼 것)의 길이, 초는 벽시계 시간(소수 둘째 자리)이다.
  rc가 기대와 다르면 줄 끝에 `(want N)`이 붙는다.
- 환경 변수: `GUARD_LATENCY_AWK`(꼬리표를 직접 정한다) · `GUARD_LATENCY_SH`(가드를 돌릴 셸, 기본 `sh`) · `GUARD_LATENCY_TIMEOUT`(초 — `timeout`이 있으면 칸을 끊고 rc를 `timeout`으로 적는다).

## 꼴 (스물셋으로 고정)

| 꼴 | 명령 | 기대 rc |
|---|---|---|
| `push-tail` | `git push ` + `x `×N | 2 |
| `git-run` | `git status ` + `git `×N + `push` | 2 |
| `x-lines` | `x` 줄 N개 뒤 `git push`(JSON에서는 `x\n`의 반복) | 2 |
| `tag-list` | `git tag -l ` + `x `×N — 쓰기 없음 | 0 |
| `subst-tail` | `git push ` + `$(x) `×N | 2 |
| `cont-crlf` | `x \` CR LF 줄 N개 뒤 `git push`(JSON에서는 `x \\\r\n`의 반복) | 2 |
| `redir-head` | `git ` + `>x `×N + `push` — 리다이렉트 토큰마다 판정 awk가 걷는다(M117) | 2 |
| `quoted-git` | `echo ` + `"git" `×N + `push` — 감싼 낱말마다 따옴표를 푼다(M117) | 2 |
| `quote-sep` | `git log -1 ` + `"a;b" `×N — 쓰기 없음 | 0 |
| `cmt-lines` | `git status` 줄 뒤 `x # don't` 줄 N개 — 쓰기 없음 | 0 |
| `hd-body` | `cat <<E` 줄 뒤 `x "$(y)" it's` 줄 N개, `E` 줄, `git status` — 쓰기 없음 | 0 |
| `scan-tail` | `true ` + `"a;b" `×N + `; git -C "a b" push` — 낱말 스캐너만 보는 쓰기 | 2 |
| `bag-tail` | `git log ` + `x `×N + `(push)` — 자루 읽기만 보는 쓰기(M119) | 2 |
| `bag-four` | `git log ` + `x `×N + `` `y` \ `` 줄바꿈 `z` — 자루 읽기가 낱말을 네 번 읽고 쓰기 없음(M119) | 0 |
| `del-tail` | `git log ` + `$x `×N + `push$x` — 지운 읽기만 보는 쓰기, 한 줄(M120 · 끝은 M121) | 2 |
| `del-lines` | `x $y` 줄 N개 뒤 `git push$x`(JSON에서는 `x $y\n`의 반복) — 지운 읽기만 보는 쓰기, 짧은 줄 여럿(M120 · 끝은 M121) | 2 |
| `span-tail` | `git log ` + `$x `×N + `pu$( (x) )sh` — 지운 읽기가 풀지 못한 치환이 가른 쓰기를 조각 읽기가 찾는다, 한 줄(M120 재작업 2 · M121) | 2 |
| `piece-tail` | `git log ` + `p$(x)s `×N + `pu$( (x) )sh` — 조각 읽기가 치환마다 갈린 낱말의 꼬리를 들고 가는 쓰기, 한 줄(M121) | 2 |
| `piece-bs` | `ls $(x) ` + `\`×N + ` z` 줄 뒤 `git pu$( (x) )sh` — 여는 글자 뒤에 역슬래시만 길게 이어진 줄, 쓰기는 다음 줄(M121 재작업 2) | 2 |
| `open-bt` | `ls ` + `` \` ``×N 줄 뒤 `git push$^` — 닫히지 않은 백틱이 이어진 줄, 쓰기는 다음 줄의 지운 읽기만 본다(M121 재작업 3) | 2 |
| `open-br` | `ls ` + `${`×N 줄 뒤 `git push$^` — 닫히지 않은 `${`가 이어진 줄(M121 재작업 3) | 2 |
| `quote-run` | `ls ` + `'`×N 줄 뒤 `git push$^` — 낱말이 잃는 ASCII 글자만 이어진 줄(M121 재작업 3) | 2 |
| `curly-run` | `ls ` + `‘`(U+2018)×N 줄 뒤 `git push$^` — 둥근 따옴표만 이어진 줄(M121 재작업 3) | 2 |

앞의 넷은 분리 단계가 따로 다루는 글자(치환 · 괄호 · 역슬래시 · CR · VT · FF · 유니코드 공백)가 없어, 가드가 awk 없이 `printf` · `tr`로 가르는 셸 빠른 길을 탄다.
`subst-tail` · `cont-crlf`는 분리 awk의 글자 길을 탄다 — BusyBox awk에서 가장 느린 길이다(M115 리뷰). `cont-crlf`는 리뷰가 잰 글자 길 꼴 가운데 가장 느린 꼴이다.
`redir-head`(`>` 때문에 글자 길)와 `quoted-git`(셸 빠른 길)은 M117이 판정 awk에 더한 일 — 리다이렉트 걷기와 따옴표 풀기 — 을 토큰마다 부르는 꼴이다(M117 T05).
`quote-sep` · `cmt-lines` · `hd-body` · `scan-tail`은 첫 읽기가 쓰기를 찾지 못하고 따옴표 · `#` · `<`가 든 명령이라 낱말 스캐너가 끝까지 읽는 꼴이다(M118 T06) — 셋은 쓰기가 없고, `scan-tail`은 스캐너만 보는 쓰기가 끝에 있다.
`bag-tail` · `bag-four`는 자루 읽기(M119)가 끝까지 읽는 꼴이다 — `bag-tail`은 자루가 낱말을 끝의 `(push)`까지 모두 가르고, git 낱말 뒤의 쓰기 낱말로 막힌다(다른 읽기는 이 쓰기를 보지 않는다). 따옴표 · 역슬래시 · `#`이 없어 표지 추적기는 빠른 길(괄호 · 홀로 선 예약어만 찾는 검사)로 끝난다 — M119 impl 중간 사본은 추적기가 모든 글자를 읽어 pwsh 7에서 길이의 제곱이 들었다(아래 측정은 고친 사본). `bag-four`는 백틱과 줄 잇기가 있어 자루가 낱말을 네 번(백틱에서 가르고 · 잇고, 줄 잇기를 잇지 않고 · 이어) 읽고 쓰기를 찾지 못한다.
`del-tail` · `del-lines`는 지운 읽기(M120)가 끝까지 읽는 꼴이다 — `$x` · `$y`가 모두 지울 구성이고, 다 지운 뒤에야 끝의 `push$x`가 `push`로 읽힌다(v2.78.0은 둘 다 통과시킨다 — rc 0).
  M120 impl 중간 사본은 한 긴 줄에서 길이의 제곱이 들었다 — mawk는 맨 위가 `|`인 패턴의 `gsub`(`del-tail` 512KB 302초), Git Bash gawk 5.0.0은 일치가 많은 `gsub` 자체(1MB 1157초)였다. 위 열네 꼴은 둘 다 드러내지 못해 두 꼴을 더했다(M120 T06).
두 꼴의 끝은 M121 전에 `pu$(x)sh`였다 — M121의 조각 읽기가 지운 읽기보다 먼저 그 꼴을 막아, 지운 읽기를 끝까지 재도록 여는 글자가 없는 `push$x`로 바꿨다.
`span-tail`은 끝에 지운 읽기가 풀지 못하는 치환(`$( (x) )`)이 선 꼴이다 — 조각 읽기(M121 · 그 전에는 M120 재작업 1의 걸친 읽기)가 그 줄을 글자마다 훑어 닫는 글자를 찾는다. M120 리뷰 라운드 1이 걸친 읽기를 도는 꼴이 없다고 짚어 더했다(v2.78.0은 통과시킨다 — rc 0).
`piece-tail`은 조각 읽기가 가장 많이 들고 가는 꼴이다 — `p$(x)s`마다 여는 글자 앞의 `p`가 쓰기 낱말의 머리와 맞아 꼬리를 들고, 닫는 글자마다 그 꼬리를 뒤 조각과 견준다. 쓰기는 끝의 `pu$( (x) )sh` 하나다(v2.78.0은 통과시킨다 — rc 0 · M121 T05).
`piece-bs`는 낱말이 잃는 글자만 이어진 꼴이다 — ps1 사본의 조각 정규식이 역슬래시마다 새로 시작해 남은 줄을 다시 읽던 판은 이 꼴에서 길이의 제곱이 들었고(PS 5.1 16KB 60초 · M121 리뷰 라운드 1 차단 1), 낱말이 글자로 찬 위 꼴들은 드러내지 못했다. 이 드라이버는 sh 사본만 재므로 ps1 사본의 값은 사이클의 impl 보고서에 있다.
`open-bt` · `open-br`는 여는 글자만 이어지고 닫는 글자가 없는 꼴이다 — 지운 읽기의 패턴이 여는 글자마다 줄 끝까지 읽고 실패하던 판은 길이의 제곱이 들었다(`open-bt`와 같은 줄의 Git Bash gawk 128KB 63.8초 · M121 리뷰 라운드 2 차단 1). 끝의 `git push$^`는 지운 읽기의 PowerShell 규칙만 보는 쓰기라 앞 읽기가 먼저 막아 비용을 가리지 않는다(v2.78.0은 통과시킨다 — rc 0).
`quote-run` · `curly-run`은 낱말이 잃는 글자만 한 줄로 이어진 꼴이다 — mawk는 지운 읽기의 앞 거름(맨 위가 `|`인 `gsub`)에서, Git Bash gawk는 낱말 스캐너가 둥근 따옴표를 바꾸는 `gsub`에서 제곱이 들었다(M121 재작업 3). 꼴을 손으로 고르지 않고 특수 글자의 한 글자 · 두 글자 반복 전부를 훑어 찾았고, 훑은 범위는 M121 impl 보고서에 있다.

## jq를 피하는 법

드라이버는 칸마다 `TIDE_GUARD_EXTRACT=sed`를 준다 — 가드 자신의 손잡이로, jq가 있어도 폴백 경로를 탄다(M114). jq가 있는 셸에서
손잡이 없이 재고 싶으면 `PATH`에서 jq가 든 디렉터리를 뺀다(예: `PATH=$(printf '%s' "$PATH" | tr ':' '\n' | grep -v "$(dirname "$(command -v jq)")" | paste -sd: -)`).
Docker `alpine:latest` · `ubuntu:24.04`에는 jq가 없다.

## 재는 환경과 명령

- **BusyBox awk** — `docker run --rm --network none -v "$PWD:/repo:ro" alpine:latest sh /repo/tests/guard-latency/measure.sh /repo/hooks/tide-guard.sh`
- **dash + mawk** — 같은 명령을 `ubuntu:24.04`에서(`sh`가 dash, `awk`가 mawk다).
- **Git Bash gawk** — 저장소 루트에서 `sh tests/guard-latency/measure.sh hooks/tide-guard.sh`.
- **macOS awk** — 이 저장소의 Windows 기계에서는 잴 수 없어 CI `posix` 잡의 macOS 레그가 512KB까지 잰다(`.github/workflows/tests.yml`의 「guard latency on the macOS awk」 단계 —
  값은 로그에만 남고, rc가 기대와 다르거나 칸이 92개(스물셋 꼴 × 네 크기 — M115의 여섯에 M117이 둘을, M118이 넷을, M119가 둘을, M120이 셋을, M121이 여섯을 더했다)가 아니면 실패한다). 값은 PR CI 로그에서 읽는다.
- 기준선은 칸이 600초를 넘을 수 있어 `GUARD_LATENCY_TIMEOUT=900`을 준다.
- 칸 사이의 간섭을 줄이려고 환경은 하나씩 차례로 잰다(같은 기계에서 Docker 측정을 겹쳐 돌리면 값이 오른다).

## 시계

`date +%s%N`(GNU) → `/proc/uptime`(BusyBox의 `date`는 `%N`을 내지 않는다) → `perl`의 `Time::HiRes`(macOS) 순으로 고른다. 셋 다 없으면 재지 않고 끝난다.

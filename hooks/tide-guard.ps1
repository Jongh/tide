# tide-guard — PreToolUse hook
# .tide/phase가 release가 아닌 동안 git commit/tag/push와 stash 쓰기를 차단한다.
# 상태 파일이 없으면 아무것도 차단하지 않는다. 이 무차단은 두 경우를 함께 덮는다 —
#   (a) tide 미사용 프로젝트(영향 없음), (b) tide 레포인데 phase가 아직 없는 상태.
# (b)가 보호 창이다: .tide/phase는 gitignore 대상이라 fresh clone·신규 머신·플러그인 설치 직후에는
# git 쓰기 보호가 0이고, 창은 phase가 실제로 기록될 때 닫힌다 — 호출만으로는 닫히지 않는다
# (phase를 아예 쓰지 않는 커맨드가 있고, 쓰는 커맨드도 전제조건 검사에서 중단되면 기록 전에 끝난다).
# 어느 커맨드가 쓰는지·언제 쓰는지는 docs/conventions.md "상태 파일 (.tide/phase)" 절과 각 SKILL이
# 단일 원본이다 — 여기에 명단을 복제하지 않는다.
# 매처가 Bash|PowerShell이라 Edit/Write 도구 경로는 훅을 타지 않고, phase를 기록하는 주체가 LLM이라
# 기계적 가드의 전제조건 자체가 프롬프트 규율이다 — 보호는 조건부다. 창·우회 표면은 고지 후 수용이며,
# 단일 원본 = docs/conventions.md "tide-guard hook" 절, 3.0 후보 등재는 "2.0 안정성" 절.

# 입력 읽기 — stdin을 *바이트*로 받아 UTF-8로 직접 디코드한다. [Console]::In의 디코딩은 콘솔 입력
# 코드페이지를 따르므로(Git Bash에서 띄운 자식은 CP949를 물려받는다) 훅 입력의 UTF-8 바이트가
# 뭉개진다. 실측: 선두 BOM `EF BB BF`가 CP949에서 EF BB -> U+7664가 되고, 남은 BF가 뒤따르는
# `{`까지 한 무효 시퀀스로 삼켜 U+003F 하나로 바뀐다 — 즉 **여는 중괄호 자체가 사라진다**.
# 그래서 선두 형태를 열거하든 첫 '{' 앞을 버리든, 문자열로 디코드된 뒤에는 이 부류를 복구할 수
# 없다. 바이트에서 UTF-8로 직접 디코드하면 코드페이지 축이 사라져 부류 전체가 닫힌다.
# 실패 시에는 기존 읽기로 폴백해 어떤 환경에서도 훅이 죽지 않게 한다(판정 규칙은 불변).
$rawInput = $null
try {
    $stdinStream = [Console]::OpenStandardInput()
    $stdinBuf = New-Object System.IO.MemoryStream
    $stdinStream.CopyTo($stdinBuf)
    $rawInput = (New-Object System.Text.UTF8Encoding($false)).GetString($stdinBuf.ToArray())
} catch { $rawInput = $null }
if ($null -eq $rawInput) { $rawInput = [Console]::In.ReadToEnd() }

# 입력 정규화 — 선두 잡음 관용 파싱. 훅 입력은 항상 최상위 JSON *객체*이므로, 첫 '{' 앞에 붙어
# 도착한 바이트는 무엇이든 버린다. 형태를 열거하지 않고 부류 전체를 닫는 방식이라, UTF-8로
# 디코드된 선두 BOM(U+FEFF)이든 UTF-8로 유효하지 않아 U+FFFD가 된 임의의 선두 바이트든 같은 한
# 자리가 덮는다. 잡음이 없으면 무동작이고(첫 '{'가 인덱스 0), '{'가 아예 없으면 자르지 않고 기존
# 경로(파싱 실패 -> 보수적 폴백)를 그대로 탄다. 인덱스 비교는 ordinal로 고정한다 —
# String.IndexOf(string)의 기본값이 문화권 비교라서다. hook은 자기완결이어야 하므로
# (외부 source 금지) 여기서 최소 정규화를 직접 둔다.
# 판정 **규칙**은 불변이지만 **판정 자체가 불변인 것은 아니다** — 잡음 때문에 파싱에 실패하던 입력이
# 이제 성공하므로, 그 입력의 답은 **잡음 없는 같은 입력의 답과 같아진다**(= cwd가 가리킨 레포의
# phase가 판정을 끈다). 그 방향은 한쪽이 아니다: 폴백이 우연히 더 엄격했던 구성에서는 차단 -> 통과로
# 움직인다(실측 — CLAUDE_PROJECT_DIR가 비-release인데 cwd 레포가 release인 구성). 옳은 답이 되는
# 것이 근거이지 방향이 한쪽뿐이라는 것이 근거가 아니다(M42 리뷰가 앞선 판본의 단정을 반례로 무너뜨렸다).
#
# **두 사본을 나눠 든다**(M42-T09). $rawInput = 도착한 그대로의 입력, $inputJson = 정규화된 사본.
#   * $inputJson은 **구조 파싱에만** 쓴다 — 아래 ConvertFrom-Json 한 자리뿐이다.
#   * 파싱이 실패해 $cmd가 비었을 때 도는 **보수적 부분일치 스캔은 $rawInput을 훑는다.**
# 정규화한 문자열을 폴백에까지 물리면 첫 '{' 앞의 바이트가 **스캔 범위에서도** 사라진다. 실측:
# JSON이 아닌 원시 입력 `git commit -m "a{b}"`가 `{b}"`로 잘려 폴백이 git 쓰기를 못 보고 통과했다
# (수정 전 exit 0 / M42 이전 exit 2 — pwsh·sh 양쪽). 폴백의 존재 이유가 **파싱 불가 입력에서
# 과소 차단을 막는 것**이므로, 파싱을 돕자고 만든 절단이 그 자리의 시야를 좁혀서는 안 된다.
$inputJson = $rawInput
if ($inputJson) {
    $braceAt = $inputJson.IndexOf('{', [System.StringComparison]::Ordinal)
    if ($braceAt -gt 0) { $inputJson = $inputJson.Substring($braceAt) }
}

# $cmd = 추출된 실제 셸 명령(서브커맨드 판정용). 추출 실패면 $null로 남겨 보수적 폴백을 탄다.
# 구조 파싱의 입력은 **정규화된 $inputJson**이다(폴백 스캔은 $rawInput — 위 정규화 블록 주석 참조).
$cmd = $null
$cwd = $null
try {
    $parsed = $inputJson | ConvertFrom-Json
    if ($parsed.tool_input -and $parsed.tool_input.command) { $cmd = $parsed.tool_input.command }
    if ($parsed.cwd) { $cwd = $parsed.cwd }
} catch {}

# 명령이 실제 실행되는 작업 디렉터리(cwd)의 git 레포 루트에서 .tide/phase를 읽는다.
# 1) 훅 입력 JSON의 cwd → 2) git -C $cwd rev-parse --show-toplevel →
# 3) 못 구하면 기존 동작으로 폴백($env:CLAUDE_PROJECT_DIR). 폴백해도 phase 없으면 무차단.
$root = $null
if ($cwd) {
    try {
        $top = & git -C $cwd rev-parse --show-toplevel 2>$null
        if ($LASTEXITCODE -eq 0 -and $top) { $root = ($top | Select-Object -First 1).Trim() }
    } catch {}
}
if (-not $root) {
    $root = if ($env:CLAUDE_PROJECT_DIR) { $env:CLAUDE_PROJECT_DIR } else { "." }
}

$phaseFile = Join-Path $root ".tide/phase"
if (-not (Test-Path $phaseFile)) { exit 0 }

$phase = (Get-Content $phaseFile -TotalCount 1).Trim()
# 무차단 탈출 비교는 ordinal로 고정한다. PowerShell의 문자열 -eq는 문화권 비교라서
# 'rele<U+00AD>ase'(무시 가능 문자 삽입) 같은 값이 "release"와 같다고 판정돼 차단이 통과로
# 뒤집힐 수 있다(PS 5.1·7 양쪽에서 실측). OrdinalIgnoreCase는 기존의 대소문자 무시는 유지하고
# 문화권 축만 제거하므로, 이 자리로 판정이 움직이는 방향도 통과 -> 차단뿐이다.
if ([string]::Equals($phase, "release", [System.StringComparison]::OrdinalIgnoreCase)) { exit 0 }

# ── git 쓰기/읽기 판정 ───────────────────────────────────────────────
# release가 아닌 phase에서 git *쓰기* 서브커맨드만 차단한다(읽기는 통과). verb는 git 서브커맨드
# 위치에서만 본다(옵션 값·경로·복합 서브커맨드 이름의 부분일치 무시). tag는 읽기 옵션만/인자
# 없음이면 목록(읽기), 쓰기 옵션이나 목록 옵션 없는 위치 인자면 생성/삭제(쓰기). sh 사본과 동일
# 판정. stash는 list·show·create만 읽기이고 나머지 꼴은 쓰기다(M113).
# 세그먼트는 `&` `|` `;`, 줄바꿈으로 가르고(CR은 토큰 글자다 — 아래 세그먼트 반복 주석 · M114 리뷰 라운드 4 차단 1), 치환은 바깥 명령에서 자리표시로 걷어 그 안을 따로 보며, 토큰의 서브셸 · 묶음
# 테두리는 벗긴 뒤 본다(M114). 한 세그먼트의 git 토큰은 모두 차례로 판정한다(M114 리뷰 라운드 6 차단 1). 걷어 낸 조각에 더해 걷지 않은 원문의 줄과 줄로 가르지 않은 원문도 판정한다(리뷰 라운드 3 차단 2).
# 원래 명령에 더해 줄을 이은 명령 · PowerShell 낱말 규칙으로 바꾼 명령 · CR을 지운 명령도 같게 읽는다(M114 재작업 5 · 6 — sh 사본과 같다).
# 단일 원본 = docs/conventions.md "tide-guard hook" 절, 집행 = tests/multi-repo.
# 서브셸 · 묶음의 테두리 문자를 토큰에서 벗긴다(M114) — sh 사본 judge_awk의 strip과 같은 규칙: 꼬리의 `)` `}` 백틱 `"`, 머리의 `(` `{`와
# PowerShell 묶음 머리 `@(` · 캐스트 `[형](`(M114 리뷰 라운드 6 권장 2 — `@(git push)` · `[void](git push)`).
# 토큰 배열을 받아 벗긴 배열을 돌려준다(M114 재작업 10 — 세그먼트마다 한 번 · 아래 Test-GitWriteSegment). 꼬리 식의 뒤보기는 같은 테두리 글자가 길게
# 이어진 뒤 다른 글자가 오는 토큰에서 시작 자리마다 꼬리를 다시 읽지 않게 한다 — 뒤보기 없는 `[)}`"]+$`는 `)`×64000 + `x` 토큰 하나에 PS 5.1 152초였다.
function Strip-Wrap($toks) {
    return @($toks -replace '(?<![)}`"])[)}`"]+$', '' -replace '^(?:[({]|@\(|\[.*?\]\()+', '')
}

# 줄을 다듬는다(M114 재작업 5 — sh 사본 awk의 prep과 같은 규칙). CR은 줄 끝에 있어도 토큰 글자로 둔다 — Linux bash는
# CR에서 단어를 가르지 않는다(M114 리뷰 라운드 4 차단 1). 줄 끝 역슬래시가 홀수 개면 마지막 하나와 줄바꿈을 지워 다음 줄과 공백 없이 잇는다 — bash가
# 주석 밖에서 그렇게 잇고, 짝수 개는 이스케이프된 역슬래시라 잇지 않는다(리뷰 라운드 4 사소 4). 이은 명령은 덧읽기다 — 주석 안 · PowerShell
# 명령의 줄 끝 `\`는 줄 잇기가 아니므로 잇지 않은 원래 명령도 늘 읽는다(M114 리뷰 라운드 5 차단 1).
function Join-Lines([string]$s) {
    return ($s -replace '(?<!\\)((?:\\\\)*)\\\n', '$1')
}

# 치환을 걷어 낸다(M114 재작업 2 — sh 사본의 분리 앞 awk와 같은 규칙). 줄은 Join-Lines가 먼저 다듬고, 치환(`$(…)` · `<(…)` ·
# `>(…)` · 백틱 쌍)마다 바깥 명령에는 자리표시 `_S_`를 남기며 치환 안의 명령은 따로 한 조각으로 낸다. 괄호 짝은 치환 안에서만 세고
# 따옴표는 보지 않는다 — 그래서 끝에 원문과 줄로 가르지 않은 원문을 함께 낸다(리뷰 라운드 3 차단 2). 치환 머리를 구분자로 쓰던 판본은 `git -C $(pwd) push`의 바깥 명령을 머리에서 잘랐다(M114 리뷰 라운드 1 차단 1).
function Split-Subst([string]$s) {
    $out = New-Object 'System.Collections.Generic.List[string]'
    $buf = New-Object 'System.Collections.Generic.List[System.Text.StringBuilder]'
    $bt = New-Object 'System.Collections.Generic.List[bool]'
    $par = New-Object 'System.Collections.Generic.List[int]'
    $buf.Add((New-Object System.Text.StringBuilder)); $bt.Add($false); $par.Add(0)
    $n = $s.Length
    for ($i = 0; $i -lt $n; $i++) {
        $c = $s[$i]; $d = $buf.Count - 1
        if (($c -eq [char]'$' -or $c -eq [char]'<' -or $c -eq [char]'>') -and ($i + 1) -lt $n -and $s[$i + 1] -eq [char]'(') {
            [void]$buf[$d].Append('_S_'); $buf.Add((New-Object System.Text.StringBuilder)); $bt.Add($false); $par.Add(0); $i++; continue
        }
        if ($c -eq [char]'`') {
            if ($d -gt 0 -and $bt[$d]) { $out.Add($buf[$d].ToString()); $buf.RemoveAt($d); $bt.RemoveAt($d); $par.RemoveAt($d); continue }
            [void]$buf[$d].Append('_S_'); $buf.Add((New-Object System.Text.StringBuilder)); $bt.Add($true); $par.Add(0); continue
        }
        if ($d -gt 0 -and -not $bt[$d]) {
            if ($c -eq [char]'(') { $par[$d] = $par[$d] + 1 }
            elseif ($c -eq [char]')') {
                if ($par[$d] -gt 0) { $par[$d] = $par[$d] - 1 }
                else { $out.Add($buf[$d].ToString()); $buf.RemoveAt($d); $bt.RemoveAt($d); $par.RemoveAt($d); continue }
            }
        }
        [void]$buf[$d].Append($c)
    }
    for ($d = $buf.Count - 1; $d -ge 0; $d--) { $out.Add($buf[$d].ToString()) }
    $out.Add($s); $out.Add(($s -replace '\n', ' '))
    return ,$out.ToArray()
}

function Test-GitWriteSegment {
    param([string]$seg)
    # 토큰의 테두리는 판정이 그 토큰을 읽을 때 벗긴다(M114 재작업 4 — sh 사본과 같다). 옵션 값은 벗기지 않고 원문 토큰 하나로 건너뛰므로
    # 테두리 문자만으로 된 값(`git -C {} push`의 `{}`)이 사라져 뒤 인자가 당겨지는 일이 없다(M114 리뷰 라운드 2 차단 1). 읽지 않는 토큰을
    # 벗기지 않으므로 큰 세그먼트도 싸다(리뷰 라운드 3).
    # 토큰 구분자는 공백 · 탭 · 줄바꿈뿐이다 — bash가 단어를 가르는 글자다. .NET의 `\s`는 CR · FF · VT · NBSP 따위도 갈라 sh 사본과 갈렸다(M114 리뷰 라운드 4 권장 2).
    $toks = @($seg -split '[ \t\n]+' | Where-Object { $_.Length -gt 0 })
    # 테두리는 세그먼트마다 배열 한 번으로 벗긴다(M114 재작업 10) — 토큰마다 Strip-Wrap을 부르던 판본은 PS 5.1에서 함수 호출 비용이 토큰 수만큼 들어
    # `git tag -l` + `x `×64000(125KB)이 27초였다(v2.75.0 1.6초).
    $script:st = @(Strip-Wrap $toks)
    # 세그먼트의 git 토큰을 **모두** 차례로 판정한다(M114 리뷰 라운드 6 차단 1 — sh 사본과 같다). 첫 git만 판정하던 판본은 git 앞의
    # 명령 아닌 토큰(`GIT_DIR="/srv/git"` · `(git)` · `"C:\src\git")`)이 테두리를 벗기면 git 꼴이 되어 뒤의 진짜 `git push`를 보지 않았다.
    $script:tagW = $null
    for ($k = 0; $k -lt $toks.Count; $k++) {
        $t = $script:st[$k]
        if (($t.EndsWith('git', [StringComparison]::OrdinalIgnoreCase) -or $t.EndsWith('.exe', [StringComparison]::OrdinalIgnoreCase)) -and $t -match '(^|[\\/])git(\.exe)?$') {
            if (Test-GitWriteAt $toks ($k + 1)) { return $true }
            # 다음 git은 이 git의 서브커맨드 자리부터 찾는다 — 옵션 값으로 건너뛴 토큰은 다시 git 후보로 보지 않는다(M114 리뷰 라운드 8 차단 2 — sh 사본과 같다).
            $k = $script:gitSub - 1
        }
    }
    return $false
}

# git 토큰 다음 자리($i)부터의 토큰을 읽어 그 git 호출이 쓰기인지 판정한다. $toks는 형을 달지 않는다 — `[string[]]`로 받으면 부를 때마다
# 배열을 복사해, 줄마다 git이 든 약 100KB 명령에서 git 수 × 토큰 수만큼 들었다(M114 재작업 7 실측 — pwsh 6초 · PS 5.1 8.7초).
function Test-GitWriteAt($toks, [int]$i) {
    $sub = $null; $script:gitSub = $toks.Count
    while ($i -lt $toks.Count) {
        $t = $script:st[$i]
        if ($t -match '^(-C|-c|--git-dir|--work-tree|--namespace|--super-prefix|--exec-path)$') { $i += 2; continue }
        elseif ($t -like '-*') { $i++; continue }
        else { $sub = $t; $script:gitSub = $i; $i++; break }
    }
    if (-not $sub) { return $false }
    if ($sub -eq 'commit' -or $sub -eq 'push') { return $true }
    if ($sub -eq 'stash') {
        # stash는 하위 서브커맨드로 가른다(M113 · #74) — list·show·create는 읽기, 인자 없음 · 옵션 시작 · 그 밖은 쓰기.
        if ($i -ge $toks.Count) { return $true }
        $t = $script:st[$i]
        # 테두리 머리가 붙은 원문은 읽기로 보지 않는다(M114 재작업 8 — sh 사본과 같다).
        if ($toks[$i] -match '^[({@\[]') { return $true }
        if ($t -ceq 'list' -or $t -ceq 'show' -or $t -ceq 'create') { return $false }
        return $true
    }
    if ($sub -ne 'tag') { return $false }
    # tag의 판정은 그 tag 뒤부터 리다이렉트(또는 세그먼트 끝)까지의 인자 전부로 한다 — 그 범위의 갈래 셋(쓰기 옵션 · 목록 옵션 · 위치 인자)은
    # 세그먼트마다 한 번, 오른쪽에서 왼쪽으로 쌓아 자리마다 둔다(M114 리뷰 라운드 7 차단 2 — sh 사본과 같다). tag마다 끝까지 다시 읽던 판본은
    # 줄마다 `git tag -l`이 든 heredoc에서 tag 수 × 토큰 수가 들어 500줄에 PS 5.1 31초였다. 판정은 끝까지 읽던 판본과 같다.
    # 테두리를 벗겨야 옵션 꼴이 되는 토큰은 위치 인자다(M114 리뷰 라운드 7 차단 1 — `git tag {-d,v1}`은 bash가 `git tag -d v1`로 펼친다).
    if ($null -eq $script:tagW) {
        $n = $toks.Count
        $script:tagW = New-Object bool[] $n; $script:tagL = New-Object bool[] $n; $script:tagP = New-Object bool[] $n
        $a = $false; $l = $false; $p = $false
        for ($j = $n - 1; $j -ge 0; $j--) {
            $raw = $toks[$j]; $t = $script:st[$j]
            # 머리 글자가 `-` · 리다이렉트(`<` `>` `&` 숫자)가 아닌 토큰은 아래 갈래에서 늘 위치 인자다 — 정규식을 건너뛴다(M114 재작업 10).
            if ($t.Length -eq 0 -or '-<>&0123456789'.IndexOf($t[0]) -lt 0) { $p = $true; $script:tagW[$j] = $a; $script:tagL[$j] = $l; $script:tagP[$j] = $p; continue }
            # 테두리를 벗겨야 옵션 · 리다이렉트 꼴이 되는 토큰은 위치 인자다(M114 리뷰 라운드 7 차단 1 · 라운드 8 차단 1 — `{>x}`는 bash에서 낱말 `{`와 리다이렉트다).
            if (($t -like '-*' -and $raw -notlike '-*') -or ($t -match '^([0-9]*[<>]|&>)' -and $raw -notmatch '^([0-9]*[<>]|&>)')) { $p = $true }
            elseif ($t -match '^([0-9]*[<>]|&>)') { $a = $false; $l = $false; $p = $false }
            elseif ($t -match '^(-a|--annotate|-s|--sign|-u|--local-user|-m|--message|-F|--file|-e|--edit|-f|--force|-d|--delete|--create-reflog)$' -or $t -match '^-(m|F|u).+') { $a = $true }
            elseif ($t -match '^(-l|--list|--contains|--no-contains|--points-at|--merged|--no-merged|--column|--no-column|-i|--ignore-case|-v|--verify|--omit-empty)$' -or $t -match '^-n[0-9]*$' -or $t -match '^--sort(=.*)?$' -or $t -match '^--format(=.*)?$') { $l = $true }
            elseif ($t -like '-*') { }
            else { $p = $true }
            $script:tagW[$j] = $a; $script:tagL[$j] = $l; $script:tagP[$j] = $p
        }
    }
    if ($i -ge $toks.Count) { return $false }
    if ($script:tagW[$i]) { return $true }
    if ($script:tagP[$i] -and -not $script:tagL[$i]) { return $true }
    return $false
}

$blockMsg = "tide-guard: '$phase' 단계에서는 git 쓰기(commit·태그 생성/삭제·push·stash 쓰기)가 차단됩니다 — 읽기는 허용됩니다. git 쓰기는 /tide:release 단계에서만 가능합니다."

$blocked = $false
if ($cmd) {
    # 치환을 걷어 낸 조각마다 `&` `|` `;`와 줄바꿈으로 세그먼트를 가른다(M114 — sh 사본과 같다). CR은 가르지 않는다(토큰 글자다). Git Bash의 bash는 단어 안의
    # CR을 지우고 실행하므로 CR이 있으면 CR을 모두 지운 명령을 한 번 더 읽는다 — 하나라도 쓰기면 막는다(M114 재작업 5 · sh 사본과 같다).
    # PowerShell은 CR에서 문장을 끝내고 유니코드 공백 · VT · FF에서 낱말을 가르며 줄 끝 백틱으로 잇는다 — 그 규칙으로 바꾼 명령도 읽는다
    # (M114 리뷰 라운드 5 권장 2 · 토큰은 bash 구분자로만 가르므로 v2.75.0의 `\s` 가르기가 막던 꼴을 이 덧읽기가 막는다).
    $reads = Split-Subst $cmd
    $j = Join-Lines $cmd; if ($j -cne $cmd) { $reads += Split-Subst $j }
    $ps = $cmd -replace '\r', "`n" -replace '`\n', '' -replace '[\f\v\x85\p{Z}]', ' '
    if ($ps -cne $cmd) { $reads += Split-Subst $ps }
    if ($cmd.IndexOf([char]13) -ge 0) {
        $d = $cmd -replace '\r', ''; $reads += Split-Subst $d
        $j = Join-Lines $d; if ($j -cne $d) { $reads += Split-Subst $j }
    }
    # 같은 세그먼트는 한 번만 판정한다(M114 재작업 10) — 치환이 없으면 걷어 낸 조각 · 원문 · 줄로 가르지 않은 원문이 같은 세그먼트를 세 번 낸다.
    $seen = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
    foreach ($piece in $reads) {
        foreach ($seg in ($piece -split '[&|;\n]')) {
            if (-not $seen.Add($seg)) { continue }
            # `git` 낱말이 없는 세그먼트는 쓰기일 수 없다 — 판정 함수를 부르지 않는다(큰 heredoc 명령의 줄마다 드는 비용 · M114 리뷰
            # 라운드 2 사소 4). `-like`는 대소문자를 무시하므로 판정 함수의 git 토큰 꼴보다 넓다(sh 사본은 같은 자리에서 대소문자를 가린다).
            if ($seg -notlike '*git*') { continue }
            if (Test-GitWriteSegment $seg) { $blocked = $true; break }
        }
        if ($blocked) { break }
    }
} else {
    # 보수적 폴백 — **원본**($rawInput)을 훑는다. 정규화 사본을 쓰면 첫 '{' 앞의 git 쓰기가
    # 스캔 범위 밖으로 나간다(위 정규화 블록의 실측).
    if ($rawInput -match 'git[^&|;]*[^a-zA-Z](commit|tag|push|stash)([^a-zA-Z]|$)') { $blocked = $true }
}
if ($blocked) {
    [Console]::Error.WriteLine($blockMsg)
    exit 2
}
exit 0

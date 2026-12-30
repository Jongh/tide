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
# 위치에서만 본다(옵션 값·경로·복합 서브커맨드 이름의 부분일치 무시). tag는 인자 없음이나 목록 옵션(git을 목록 모드에 들게 하는
# 옵션뿐 — M117)과 함께면 목록(읽기), 쓰기 옵션이나 목록 옵션 없는 위치 인자면 생성/삭제(쓰기). 리다이렉트 토큰은 판정 자리에서 걷고,
# 한 낱말 안에서 닫힌 따옴표 · 역슬래시로 감싼 git · 서브커맨드는 푼 값으로 본다(M117). sh 사본과 동일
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

# 한 낱말 안에서 닫힌 따옴표 · 역슬래시 · ANSI-C 따옴표(`$'...'` -- 이스케이프 열은 해독하지 않는다 · M117 재작업 1)를 푼다(M117 — sh 사본 judge_awk의 unq와 같은 규칙). 작은따옴표 안은 그대로, 큰따옴표 안의 역슬래시는
# `"` `\` `$` 백틱 앞에서만 이스케이프다. 따옴표가 닫히지 않으면(낱말 밖으로 이어지면) 원문을 돌려준다. 256글자를 넘는 낱말은 풀지 않는다(명령 낱말이 아니다).
function Get-Unquoted([string]$t) {
    if ($t.Length -gt 256) { return $t }
    $o = New-Object System.Text.StringBuilder; $s = 0; $n = $t.Length
    for ($k = 0; $k -lt $n; $k++) {
        $c = $t[$k]
        if ($s -eq 1) { if ($c -eq [char]39) { $s = 0 } else { [void]$o.Append($c) }; continue }
        if ($s -eq 3) { if ($c -eq [char]39) { $s = 0 } elseif ($c -eq [char]92 -and ($k + 1) -lt $n) { $k++; [void]$o.Append($t[$k]) } else { [void]$o.Append($c) }; continue }
        if ($s -eq 2) {
            if ($c -eq [char]34) { $s = 0; continue }
            if ($c -eq [char]92 -and ($k + 1) -lt $n -and ('"\$`'.IndexOf($t[$k + 1]) -ge 0)) { $k++; [void]$o.Append($t[$k]); continue }
            [void]$o.Append($c); continue
        }
        if ($c -eq [char]36 -and ($k + 1) -lt $n -and ($t[$k + 1] -eq [char]39 -or $t[$k + 1] -eq [char]34)) { $k++; if ($t[$k] -eq [char]39) { $s = 3 } else { $s = 2 }; continue }
        if ($c -eq [char]39) { $s = 1; continue }
        if ($c -eq [char]34) { $s = 2; continue }
        if ($c -eq [char]92) { if (($k + 1) -ge $n) { return $t }; $k++; [void]$o.Append($t[$k]); continue }
        [void]$o.Append($c)
    }
    if ($s -ne 0) { return $t }
    return $o.ToString()
}

# 낱말 안 첫 리다이렉트 글자(`<` `>`)의 자리를 낸다(M117 재작업 1 -- sh 사본 judge_awk의 rpos와 같다). 역슬래시 · 백틱 바로 뒤 글자는 이스케이프된 글자라
# 리다이렉트가 아니다(`x.y=\>` · ``x.y=`>``). 없으면 -1이다.
function Get-RedirPos([string]$r) {
    $n = $r.Length
    for ($k = 0; $k -lt $n; $k++) {
        $c = $r[$k]
        if (-not $script:fin -and ($c -eq [char]92 -or $c -eq [char]96)) { $k++; continue }
        if ($c -eq [char]60 -or $c -eq [char]62) { return $k }
    }
    return -1
}

# 공백 든 경로의 git도 git 토큰이다(M117 재작업 3 -- `& 'C:\Program Files\Git\cmd\git.exe' push`).
function Test-GitToken([string]$s) {
    return (($s.EndsWith('git', [StringComparison]::OrdinalIgnoreCase) -or $s.EndsWith('.exe', [StringComparison]::OrdinalIgnoreCase)) -and $s -match '(^|[\\/])git(\.exe)?$')
}

function Get-MaskedRun([string]$r) {
    if ($r.IndexOfAny($script:maskSet) -lt 0) { return $r }
    return $r.Replace(';', [string][char]4).Replace('&', [string][char]4).Replace('|', [string][char]4).Replace(' ', [string][char]5).Replace("`t", [string][char]5).Replace([string][char]39, [string][char]6).Replace('"', [string][char]6).Replace('<', [string][char]6).Replace('>', [string][char]6).Replace('`', [string][char]6)
}
$script:maskSet = [char[]]@(59, 38, 124, 32, 9, 39, 34, 60, 62, 96)
$script:blankSet = [char[]]@(32, 9)
$script:btSet = [char[]]@(92, 96)
$script:rsvSet = New-Object 'System.Collections.Generic.HashSet[string]' -ArgumentList ([string[]]@('then', 'do', 'else', 'elif', 'if', 'while', 'until', '!', '{', 'time', 'coproc')), ([StringComparer]::Ordinal)
# 낱말 스캐너(M118 -- sh 사본의 scan_awk와 조각 단위로 같은 규칙이다. 규칙 서술은 그 사본의 주석에 있다).
# Get-Scan: one pass of the bash (or PowerShell, $ps) word scanner over a command -- same rules as the sh copy's scan_awk.
# Returns the pieces: each command context (top line, each $( ) / backtick / process substitution) as its own line, with
# quotes removed, separators and blanks inside quotes or after escapes hidden as [char]4 / [char]5, literal quote and
# redirect characters as [char]6, comments and heredoc bodies dropped, and $(( )) / ${ } kept as one placeholder word.
function Get-Scan([string]$cmd, [bool]$ps) {
    if ($ps) { $cmd = $cmd -replace '[\u2018-\u201B]', [string][char]39 -replace '[\u201C-\u201E]', [string][char]34 }
    $out = New-Object 'System.Collections.Generic.List[string]'
    $bufs = New-Object 'System.Collections.Generic.List[System.Text.StringBuilder]'
    $nos = New-Object 'System.Collections.Generic.List[int]'; $cts = New-Object 'System.Collections.Generic.List[char]'; $cts.Add([char]'T')
    $CS = New-Object 'System.Collections.Generic.List[int]'; $CS.Add(0); $CH = New-Object 'System.Collections.Generic.List[int]'; $CH.Add(0)
    $wks = New-Object 'System.Collections.Generic.List[int]'; $cps = New-Object 'System.Collections.Generic.List[bool]'; $cws = New-Object 'System.Collections.Generic.List[bool]'; $tms = New-Object 'System.Collections.Generic.List[int]'; $wk = 0; $cpn = $true; $cpw = $true; $tm = 0
    $rts = New-Object 'System.Collections.Generic.List[bool]'; $rt = $false; $nb = 0; $bke = 0; $bkd = $false; $bkr = 0; $hqf = $false
    $bufs.Add((New-Object System.Text.StringBuilder)); $nos.Add(0)
    $X = New-Object 'System.Collections.Generic.List[char]'; $PC = New-Object 'System.Collections.Generic.List[int]'
    $QW = New-Object 'System.Collections.Generic.List[bool]'; $QN = New-Object 'System.Collections.Generic.List[int]'; $QT = New-Object 'System.Collections.Generic.List[char]'
    $X.Add([char]'T'); $PC.Add(0); $QW.Add($false); $QN.Add(0); $QT.Add([char]0)
    $ws = $true; $no = 0; $cb = $bufs[0]
    $hq = New-Object 'System.Collections.Generic.List[object]'; $ha = $null; $hi = 0
    if ($ps) {
        $cmdSet = [char[]]@(96, 39, 34, 36, 35, 60, 62, 38, 59, 124, 40, 41, 64)
        $esc = [char]96; $lineRe = '[`''"$#<>(@]'
    } else {
        $cmdSet = [char[]]@(92, 96, 39, 34, 36, 35, 60, 62, 38, 59, 124, 40, 41)
        $esc = [char]92; $lineRe = '[\\`''"$#<>(]'
    }
    $sSet = if ($ps) { [char[]]@(39) } else { [char[]]@(39, 96, 92) }
    $dSet = if ($ps) { [char[]]@(34, 96, 36) } else { [char[]]@(34, 92, 36, 96) }
    $aSet = [char[]]@(92, 39, 96)
    $eSet = [char[]]@(125, 123, 92, 39, 34, 36, 96)
    $mSet = [char[]]@(40, 41, 36, 96, 92, 39, 34)
    $rSet = [char[]]@(91, 93, 36, 96, 92, 39, 34)
    $kSet = [char[]]@(35)
    $hSet = [char[]]@(92, 96, 36)

    $pushX = { param($typ) $X.Add([char]$typ); $PC.Add(0); $QW.Add($false); $QN.Add(0); $QT.Add([char]0); $CS.Add(0); $CH.Add(0) }
    $popX = { $tp = $X.Count - 1; $X.RemoveAt($tp); $PC.RemoveAt($tp); $QW.RemoveAt($tp); $QN.RemoveAt($tp); $QT.RemoveAt($tp); $CS.RemoveAt($tp); $CH.RemoveAt($tp) }
    $openCmd = { param($typ) $wks.Add($wk); $cps.Add($cpn); $cws.Add($cpw); $tms.Add($tm); $rts.Add($rt); $cpn = $true; $tm = 0; $rt = $false; $cts.Add([char]$typ); if ($typ -eq 'B') { $nb++ }; $nos.Add($no); $no = 0; $cb = New-Object System.Text.StringBuilder; $bufs.Add($cb); . $pushX $typ; $ws = $true }
    $closeCmd = { $wk = $wks[$wks.Count - 1]; $wks.RemoveAt($wks.Count - 1); $cpn = $cps[$cps.Count - 1]; $cps.RemoveAt($cps.Count - 1); $cpw = $cws[$cws.Count - 1]; $cws.RemoveAt($cws.Count - 1); $tm = $tms[$tms.Count - 1]; $tms.RemoveAt($tms.Count - 1); $rt = $rts[$rts.Count - 1]; $rts.RemoveAt($rts.Count - 1); if ($cts[$cts.Count - 1] -eq [char]'B') { $nb-- }; $cts.RemoveAt($cts.Count - 1); $out.Add($cb.ToString()); $bufs.RemoveAt($bufs.Count - 1); $cb = $bufs[$bufs.Count - 1]; $no = $nos[$nos.Count - 1]; $nos.RemoveAt($nos.Count - 1); . $popX; $ws = $false }
    $qPush = { param($typ) . $pushX $typ; $QW[$QW.Count - 1] = $ws; $QN[$QN.Count - 1] = $cb.Length; $ws = $false }
    # popTo: closes backtick layers until $tn are left, with every layer above them (sh popto).
    $popTo = { param($tn) while ($nb -gt $tn) { $tq = $X[$X.Count - 1]; if ($tq -eq [char]'C' -or $tq -eq [char]'B') { . $closeCmd } else { if ('EMRHQ'.IndexOf($tq) -ge 0) { $no-- }; if ($tq -eq [char]'H') { $ha = $null }; . $popX } } }
    # Backticks (M118 rework 2 -- sh btlv / btk): bash takes one level of \\ \` \$ off the whole text of a backtick layer, whatever
    # sits inside it. With m backslashes before a backtick inside $nb layers, the depth i where m / 2^i is even: i < $nb closes layer
    # i+1, i == $nb is a backtick of the innermost text, none is a literal. A run before another character is cut to what the innermost
    # text keeps ($bkr: read on from there); a backtick is acted on here ($bkd, $k at the backtick).
    $btLv = { param($bm) $be = $bm; $lv = -1; for ($bq = 0; $bq -le $nb; $bq++) { if ($be % 2 -eq 0) { $lv = $bq; break }; $be = [Math]::Floor($be / 2) } }
    $stepBtk = {
        $bkd = $false; $j = $k; while ($j -lt $n -and $r[$j] -eq [char]92) { $j++ }
        $m = $j - $k; $bke = $j; $bkr = $k
        if ($j -ge $n -or $r[$j] -ne [char]96) {
            if ($m -gt 0 -and $j -lt $n) {
                $e = $m; $isd = ($r[$j] -eq [char]36); for ($q = 0; $q -lt $nb; $q++) { if ($isd) { $e = [Math]::Floor($e / 2) } else { $e = [Math]::Floor(($e + 1) / 2) } }
                $bkr = $j - $e
            }
            return
        }
        $bkd = $true; . $btLv $m; $k = $j
        if ($lv -ge 0 -and $lv -lt $nb) { . $popTo $lv; return }
        if ($lv -eq $nb -and ('TCBDEMR'.IndexOf($t) -ge 0 -or ($t -eq [char]'H' -and -not $hqf))) { if ($t -ne [char]'H' -and $no -eq 0) { [void]$cb.Append('_S_') }; . $openCmd 'B'; return }
        if ($no -eq 0) { [void]$cb.Append([char]6) }; if ('TCB'.IndexOf($t) -ge 0) { $ws = $false }
    }
    # case / esac words (M118 rework 1 -- sh cpend / wstart): a `case` word in command position opens a case ... esac in which an
    # unmatched `)` closes a pattern, not the substitution. Command position: layer start, after ; & | ( ), a newline, a reserved word in
    # command position, the options of `time`, or the one name word after `coproc`. $CH walks a counted case (rework 2): 1 the `case`
    # word, 2 the subject, 3 `in`, 4 pattern position (after `in` and after ;; ;& ;;&, until the pattern closing `)`) where only `esac`
    # counts. A redirect target ($rt) is never in command position.
    $isKw = { param($q, $w) $kwHit = ($q + 4 -le $n -and [string]::Equals($r.Substring($q, 4), $w, [StringComparison]::Ordinal) -and ($q + 4 -eq $n -or " `t;&|()<>".IndexOf($r[$q + 4]) -ge 0)) }
    $wStart = {
        param($q)
        $cpw = $cpn; $wk = $q; $cpn = $false
        if ($rt) { $cpw = $false; $rt = $false }
        $tx = $X.Count - 1; $chv = $CH[$tx]
        if ($chv -eq 2 -or $chv -eq 3) { $cpw = $false; return }
        if ($chv -eq 4) { $cpw = $false; . $isKw $q 'esac'; if ($kwHit -and $CS[$tx] -gt 0) { $CS[$tx] = $CS[$tx] - 1; $CH[$tx] = 0 }; return }
        if (-not $cpw) { return }
        if ($q + 4 -lt $n -and [string]::Equals($r.Substring($q, 4), 'case', [StringComparison]::Ordinal) -and ($r[$q + 4] -eq [char]32 -or $r[$q + 4] -eq [char]9)) { $CS[$tx] = $CS[$tx] + 1; $CH[$tx] = 1; return }
        . $isKw $q 'esac'; if ($kwHit -and $CS[$tx] -gt 0) { $CS[$tx] = $CS[$tx] - 1 }
    }
    $cpEnd = {
        param($wd)
        $tx = $X.Count - 1; $chv = $CH[$tx]
        if ($chv -eq 1 -or $chv -eq 2) { $CH[$tx] = $chv + 1; $cpn = $false; return }
        if ($chv -eq 3) { $CH[$tx] = $(if ([string]::Equals($wd, 'in', [StringComparison]::Ordinal)) { 4 } else { 0 }); $cpn = $false; return }
        if ($chv -eq 4) { $cpn = $false; return }
        if (-not $cpw) { $cpn = $false; $tm = 0 }
        elseif ($script:rsvSet.Contains($wd)) { $cpn = $true; $tm = $(if ([string]::Equals($wd, 'time', [StringComparison]::Ordinal)) { 1 } elseif ([string]::Equals($wd, 'coproc', [StringComparison]::Ordinal)) { 2 } else { 0 }) }
        elseif ($tm -eq 1 -and $wd.StartsWith('-', [StringComparison]::Ordinal)) { $cpn = $true } elseif ($tm -eq 2) { $cpn = $true; $tm = 0 } else { $cpn = $false; $tm = 0 }
    }
    # Walks one run r[k..e) (no special characters) word by word, starting with the blank state $ws.
    $stepCase = {
        param($e)
        $p = $k; $wsv = $ws
        while ($p -lt $e) {
            if ($wsv) {
                $q = $p; while ($q -lt $e -and ($r[$q] -eq [char]32 -or $r[$q] -eq [char]9)) { $q++ }
                if ($q -ge $e) { break }
                . $wStart $q; $wsv = $false; $p = $q
            }
            $q = $r.IndexOfAny($script:blankSet, $p); if ($q -lt 0 -or $q -ge $e) { break }
            . $cpEnd $(if ($wk -lt $q) { $r.Substring($wk, $q - $wk) } else { '' })
            $wsv = $true; $p = $q
        }
    }
    $stepDollar = {
        param($inq)
        $d = if ($k + 1 -lt $n) { $r[$k + 1] } else { [char]0 }
        if ($d -eq [char]40) {
            if (-not $ps -and $k + 2 -lt $n -and $r[$k + 2] -eq [char]40) { if ($no -eq 0) { [void]$cb.Append('_A_') }; . $pushX 'M'; $no++; $k += 3; return }
            if ($no -eq 0) { [void]$cb.Append('_S_') }; . $openCmd 'C'; $k += 2; return
        }
        if ($d -eq [char]123) { if ($no -eq 0) { [void]$cb.Append('_E_') }; . $pushX 'E'; $no++; $k += 2; return }
        if (-not $ps -and $d -eq [char]91) { if ($no -eq 0) { [void]$cb.Append('_A_') }; . $pushX 'R'; $no++; $k += 2; return }
        if (-not $inq -and -not $ps -and ($d -eq [char]39 -or $d -eq [char]34)) { . $qPush $(if ($d -eq [char]39) { 'A' } else { 'D' }); $k += 2; return }
        if ($no -eq 0) { [void]$cb.Append('$') }; $k++
    }
    $addHd = {
        param($j)
        $tb = $false; $q = $false; $dl = New-Object System.Text.StringBuilder
        if ($j -lt $n -and $r[$j] -eq [char]45) { $tb = $true; $j++ }
        while ($j -lt $n -and ($r[$j] -eq [char]32 -or $r[$j] -eq [char]9)) { $j++ }
        while ($j -lt $n) { $hx = $r[$j]; if ($hx -eq [char]32 -or $hx -eq [char]9 -or (';&|<>()').IndexOf($hx) -ge 0) { break }; if ($hx -eq [char]39 -or $hx -eq [char]34 -or $hx -eq [char]92) { $q = $true } else { [void]$dl.Append($hx) }; $j++ }
        if ($dl.Length -gt 0) { $hq.Add(@($dl.ToString(), $tb, (-not $q))) }
    }
    $lines = $cmd.Split([char]10)
    for ($li = 0; $li -lt $lines.Length; $li++) {
        $r = $lines[$li]; $st = 0; $bke = 0; $hqf = $false
        $t = $X[$X.Count - 1]
        # a heredoc ends on its delimiter line even inside a substitution its body opened (M118 rework 2 -- sh copy)
        if ($null -ne $ha -and $t -ne [char]'H') {
            $q = $X.Count - 1; while ($q -gt 0 -and $X[$q] -ne [char]'H') { $q-- }
            if ($X[$q] -eq [char]'H') {
                $u = $r.TrimEnd([char]13); if ($ha[$hi][1]) { $u = $u.TrimStart([char]9) }
                if ([string]::Equals($u, $ha[$hi][0], [StringComparison]::Ordinal)) { while ($X.Count - 1 -gt $q) { $tq = $X[$X.Count - 1]; if ($tq -eq [char]'C' -or $tq -eq [char]'B') { . $closeCmd } else { if ('EMRQ'.IndexOf($tq) -ge 0) { $no-- }; . $popX } }; $t = [char]'H' }
            }
        }
        if ($t -eq [char]'H') {
            $u = $r.TrimEnd([char]13); if ($ha[$hi][1]) { $u = $u.TrimStart([char]9) }
            if ([string]::Equals($u, $ha[$hi][0], [StringComparison]::Ordinal)) { $hi++; if ($hi -ge $ha.Count) { . $popX; $no--; $ha = $null }; continue }
            $ct = $cts[$cts.Count - 1]; $hd0 = $ha[$hi][0]
            if (($ct -eq [char]'C' -or $ct -eq [char]'B') -and $u.Length -gt $hd0.Length -and $u.StartsWith($hd0, [StringComparison]::Ordinal) -and $u[$hd0.Length] -eq $(if ($ct -eq [char]'C') { [char]41 } else { [char]96 })) {
                $st = $r.Length - $r.TrimStart([char]9).Length; if (-not $ha[$hi][1]) { $st = 0 }
                $st += $hd0.Length; . $popX; $no--; $ha = $null
            } elseif (-not $ha[$hi][2]) { if ($nb -eq 0) { continue }; $hqf = $true }
        } elseif ($t -eq [char]'Q') {
            if ($r.Length -ge 2 -and $r[0] -eq $QT[$QT.Count - 1] -and $r[1] -eq [char]'@') { . $popX; $no--; $st = 2 }
            elseif ($QT[$QT.Count - 1] -ne [char]34) { continue }
        } elseif ($X.Count -eq 1 -and $hq.Count -eq 0 -and $cb.Length -eq 0 -and $r -notmatch $lineRe) { $out.Add($r); continue }
        $n = $r.Length; $cont = $false
        $k = $st
        if (-not $ws) { $wk = $st }
        while ($k -lt $n) {
            $c = $r[$k]; $t = $X[$X.Count - 1]; $top = $X.Count - 1
            if (-not $ps -and $nb -gt 0 -and $k -ge $bke -and ($c -eq [char]92 -or $c -eq [char]96) -and $t -ne [char]'K' -and $t -ne [char]'Q') {
                if ($ws -and 'TCB'.IndexOf($t) -ge 0) { . $wStart $k; $ws = $false }
                . $stepBtk; if ($bkd) { $k++; continue }
                if ($bkr -gt $k) { $k = $bkr; continue }
            }
            if ($t -eq [char]'T' -or $t -eq [char]'C' -or $t -eq [char]'B') {
                $j = $r.IndexOfAny($cmdSet, $k)
                if ($j -lt 0) { $j = $n }
                if ($j -gt $k) {
                    if (-not $ps) { . $stepCase ($j) }
                    # Substring으로 넘긴다(M118) -- pwsh 7은 Append(string, int, int)를 부를 때마다 줄 전체를 복사해 큰 한 줄 명령이 제곱으로 느려졌다.
                    if ($no -eq 0) { [void]$cb.Append($r.Substring($k, $j - $k)) }
                    $lc = $r[$j - 1]; $ws = ($lc -eq [char]32 -or $lc -eq [char]9); $k = $j; continue
                }
                if (-not $ps -and $ws -and ';&|()<>'.IndexOf($c) -lt 0) { . $wStart $k }
                if ($c -eq $esc) { if ($k -eq $n - 1) { $cont = $true; break }; $k++; if ($no -eq 0) { [void]$cb.Append((Get-MaskedRun ([string]$r[$k]))) }; $ws = $false; $k++; continue }
                if ($c -eq [char]96) { if ($no -eq 0) { [void]$cb.Append('_S_') }; . $openCmd 'B'; $k++; continue }
                if ($c -eq [char]39 -or $c -eq [char]34) { . $qPush $(if ($c -eq [char]39) { 'S' } else { 'D' }); $k++; continue }
                if ($c -eq [char]36) { $ws = $false; . $stepDollar $false; continue }
                if ($c -eq [char]35) {
                    # a comment inside backticks ends at the first backtick that closes a layer
                    if ($ws) {
                        if ($nb -gt 0) {
                            for ($j = $k + 1; $j -lt $n; $j++) { if ($r[$j] -eq [char]92 -or $r[$j] -eq [char]96) { $i2 = $j; while ($i2 -lt $n -and $r[$i2] -eq [char]92) { $i2++ }; if ($i2 -lt $n -and $r[$i2] -eq [char]96) { . $btLv ($i2 - $j); if ($lv -ge 0 -and $lv -lt $nb) { break } }; $j = $i2 } }
                            if ($j -lt $n) { $k = $j; continue }
                        }
                        break
                    }
                    if ($no -eq 0) { [void]$cb.Append($c) }; $k++; continue
                }
                $nx = if ($k + 1 -lt $n) { $r[$k + 1] } else { [char]0 }
                if ($c -eq [char]60) {
                    if ($ps -and $nx -eq [char]35) { . $pushX 'K'; $k += 2; continue }
                    if (-not $ps -and $nx -eq [char]40) { if ($no -eq 0) { [void]$cb.Append('_S_') }; . $openCmd 'C'; $k += 2; continue }
                    if (-not $ps -and $nx -eq [char]60) {
                        if ($k + 2 -lt $n -and $r[$k + 2] -eq [char]60) { if ($no -eq 0) { [void]$cb.Append('<<<') }; $k += 3; $ws = $true; $rt = $true; continue }
                        . $addHd ($k + 2); if ($no -eq 0) { [void]$cb.Append('<<') }; $k += 2; $ws = $true; $rt = $true; continue
                    }
                    if ($no -eq 0) { [void]$cb.Append($c) }; if ($nx -eq [char]38) { $k++ }; $ws = $true; $rt = $true; $k++; continue
                }
                if ($c -eq [char]62) {
                    if (-not $ps -and $nx -eq [char]40) { if ($no -eq 0) { [void]$cb.Append('_S_') }; . $openCmd 'C'; $k += 2; continue }
                    if ($no -eq 0) { [void]$cb.Append($c) }; if ($nx -eq [char]38 -or $nx -eq [char]124) { $k++ }; $ws = $true; $rt = $true; $k++; continue
                }
                if ($c -eq [char]38) { if ($nx -ne [char]62) { if ($no -eq 0) { [void]$cb.Append($c) }; $cpn = $true; $rt = $false }; $ws = $true; $k++; continue }
                if ($c -eq [char]59 -or $c -eq [char]124) {
                    if ($no -eq 0) { [void]$cb.Append($c) }; $ws = $true; $cpn = $true; $rt = $false
                    if ($c -eq [char]59 -and $CS[$top] -gt 0 -and ($nx -eq [char]59 -or $nx -eq [char]38)) { $CH[$top] = 4 }
                    $k++; continue
                }
                if ($c -eq [char]40) {
                    if (-not $ps -and $ws -and $nx -eq [char]40) { if ($no -eq 0) { [void]$cb.Append('_A_') }; . $pushX 'M'; $no++; $k += 2; continue }
                    if ($t -eq [char]'C' -and $CH[$top] -ne 4) { $PC[$top] = $PC[$top] + 1 }
                    if ($no -eq 0) { [void]$cb.Append($c) }; $ws = $true; $cpn = $true; $rt = $false; $k++; continue
                }
                if ($c -eq [char]41) {
                    if ($CH[$top] -eq 4) { $CH[$top] = 0 }
                    elseif ($t -eq [char]'C') {
                        if ($PC[$top] -gt 0) { $PC[$top] = $PC[$top] - 1 }
                        elseif ($CS[$top] -eq 0) { . $closeCmd; $k++; continue }
                    }
                    if ($no -eq 0) { [void]$cb.Append($c) }; $ws = $true; $cpn = $true; $rt = $false; $k++; continue
                }
                if ($ps -and $c -eq [char]64 -and $k + 2 -eq $n -and ($nx -eq [char]39 -or $nx -eq [char]34)) { if ($no -eq 0) { [void]$cb.Append('_H_') }; . $pushX 'Q'; $QT[$QT.Count - 1] = $nx; $no++; $k = $n; continue }
                if ($no -eq 0) { [void]$cb.Append($c) }; $ws = $false; $k++; continue
            }
            if ($t -eq [char]'S' -or $t -eq [char]'D' -or $t -eq [char]'A') {
                $set = if ($t -eq [char]'S') { $sSet } elseif ($t -eq [char]'D') { $dSet } else { $aSet }
                $j = $r.IndexOfAny($set, $k); if ($j -lt 0) { $j = $n }
                if ($j -gt $k) { if ($no -eq 0) { [void]$cb.Append((Get-MaskedRun $r.Substring($k, $j - $k))) }; $k = $j; continue }
                $nx = if ($k + 1 -lt $n) { $r[$k + 1] } else { [char]0 }
                if ((($t -eq [char]'S' -or $t -eq [char]'A') -and $c -eq [char]39) -or ($t -eq [char]'D' -and $c -eq [char]34)) {
                    if ($ps -and $t -ne [char]'A' -and $nx -eq $c) { if ($no -eq 0) { [void]$cb.Append([char]6) }; $k += 2; continue }
                    if ($QW[$top] -and $no -eq 0 -and $cb.Length -eq $QN[$top] -and ($k -eq $n - 1 -or " `t;&|".IndexOf($nx) -ge 0)) { [void]$cb.Append([char]6) }
                    . $popX; $k++; continue
                }
                if ($c -eq [char]96 -and $t -ne [char]'D') { if ($no -eq 0) { [void]$cb.Append([char]6) }; $k++; continue }
                if ($c -eq [char]92 -and $t -eq [char]'S') { if ($no -eq 0) { [void]$cb.Append($c) }; $k++; continue }
                if ($t -eq [char]'A') { if ($k -lt $n - 1) { $k++; if ($no -eq 0) { [void]$cb.Append((Get-MaskedRun ([string]$r[$k]))) } }; $k++; continue }
                if (-not $ps -and $c -eq [char]92) {
                    if ($k -eq $n - 1) { $cont = $true; break }
                    if ('$`"\'.IndexOf($nx) -ge 0) { $k++; if ($no -eq 0) { [void]$cb.Append((Get-MaskedRun ([string]$r[$k]))) } } elseif ($no -eq 0) { [void]$cb.Append($c) }
                    $k++; continue
                }
                if ($ps -and $c -eq [char]96) { if ($k -lt $n - 1) { $k++; if ($no -eq 0) { [void]$cb.Append((Get-MaskedRun ([string]$r[$k]))) } }; $k++; continue }
                if ($c -eq [char]36) { . $stepDollar $true; continue }
                if ($no -eq 0) { [void]$cb.Append('_S_') }; . $openCmd 'B'; $k++; continue
            }
            if ($t -eq [char]'K') { $j = $r.IndexOf([char]35, $k); if ($j -lt 0) { $k = $n; continue }; if ($j + 1 -lt $n -and $r[$j + 1] -eq [char]62) { . $popX; $ws = $true; $k = $j + 2 } else { $k = $j + 1 }; continue }
            if ($t -eq [char]'E') {
                $j = $r.IndexOfAny($eSet, $k); if ($j -lt 0) { $k = $n; continue }; if ($j -gt $k) { $k = $j; continue }
                # PowerShell ${...} is a braced variable name: only an unescaped } ends it (M118 rework 2)
                if ($ps) { if ($c -eq [char]96) { $k += 2 } elseif ($c -eq [char]125) { . $popX; $no--; $k++ } else { $k++ }; continue }
                if ($c -eq [char]125) { if ($PC[$top] -gt 0) { $PC[$top] = $PC[$top] - 1 } else { . $popX; $no-- }; $k++; continue }
                if ($c -eq [char]123) { $PC[$top] = $PC[$top] + 1; $k++; continue }
                if ($c -eq [char]92) { $k += 2; continue }
                if ($c -eq [char]39 -and -not $ps) { . $qPush 'S'; $k++; continue }
                if ($c -eq [char]39) { $k++; continue }
                if ($c -eq [char]34) { . $qPush 'D'; $k++; continue }
                if ($c -eq [char]36) { . $stepDollar $true; continue }
                if (-not $ps) { if ($no -eq 0) { [void]$cb.Append('_S_') }; . $openCmd 'B' }; $k++; continue
            }
            if ($t -eq [char]'R') {
                # arithmetic ($[ ], $(( )), (( ))): quotes and backslashes hide their brackets as in ${ } (M118 rework 2)
                $j = $r.IndexOfAny($rSet, $k); if ($j -lt 0) { $k = $n; continue }; if ($j -gt $k) { $k = $j; continue }
                if ($c -eq [char]91) { $PC[$top] = $PC[$top] + 1; $k++; continue }
                if ($c -eq [char]93) { if ($PC[$top] -gt 0) { $PC[$top] = $PC[$top] - 1 } else { . $popX; $no--; $ws = $false }; $k++; continue }
                if ($c -eq [char]92) { $k += 2; continue }
                if ($c -eq [char]39) { . $qPush 'S'; $k++; continue }
                if ($c -eq [char]34) { . $qPush 'D'; $k++; continue }
                if ($c -eq [char]36) { . $stepDollar $true; continue }
                if ($no -eq 0) { [void]$cb.Append('_S_') }; . $openCmd 'B'; $k++; continue
            }
            if ($t -eq [char]'M') {
                $j = $r.IndexOfAny($mSet, $k); if ($j -lt 0) { $k = $n; continue }; if ($j -gt $k) { $k = $j; continue }
                if ($c -eq [char]40) { $PC[$top] = $PC[$top] + 1; $k++; continue }
                if ($c -eq [char]41) { if ($PC[$top] -gt 0) { $PC[$top] = $PC[$top] - 1 } else { if ($k + 1 -lt $n -and $r[$k + 1] -eq [char]41) { $k++ }; . $popX; $no--; $ws = $false }; $k++; continue }
                if ($c -eq [char]92) { $k += 2; continue }
                if ($c -eq [char]39) { . $qPush 'S'; $k++; continue }
                if ($c -eq [char]34) { . $qPush 'D'; $k++; continue }
                if ($c -eq [char]36) { . $stepDollar $true; continue }
                if ($no -eq 0) { [void]$cb.Append('_S_') }; . $openCmd 'B'; $k++; continue
            }
            # H / Q: expanding heredoc or here-string body
            if ($hqf) { $j = $r.IndexOfAny($script:btSet, $k + 1); if ($j -lt 0) { $k = $n } else { $k = $j }; continue }
            $j = $r.IndexOfAny($hSet, $k); if ($j -lt 0) { $k = $n; continue }; if ($j -gt $k) { $k = $j; continue }
            if ((-not $ps -and $c -eq [char]92) -or ($ps -and $c -eq [char]96)) { $k += 2; continue }
            if ($c -eq [char]36) { if ($k + 1 -lt $n -and ($r[$k + 1] -eq [char]40 -or (-not $ps -and $r[$k + 1] -eq [char]123))) { . $stepDollar $true } else { $k++ }; continue }
            if (-not $ps) { . $openCmd 'B' }; $k++; continue
        }
        if ($cont) { continue }
        $t = $X[$X.Count - 1]
        if ($t -eq [char]'T' -or $t -eq [char]'C' -or $t -eq [char]'B') {
            if (-not $ps -and -not $ws) { . $cpEnd $(if ($wk -lt $n) { $r.Substring($wk, $n - $wk) } else { '' }) }
            $out.Add($cb.ToString()); [void]$cb.Clear(); $ws = $true; $cpn = $true; $rt = $false
            if ($hq.Count -gt 0) { $ha = $hq.ToArray(); $hq.Clear(); $hi = 0; . $pushX 'H'; $no++ }
        } elseif (($t -eq [char]'S' -or $t -eq [char]'D' -or $t -eq [char]'A') -and $no -eq 0) { [void]$cb.Append([char]5) }
    }
    for ($d = $bufs.Count - 1; $d -ge 0; $d--) { $out.Add($bufs[$d].ToString()) }
    return ,$out.ToArray()
}

# bag reading (M119 -- rf-158; the spec is the bag-reading paragraph of docs/conventions.md, tide-guard hook section).
# Runs only when no reading above found a write. It does not count nesting: it reads the command as a row of words and
# takes a git word followed anywhere by commit / push / tag / stash as a write candidate, and blocks the candidate only
# when the command holds a construct outside the trusted set (an uncertainty mark). Commands of trusted constructs only
# keep the verdict above.
#   words: split at space, tab, CR, LF, VT, FF, ( ) { } ; & | < > and every byte or character outside ASCII. Quote
#     characters and a $ right before one are dropped without splitting, so are the curly quotes U+2018..U+201E;
#     backslashes are dropped when words are compared. A command with a CR is read again with every CR dropped.
#     A command with a backtick is read twice (split at the backtick, and joined across it); a command with a line
#     continuation is read twice (joined -- a backslash after an even run of backslashes -- and not joined), and any
#     reading that finds a candidate counts. A word longer than 64 characters is never a write word.
#   read exceptions: tag as the last word when nothing but blanks (space, tab, CR) stands between it and the end of the
#     command or one of ; | ) newline or an & not followed by > -- a quote, a curly quote, { } ( < > VT FF, a backtick
#     (PowerShell escapes the next character with it; only a backtick that is the last character of the command ends it)
#     or a character outside ASCII there is a tag name the word rule dropped or split (git tag "{}", git tag + Hangul,
#     1|%{git tag `;}) (M119 rework 2 -- review blocker 1; rework 3 -- review round 2 blocker 2); stash followed by list / show / create; tag followed by a run of - words that
#     reaches a list option (-l --list -v --verify --contains --no-contains --points-at --merged --no-merged -n -nN)
#     through options that take no value (-a --annotate -s --sign --no-sign -f --force -i --ignore-case --omit-empty
#     -e --edit --create-reflog) and --name=value words only (git tag -m -l v1 makes tag v1 with the message -l).
#     A ; & | ( ) { } backtick or newline between the two words ends the run, and so does a word that a curly quote or a
#     character outside ASCII touches (inside it, or right before it with nothing between): bash keeps them in the word, so
#     git tag U+00E9-l HEAD makes the tag U+00E9-l; such a word is no stash subcommand either (M119 rework 2).
#   clean words: an exception holds only on clean words -- the write word, the stash subcommand and every word of the
#     tag run. A word is clean when only blanks (and a curly quote or a character outside ASCII right before it) stand
#     between it and the word before, no quote, backslash or backtick was dropped inside it, and it is made of
#     - A-Z a-z 0-9 . _ / : = + % ^ only. Otherwise the shell argument there need not be the bag word: a redirect target
#     (1|%{git stash > list}), a space inside quotes (git tag --message="a -l" v1) (M119 rework 3 -- review round 2
#     blocker 1).
#   trusted set: plain words, balanced '...' and "...", backslash escapes other than a line continuation, ; && || | &,
#     redirections that start after a blank, a digit or an operator, a # comment at the start of a word (after the start,
#     a blank, a tab, a newline or ; & |), newlines.
#   uncertainty marks: $( ` ${ $[ $' << <# @' @" , a line continuation, < or > glued to a word, ( or ) outside quotes,
#     a reserved word standing alone outside quotes (case esac if then else elif fi for while until do done select
#     function { } coproc time ! [[ ]]), a quote left open at the end of the command, a # glued to what comes before it
#     (PowerShell opens a comment right after a quote, ] } $x.y, VT, FF or CR), and PowerShell's stop-parsing --%;
#     any { or } (a PowerShell script block glued to a word: try{git push}), an empty '' or "" (Windows PowerShell 5.1
#     drops an empty argument to a native program: git '' push) and a " inside '...' (5.1 passes it raw and git's
#     command line drops it: git 'pu"sh') (M119 rework 2 -- review blocker 2).
#     a variable or parameter $ followed by an ASCII letter, digit or one of _ @ * # ? ! - (an empty or unset value drops the
#     argument: git $null push, git $env:X push, git "$x" push in 5.1) (M119 rework 3 -- review round 2 recommendation 3).
#     $ followed by $ ^ or a character outside ASCII (PowerShell variables: git $$ push runs git push), an @ that starts a
#     word and is followed by a word character (a PowerShell splat drops the argument: git @x push), and a comma next to a
#     blank, an operator or the start or end of a line (Windows PowerShell 5.1 reads it as the array operator: git -C . ,push
#     runs git -C . push) (M120).
#   deletion readings (sh copy: dl and dlall): a command with a mark is also read with every construct deleted that a shell
#     can turn into nothing inside a word, once by the bash rule and once by the PowerShell rule (Get-BagDel): git push$x,
#     git pu$(x)sh, git pu"$x"sh, git$x push (bash) and git -C . ,push (5.1) run the write (M120). A deletion reading is read
#     only if it differs from the command; Test-BagRead's prefilter then asks for a git word and a write word.
#   piece reading (sh copy: pcs; here Test-BagPiece): a command with a $( ${ or backtick is also read for a write word or
#     git cut by substitutions, without following quotes, comments or nesting: a piece of the word stands right before an
#     opener, and the rest of it right after a closer that may match (any later ) for $( , any later } for ${ , any later
#     backtick for a backtick), through any number of openers and closers. The write word must come after a git word (whole
#     or cut). A write word right before a $( or ${ counts too, and in such a command so does one with a $ name in or beside
#     it. The read exceptions do not hold for such a word: git tag$(x) -l is blocked (M121 -- it replaces the span reading
#     of M120, which followed the quotes, comments and nesting of each shell).
# Same rules as the sh copy's bag_awk: Get-BagToks lists the words, Test-Bag1 finds a candidate, Test-Bag reads both ways,
# Test-BagMark finds a mark.
$script:bagRsv = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
foreach ($w in 'case esac if then else elif fi for while until do done select function { } coproc time ! [[ ]]'.Split(' ')) { [void]$script:bagRsv.Add($w) }
$script:bagLo = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
foreach ($w in '-l --list -v --verify --contains --no-contains --points-at --merged --no-merged'.Split(' ')) { [void]$script:bagLo.Add($w) }
$script:bagTs = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
foreach ($w in '-a --annotate -s --sign --no-sign -f --force -i --ignore-case --omit-empty -e --edit --create-reflog'.Split(' ')) { [void]$script:bagTs.Add($w) }
$script:bagTailRe = [regex]'\G[ \t\r]*(?:[;|)\n]|&(?!>)|$)'
# a read exception holds only on clean words (sh copy: TD and SF): nothing but blanks, curly quotes (U+0003) and characters outside
# ASCII between the word and the word before it (those two count only right before the word: $w[2]),
# and the word holds only these characters -- no dropped quote, backslash, backtick, $ * ? [ ~ , @ (M119 rework 3)
$script:bagSafeRe = [regex]'^[-A-Za-z0-9._/:=+%^]+\z'
$script:bagGapRe = [regex]'^[ \t\u0003\u0080-\uFFFF]*\z'
function Get-BagToks([string]$s, [bool]$join) {
    # curly quotes U+2018..U+201E are dropped without splitting like ASCII quotes (pwsh joins them inside a word) (M119 rework 1).
    # Quotes become U+0001 (a U+0001 already there becomes U+0002) and are dropped from each word, so the text after the
    # last word still shows them: $script:bagTx says something other than a blank came before the end of the command or one
    # of ; & | ) < > backtick newline -- tag as the last word is a read only without it (M119 rework 2).
    # Curly quotes become U+0003 instead (a U+0003 already there becomes U+0002): a word holding one, or right after a
    # character outside ASCII, is dirty (third item) -- bash keeps them in the word (git tag U+00E9-l HEAD makes a tag), so
    # a dirty word ends the tag run and is no stash subcommand (M119 rework 2)
    $p = $s.Replace([char]1, [char]2).Replace([char]3, [char]2) -replace '\$(?=[''"])', '' -replace '[''"]', [string][char]1 -replace '[\u2018-\u201E]', [string][char]3
    # a backtick that is the last character of the command ends it in both shells (sh copy: the same rule) (M119 rework 3)
    if ($p.EndsWith('`', [StringComparison]::Ordinal)) { $p = $p.Substring(0, $p.Length - 1) + ' ' }
    if ($join) { $re = '[^ \t\r\n\v\f(){};&|<>\u0080-\uFFFF]+|[;&|(){}\n\r]' } else { $re = '[^ \t\r\n\v\f(){};&|<>`\u0080-\uFFFF]+|[;&|(){}\n\r`]' }
    $out = New-Object 'System.Collections.Generic.List[object]'
    $b = $false; $le = 0; $pw = 0; $script:bagP = $p
    foreach ($m in [regex]::Matches($p, $re)) {
        $t = $m.Value
        if ($t.Length -eq 1 -and ';&|(){}`'.IndexOf($t[0]) -ge 0 -or $t -eq "`n" -or $t -eq "`r") { $b = $true; continue }
        $d = $false
        if ($t.IndexOf([char]3) -ge 0) { $d = $true; $t = $t.Replace([string][char]3, '') }
        if ($t.IndexOf([char]1) -ge 0) { $t = $t.Replace([string][char]1, '') }
        if ($t.Length -eq 0) { continue }
        if ($m.Index -gt 0 -and [int]$p[$m.Index - 1] -ge 128) { $d = $true }
        if ($join -and $t.IndexOf('`') -ge 0) { $t = $t.Replace('`', ''); if ($t.Length -eq 0) { $b = $true; continue }; $b = $true }
        # the tail starts after the last word itself: a lone backtick after it is no end of the command (M119 rework 3 -- review blocker 2)
        $le = $m.Index + $m.Length
        $out.Add(@($t, $b, $d, $m, $pw)); $b = $false; $pw = $le
    }
    $script:bagTx = -not $script:bagTailRe.Match($p, $le).Success
    return ,$out
}
# Get-BagDel -- the command with every construct deleted that the shell ($ps false: bash, true: PowerShell) can turn into
# nothing inside a word (sh copy: dl, one line at a time -- no class here crosses a line) (M120). A construct becomes a
# [char]1 mark first and the marks go at the end, so each construct is found where it stands (deleting one outright would
# glue the text after it onto a name before it); a $( ) becomes [char]2 (bagDelSub), every other construct [char]1. A pass marks the innermost substitutions; nested ones go from the inside
# out, eight passes at most, as in the sh copy. The alternatives start with different characters after the $, so the
# first that matches is the only one. The patterns are the sh copy's, which keeps them free of a top-level alternation
# (mawk runs such a gsub in time quadratic in the line -- M120 T06).
# bagDelSub and the ${ } of bagDelBash take a quoted string whole and stop at a backslash, a backtick, a # (bagDelSub only)
# or (inside a double-quoted string) a $, and the ${ } of bagDelPs stops at a backtick (PowerShell escapes the } with it):
# such a substitution is left to the piece reading (M120 rework 3, M121). Every pattern stops at the next opener of its
# own kind (bagDelTick at an escaped backtick, bagDelPs at a {, which PowerShell rejects in the name of a ${ }), so a line
# of openers that nothing closes is read once, not once from each (M121 rework 3 -- review round 2 blocker 1).
$script:bagDelSub = [regex]'\$\((?:[^()''"\\#`\n]|''[^''\n]*''|"[^"\\$`\n]*")*\)'
$script:bagDelBash = [regex]'\$(?:\{(?:[^}''"\\`$\n]|''[^''\n]*''|"[^"\\$`\n]*")*\}|[0-9@*#?$!-]|[A-Za-z_][A-Za-z0-9_]*)'
$script:bagDelTick = [regex]'`(?:[^`\\\n]|\\[^`\n])*`'
$script:bagDelPs = [regex]'\$(?:\{[^{}`\n]*\}|[$^?]|(?:[A-Za-z0-9_:]|[^ -~\t\r\n])(?:[A-Za-z0-9_:?]|[^ -~\t\r\n])*)'
$script:bagDelMark = [string][char]1
$script:bagDelSubMark = [string][char]2
function Get-BagDel([string]$s, [bool]$ps) {
    $re = $(if ($ps) { $script:bagDelPs } else { $script:bagDelBash })
    for ($i = 0; $i -lt 8; $i++) {
        $n = $re.Replace($script:bagDelSub.Replace($s, $script:bagDelSubMark), $script:bagDelMark)
        if (-not $ps) { $n = $script:bagDelTick.Replace($n, $script:bagDelMark) }
        if ([string]::Equals($n, $s, [StringComparison]::Ordinal)) { break }
        $s = $n
    }
    return $s
}
# Get-BagDelFin -- the marks of Get-BagDel ([char]1 and [char]2) go, and by the PowerShell rule a comma next to a blank or the start or end of a line
# too (sh copy: dlfn)
function Get-BagDelFin([string]$s, [bool]$ps) {
    $s = $s.Replace($script:bagDelMark, '').Replace($script:bagDelSubMark, '')
    if (-not $ps) { return $s }
    return ($s -creplace '(?m)(?<=^|[ \t]),|,(?=[ \t]|$)', '')
}
# Test-BagPiece S PS -- the piece reading of S by the bash rule ($ps false) or the PowerShell rule; says whether it finds a
# write (sh copy: pcs and pcf, which read the same rule by character) (M121). No quote, comment or nesting is followed:
# every ) } or backtick is taken as a closer of every opener of its kind that stands before it. The text is first rewritten:
# an opener becomes [char]3 ($( ) or [char]4 (${ ), a $ name of the rule and a comma next to a blank or the start or end of
# a line become the mark [char]1, and what a word loses (quotes, a $ that opens nothing, by the PowerShell rule a backtick)
# goes; a backslash stays because git counts after one (and with it dropped). A run of backslashes and marks is squeezed
# to at most four characters: only whether it holds a mark, holds a backslash and ends in a mark counts, and bagPieceRe
# starts after every backslash, so a long run cost its length squared (M121 rework 2 -- review round 1 blocker 1). Then bagPieceRe finds the fragments (runs without a separator, an
# opener or a closer) that can matter: one that ends at an opener, one right after a closer, a whole git and a whole write
# word. $a holds, for a kind of opener and a rest of a word, that the start of the word stood right before such an opener
# (! in front: git); a fragment after a closer of that kind goes on with it. $gs: git itself was cut, marked or right
# before $( or ${, so a plain write word after it counts too.
$script:bagPieceName = @([regex]'\$(?:[0-9@*#?$!-]|[A-Za-z_][A-Za-z0-9_]*)', [regex]'\$(?:[$^?]|(?:[A-Za-z0-9_:]|[^ -~\t\r\n\x0B\x0C])(?:[A-Za-z0-9_:?]|[^ -~\t\r\n\x0B\x0C])*)')
$script:bagPieceRe = [regex]((
    '(?<=(?<l>\A|[@\\/]))(?<f>(?:[\x01\\]*[A-Za-z.]){0,7}[\x01\\]*)(?=(?<r>[\x03\x04`]))',
    '(?<=(?<l>[)}`]))(?<f>(?:[\x01\\]*[A-Za-z.]){1,7}[\x01\\]*)(?=(?<r>[@]|\z))',
    '(?<=(?<l>\A|[@\\/]))(?<f>[\x01\\]*(?:[Gg][\x01\\]*[Ii][\x01\\]*[Tt](?:[\x01\\]*\.(?:[\x01\\]*[Ee](?:[\x01\\]*[Xx](?:[\x01\\]*[Ee])?)?)?)?|c[\x01\\]*o[\x01\\]*m[\x01\\]*m[\x01\\]*i[\x01\\]*t|p[\x01\\]*u[\x01\\]*s[\x01\\]*h|t[\x01\\]*a[\x01\\]*g|s[\x01\\]*t[\x01\\]*a[\x01\\]*s[\x01\\]*h)[\x01\\]*)(?=(?<r>[@]|\z))'
    ) -join '|').Replace('@', ' \t\r\n\x0B\x0C(){};&|<>`\x03\x04\x80-\uFFFF')
$script:bagPieceWords = @('commit', 'push', 'tag', 'stash')
function Test-BagPiece([string]$s, [bool]$ps) {
    $z = $s.Replace([char]3, [char]5).Replace([char]4, [char]5).Replace([char]2, [char]1)
    $z = $script:bagPieceName[[int]$ps].Replace($z, $script:bagDelMark)
    $z = $z.Replace('$(', [string][char]3).Replace('${', [string][char]4)
    # the comma is looked at before the backticks go: in push,`` it does not touch the end of the line (as in the sh copy)
    if ($z.IndexOfAny($(if ($ps) { [char[]]@(3, 4) } else { [char[]]@(3, 4, 96) })) -lt 0) { return $false }
    if ($z.IndexOf([char]44) -ge 0) { $z = $z -creplace '(?m)(?<=^|[ \t]),|,(?=[ \t]|$)', $script:bagDelMark }
    if ($ps) { $z = $z.Replace('`', '') }
    $z = $z -creplace '["''$\u2018-\u201E]', ''
    if ($z.IndexOf([char]92) -ge 0) { $z = $z -creplace '\\{2,}', '\' -creplace '\x01{2,}', $script:bagDelMark -creplace '(?:\x01\\){2,}', ($script:bagDelMark + '\') }
    $a = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
    $g = $false; $gs = $false
    for ($m = $script:bagPieceRe.Match($z); $m.Success; $m = $m.NextMatch()) {
        $fr = $m.Groups['f'].Value; $l = $(if ($m.Groups['l'].Length) { [int]$m.Groups['l'].Value[0] } else { 0 }); $rt = $(if ($m.Groups['r'].Length) { [int]$m.Groups['r'].Value[0] } else { 0 })
        # character codes, not strings: pwsh compares strings by culture and takes a control character for nothing
        # ) 41, } 125, backtick 96, / 47, \ 92
        $lc = $(if ($l -eq 41) { 3 } elseif ($l -eq 125) { 4 } elseif ($l -eq 96) { 96 } else { 0 })
        $ro = $rt -eq 3 -or $rt -eq 4; $rs = $ro -or $rt -eq 96; $rk = [string][char]$rt; $lk = [string][char]$lc
        if ($g -and $l -ne 47 -and $l -ne 92) {
            $f = $fr.Replace('\', '').Replace($script:bagDelMark, '')
            foreach ($w in $script:bagPieceWords) {
                if ($f -ceq $w) { if ($ro -or $gs -or $fr.IndexOf([char]1) -ge 0) { return $true } }
                elseif ($rs -and $f -cne '' -and $w.StartsWith($f, [StringComparison]::Ordinal)) { [void]$a.Add($rk + $w.Substring($f.Length)) }
            }
            if ($lc -and $a.Count) {
                foreach ($h in @($a)) {
                    if ([int]$h[0] -ne $lc -or [int]$h[1] -eq 33) { continue }
                    $q = $h.Substring(1)
                    if ($f -ceq $q) { return $true }
                    if ($rs -and $q.StartsWith($f, [StringComparison]::Ordinal)) { [void]$a.Add($rk + $q.Substring($f.Length)) }
                }
            }
        }
        if (-not $gs) {
            # a fragment with a backslash has two readings, as in Get-BagToks: what stands after the last backslash (a
            # PowerShell path), and the fragment with its backslashes dropped (bash reads g\it as git), which can also go on
            # with a cut word (M121 rework 1 -- review round 0 blocker 1; sh copy: pcg)
            $b = $fr.LastIndexOf([char]92); $gr2 = @($fr.Substring($b + 1)); if ($b -ge 0 -and $l -ne 92) { $gr2 += $fr.Replace('\', '') }
            for ($k = 0; $k -lt $gr2.Count; $k++) {
                $gf = $gr2[$k]; $gm = $gf.IndexOf([char]1) -ge 0
                $f = ($gf.Replace($script:bagDelMark, '') -replace '\.(?:e(?:xe?)?)?$', '').ToLowerInvariant()
                if ($f -ceq 'git') { $g = $true; if ($ro -or $gm) { $gs = $true } }
                elseif ($rs -and ($f -ceq 'g' -or $f -ceq 'gi')) { [void]$a.Add($rk + '!' + 'git'.Substring($f.Length)) }
                if ($lc -and ($b -lt 0 -or $k -eq 1)) {
                    foreach ($q in @('it', 't')) {
                        if (-not $a.Contains($lk + '!' + $q)) { continue }
                        if ($f -ceq $q) { $g = $true; $gs = $true }
                        elseif ($rs -and $q.StartsWith($f, [StringComparison]::Ordinal)) { [void]$a.Add($rk + '!' + $q.Substring($f.Length)) }
                    }
                }
            }
        }
    }
    return $false
}
function Test-Bag([string]$s) {
    if (Test-BagRead $s) { return $true }
    # the piece reading (M121): a line continuation and a CR are read both ways, as in Test-BagRead
    # It runs before the deletion readings: a hit skips them
    if ($s -cmatch '`|\$[\\\r\n]*[({]') {
        $rs = @($s); $j = $s -creplace '\\\r?\n', ''; if (-not $j.Equals($s)) { $rs += $j }
        if ($s.IndexOf([char]13) -ge 0) { foreach ($r in @($rs)) { $rs += $r.Replace([string][char]13, '') } }
        foreach ($r in $rs) { foreach ($ps in @($false, $true)) { if (Test-BagPiece $r $ps) { return $true } } }
    }
    # the deletion readings (M120): the bash rule, then the PowerShell rule -- only a command with $ ` or a comma changes
    if ($s.IndexOfAny([char[]]@([char]36, [char]96, [char]44)) -lt 0) { return $false }
    foreach ($ps in @($false, $true)) {
        $d = Get-BagDelFin (Get-BagDel $s $ps) $ps
        if (-not [string]::Equals($d, $s, [StringComparison]::Ordinal) -and (Test-BagRead $d)) { return $true }
    }
    return $false
}
# A line continuation is read both ways: bash joins it outside comments, a comment and PowerShell do not.
# Only a backslash that is not itself escaped (after an even run of backslashes) joins.
function Test-BagRead([string]$s) {
    # prefilter (cost only): with backslashes, quotes, backticks, $ and line breaks dropped, a candidate needs a git word and
    # a write word as substrings -- every reading below drops at most those characters inside a word
    $z = $s -replace '[\\''"`$\r\n\u2018-\u201E]', ''
    if ($z.IndexOf('git', [StringComparison]::OrdinalIgnoreCase) -lt 0) { return $false }
    if ($z.IndexOf('commit', [StringComparison]::Ordinal) -lt 0 -and $z.IndexOf('push', [StringComparison]::Ordinal) -lt 0 -and $z.IndexOf('tag', [StringComparison]::Ordinal) -lt 0 -and $z.IndexOf('stash', [StringComparison]::Ordinal) -lt 0) { return $false }
    $j = $s -replace '(?<!\\)((?:\\\\)*)\\\r?\n', '$1'
    $rs = @($s); if (-not $j.Equals($s)) { $rs += $j }
    # a command with a CR is read again with every CR dropped (Git Bash deletes a CR inside a word) (M119 rework 1)
    if ($s.IndexOf([char]13) -ge 0) { foreach ($r in @($rs)) { $rs += $r.Replace([string][char]13, '') } }
    foreach ($r in $rs) {
        if ((Test-Bag1 (Get-BagToks $r $false)) -or ($r.IndexOf('`') -ge 0 -and (Test-Bag1 (Get-BagToks $r $true)))) { return $true }
    }
    return $false
}
function Get-BagShort([string]$t) { $q = $t.Replace('\', ''); if ($q.Length -le 64) { return $q }; return [string][char]1 }
function Test-BagGit([string]$t) {
    if ($t.Replace('\', '').IndexOf('git', [StringComparison]::OrdinalIgnoreCase) -lt 0) { return $false }
    $l = $t.ToLowerInvariant()
    return ($l.Replace('\', '') -cmatch '(^|/)git(\.exe)?$') -or ($l -cmatch '\\git(\.exe)?$')
}
function Test-BagDirty($w) {
    # sh copy: TD -- a curly quote or a character outside ASCII touched it ($w[2]), it holds a character outside SF (a quote, a
    # backslash, a backtick of the joined reading, $ * ? and the rest), or something other than a blank stands between it and
    # the word before it (a redirection, an operator, a dropped quote) (M119 rework 3 -- review blocker 1)
    if ($w[2]) { return $true }
    if (-not $script:bagSafeRe.IsMatch($w[3].Value)) { return $true }
    return -not $script:bagGapRe.IsMatch($script:bagP.Substring($w[4], $w[3].Index - $w[4]))
}
function Test-Bag1($bt) {
    $seen = $false; $n = $bt.Count
    for ($i = 0; $i -lt $n; $i++) {
        # hot loop, one pass per word: the two calls are inlined where they cost most (Test-BagGit's first check;
        # Get-BagShort -- a word longer than 6 characters is never a write word) (M119 T05: pwsh bag-tail)
        $raw = [string]$bt[$i][0]; $t = $raw.Replace('\', '')
        if ($t.IndexOf('git', [StringComparison]::OrdinalIgnoreCase) -ge 0 -and (Test-BagGit $raw)) { $seen = $true; continue }
        if (-not $seen -or $t.Length -gt 6 -or -not ($t -ceq 'commit' -or $t -ceq 'push' -or $t -ceq 'tag' -or $t -ceq 'stash')) { continue }
        # a read exception holds only on clean words: the write word and every word it reads (Test-BagDirty) (M119 rework 3)
        if (Test-BagDirty $bt[$i]) { return $true }
        if ($i + 1 -ge $n) { if ($t -ceq 'tag' -and -not $script:bagTx) { continue }; return $true }
        $nx = Get-BagShort ([string]$bt[$i + 1][0])
        if ($t -ceq 'stash' -and -not $bt[$i + 1][1] -and -not (Test-BagDirty $bt[$i + 1]) -and ($nx -ceq 'list' -or $nx -ceq 'show' -or $nx -ceq 'create')) { continue }
        if ($t -ceq 'tag') {
            $rd = $false
            for ($j = $i + 1; $j -lt $n -and -not $bt[$j][1] -and -not (Test-BagDirty $bt[$j]); $j++) {
                $o = Get-BagShort ([string]$bt[$j][0])
                if (-not $o.StartsWith('-', [StringComparison]::Ordinal)) { break }
                if ($script:bagLo.Contains($o) -or $o -cmatch '^-n[0-9]*$') { $rd = $true; break }
                # a list option counts only after options known to take no value (or --name=value): -m -l is the message -l
                if (-not $script:bagTs.Contains($o) -and $o -cnotmatch '^--[^=]+=') { break }
            }
            if ($rd) { continue }
        }
        return $true
    }
    return $false
}
$script:bagRsvRe = [regex]'(?<![^ \t\r\n;&|<>])(?:case|esac|if|then|else|elif|fi|for|while|until|do|done|select|function|\{|\}|coproc|time|!|\[\[|\]\])(?![^ \t\r\n;&|<>])'
# one token per match, read with NextMatch (a loop of Regex.Match(s, pos) measured quadratic in the length here -- M119 T05).
# A # that starts a word (after the start, or after a blank or operator that no odd run of backslashes escapes) is a
# comment token up to the next LF; any other # is a word character.
$script:bagMarkRe = [regex]'\G(?:(''[^'']*''?)|("(?:\\[\s\S]|[^"\\])*"?)|(\\[\s\S]?)|([ \t\r\n;&|<>])|([()])|((?<=^|(?<!\\)(?:\\\\)*[ \t\r\n;&|<>])#[^\n]*)|(#)|([^''"\\ \t\r\n;&|<>()#]+))'
function Test-BagMark([string]$s) {
    foreach ($k in '$(', '`', '${', '$[', "`$'", '<<', '<#', "@'", '@"', '{', '}', "''", '""') { if ($s.IndexOf($k, [StringComparison]::Ordinal) -ge 0) { return $true } }
    if ($s -cmatch '\\\r?\n' -or $s -cmatch '[^ \t\r\n\v\f0-9&|<>()][<>]') { return $true }
    # a variable or parameter: PowerShell drops $null, an unset $env:X and (5.1) an empty "$x" from the arguments of a
    # native program, and bash drops an unquoted empty $x (git $null push runs git push) (M119 rework 3 -- review 3)
    if ($s -cmatch '\$[A-Za-z0-9_@*#?!$^-]') { return $true }
    # M120 (sh copy: NA AT CM): $ before a character outside ASCII (or a control character), a word-start @ before a word
    # character (a splat), a comma next to a blank, an operator or the start or end of a line (the 5.1 array operator)
    if ($s -cmatch '\$[^ -~\t\r\n]' -or $s -cmatch '(?<![^ \t\r\n;&|<>])@[^ \t\r\n;&|<>]' -or $s -cmatch '(?<![^ \t\r\n;&|<>]),|,(?![^ \t\r\n;&|<>])') { return $true }
    # PowerShell starts a comment at a # right after any token (a quote, ] } $x.y) and after VT FF CR; --% hands the rest
    # of the line over verbatim (M119 rework 1 -- review blockers 1 and 2)
    if ($s -cmatch '[^ \t\n;&|]#' -or $s.IndexOf('--%', [StringComparison]::Ordinal) -ge 0) { return $true }
    # fast path: with no quote, backslash or # the tracker below has no state, so a paren or a lone reserved word is all it can find
    if ($s.IndexOfAny([char[]]@([char]39, [char]34, [char]92, [char]35)) -lt 0) {
        if ($s.IndexOfAny([char[]]@([char]40, [char]41)) -ge 0) { return $true }
        return $script:bagRsvRe.IsMatch($s)
    }
    $wn = $false; $wq = $false; $wb = ''
    $m = $script:bagMarkRe.Match($s)
    while ($m.Success -and $m.Length -gt 0) {
        if ($m.Groups[1].Success -or $m.Groups[2].Success) {
            $v = $m.Value
            if ($m.Groups[1].Success -and $v.IndexOf('"') -ge 0) { return $true }
            if ($v.Length -eq 1 -or $v[$v.Length - 1] -ne $v[0] -or ($m.Groups[2].Success -and $v -cmatch '(?<!\\)(\\\\)*\\"$')) { return $true }
            $wn = $true; $wq = $true
        } elseif ($m.Groups[3].Success) { $wn = $true; $wq = $true }
        elseif ($m.Groups[4].Success) { if ($wn -and -not $wq -and $script:bagRsv.Contains($wb)) { return $true }; $wn = $false; $wq = $false; $wb = '' }
        elseif ($m.Groups[5].Success) { return $true }
        elseif ($m.Groups[6].Success) { }
        elseif ($m.Groups[7].Success) { $wn = $true; if ($wb.Length -le 8) { $wb += '#' } }
        else { $wn = $true; if ($wb.Length -le 8) { $wb += $m.Value } }
        $m = $m.NextMatch()
    }
    return ($wn -and -not $wq -and $script:bagRsv.Contains($wb))
}
function Test-GitWriteSegment {
    param([string]$seg)
    return Test-GitWriteToks $seg @($seg -split '[ \t\n]+' | Where-Object { $_.Length -gt 0 })
}

function Test-GitWriteToks {
    param([string]$seg, $toks)
    # 토큰의 테두리는 판정이 그 토큰을 읽을 때 벗긴다(M114 재작업 4 — sh 사본과 같다). 옵션 값은 벗기지 않고 원문 토큰 하나로 건너뛰므로
    # 테두리 문자만으로 된 값(`git -C {} push`의 `{}`)이 사라져 뒤 인자가 당겨지는 일이 없다(M114 리뷰 라운드 2 차단 1). 읽지 않는 토큰을
    # 벗기지 않으므로 큰 세그먼트도 싸다(리뷰 라운드 3).
    # 토큰 구분자는 공백 · 탭 · 줄바꿈뿐이다 — bash가 단어를 가르는 글자다. .NET의 `\s`는 CR · FF · VT · NBSP 따위도 갈라 sh 사본과 갈렸다(M114 리뷰 라운드 4 권장 2).
    # 리다이렉트 토큰을 판정 자리에서 걷는다(M117 — sh 사본과 같다). 숫자 fd 머리나 이름 붙은 fd 머리(`{fd}` · M117 재작업 1) 뒤에 `<` `>`로 시작하는 토큰은 리다이렉트이고, 연산자만 있으면
    # 다음 토큰(대상)까지 걷는다. 낱말에 붙은 리다이렉트(`push>x`)는 첫 `<` `>` 앞에서 잘라 앞부분을 토큰으로 둔다. `>&` `<&` `&>` `>|`의 `&` `|`는
    # 세그먼트를 가르기 전에 지웠다(아래 세그먼트 반복). 이스케이프된 `<` `>`(역슬래시 · 백틱 바로 뒤)는 리다이렉트가 아니다(Get-RedirPos · M117 재작업 1).
    if ($seg.IndexOf('>') -ge 0 -or $seg.IndexOf('<') -ge 0) {
        $nt = New-Object 'System.Collections.Generic.List[string]'; $sk = $false
        foreach ($r in $toks) {
            if ($sk) { $sk = $false; continue }
            $q = Get-RedirPos $r
            if ($q -lt 0) { $nt.Add($r); continue }
            if ($r -match '^([0-9]*|\{[A-Za-z_][A-Za-z0-9_]*\})[<>]') { if ($r -match '^([0-9]*|\{[A-Za-z_][A-Za-z0-9_]*\})[<>]+$') { $sk = $true }; continue }
            if ($r.Substring($q) -match '^[<>]+$') { $sk = $true }
            $nt.Add($r.Substring(0, $q))
        }
        $toks = @($nt)
    }
    # 테두리는 세그먼트마다 배열 한 번으로 벗긴다(M114 재작업 10) — 토큰마다 Strip-Wrap을 부르던 판본은 PS 5.1에서 함수 호출 비용이 토큰 수만큼 들어
    # `git tag -l` + `x `×64000(125KB)이 27초였다(v2.75.0 1.6초).
    $script:st = @(Strip-Wrap $toks)
    # 세그먼트의 git 토큰을 **모두** 차례로 판정한다(M114 리뷰 라운드 6 차단 1 — sh 사본과 같다). 첫 git만 판정하던 판본은 git 앞의
    # 명령 아닌 토큰(`GIT_DIR="/srv/git"` · `(git)` · `"C:\src\git")`)이 테두리를 벗기면 git 꼴이 되어 뒤의 진짜 `git push`를 보지 않았다.
    $script:tagW = $null
    for ($k = 0; $k -lt $toks.Count; $k++) {
        $t = $script:st[$k]
        $isGit = Test-GitToken $t
        # 감싼 git 낱말(`"git"` · `g"it"` · `\git` — M117)은 한 낱말 안에서 닫힌 따옴표를 푼 값으로 본다(sh 사본의 gitat과 같다).
        if (-not $isGit -and -not $script:fin -and $toks[$k] -match '["''\\]' -and $toks[$k] -match 'g["''\\$]*i["''\\$]*t') { $isGit = Test-GitToken (@(Strip-Wrap @(Get-Unquoted $toks[$k])))[0] }
        if ($isGit) {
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
        # 감싼 전역 옵션 · 서브커맨드(`git "--no-pager" push` · `git "push"` · `git \stash` -- M117 · 옵션 자리는 재작업 1)는 한 낱말 안에서 닫힌 따옴표를 푼 값으로 본다(sh 사본과 같다).
        if (-not $script:fin -and $toks[$i] -match '["''\\]') { $t = (@(Strip-Wrap @(Get-Unquoted $toks[$i])))[0] }
        if ($t -match '^(-C|-c|--git-dir|--work-tree|--namespace|--super-prefix|--exec-path)$') { $i += 2; continue }
        elseif ($t -like '-*') { $i++; continue }
        else { $sub = $t; $script:gitSub = $i; $i++; break }
    }
    if (-not $sub) { return $false }
    # 견줌은 ordinal이다(M118) — pwsh 7(.NET ICU)의 `-eq` · `-ceq`는 제어 글자를 무게 0으로 건너뛰어 스캐너가 가린 글자(\004~\006)가 든
    # `list` + U+0005를 `list`와 같게 보았다(PS 5.1 · sh 사본은 다르게 본다).
    $oi = [StringComparison]::OrdinalIgnoreCase
    if ([string]::Equals($sub, 'commit', $oi) -or [string]::Equals($sub, 'push', $oi)) { return $true }
    if ([string]::Equals($sub, 'stash', $oi)) {
        # stash는 하위 서브커맨드로 가른다(M113 · #74) — list·show·create는 읽기, 인자 없음 · 옵션 시작 · 그 밖은 쓰기.
        if ($i -ge $toks.Count) { return $true }
        $t = $script:st[$i]
        # 테두리 머리가 붙은 원문은 읽기로 보지 않는다(M114 재작업 8 — sh 사본과 같다).
        if ($toks[$i] -match '^[({@\[]') { return $true }
        if ([string]::Equals($t, 'list', [StringComparison]::Ordinal) -or [string]::Equals($t, 'show', [StringComparison]::Ordinal) -or [string]::Equals($t, 'create', [StringComparison]::Ordinal)) { return $false }
        return $true
    }
    if (-not [string]::Equals($sub, 'tag', $oi)) { return $false }
    # tag의 판정은 그 tag 뒤부터 세그먼트 끝까지의 인자 전부로 한다(리다이렉트는 토큰을 가를 때 걷었다 — M117 · `#`로 시작하는 토큰부터는 주석이라 세지 않는다 — 재작업 3) — 그 범위의 갈래 셋(쓰기 옵션 · 목록 옵션 · 위치 인자)은
    # 세그먼트마다 한 번, 오른쪽에서 왼쪽으로 쌓아 자리마다 둔다(M114 리뷰 라운드 7 차단 2 — sh 사본과 같다). tag마다 끝까지 다시 읽던 판본은
    # 줄마다 `git tag -l`이 든 heredoc에서 tag 수 × 토큰 수가 들어 500줄에 PS 5.1 31초였다. 판정은 끝까지 읽던 판본과 같다.
    # 테두리를 벗겨야 옵션 꼴이 되는 토큰은 위치 인자다(M114 리뷰 라운드 7 차단 1 — `git tag {-d,v1}`은 bash가 `git tag -d v1`로 펼친다).
    if ($null -eq $script:tagW) {
        $n = $toks.Count
        # 갈래는 두 번에 낸다(M117 — sh 사본과 같다). 왼쪽에서 오른쪽으로 토큰마다 갈래(w 쓰기 옵션 · l 목록 · v 값을 받는 옵션 · o 그 밖의 옵션 · p 위치 인자)를
        # 정하되 v 다음 토큰은 그 값이라 o로 둔다. 그다음 오른쪽에서 왼쪽으로 세 표지를 쌓는다. 리다이렉트는 토큰을 가를 때 이미 걷었다.
        $cls = New-Object string[] $n
        for ($j = 0; $j -lt $n; $j++) {
            $raw = $toks[$j]; $t = $script:st[$j]
            # `#`로 시작하는 토큰부터는 주석이다 -- tag 인자로 세지 않는다(M117 재작업 3 -- sh 사본과 같다).
            if (-not $script:fin -and $raw.Length -gt 0 -and $raw[0] -eq [char]35) { for (; $j -lt $n; $j++) { $cls[$j] = 'o' }; break }
            # 머리 글자가 `-` · 테두리가 아닌 토큰은 늘 위치 인자다 -- 정규식을 건너뛴다(M114 재작업 10).
            if ($raw.Length -eq 0 -or '-({@['.IndexOf($raw[0]) -lt 0) { $cls[$j] = 'p'; continue }
            # 테두리를 벗겨야 옵션 꼴이 되는 토큰은 위치 인자다(M114 리뷰 라운드 7 차단 1). 옵션 대조는 대소문자를 가린다(sh 사본 · git과 같다 -- M117 재작업 1 · 리뷰 사소 5).
            if ($t -like '-*' -and $raw -notlike '-*') { $cls[$j] = 'p' }
            elseif ($t -cmatch '^(-a|--annotate|-s|--sign|-u|--local-user|-m|--message|-F|--file|-e|--edit|-f|--force|-d|--delete|--create-reflog)$' -or $t -cmatch '^-(m|F|u).+') { $cls[$j] = 'w' }
            elseif ($t -cmatch '^(-l|--list|--contains|--no-contains|--points-at|--merged|--no-merged|-v|--verify)$' -or $t -cmatch '^-n[0-9]*$') { $cls[$j] = 'l' }
            elseif ([string]::Equals($t, '--sort', [StringComparison]::Ordinal) -or [string]::Equals($t, '--format', [StringComparison]::Ordinal) -or [string]::Equals($t, '--cleanup', [StringComparison]::Ordinal)) { $cls[$j] = 'v'; if (($j + 1) -lt $n) { $j++; $cls[$j] = 'o' } }
            elseif ($t -cmatch '^-[a-zA-Z][a-zA-Z0-9]') {
                # 묶은 짧은 옵션(M117): 글자를 왼쪽부터 읽어 쓰기 글자가 나오면 쓰기, `n`이 나오면 그 뒤는 n의 값이라 목록, `l` `v`가 있었으면 목록.
                $c = 'o'
                for ($q = 1; $q -lt $t.Length; $q++) {
                    $ch = $t[$q]
                    if ('asfedmFu'.IndexOf($ch) -ge 0) { $c = 'w'; break }
                    if ($ch -ceq 'n') { $c = 'l'; break }
                    if ($ch -ceq 'l' -or $ch -ceq 'v') { $c = 'l' }
                }
                $cls[$j] = $c
            }
            elseif ($t -like '-*') { $cls[$j] = 'o' }
            else { $cls[$j] = 'p' }
        }
        $script:tagW = New-Object bool[] $n; $script:tagL = New-Object bool[] $n; $script:tagP = New-Object bool[] $n
        $a = $false; $l = $false; $p = $false
        for ($j = $n - 1; $j -ge 0; $j--) {
            $c = $cls[$j]
            if ($c -ceq 'p') { $p = $true } elseif ($c -ceq 'w') { $a = $true } elseif ($c -ceq 'l') { $l = $true }
            $script:tagW[$j] = $a; $script:tagL[$j] = $l; $script:tagP[$j] = $p
        }
    }
    if ($i -ge $toks.Count) { return $false }
    if ($script:tagW[$i]) { return $true }
    if ($script:tagP[$i] -and -not $script:tagL[$i]) { if ($script:fin) { return $true }; $script:pSeen = $true }
    return $false
}

$blockMsg = "tide-guard: '$phase' 단계에서는 git 쓰기(commit·태그 생성/삭제·push·stash 쓰기)가 차단됩니다 — 읽기는 허용됩니다. git 쓰기는 /tide:release 단계에서만 가능합니다."

$blocked = $false
$script:fin = $false; $script:pSeen = $false
if ($cmd) {
    # 치환을 걷어 낸 조각마다 `&` `|` `;`와 줄바꿈으로 세그먼트를 가른다(M114 — sh 사본과 같다). CR은 가르지 않는다(토큰 글자다). Git Bash의 bash는 단어 안의
    # CR을 지우고 실행하므로 CR이 있으면 CR을 모두 지운 명령을 한 번 더 읽는다 — 하나라도 쓰기면 막는다(M114 재작업 5 · sh 사본과 같다).
    # PowerShell은 CR LF · CR에서 문장을 끝내고(CR LF는 줄바꿈 하나 · M118 재작업 1) 유니코드 공백 · VT · FF에서 낱말을 가르며 줄 끝 백틱으로 잇는다 — 그 규칙으로 바꾼 명령도 읽는다
    # (M114 리뷰 라운드 5 권장 2 · 토큰은 bash 구분자로만 가르므로 v2.75.0의 `\s` 가르기가 막던 꼴을 이 덧읽기가 막는다).
    $reads = Split-Subst $cmd
    # 같은 명령인지는 ordinal로 묻는다(M118) -- PS 5.1(NLS)의 `-cne`는 U+205F를 공백과 같게 보아 PowerShell 규칙 읽기를 건너뛰었다(말뭉치 cases/46).
    $j = Join-Lines $cmd; if (-not [string]::Equals($j, $cmd, [StringComparison]::Ordinal)) { $reads += Split-Subst $j }
    $ps = $cmd -replace '\r\n', "`n" -replace '\r', "`n" -replace '`\n', '' -replace '[\f\v\x85\p{Z}]', ' '
    if (-not [string]::Equals($ps, $cmd, [StringComparison]::Ordinal)) { $reads += Split-Subst $ps }
    if ($cmd.IndexOf([char]13) -ge 0) {
        $d = $cmd -replace '\r', ''; $reads += Split-Subst $d
        $j = Join-Lines $d; if (-not [string]::Equals($j, $d, [StringComparison]::Ordinal)) { $reads += Split-Subst $j }
    }
    # 같은 세그먼트는 한 번만 판정한다(M114 재작업 10) — 치환이 없으면 걷어 낸 조각 · 원문 · 줄로 가르지 않은 원문이 같은 세그먼트를 세 번 낸다.
    $seen = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
    foreach ($piece in $reads) {
        # `>&` `<&` `&>` `>|`의 `&` `|`는 구분자가 아니라 리다이렉트 연산자의 글자다 -- 가르기 전에 지운다(M117 -- sh 사본은 치환 걷기의 출력에서 지운다) 이스케이프된 `<` `>`(역슬래시 · 백틱이 홀수 개 앞선 글자) 뒤의 `&` `|`는 지우지 않는다(M117 재작업 1).
        if ($piece.IndexOf('>') -ge 0 -or $piece.IndexOf('<') -ge 0) { $piece = $piece -replace '(?<=(?<![\\`])(?:[\\`][\\`])*[<>])&|(?<!(?<![\\`])[\\`](?:[\\`][\\`])*)&(?=>)|(?<=(?<![\\`])(?:[\\`][\\`])*>)\|', '' }
        foreach ($seg in ($piece -split '[&|;\n]')) {
            if (-not $seen.Add($seg)) { continue }
            # `git` 낱말이 없는 세그먼트는 쓰기일 수 없다 — 판정 함수를 부르지 않는다(큰 heredoc 명령의 줄마다 드는 비용 · M114 리뷰
            # 라운드 2 사소 4). `-like`는 대소문자를 무시한다(sh 사본도 같은 자리에서 대소문자를 가리지 않는다 · M117 재작업 2). 낱말 가운데 `$`(`g$'it'`)도 앞거름이 받는다(재작업 2).
            if ($seg -notlike '*git*' -and $seg -notmatch 'g["''\\$]*i["''\\$]*t') { continue }
            if (Test-GitWriteSegment $seg) { $blocked = $true; break }
        }
        if ($blocked) { break }
    }
    # 읽기의 합(M118 -- sh 사본과 같다): 위 원래 읽기가 쓰기를 못 찾았고 명령에 따옴표(둥근 따옴표 포함) · 역슬래시 · `$` · 백틱 · `#` · `<`가 있으면 낱말 스캐너가
    # 판단한다(bash 규칙 · CR을 지운 bash 규칙 · PowerShell 규칙). 조각은 따옴표가 풀렸으므로 $script:fin 아래에서 읽는다. 원래 읽기에서 tag 위치 인자로만
    # 선 쓰기($script:pSeen)는 스캐너가 판단한 명령에서는 거두고, 특수 글자가 없는 명령에서만 막는다.
    if (-not $blocked -and $cmd -match '[''"\\$`#<\u2018-\u201E]') {
        $script:fin = $true
        $scans = @(Get-Scan $cmd $false)
        if ($cmd.IndexOf([char]13) -ge 0) { $scans += Get-Scan ($cmd -replace '\r', '') $false }
        $scans += Get-Scan ($cmd -replace '\r\n', "`n" -replace '\r', "`n" -replace '[\f\v\x85\p{Z}]', ' ') $true
        $seen.Clear()
        foreach ($piece in $scans) {
            foreach ($seg in ($piece -split '[&|;\n]')) {
                if (-not $seen.Add($seg)) { continue }
                if ($seg -notlike '*git*' -and $seg -notmatch 'g["''\\$]*i["''\\$]*t') { continue }
                if (Test-GitWriteSegment $seg) { $blocked = $true; break }
            }
            if ($blocked) { break }
        }
    } elseif (-not $blocked -and $script:pSeen) { $blocked = $true }
    # Bag reading (M119 -- sh copy: bag_awk): when no reading above found a write, a git write word anywhere after a git word blocks the
    # command if it holds a construct outside the trusted set. The sh copy reads the command with its trailing newlines cut ($(...)).
    # The marks are asked first, as in the sh copy: they are the cheap check, and a command without one needs no word split (M119 T05).
    if (-not $blocked) {
        $bc = $cmd.TrimEnd([char]10)
        if ((Test-BagMark $bc) -and (Test-Bag $bc)) { $blocked = $true }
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

# tests/lib/plan-input.ps1 -- the harness plan input root (M116). ASCII only (tests/discover F5).
#
# Twin of tests/lib/plan-input.sh: same branches, same render, same merge, same failure names. Every place where the harness
# reads this repo's plans (milestones, epics) goes through the directory this file decides (`Dir` -- holding `milestones/` and
# `epics/`). The single source of the rules is the "harness plan input" clause of docs/conventions-tracker.md; they are not
# restated here. The declarations (`plan-input-sources:`, `plan-input-switches:`, `plan-input-sections:`) and `tracker-labels:` /
# `epic-members:` are read from those documents on every run -- the required section names are Korean, so this file never spells
# them: it reads them from the declaration.
#
# Use: PiResolve <repo root> <work dir> <conventions dir> <recorded dir or ''> <force or ''>
#   -> @{ Src = 'local'|'snapshot'|'recorded'|''; Dir = <plan dir>; Err = ''|<failure name> }
#   On failure Dir is an EMPTY directory -- a run that could not fetch must not read the local docs alone and go green.
# JSON is read with ConvertFrom-Json (the sh twin reads it with one awk program; neither relies on jq).

$script:PiUtf8 = New-Object System.Text.UTF8Encoding $false

function PiDecl([string]$path, [string]$key) {
    # -> the tail of the first `- `key`` line (CR, outer blanks trimmed), '' when absent
    if (-not (Test-Path -LiteralPath $path)) { return '' }
    $k = '- `' + $key + '`'
    foreach ($ln in [System.IO.File]::ReadAllLines($path, $script:PiUtf8)) {
        $t = $ln
        if ($t.EndsWith([string][char]13)) { $t = $t.Substring(0, $t.Length - 1) }
        $t = $t.TrimStart([char]32, [char]9)
        if ($t.StartsWith($k, [System.StringComparison]::Ordinal)) { return $t.Substring($k.Length).Trim([char]32, [char]9) }
    }
    return ''
}
function PiTokens([string]$tail) { return @($tail.Split([char]32) | Where-Object { $_ -ne '' }) }
function PiPairValues([string]$tail) {
    # -> the values of the `name=value` tokens, in order (tokens without '=' are skipped, like the sh `sed -n s/^[^=]*=//p`)
    $out = @()
    foreach ($t in (PiTokens $tail)) { $i = $t.IndexOf('='); if ($i -ge 0) { $out += $t.Substring($i + 1) } }
    return $out
}
function PiPairNames([string]$tail) {
    $out = @()
    foreach ($t in (PiTokens $tail)) { $i = $t.IndexOf('='); if ($i -ge 0) { $out += $t.Substring(0, $i) } }
    return $out
}
function PiPick([string]$tail, [string]$name) {
    foreach ($t in (PiTokens $tail)) { if ($t.StartsWith($name + '=', [System.StringComparison]::Ordinal)) { return $t.Substring($name.Length + 1) } }
    return ''
}
function PiQuote([string]$a) {
    if ($a -match '[\s"]') { return '"' + ($a -replace '"', '\"') + '"' }
    return $a
}
function PiFetch([string]$name, [string]$repoRoot, [string]$rec, [string[]]$ghArgs) {
    # -> @{ Rc = <exit code>; Out = <stdout text> }
    if ($rec -ne '') {
        $f = Join-Path $rec ($name + '.json')
        if (-not (Test-Path -LiteralPath $f)) { return @{ Rc = 1; Out = '' } }
        $rc = 0
        $rf = Join-Path $rec ($name + '.rc')
        if (Test-Path -LiteralPath $rf) {
            $d = ([System.IO.File]::ReadAllText($rf) -replace '[^0-9]', '')
            if ($d -eq '') { $rc = 1 } else { $rc = [int]$d }
        }
        return @{ Rc = $rc; Out = [System.IO.File]::ReadAllText($f, $script:PiUtf8) }
    }
    $gh = Get-Command gh -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($null -eq $gh) { return @{ Rc = 127; Out = '' } }
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $gh.Path
    $psi.Arguments = ((@($ghArgs) | ForEach-Object { PiQuote $_ }) -join ' ')
    $psi.WorkingDirectory = $repoRoot
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.StandardOutputEncoding = $script:PiUtf8
    $p = [System.Diagnostics.Process]::Start($psi)
    $errTask = $p.StandardError.ReadToEndAsync()
    $out = $p.StandardOutput.ReadToEnd()
    $p.WaitForExit()
    [void]$errTask.Result
    return @{ Rc = $p.ExitCode; Out = $out }
}
function PiJson([string]$text) {
    # -> @{ Ok = $true; Items = @(@{ Number; State; Title; Body }) } or @{ Ok = $false }
    # Same contract as the sh `pi_json`: a JSON ARRAY of OBJECTS, each with an integer `number`.
    $t = $text.Trim()
    if (-not $t.StartsWith('[', [System.StringComparison]::Ordinal)) { return @{ Ok = $false } }
    try { $o = ConvertFrom-Json -InputObject $t -ErrorAction Stop } catch { return @{ Ok = $false } }
    $items = @()
    if ($null -ne $o) {
        foreach ($it in @($o)) {
            if ($it -isnot [System.Management.Automation.PSCustomObject]) { return @{ Ok = $false } }
            $n = $it.number
            if ($null -eq $n -or -not ($n -is [int] -or $n -is [long])) { return @{ Ok = $false } }
            $title = ''; if ($null -ne $it.title) { $title = ([string]$it.title) -replace '[\t\r\n]', ' ' }
            $state = ''; if ($null -ne $it.state) { $state = [string]$it.state }
            $items += ,@{ Number = [string]$n; State = $state; Title = $title; Body = $it.body }
        }
    }
    return @{ Ok = $true; Items = $items }
}
function PiLines($body) {
    # -> the body's lines, one trailing CR stripped from each (the sh twin reads the body file with getline and `sub(/\r$/, "")`)
    if ($null -eq $body) { return ,@() }
    $parts = ([string]$body).Split([char]10)
    $n = $parts.Count
    if ($n -gt 0 -and $parts[$n - 1] -eq '') { $n-- }   # getline does not yield an empty record after a final newline
    $out = New-Object System.Collections.Generic.List[string]
    for ($i = 0; $i -lt $n; $i++) {
        $l = $parts[$i]
        if ($l.EndsWith([string][char]13)) { $l = $l.Substring(0, $l.Length - 1) }
        $out.Add($l)
    }
    return ,$out.ToArray()
}
function PiTrimRange($L) {
    # -> @(first, last) index of the non-blank-edged range (last < first when everything is blank)
    $a = 0; while ($a -lt $L.Count -and $L[$a] -eq '') { $a++ }
    $b = $L.Count - 1; while ($b -ge $a -and $L[$b] -eq '') { $b-- }
    return @($a, $b)
}
function PiWrite([string]$path, [string]$text) { [System.IO.File]::WriteAllText($path, $text, $script:PiUtf8) }
function PiHead([string]$title, [string]$letter) {
    $m = [regex]::Match($title, '^' + $letter + '[0-9]+ ')
    if (-not $m.Success) { return '' }
    return $m.Value.Substring(0, $m.Value.Length - 1)
}
function PiResolve([string]$repoRoot, [string]$work, [string]$convDir, [string]$rec, [string]$force) {
    $res = @{ Src = ''; Dir = ''; Err = '' }
    if (Test-Path -LiteralPath $work) { Remove-Item -LiteralPath $work -Recurse -Force }
    $empty = Join-Path $work 'empty'
    New-Item -ItemType Directory -Force -Path (Join-Path $empty 'milestones') | Out-Null
    New-Item -ItemType Directory -Force -Path (Join-Path $empty 'epics') | Out-Null
    $res.Dir = $empty
    $trk = Join-Path $convDir 'conventions-tracker.md'
    $srcTail = PiDecl $trk 'plan-input-sources:'
    $vals = @(PiPairValues $srcTail)
    $local = ''; $snap = ''
    if ($vals.Count -ge 1) { $local = $vals[0] }
    if ($vals.Count -ge 2) { $snap = $vals[1] }
    $set = ''
    $tf = Join-Path $repoRoot '.tide/tracker'
    if (Test-Path -LiteralPath $tf) {
        $first = @([System.IO.File]::ReadAllLines($tf, $script:PiUtf8)) | Select-Object -First 1
        if ($null -ne $first) { $w = @(([string]$first).TrimEnd([char]13).Split([char[]]@([char]32, [char]9)) | Where-Object { $_ -ne '' }); if ($w.Count -gt 0) { $set = $w[0] } }
    }
    $mode = ''
    if ($set -ne '') { $mode = PiPick $srcTail $set }
    if ($mode -eq '') { $res.Err = 'pi-setting'; return $res }
    if ($force -ne '') { $mode = $snap }
    if ($mode -eq $local) { $res.Src = $local; $res.Dir = Join-Path $repoRoot 'docs'; return $res }
    $res.Src = $snap
    if ($rec -ne '') { $res.Src = @(PiPairNames (PiDecl $trk 'plan-input-switches:'))[0] }
    $labels = @(PiTokens (PiDecl $trk 'tracker-labels:'))
    $labEpic = ''; $labCycle = ''
    if ($labels.Count -ge 1) { $labEpic = $labels[0] }
    if ($labels.Count -ge 2) { $labCycle = $labels[1] }
    $secs = @(PiTokens (PiDecl $trk 'plan-input-sections:') | ForEach-Object { $_.Replace('_', ' ') })
    $mark = @(PiTokens (PiDecl (Join-Path $convDir 'conventions.md') 'epic-members:')) | Select-Object -First 1
    if ($null -eq $mark) { $mark = '' }

    $fc = PiFetch 'cycles' $repoRoot $rec @('issue', 'list', '--label', $labCycle, '--state', 'all', '--limit', '1000', '--json', 'number,title,state,body')
    if ($fc.Rc -ne 0) { $res.Err = 'pi-fetch'; return $res }
    $fe = PiFetch 'epics' $repoRoot $rec @('issue', 'list', '--label', $labEpic, '--state', 'all', '--limit', '1000', '--json', 'number,title,state,body')
    if ($fe.Rc -ne 0) { $res.Err = 'pi-fetch'; return $res }
    $jc = PiJson $fc.Out
    if (-not $jc.Ok) { $res.Err = 'pi-json'; return $res }
    $je = PiJson $fe.Out
    if (-not $je.Ok) { $res.Err = 'pi-json'; return $res }
    $subs = @{}
    foreach ($e in $je.Items) {
        $fs = PiFetch ('sub-' + $e.Number) $repoRoot $rec @('api', ('repos/{owner}/{repo}/issues/' + $e.Number + '/sub_issues'))
        if ($fs.Rc -ne 0) { $res.Err = 'pi-fetch'; return $res }
        $js = PiJson $fs.Out
        if (-not $js.Ok) { $res.Err = 'pi-json'; return $res }
        $subs[$e.Number] = @($js.Items | ForEach-Object { $_.Number })
    }

    $renderMs = Join-Path $work 'render/milestones'; $renderEp = Join-Path $work 'render/epics'
    New-Item -ItemType Directory -Force -Path $renderMs | Out-Null
    New-Item -ItemType Directory -Force -Path $renderEp | Out-Null
    $nl = [string][char]10
    # cycles -> M{N}.md
    $map = New-Object System.Collections.Generic.List[object]   # @{ Key; Num; Title } in render order (cycles, then epics)
    $cycTitle = @{}                                              # issue number -> title
    $seen = @{}
    $tasks = ''
    if ($secs.Count -ge 2) { $tasks = '## ' + $secs[1] }
    foreach ($c in $jc.Items) {
        $key = PiHead $c.Title 'M'
        if ($key -eq '' -or $seen.ContainsKey($key)) { $res.Err = 'pi-form'; return $res }
        $seen[$key] = 1
        $L = PiLines $c.Body
        $has = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
        foreach ($ln in $L) { if ($ln.StartsWith('## ', [System.StringComparison]::Ordinal)) { [void]$has.Add($ln) } }
        foreach ($s in $secs) { if (-not $has.Contains('## ' + $s)) { $res.Err = 'pi-form'; return $res } }
        $sb = New-Object System.Text.StringBuilder
        [void]$sb.Append('# ' + $c.Title + $nl + $nl)
        $r = PiTrimRange $L
        $sec = ''
        for ($i = $r[0]; $i -le $r[1]; $i++) {
            $t = $L[$i]
            if ($t.StartsWith('## ', [System.StringComparison]::Ordinal)) { $sec = $t }
            elseif ([string]::Equals($sec, $tasks, [System.StringComparison]::Ordinal) -and
                    ($t.StartsWith('- [ ] ', [System.StringComparison]::Ordinal) -or $t.StartsWith('- [x] ', [System.StringComparison]::Ordinal) -or
                     $t.StartsWith('- [X] ', [System.StringComparison]::Ordinal))) { $t = '- ' + $t.Substring(6) }
            [void]$sb.Append($t + $nl)
        }
        PiWrite (Join-Path $renderMs ($key + '.md')) $sb.ToString()
        $map.Add(@{ Key = $key; Num = $c.Number; Title = $c.Title })
        $cycTitle[$c.Number] = $c.Title
    }
    # epics -> E{N}.md
    $ms = '<!-- ' + $mark + ':start -->'; $me = '<!-- ' + $mark + ':end -->'
    $seenE = @{}
    foreach ($e in $je.Items) {
        $key = PiHead $e.Title 'E'
        if ($key -eq '' -or $seenE.ContainsKey($key)) { $res.Err = 'pi-form'; return $res }
        $seenE[$key] = 1
        $L = PiLines $e.Body
        $mem = New-Object System.Collections.Generic.List[string]
        $got = @{}
        foreach ($n in @($subs[$e.Number])) { if ($null -ne $n -and $cycTitle.ContainsKey($n) -and -not $got.ContainsKey($n)) { $got[$n] = 1; $mem.Add($n) } }
        foreach ($ln in $L) {
            $m = [regex]::Match($ln, '^- \[[ xX]\] #([0-9]+)')
            if ($m.Success) { $n = $m.Groups[1].Value; if ($cycTitle.ContainsKey($n) -and -not $got.ContainsKey($n)) { $got[$n] = 1; $mem.Add($n) } }
        }
        $bs = -1; $be = -1
        for ($i = 0; $i -lt $L.Count; $i++) {
            if ($bs -lt 0 -and [string]::Equals($L[$i], $ms, [System.StringComparison]::Ordinal)) { $bs = $i }
            elseif ($bs -ge 0 -and $be -lt 0 -and [string]::Equals($L[$i], $me, [System.StringComparison]::Ordinal)) { $be = $i }
        }
        $inBlk = @{}
        if ($bs -ge 0 -and $be -ge 0) {
            for ($i = $bs + 1; $i -lt $be; $i++) { $mm = [regex]::Match($L[$i], '^- (M[0-9]+)'); if ($mm.Success) { $inBlk[$mm.Groups[1].Value] = 1 } }
        }
        $add = ''
        foreach ($n in $mem) {
            $t = $cycTitle[$n]; $k = $t.Split([char]32)[0]
            if (-not $inBlk.ContainsKey($k)) { $inBlk[$k] = 1; $add += '- ' + $t + $nl }
        }
        $sb = New-Object System.Text.StringBuilder
        [void]$sb.Append('# ' + $e.Title + $nl + $nl)
        $r = PiTrimRange $L
        for ($i = $r[0]; $i -le $r[1]; $i++) {
            if ($i -eq $be -and $add -ne '') { [void]$sb.Append($add) }
            [void]$sb.Append($L[$i] + $nl)
        }
        if (-not ($bs -ge 0 -and $be -ge 0) -and $add -ne '') { [void]$sb.Append($nl + $ms + $nl + $add + $me + $nl) }
        PiWrite (Join-Path $renderEp ($key + '.md')) $sb.ToString()
        $map.Add(@{ Key = $key; Num = $e.Number; Title = $e.Title })
    }
    # merge -- local docs first; a rendered doc wins over a same-key local doc only through a matching pointer line
    $plan = Join-Path $work 'plan'
    $ptr = @{}; $have = @{}
    foreach ($kind in @('milestones', 'epics')) {
        $dst = Join-Path $plan $kind
        New-Item -ItemType Directory -Force -Path $dst | Out-Null
        $src = Join-Path (Join-Path $repoRoot 'docs') $kind
        if (-not (Test-Path -LiteralPath $src)) { continue }
        foreach ($f in @(Get-ChildItem -LiteralPath $src -File -Force -ErrorAction SilentlyContinue)) {
            if ($f.Name.StartsWith('.', [System.StringComparison]::Ordinal)) { continue }
            Copy-Item -LiteralPath $f.FullName -Destination (Join-Path $dst $f.Name)
            $letter = 'M'; if ($kind -eq 'epics') { $letter = 'E' }
            if (-not ($f.Name.StartsWith($letter, [System.StringComparison]::Ordinal) -and $f.Name.EndsWith('.md', [System.StringComparison]::Ordinal))) { continue }
            $k = $f.Name.Substring(0, $f.Name.Length - 3)
            $have[$k] = 1
            foreach ($ln in [System.IO.File]::ReadAllLines($f.FullName, $script:PiUtf8)) {
                $t = $ln; if ($t.EndsWith([string][char]13)) { $t = $t.Substring(0, $t.Length - 1) }
                $m = [regex]::Match($t, '^<!-- tracker: #([0-9]+) -->$')
                if ($m.Success) { $ptr[$k] = $m.Groups[1].Value; break }
            }
        }
    }
    $rendered = @{}
    foreach ($x in $map) {
        $rendered[$x.Key] = 1
        if ($have.ContainsKey($x.Key) -and -not $ptr.ContainsKey($x.Key)) { $res.Err = 'pi-overlap'; return $res }
        if ($ptr.ContainsKey($x.Key) -and -not [string]::Equals($ptr[$x.Key], $x.Num, [System.StringComparison]::Ordinal)) { $res.Err = 'pi-pointer'; return $res }
    }
    foreach ($k in @($ptr.Keys)) { if (-not $rendered.ContainsKey($k)) { $res.Err = 'pi-pointer'; return $res } }
    foreach ($kind in @('milestones', 'epics')) {
        foreach ($f in @(Get-ChildItem -LiteralPath (Join-Path (Join-Path $work 'render') $kind) -File -Filter '*.md' -ErrorAction SilentlyContinue)) {
            Copy-Item -LiteralPath $f.FullName -Destination (Join-Path (Join-Path $plan $kind) $f.Name) -Force
        }
    }
    $res.Dir = $plan
    return $res
}

# tide multi-repo live test (Windows PowerShell 5.1) -- verifies repo-root-aware hooks\tide-guard.ps1
#
# Self-contained runner: creates 2 child repos under a temp parent, invokes the modified
# hooks\tide-guard.ps1 directly with synthetic hook-input JSON fixtures, asserts exit codes,
# then cleans up. The guard reads JSON from stdin, so we inject via Start-Process
# -RedirectStandardInput and read the real exit code via -PassThru -Wait .ExitCode.
#
# NOTE: blocked verbs (commit/tag/push) appear ONLY inside this script's fixture strings.
# The command line that LAUNCHES this script must contain no block pattern, so the active
# tide-guard does not block it. (English-only output: keeps this file BOM-independent;
# the guard itself carries the Korean message and is stored as UTF-8 with BOM.)
#
# Hook-input fixtures (in.json) are written as no-BOM UTF-8: PS 5.1 `Set-Content -Encoding
# utf8` prepends a BOM, and the guard reads the fixture raw via [Console]::In (no auto
# BOM-strip), so a BOM-laden fixture broke parsing under a non-PS console and flipped 4
# scenarios (sn2). Scenario 9 deliberately re-adds a BOM to regression-test the guard's own
# leading-BOM tolerance (T03). The .tide/phase writes below keep `Set-Content -Encoding utf8`
# (harmless: the guard reads phase via Get-Content, which strips the BOM on read).
#
# Usage: & tests\multi-repo\run.ps1   (exit 0 if all pass, exit 1 if any fail)

$ErrorActionPreference = 'Stop'

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$guard = Join-Path $repoRoot 'hooks\tide-guard.ps1'
if (-not (Test-Path $guard)) { Write-Host "guard script not found: $guard"; exit 1 }

$sbx = Join-Path ([System.IO.Path]::GetTempPath()) "tide-mr-live.$PID"
if (Test-Path $sbx) { Remove-Item -Recurse -Force $sbx }
New-Item -ItemType Directory -Path $sbx | Out-Null

$script:pass = 0
$script:fail = 0

# Completion guard (M37 rework 4) -- a runner that dies partway must never look green.
# The M37 review blocker: one PowerShell-version-only error aborted the run, most cases never ran,
# `$script:fail` was still 0, and the script printed its success banner and exited 0. Two mechanisms
# close that: the trap turns any terminating error into a loud exit 1, and the completed flag
# (set ONLY by the result line) catches every other way of skipping the end of the run.
# Keep the TRAP identical in all six run.ps1. The completed flag is in FIVE of the six -- see the
# comment in tests/site-includes/run.ps1 for why that runner deliberately carries the trap alone.
$script:completed = $false
trap {
    Write-Host "`n# ABORTED at line $($_.InvocationInfo.ScriptLineNumber): $($_.Exception.Message)"
    Write-Host "# INCOMPLETE RUN -- the harness did not reach its result line; treat as FAIL"
    exit 1
}

# === supported launch context (M38-T05) =================================
# DIAGNOSIS. This runner used to score 29/1 when started from a Git Bash host and 30/0 from a native
# PowerShell host (both PS versions). The single failing case was scenario 9, "blocks commit [BOM
# input -> cwd, not CPD]". Cause, measured: the guard reads its hook input with [Console]::In, whose
# decoding comes from [Console]::InputEncoding -- i.e. the CONSOLE INPUT CODE PAGE, which a child
# process inherits from the launching host. Measured on the same machine:
#   * native PowerShell host -> child console input CP 65001 (UTF-8): the 3 BOM bytes are absorbed
#     by the UTF-8 decoder, the guard sees a clean '{' and parses.
#   * Git Bash host          -> child console input CP 949 (the ANSI page): EF BB decodes as ONE
#     double-byte char (U+7664) and BF as U+003F, so the leading characters are neither U+FEFF nor
#     U+00EF U+00BB U+00BF -- the two forms the guard strips. ConvertFrom-Json then throws, $cwd
#     stays null, the guard falls back to CLAUDE_PROJECT_DIR (which has NO phase) and ALLOWS.
# So the axis is the LAUNCH CONTEXT (console input code page), not the BOM and not $OutputEncoding.
#
# DISPOSITION (b): declare + enforce. Option (a) -- make any host give the same verdict -- would
# mean either hardening the guard's BOM strip (the hook is UNTOUCHED this cycle by milestone
# invariant) or having this runner rewrite the shared console's code page (a side effect on the
# user's terminal that would also HIDE the guard's real fragility). So the supported launch context
# is declared in this harness's README and enforced HERE: the runner probes its own delivery channel
# before asserting anything, and refuses loudly outside it. It must not quietly return a different
# verdict -- that silent divergence is the entire class M38 exists to remove.
# The guard-side robustness gap (a BOM mangled by a non-UTF-8 console page) is recorded as carried
# forward, not fixed here.
#
# The probe is BEHAVIOURAL, not a code-page allowlist: it sends EF BB BF + '{}' down the very same
# Start-Process stdin path and asks whether the leading BOM arrived in a form the guard strips.
# Hardcoding "CP must be 65001" would red the CI legs that pass today for the right reason.
function Test-StdinChannel {
    $probeIn = Join-Path $sbx 'probe-in.json'
    [System.IO.File]::WriteAllBytes($probeIn,
        ([byte[]](0xEF, 0xBB, 0xBF) + [System.Text.Encoding]::ASCII.GetBytes('{}')))
    $probePs = Join-Path $sbx 'probe-stdin.ps1'
    # (M42) The probe now reads stdin THE WAY THE GUARD DOES -- raw bytes, no console decoding. That
    # is the whole point of the M42 guard change: [Console]::In made the guard's view of its input
    # depend on the console input code page, and the fix removed that dependency. So the question this
    # probe asks changed with it: not "did the BOM survive DECODING into a form the guard strips" but
    # "did the BYTES arrive intact". ok = optional 3-byte BOM followed by exactly '{' '}' (0x7B 0x7D).
    # Anything else means this channel does not deliver bytes and the harness cannot speak here.
    # The probe compares BYTES, never a literal BOM: this file stays ASCII-only (0 bytes > 127).
    $probeBody = @'
$stdin = [Console]::OpenStandardInput()
$buf = New-Object System.IO.MemoryStream
$stdin.CopyTo($buf)
$b = @($buf.ToArray())
$i = 0
if ($b.Count -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF) { $i = 3 }
if ($b.Count -eq ($i + 2) -and $b[$i] -eq 0x7B -and $b[$i + 1] -eq 0x7D) {
    Write-Output 'ok'
} else {
    Write-Output 'mangled'
}
'@
    [System.IO.File]::WriteAllText($probePs, $probeBody, (New-Object System.Text.UTF8Encoding($false)))
    $probeOut = Join-Path $sbx 'probe-out.txt'
    Start-Process -FilePath 'powershell' `
        -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-File',$probePs `
        -RedirectStandardInput $probeIn -RedirectStandardOutput $probeOut `
        -NoNewWindow -Wait | Out-Null
    if (-not (Test-Path $probeOut)) { return 'mangled' }
    return ((Get-Content $probeOut -Raw) -replace '\s', '')
}

$channel = Test-StdinChannel
if ($channel -ne 'ok') {
    Write-Host "# UNSUPPORTED LAUNCH CONTEXT -- stdin byte channel is mangled (probe: '$channel')"
    Write-Host "# console input code page: $([Console]::InputEncoding.CodePage) ($([Console]::InputEncoding.WebName))"
    Write-Host "# This harness feeds hooks\tide-guard.ps1 through stdin and the guard reads that stdin as"
    Write-Host "# RAW BYTES (M42). A channel that does not deliver the bytes intact makes every verdict"
    Write-Host "# here meaningless, so the runner refuses instead of reporting one."
    Write-Host "# (see tests/multi-repo/README.md, 'supported launch context')"
    Remove-Item -Recurse -Force $sbx -ErrorAction SilentlyContinue
    exit 1
}

function Invoke-Guard($cpd, $cwd, $cmd, $bom = $false) {
    $obj = @{ tool_input = @{ command = $cmd } }
    if ($cwd) { $obj['cwd'] = $cwd }
    $fixture = Join-Path $sbx 'in.json'
    # Write the hook-input fixture as no-BOM UTF-8. PS 5.1 `Set-Content -Encoding utf8`
    # prepends a BOM, and PS 5.1 ConvertFrom-Json THROWS on a leading BOM when the guard
    # is run under a non-PowerShell console (e.g. Git Bash/MSYS) -- which silently flipped
    # 4 scenarios (sn2). The guard reads this fixture raw via [Console]::In (not Get-Content,
    # so no auto BOM-strip), so the fixture must be clean. When $bom is set we DELIBERATELY
    # prepend a BOM to regression-test the guard's own BOM tolerance (T03 strip).
    # $bom selects the FIXTURE SHAPE. Empty/$false = a plain JSON fixture.
    #   $true / 'bom' = the JSON with a well-formed UTF-8 BOM prepended
    #   'noise'       = the JSON with leading bytes matching NONE of the shapes the guard used to
    #                   enumerate (the mangled-BOM class, M42)
    #   'raw'         = NO JSON WRAPPER AT ALL -- the $cmd string itself is the whole input (M42-T09).
    # The first two are leading-noise modes and must not change the verdict; 'raw' deliberately builds
    # an UNPARSEABLE input so the guard takes its conservative fallback scan (that path's own fixture,
    # so $cwd is unused there).
    if ("$bom" -eq 'raw') {
        [System.IO.File]::WriteAllText($fixture, $cmd, (New-Object System.Text.UTF8Encoding($false)))
    } else {
        $json = $obj | ConvertTo-Json -Compress -Depth 5
        [System.IO.File]::WriteAllText($fixture, $json, (New-Object System.Text.UTF8Encoding($false)))
    }
    if ($bom -and "$bom" -ne 'raw') {
        $lead = if ("$bom" -eq 'noise') { [byte[]](0xEF, 0xBB, 0x3F) } else { [byte[]](0xEF, 0xBB, 0xBF) }
        $bytes = $lead + [System.IO.File]::ReadAllBytes($fixture)
        [System.IO.File]::WriteAllBytes($fixture, $bytes)
    }
    $out = Join-Path $sbx 'out.txt'; $err = Join-Path $sbx 'err.txt'
    $prev = $env:CLAUDE_PROJECT_DIR
    if ($cpd) { $env:CLAUDE_PROJECT_DIR = $cpd } else { Remove-Item Env:CLAUDE_PROJECT_DIR -ErrorAction SilentlyContinue }
    try {
        $p = Start-Process -FilePath 'powershell' `
            -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-File',$guard `
            -RedirectStandardInput $fixture -RedirectStandardOutput $out -RedirectStandardError $err `
            -NoNewWindow -Wait -PassThru
        return $p.ExitCode
    } finally {
        if ($null -ne $prev) { $env:CLAUDE_PROJECT_DIR = $prev } else { Remove-Item Env:CLAUDE_PROJECT_DIR -ErrorAction SilentlyContinue }
    }
}

function Check($desc, $cpd, $cwd, $cmd, $want, $bom = $false) {
    $got = Invoke-Guard $cpd $cwd $cmd $bom
    if ($got -eq $want) {   # verdict-exempt: exit-code (both operands are process exit codes, no string axis)
        $script:pass++; Write-Host ("PASS  {0,-50} (exit {1})" -f $desc, $got)
    } else {
        $script:fail++; Write-Host ("FAIL  {0,-50} (got {1}, want {2})" -f $desc, $got, $want)
    }
}

try {
    Write-Host "# tide multi-repo live test (PowerShell)"
    Write-Host "# guard: $guard"
    Write-Host "# sandbox: $sbx`n"

    $A = Join-Path $sbx 'child-a'; $B = Join-Path $sbx 'child-b'; $PLAIN = Join-Path $sbx 'plain'
    New-Item -ItemType Directory -Path $A, $B, $PLAIN | Out-Null
    & git -C $A init -q | Out-Null
    & git -C $B init -q | Out-Null
    New-Item -ItemType Directory -Path (Join-Path $A '.tide'), (Join-Path $B '.tide'), (Join-Path $A 'sub') | Out-Null
    $Aphase = Join-Path $A '.tide\phase'; $Bphase = Join-Path $B '.tide\phase'

    $BLOCK = 'git commit -m x'
    $TAG = 'git tag v1.0.0'
    $SAFE = 'git status'
    # Raw (unparseable) fixture for M42-T09: not JSON, and its first '{' sits in the MIDDLE of the
    # command string.
    $RAWBLOCK = 'git commit -m "a{b}"'

    # 1: non-release child blocks
    'impl' | Set-Content $Aphase -Encoding utf8
    Check "A(impl) blocks commit" $sbx $A $BLOCK 2
    Check "A(impl) blocks tag" $sbx $A $TAG 2
    # 2: release child allows
    'release' | Set-Content $Aphase -Encoding utf8
    Check "A(release) allows commit" $sbx $A $BLOCK 0
    # 3: per-repo isolation
    'impl' | Set-Content $Bphase -Encoding utf8
    Check "B(impl) still blocked while A=release" $sbx $B $BLOCK 2
    # 4: subdir cwd -> repo root resolution
    'impl' | Set-Content $Aphase -Encoding utf8
    Check "A\sub(impl) blocked (subdir->root)" $sbx (Join-Path $A 'sub') $BLOCK 2
    # 5: safe command always allowed
    Check "A(impl) git status allowed" $sbx $A $SAFE 0
    # 6: fallback -- no cwd + CPD=A(impl)
    Check "no cwd -> CPD(A,impl) fallback blocks" $A $null $BLOCK 2
    # 7: fallback -- non-repo + no phase
    Check "non-repo cwd + no phase -> allow" $PLAIN $PLAIN $BLOCK 0
    # 8: single-repo regression
    'release' | Set-Content $Aphase -Encoding utf8
    Check "single-repo: A(release) root cwd allows" $A $A $BLOCK 0
    'impl' | Set-Content $Aphase -Encoding utf8
    Check "single-repo: A(impl) root cwd blocks" $A $A $BLOCK 2

    # 9: BOM-prefixed input tolerated -- same verdict as no-BOM (sn2 / T03 guard BOM strip).
    # Discriminating setup: cwd=A(phase set) must drive the verdict; CPD=$sbx has NO phase, so
    # if a leading BOM broke cwd extraction (pre-T03, as happens under a non-PS console) the
    # guard would fall back to $sbx and FLIP (block->allow / allow->block). Asserting the
    # cwd-driven verdict under BOM input therefore pins the guard's BOM tolerance. (In a pure
    # PowerShell console the BOM is absorbed by [Console]::In so this also passes pre-strip;
    # under Git Bash/MSYS it is genuinely discriminating -- that is where sn2 surfaced.)
    'impl' | Set-Content $Aphase -Encoding utf8
    Check "A(impl) blocks commit [BOM input -> cwd, not CPD]" $sbx $A $BLOCK 2 $true
    'release' | Set-Content $Aphase -Encoding utf8
    Check "A(release) allows commit [BOM input -> cwd, not CPD]" $sbx $A $BLOCK 0 $true

    # 9b: MANGLED BOM -- leading bytes matching NONE of the shapes the guard used to enumerate (M42).
    # This is the class that actually flipped: measured (M38-T05), a Git Bash host hands the child
    # console input CP 949, EF BB decodes to one U+7664 and the trailing BF swallows the '{' itself,
    # so the guard saw no opening brace at all, left $cwd null, fell back to CLAUDE_PROJECT_DIR (no
    # phase) and ALLOWED a commit it had to block. M42 removed the decoding axis (the guard now reads
    # stdin as raw bytes) and made both copies drop whatever precedes the first '{'. Same
    # discriminating setup as scenario 9: if leading noise breaks cwd extraction the verdict flips.
    'impl' | Set-Content $Aphase -Encoding utf8
    Check "A(impl) blocks commit [mangled-BOM leading noise]" $sbx $A $BLOCK 2 'noise'
    'release' | Set-Content $Aphase -Encoding utf8
    Check "A(release) allows commit [mangled-BOM leading noise]" $sbx $A $BLOCK 0 'noise'

    # 9c: CONSERVATIVE FALLBACK ON UNPARSEABLE INPUT (M42-T09 regression) -- normalization must not
    # narrow what the fallback SEES. When command extraction fails the guard falls back to a substring
    # scan, precisely so unparseable input cannot under-block. Feeding that fallback the M42-normalized
    # string ("drop everything before the first '{'") takes the git write OUT OF SCAN RANGE whenever the
    # first '{' sits inside the command. Measured: raw input `git commit -m "a{b}"` was truncated to
    # `{b}"` and the verdict flipped 2 -> 0 in BOTH shells (pre-M42: 2 / pre-T09: 0 / post-T09: 2).
    # T09 restored it by keeping the normalized copy for STRUCTURAL PARSING ONLY and letting the
    # fallback scan the untouched original. Discriminating setup: the fallback root (CPD) must carry a
    # phase for this path to be reachable -- there is no JSON, so no cwd can be extracted at all.
    # The second case is the negative control: the same raw-fixture path still ALLOWS a read, pinning
    # that the fallback actually looks at the verb rather than blocking everything it cannot parse.
    'impl' | Set-Content $Aphase -Encoding utf8
    Check "raw unparseable input with brace blocks commit" $A $null $RAWBLOCK 2 'raw'
    Check "raw unparseable input allows git status [negative control]" $A $null $SAFE 0 'raw'

    # 9d: FALLBACK ROOT CARRIES A PHASE (M42-T09) -- cwd beats the fallback.
    # The noise cases above (9 / 9b) all leave CPD without a phase, so they only ever walk the one
    # direction "broken cwd extraction => allow". Here CPD=A(impl) keeps the fallback LIVE: if leading
    # noise broke cwd extraction the guard would pick up A(impl) and the verdict would flip
    # allow -> block. The expectation was MEASURED, not assumed (exit 0 in both shells): the phase of
    # the repo that cwd points at drives the verdict -- that is the multi-repo isolation contract -- so
    # with cwd=B(release) allowing is correct regardless of CPD's phase. The noise-free case is the
    # control; the two must agree for "noise cannot change the verdict" to hold.
    'impl' | Set-Content $Aphase -Encoding utf8
    'release' | Set-Content $Bphase -Encoding utf8
    Check "cwd=B(release) allows [CPD=A(impl) fallback live]" $A $B $BLOCK 0
    Check "cwd=B(release) allows [same setup + mangled-BOM noise]" $A $B $BLOCK 0 'noise'

    # 10: read/write discrimination (M28) -- non-release blocks git *writes* only; *reads* pass.
    # Same impl phase asserts reads-allow AND writes-block together, pinning "guard is alive yet
    # reads pass" (negative control). The verb is judged at the git *subcommand* position only
    # (substring matches in option values / paths / compound subcommand names are ignored).
    'impl' | Set-Content $Aphase -Encoding utf8
    # reads (allow, exit 0)
    Check "A(impl) git tag -l allowed (tag list=read)" $sbx $A 'git tag -l' 0
    Check "A(impl) git tag -l pattern allowed (list opt->positional=pattern)" $sbx $A "git tag -l 'v2.*'" 0
    Check "A(impl) git tag --contains allowed (tag query)" $sbx $A 'git tag --contains HEAD' 0
    Check "A(impl) git log --grep=commit allowed (option value)" $sbx $A 'git log --grep=commit' 0
    Check "A(impl) git show HEAD:path allowed (path substring)" $sbx $A 'git show HEAD:src/tag.rs' 0
    Check "A(impl) git cat-file commit allowed (not subcommand)" $sbx $A 'git cat-file commit HEAD' 0
    Check "A(impl) git commit-graph allowed (compound subcommand)" $sbx $A 'git commit-graph verify' 0
    Check "A(impl) git tag redirect allowed (list>file=read)" $sbx $A 'git tag > /tmp/t.txt' 0
    # writes (block, exit 2)
    Check "A(impl) git tag create blocked (positional=create)" $sbx $A 'git tag v2.6.0' 2
    Check "A(impl) git tag -d delete blocked" $sbx $A 'git tag -d v1' 2
    Check "A(impl) git push --tags blocked" $sbx $A 'git push --tags' 2
    Check "A(impl) git -C .. commit blocked (global-opt prefix)" $sbx $A 'git -C ../other commit -m x' 2

    # 12: stash read/write split (M113, issue 74) -- the write forms (the stash round trip, clearing the list)
    # block while list/show/create pass. A word inside an option value (--grep=stash) is not the
    # subcommand position and passes (negative control).
    Check "A(impl) git stash blocked (no args=push)" $sbx $A 'git stash' 2
    Check "A(impl) git stash push -m blocked" $sbx $A 'git stash push -m x' 2
    Check "A(impl) git stash pop blocked" $sbx $A 'git stash pop' 2
    Check "A(impl) git stash drop blocked" $sbx $A 'git stash drop' 2
    Check "A(impl) git -C . stash apply blocked (global-opt prefix)" $sbx $A 'git -C . stash apply' 2
    Check "A(impl) git stash list allowed (read)" $sbx $A 'git stash list' 0
    Check "A(impl) git stash show allowed (read)" $sbx $A 'git stash show' 0
    Check "A(impl) git log --grep=stash allowed (option value)" $sbx $A 'git log --grep=stash' 0
    Check "A(impl) git stash create allowed (read -- moves no ref)" $sbx $A 'git stash create' 0
    Check "A(impl) git stash -u blocked (option-first=push)" $sbx $A 'git stash -u' 2
    Check "A(impl) git stash save x blocked" $sbx $A 'git stash save x' 2
    Check "A(impl) git stash clear blocked" $sbx $A 'git stash clear' 2
    Check "A(impl) git stash branch b blocked" $sbx $A 'git stash branch b' 2
    # Last case: the raw unparseable-input fallback regex must see stash (M113 rework 1).
    Check "raw unparseable input blocks git stash (fallback regex)" $A $null 'git stash' 2 'raw'

    # 13: multi-line, subshell and JSON escapes (M114, rf-155). The command text carries real newline /
    # CR / tab / quote characters here; ConvertTo-Json escapes them, so the guard sees the same JSON
    # escapes the sh runner writes by hand. Same cases, same order as run.sh scenario 13.
    Check "A(impl) multi-line: git stash after a read line blocked" $sbx $A "git status`ngit stash" 2
    Check "A(impl) multi-line: commit after an add line blocked" $sbx $A "git add -A`ngit commit -m x" 2
    Check "A(impl) multi-line: first line not git + stash blocked" $sbx $A "echo hi`ngit stash" 2
    Check "A(impl) push joined by CRLF blocked" $sbx $A "git status`r`ngit push" 2
    Check "A(impl) git TAB commit blocked" $sbx $A "git`tcommit -m x" 2
    Check "A(impl) paren subshell (git commit) blocked" $sbx $A '(git commit -m y)' 2
    Check "A(impl) command substitution `$(git stash) blocked" $sbx $A 'echo $(git stash)' 2
    Check "A(impl) backtick substitution git stash blocked" $sbx $A 'echo `git stash`' 2
    Check "A(impl) group { git push; } blocked" $sbx $A '{ git push; }' 2
    Check "A(impl) commit after an escaped quote blocked" $sbx $A 'git status && echo "x" && git commit -m y' 2
    Check "A(impl) multi-line reads only allowed (negative control)" $sbx $A "git status`ngit log" 0
    Check "A(impl) subshell read (git status) allowed (negative control)" $sbx $A '(git status)' 0
    # (M114 review blocker 1, rework 1) substitution heads are segment separators -- the git after an assignment prefix,
    # inside an option value, inside double quotes and in a process substitution. The \u000a case is a raw JSON text (the
    # 'raw' fixture shape writes $cmd as the whole input) because ConvertTo-Json would write a plain \n (review minor 3).
    Check "A(impl) assignment-prefixed substitution x=`$(git stash) blocked" $sbx $A 'x=$(git stash)' 2
    Check "A(impl) substitution in an option value --format=`$(git stash) blocked" $sbx $A 'git log --format=$(git stash)' 2
    Check "A(impl) substitution inside double quotes blocked" $sbx $A 'echo "$(git stash)"' 2
    Check "A(impl) process substitution <(git stash) blocked" $sbx $A 'cat <(git stash)' 2
    Check "A(impl) unicode-escaped newline then stash blocked" $sbx $null ('{"cwd":' + (ConvertTo-Json $A -Compress) + ',"tool_input":{"command":"git status\u000agit stash"}}') 2 'raw'
    # (M115) an unclosed JSON string must extract to nothing -- the fallback decoder emits only after the closing quote. Had it
    # emitted early, `--grep=push` would read as an option value and pass; empty falls back to the raw scan, which blocks.
    Check "A(impl) unclosed JSON string with an escape falls back to the raw scan" $A $null ('{"cwd":' + (ConvertTo-Json $A -Compress) + ',"tool_input":{"command":"git log --grep=push\n') 2 'raw'
    Check "A(impl) assignment-prefixed read x=`$(git status) allowed (negative control)" $sbx $A 'x=$(git status)' 0
    # (M114 review round 1 blocker 1, rework 2) substitutions are lifted out of the outer command into a placeholder --
    # a substitution in an option value before the subcommand keeps the outer git's subcommand (v2.75.0 blocked these),
    # and the git inside a substitution with trailing text is seen. Line continuation and \git close too. Same order as run.sh.
    Check "A(impl) push after an option-value substitution git -C `$(pwd) push blocked" $sbx $A 'git -C $(pwd) push' 2
    Check "A(impl) stash after an option-value backtick substitution blocked" $sbx $A 'git -C `pwd` stash' 2
    Check "A(impl) commit after a -c value substitution blocked" $sbx $A 'git -c user.name=$(whoami) commit -m x' 2
    Check "A(impl) commit after a substitution with spaces blocked" $sbx $A 'git -C $(git rev-parse --show-toplevel) commit -m x' 2
    Check "A(impl) substitution with trailing text x=`$(git stash)y blocked" $sbx $A 'x=$(git stash)y' 2
    Check "A(impl) line continuation git backslash-newline stash blocked" $sbx $A "git \`nstash" 2
    Check "A(impl) alias-skipping \git push blocked" $sbx $A '\git push' 2
    Check "A(impl) read after an option-value substitution git -C `$(pwd) status allowed (negative control)" $sbx $A 'git -C $(pwd) status' 0
    # (M114 review round 2 blocker 1, rework 3) a token made only of border characters ({}) stays as a placeholder after stripping,
    # so -C keeps its value and tag keeps its name (v2.75.0 blocked these). Non-ASCII in the tag name does not split the token. Same order as run.sh.
    Check "A(impl) border-only option value git -C {} push blocked" $sbx $A 'git -C {} push' 2
    Check "A(impl) xargs placeholder git -C {} push blocked" $sbx $A 'ls | xargs -I{} git -C {} push' 2
    Check "A(impl) border-only tag name git tag {} blocked" $sbx $A 'git tag {}' 2
    Check "A(impl) non-ASCII tag name blocked" $sbx $A "git tag x$([char]0xE9)-l" 2
    Check "A(impl) read with a border token git log --format={} allowed (negative control)" $sbx $A 'git log --format={} -1' 0
    # (M114 review round 3 blockers 1-3, rework 4) a lone CR is not a separator (bash does not end a command at CR); the raw lines and the
    # unsplit raw command are judged too, so an unclosed substitution head in quotes cannot hide a write v2.75.0 blocked. Same order as run.sh.
    Check "A(impl) push after a lone CR in a -c value blocked" $sbx $A "git -c a.b=1`r push" 2
    Check "A(impl) commit after an unclosed substitution head in quotes blocked" $sbx $A "git -c a.b='`$(' commit -m x" 2
    Check "A(impl) outer push after a substitution with a variable and && blocked" $sbx $A 'git -C $(cd $d && pwd) push' 2
    Check "A(impl) read after a lone CR in a -c value allowed (negative control)" $sbx $A "git -c a.b=1`r status" 0
    # (M114 review round 4 blocker 1, recommended 2, minor 4, rework 5) token separators are only space, tab and newline (bash's word
    # separators): CR, FF, BS, VT and NBSP inside a word are token characters. With a CR the command is read again with every CR deleted
    # (Git Bash deletes CR inside words). A line is continued only after an odd number of trailing backslashes, with no space. Same order as run.sh.
    Check "A(impl) commit after a CR inside a -c value blocked" $sbx $A "git -c a=b`rc commit -m x" 2
    Check "A(impl) commit after a u000d inside a -c value blocked" $sbx $A "git -c a.b=c`rd commit -m x" 2
    Check "A(impl) commit after a FF inside a -c value blocked" $sbx $A "git -c a=b`fc commit -m x" 2
    Check "A(impl) commit after a BS inside a -c value blocked" $sbx $A "git -c a=b`bc commit -m x" 2
    Check "A(impl) commit after a VT inside a -c value blocked" $sbx $A "git -c a=b`vc commit -m x" 2
    Check "A(impl) commit after a NBSP inside a -c value blocked" $sbx $A "git -c a=b$([char]0xA0)c commit -m x" 2
    Check "A(impl) CR-deleted read git pu CR sh blocked" $sbx $A "git pu`rsh" 2
    Check "A(impl) commit after an even backslash line end blocked" $sbx $A "git status \\`ngit commit -m x" 2
    Check "A(impl) line continuation inside a word git com-mit blocked" $sbx $A "git com\`nmit -m x" 2
    Check "A(impl) push after a -c value that is a lone CR blocked" $sbx $A "git -c `r push" 2
    Check "A(impl) read after a CR inside a -c value allowed (negative control)" $sbx $A "git -c a=b`rc status" 0
    # (M114 review round 5 blocker 1, recommended 2, rework 6) reads are added, never replaced: the unjoined raw lines are judged too, so a
    # git write after a line ending in a backslash that is not a continuation (bash comment, PowerShell command) is seen, and the command
    # is read once more by PowerShell word rules (Unicode spaces, VT, FF split; CR ends a statement; backtick continuation). Same order as run.sh.
    Check "A(impl) push after a comment line ending in a backslash blocked" $sbx $A "# note\`ngit push" 2
    Check "A(impl) push after a PowerShell path ending in a backslash blocked" $sbx $A "Set-Location C:\work\`ngit push" 2
    Check "A(impl) PowerShell push split by NBSP blocked" $sbx $A "git$([char]0xA0)push" 2
    Check "A(impl) PowerShell push split by VT blocked" $sbx $A "git`vpush" 2
    Check "A(impl) PowerShell push split by FF blocked" $sbx $A "git`fpush" 2
    Check "A(impl) PowerShell push split by U+2028 blocked" $sbx $A "git$([char]0x2028)push" 2
    Check "A(impl) PowerShell push after a CR statement end blocked" $sbx $A "git status`rgit push" 2
    Check "A(impl) PowerShell backtick continuation push blocked" $sbx $A ('git `' + "`n" + 'push') 2
    Check "A(impl) PowerShell read split by NBSP allowed (negative control)" $sbx $A "git status$([char]0xA0)log" 0
    # (M114 review round 6 blocker 1, recommended 2, rework 7) every git token of a segment is judged: a non-command token that becomes
    # git-shaped once its wrapping is stripped (quoted assignment value, case pattern, path) no longer hides the real write after it.
    # PowerShell group heads @( and cast [type]( are stripped too. Same order as run.sh.
    Check "A(impl) push after a quoted GIT_DIR prefix blocked" $sbx $A 'GIT_DIR="/srv/git" git push' 2
    Check "A(impl) commit after env with a quoted GIT_DIR blocked" $sbx $A 'env GIT_DIR="/srv/git" git commit -m x' 2
    Check "A(impl) push after a case pattern (git) blocked" $sbx $A 'case "git" in (git) git push;; esac' 2
    Check "A(impl) push after a backslash path X=C:\git blocked" $sbx $A 'X=C:\git git push' 2
    Check "A(impl) PowerShell push after a Test-Path path blocked" $sbx $A 'if (Test-Path "C:\src\git") { git push }' 2
    Check "A(impl) PowerShell push inside @() blocked" $sbx $A '@(git push)' 2
    Check "A(impl) PowerShell push inside [void]() blocked" $sbx $A '[void](git push)' 2
    Check "A(impl) git stash with list on the next line blocked" $sbx $A "git stash`nlist" 2
    # Review round 7 blocker 1: a tag argument that looks like an option only after stripping its border is positional.
    Check "A(impl) brace-expanded tag delete git tag {-d,v1} blocked" $sbx $A 'git tag {-d,v1}' 2
    Check "A(impl) brace-expanded forced tag create blocked" $sbx $A 'git tag {--force,v1}' 2
    Check "A(impl) stash subcommand with a border head blocked (same as v2.75.0)" $sbx $A 'git stash {list}' 2
    Check "A(impl) tag create on the line after a tag read blocked" $sbx $A "git tag -l`ngit tag v2" 2
    Check "A(impl) tag reads on two lines allowed (negative control)" $sbx $A "git tag -l`ngit tag --contains HEAD" 0
    # Review round 8 blocker 1: a tag argument that looks like a redirect only after stripping its border is positional.
    # The push after a git option value checks that the outer git still reads its subcommand (blocker 2 regression anchor).
    Check "A(impl) tag delete after a redirect inside a border blocked" $sbx $A 'git tag {>x} -d v1' 2
    Check "A(impl) tag with only a redirect inside a border blocked" $sbx $A 'git tag {2>&1}' 2
    Check "A(impl) push with git as an option value blocked" $sbx $A 'git -C git push' 2
    Check "A(impl) tag list with a redirect inside a border allowed (negative control)" $sbx $A 'git tag -l {>x}' 0
    # Rework 10: the two fast paths the ps1 judge puts before its regexes (the .exe form in the git token precheck, a digit redirect as a tag argument head).
    Check "A(impl) git.exe push blocked" $sbx $A 'git.exe push' 2
    Check "A(impl) tag list with stderr redirected allowed (negative control)" $sbx $A 'git tag 2>/dev/null' 0
    Check "A(impl) tag create with -l CR at a segment end blocked" $sbx $A "git tag v1 -l`r;echo" 2
    Check "A(impl) read after a quoted GIT_DIR prefix allowed (negative control)" $sbx $A 'GIT_DIR="/srv/git" git status' 0
    Check "A(impl) PowerShell read inside @() allowed (negative control)" $sbx $A '@(git status)' 0

    # 11: phase=debug guard regression (M29 decision 2) -- debug is phase!=release, so the
    # EXISTING rules apply with the guard left unmodified: writes block, reads pass.
    # As in scenario 10, reads-allow AND writes-block are asserted together in the same phase
    # (negative control -- without it a debug branch that killed the guard outright would still
    # leave the read cases green).
    'debug' | Set-Content $Aphase -Encoding utf8
    # reads (allow, exit 0)
    Check "A(debug) git log allowed (history read)" $sbx $A 'git log' 0
    Check "A(debug) git tag -l allowed (tag list=read)" $sbx $A 'git tag -l' 0
    Check "A(debug) git show HEAD:path allowed (history file read)" $sbx $A 'git show HEAD:README.md' 0
    # writes (block, exit 2)
    Check "A(debug) git commit blocked (guard unmodified)" $sbx $A $BLOCK 2
    Check "A(debug) git push blocked (guard unmodified)" $sbx $A 'git push' 2
    Check "A(debug) git tag -a blocked (annotated tag create=write)" $sbx $A 'git tag -a v1 -m x' 2

    # === case-count self-consistency (M38-T01) ==========================
    # The completion guard (M37) catches a runner that ABORTS; it does not catch one that stays
    # alive and RUNS LESS (a branch skipping a scenario, a non-terminating error walking past a
    # case). The expected case count has a single declaration site -- this harness's README
    # (convention: the document self-description section of docs/conventions.md) -- never
    # hardcoded here. If the declaration cannot be read (file missing / no `cases` token) the
    # extraction is empty and this FAILS: "could not read it, so skip and pass" is the class
    # this kills. The case is itself a case, so it goes LAST and compares running-total + 1
    # (same shape as `tests/discover` F1; identical assertion name and verdict in both shells).
    # `Check` here is exit-code-only, so this asserts inline against the same counters.
    $ccPath = Join-Path $repoRoot 'tests\multi-repo\README.md'
    $ccGot = ''
    if (Test-Path $ccPath) {
        $ccRaw = [System.IO.File]::ReadAllText($ccPath, [System.Text.Encoding]::UTF8)
        $ccM = [regex]::Match($ccRaw, 'cases:[^0-9\r\n]*([0-9]+)')
        if ($ccM.Success) { $ccGot = $ccM.Groups[1].Value }
    }
    $ccDesc = 'case-count: README cases declaration == actual'
    $ccWant = [string]($script:pass + $script:fail + 1)
    # M42-T03: this one IS a string comparison (README declaration text vs the running count), so it
    # is pinned to ORDINAL like `tests/discover`'s F1. PowerShell's `-eq` on strings is culture
    # comparison; the .sh twin compares byte-exact. (`Check` above stays `-eq` on purpose -- both of
    # its operands are process EXIT CODES, i.e. integers, so there is no string axis there.)
    if ([string]::Equals([string]$ccGot, [string]$ccWant, [System.StringComparison]::Ordinal)) {
        $script:pass++; Write-Host ("PASS  {0,-50} ({1})" -f $ccDesc, $ccGot)
    } else {
        $script:fail++; Write-Host ("FAIL  {0,-50} (got {1}, want {2})" -f $ccDesc, $ccGot, $ccWant)
    }

    Write-Host "`n# result: PASS=$($script:pass) FAIL=$($script:fail) [runtime: PowerShell $($PSVersionTable.PSVersion) $($PSVersionTable.PSEdition)]"
    $script:completed = $true
}
finally {
    Remove-Item -Recurse -Force $sbx -ErrorAction SilentlyContinue
}

if (-not $script:completed) {
    Write-Host "# INCOMPLETE RUN -- the harness did not reach its result line; treat as FAIL"
    exit 1
}
if ($script:fail -ne 0) { exit 1 }
Write-Host "# all scenarios passed -- repo-root aware / isolation / fallback / phase=debug confirmed (ps1)"
exit 0

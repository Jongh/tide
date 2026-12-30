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
    # M117-T02: redirect tokens are skipped at judgment positions (attached, before the subcommand, before a tag positional, fd-numbered).
    Check "A(impl) attached redirect push>/dev/null blocked" $sbx $A 'git push>/dev/null' 2
    Check "A(impl) attached redirect commit>x blocked" $sbx $A 'git commit>x -m y' 2
    Check "A(impl) attached redirect commit>>x blocked" $sbx $A 'git commit>>x -m y' 2
    Check "A(impl) attached redirect stash>x blocked" $sbx $A 'git stash>x' 2
    Check "A(impl) attached redirect stash<x blocked" $sbx $A 'git stash<x' 2
    Check "A(impl) attached redirect tag>x then a positional blocked" $sbx $A 'git tag>x v2' 2
    Check "A(impl) redirect >x before commit blocked" $sbx $A 'git >x commit -m y' 2
    Check "A(impl) redirect > x (detached target) before commit blocked" $sbx $A 'git > x commit -m y' 2
    Check "A(impl) redirect 2>&1 before commit blocked" $sbx $A 'git 2>&1 commit -m y' 2
    Check "A(impl) redirect >x before stash blocked" $sbx $A 'git >x stash' 2
    Check "A(impl) redirect 2>/dev/null before push blocked" $sbx $A 'git 2>/dev/null push' 2
    Check "A(impl) redirect >>x before push blocked" $sbx $A 'git >>x push' 2
    Check "A(impl) redirect <x before commit blocked" $sbx $A 'git <x commit -m y' 2
    Check "A(impl) redirect &>x before push blocked" $sbx $A 'git &>x push' 2
    Check "A(impl) redirect >|x before push blocked" $sbx $A 'git >|x push' 2
    Check "A(impl) redirect <&0 before push blocked" $sbx $A 'git <&0 push' 2
    Check "A(impl) redirect >x after -C value before commit blocked" $sbx $A 'git -C . >x commit -m y' 2
    Check "A(impl) tag 2>/dev/null then -d blocked" $sbx $A 'git tag 2>/dev/null -d v1' 2
    Check "A(impl) tag >/dev/null then a positional blocked" $sbx $A 'git tag >/dev/null v1' 2
    Check "A(impl) tag > /dev/null (detached target) then a positional blocked" $sbx $A 'git tag > /dev/null v1' 2
    Check "A(impl) tag 3>x then a positional blocked (both copies)" $sbx $A 'git tag 3>x v2' 2
    Check "A(impl) tag 2>&1 then a positional blocked" $sbx $A 'git tag 2>&1 v2' 2
    Check "A(impl) tag &>x then a positional blocked" $sbx $A 'git tag &>x v2' 2
    Check "A(impl) tag <x then a positional blocked" $sbx $A 'git tag <x v2' 2
    Check "A(impl) tag two redirects then -d blocked" $sbx $A 'git tag 2>&1 >x -d v1' 2
    Check "A(impl) tag >&2 then a positional blocked" $sbx $A 'git tag >&2 v2' 2
    Check "A(impl) tag 2> x (detached target) then a positional blocked" $sbx $A 'git tag 2> x v2' 2
    Check "A(impl) push > x (detached target) blocked" $sbx $A 'git push > x' 2
    Check "A(impl) tag -l >x allowed (negative control)" $sbx $A 'git tag -l >x' 0
    Check "A(impl) tag >x list allowed (negative control)" $sbx $A 'git tag >x' 0
    Check "A(impl) log >x allowed (negative control)" $sbx $A 'git log >x' 0
    Check "A(impl) redirect >x before log allowed (negative control)" $sbx $A 'git >x log -1' 0
    Check "A(impl) redirect 2>&1 before status allowed (negative control)" $sbx $A 'git 2>&1 status' 0
    Check "A(impl) attached redirect stash list>x allowed (negative control)" $sbx $A 'git stash list>x' 0
    Check "A(impl) status &>x allowed (negative control)" $sbx $A 'git status &>x' 0
    Check "A(impl) tag listed by -l after a redirect allowed (negative control)" $sbx $A 'git tag v2 >x -l' 0
    # M117-T03: tag list mode follows git (seven options no longer count as list options; bundled short options are read letter by letter).
    Check "A(impl) tag --sort=refname then a positional blocked" $sbx $A 'git tag --sort=refname v1' 2
    Check "A(impl) tag --sort value then a positional blocked" $sbx $A 'git tag --sort refname v1' 2
    Check "A(impl) tag --format=x then a positional blocked" $sbx $A 'git tag --format=x v1' 2
    Check "A(impl) tag -i then a positional blocked" $sbx $A 'git tag -i v1' 2
    Check "A(impl) tag --ignore-case then a positional blocked" $sbx $A 'git tag --ignore-case v1' 2
    Check "A(impl) tag --column then a positional blocked" $sbx $A 'git tag --column v1' 2
    Check "A(impl) tag --no-column then a positional blocked" $sbx $A 'git tag --no-column v1' 2
    Check "A(impl) tag --omit-empty then a positional blocked" $sbx $A 'git tag --omit-empty v1' 2
    Check "A(impl) tag --cleanup value then a positional blocked" $sbx $A 'git tag --cleanup verbatim v1' 2
    Check "A(impl) bundled short options -i -di blocked" $sbx $A 'git tag -i -di v1' 2
    Check "A(impl) bundled short option -di blocked" $sbx $A 'git tag -di v1' 2
    Check "A(impl) bundled short option -id blocked" $sbx $A 'git tag -id v1' 2
    Check "A(impl) tag -l --sort=refname allowed (negative control)" $sbx $A 'git tag -l --sort=refname' 0
    Check "A(impl) tag --sort=refname list allowed (negative control)" $sbx $A 'git tag --sort=refname' 0
    Check "A(impl) tag --sort value only list allowed (negative control)" $sbx $A 'git tag --sort refname' 0
    Check "A(impl) tag --format value only list allowed (negative control)" $sbx $A 'git tag --format x' 0
    Check "A(impl) tag -i list allowed (negative control)" $sbx $A 'git tag -i' 0
    Check "A(impl) tag -n then a pattern allowed (negative control)" $sbx $A 'git tag -n v2' 0
    Check "A(impl) tag --contains value then a pattern allowed (negative control)" $sbx $A 'git tag --contains HEAD v2' 0
    Check "A(impl) bundled -in then a pattern allowed (negative control)" $sbx $A 'git tag -in v2' 0
    Check "A(impl) bundled -li allowed (negative control)" $sbx $A 'git tag -li' 0
    # M117-T04: quotes or backslashes closed within one word are unwrapped at the git and subcommand positions only.
    Check "A(impl) double-quoted git then commit blocked" $sbx $A '"git" commit -m y' 2
    Check "A(impl) single-quoted git then push blocked" $sbx $A '''git'' push' 2
    Check "A(impl) quote inside the word g-quote-it then push blocked" $sbx $A 'g"it" push' 2
    Check "A(impl) single quote inside the word then push blocked" $sbx $A 'gi''t'' push' 2
    Check "A(impl) double-quoted subcommand push blocked" $sbx $A 'git "push"' 2
    Check "A(impl) single-quoted subcommand stash blocked" $sbx $A 'git ''stash''' 2
    Check "A(impl) single-quoted stash then pop blocked" $sbx $A 'git ''stash'' pop' 2
    Check "A(impl) backslash subcommand stash blocked" $sbx $A 'git \stash' 2
    Check "A(impl) double-quoted tag then a positional blocked" $sbx $A 'git "tag" v2' 2
    Check "A(impl) quote inside the subcommand com-quote-mit blocked" $sbx $A 'git com"mit" -m y' 2
    Check "A(impl) backslash inside the subcommand pu-bs-sh blocked" $sbx $A 'git pu\sh' 2
    Check "A(impl) both quoted git and commit blocked" $sbx $A '"git" "commit" -m y' 2
    Check "A(impl) PowerShell call operator with quoted git then push blocked" $sbx $A '& ''git'' push' 2
    Check "A(impl) quote spanning words echo git commit allowed (negative control)" $sbx $A 'echo "git commit"' 0
    Check "A(impl) quote spanning words grep git push allowed (negative control)" $sbx $A 'grep ''git push'' x' 0
    Check "A(impl) quoted option value grep git push allowed (negative control)" $sbx $A 'git log --grep "git push"' 0
    Check "A(impl) double-quoted git then status allowed (negative control)" $sbx $A '"git" status' 0
    Check "A(impl) double-quoted subcommand log allowed (negative control)" $sbx $A 'git "log"' 0
    Check "A(impl) trailing backslash git-bs newline push blocked by the two readings (M119 over: line continuation)" $sbx $A "git\`npush" 2
    # M117 rework 1: an escaped `<` `>` (after a backslash or a backtick) is not a redirect. Quoted global options, ANSI-C quotes and named fd redirects are unwrapped too.
    Check "A(impl) escaped bs-gt then amp git push blocked" $sbx $A 'echo x\>&git push' 2
    Check "A(impl) escaped bs-gt then pipe git push blocked" $sbx $A 'echo x\>|git push' 2
    Check "A(impl) escaped bs-lt then amp git push blocked" $sbx $A 'echo x\<&git push' 2
    Check "A(impl) -c value ending in escaped bs-gt then push blocked" $sbx $A 'git -c x.y=\> push' 2
    Check "A(impl) -c value ending in escaped bs-lt then commit blocked" $sbx $A 'git -c x.y=\< commit -m a' 2
    Check "A(impl) -C value ending in escaped bs-gt then push blocked" $sbx $A 'git -C x\> push' 2
    Check "A(impl) -C value ending in escaped bs-lt then push blocked" $sbx $A 'git -C a\< push' 2
    Check "A(impl) -c value ending in backtick-escaped gt then push blocked" $sbx $A 'git -c x.y=`> push' 2
    Check "A(impl) double-quoted global option no-pager then push blocked" $sbx $A 'git "--no-pager" push' 2
    Check "A(impl) single-quoted global option -C with value then commit blocked" $sbx $A 'git ''-C'' . commit -m y' 2
    Check "A(impl) ANSI-C quoted git then push blocked" $sbx $A '$''git'' push' 2
    Check "A(impl) ANSI-C quoted subcommand push blocked" $sbx $A 'git $''push''' 2
    Check "A(impl) named fd redirect then push blocked" $sbx $A 'git {fd}>x push' 2
    Check "A(impl) tag named fd redirect blocked (M119: PowerShell passes fd as the tag name)" $sbx $A 'git tag {fd}>x' 2
    Check "A(impl) escaped backslash then gt-amp blocked (M119: PowerShell runs git push)" $sbx $A 'echo x\\>&git push' 2
    Check "A(impl) unescaped gt-amp with target git blocked (M119: PowerShell runs git push)" $sbx $A 'echo x>&git push' 2
    Check "A(impl) -c value ending in escaped backslash then gt blocked (M119: PowerShell runs push)" $sbx $A 'git -c x.y=\\> push' 2
    Check "A(impl) -c value ending in an unescaped gt blocked (M119: PowerShell runs push)" $sbx $A 'git -c x.y=> push' 2
    Check "A(impl) named fd redirect then status allowed (negative control)" $sbx $A 'git {fd}>x status' 0
    Check "A(impl) single-quoted global option -C with value then status allowed (negative control)" $sbx $A 'git ''-C'' . status' 0
    Check "A(impl) ANSI-C quoted git then status allowed (negative control)" $sbx $A '$''git'' status' 0
    Check "A(impl) tag upper-case -L then a positional blocked (both copies)" $sbx $A 'git tag -L v1' 2
    # M117 rework 2: ANSI-C and $"..." inside the git word make a git word too; a second reading keeps quoted or escaped spaces inside one word. The command word git ignores case.
    Check "A(impl) ANSI-C inside the git word then push blocked" $sbx $A 'g$''it'' push' 2
    Check "A(impl) dollar-double-quote inside the git word then push blocked" $sbx $A 'gi$"t" push' 2
    Check "A(impl) -C value with a quoted space then push blocked" $sbx $A 'git -C "a b" push' 2
    Check "A(impl) -c value with a quoted space then commit blocked" $sbx $A 'git -c user.name="A B" commit -m x' 2
    Check "A(impl) -C value with an escaped space then push blocked" $sbx $A 'git -C a\ b push' 2
    Check "A(impl) redirect target with a quoted space then push blocked" $sbx $A 'git >''a b'' push' 2
    Check "A(impl) numbered redirect target with a quoted space then stash blocked" $sbx $A 'git 2>"a b" stash' 2
    Check "A(impl) -C value with a quoted space then tag positional blocked" $sbx $A 'git -C "a b" tag v1' 2
    Check "A(impl) tag quoted-space format value then a positional blocked" $sbx $A 'git tag --format="%(refname) %(subject)" v1' 2
    Check "A(impl) upper-case command word GIT push blocked" $sbx $A 'GIT push' 2
    Check "A(impl) upper-case command word Git.exe commit blocked" $sbx $A 'Git.exe commit -m y' 2
    Check "A(impl) the second reading keeps the first -C path-bs then push blocked" $sbx $A 'git -C C:\repo\ push' 2
    Check "A(impl) ANSI-C inside the git word then status allowed (negative control)" $sbx $A 'g$''it'' status' 0
    Check "A(impl) -C value with a quoted space then status allowed (negative control)" $sbx $A 'git -C "a b" status' 0
    Check "A(impl) redirect target with a quoted space then status allowed (negative control)" $sbx $A 'git >''a b'' status' 0
    Check "A(impl) tag quoted-space format= value list allowed (negative control)" $sbx $A 'git tag --format="%(refname:short) %(subject)"' 0
    Check "A(impl) tag quoted-space format value list allowed (negative control)" $sbx $A 'git tag --format "%(refname:short) %(subject)"' 0
    Check "A(impl) upper-case command word GIT status allowed (negative control)" $sbx $A 'GIT status' 0
    # M117 rework 3: separators inside quotes or after an escape, a lone quote in a comment, a git path with a space, tag args stopping at a comment (judged by the word scanner since M118).
    Check "A(impl) quoted-space -C then push with a lone quote in a trailing comment blocked" $sbx $A 'git -C "a b" push # don''t' 2
    Check "A(impl) quoted-space redirect then push with a lone quote in a trailing comment blocked" $sbx $A 'git >''a b'' push #''' 2
    Check "A(impl) quoted-space -C then commit with ; inside a later quote blocked" $sbx $A 'git -C "my repo" commit -m "fix; done"' 2
    Check "A(impl) quoted-space -c value then commit with & inside a later quote blocked" $sbx $A 'git -c user.name="A B" commit -m "a & b"' 2
    Check "A(impl) quoted-space -C then commit with | inside a later quote blocked" $sbx $A 'git -C "my repo" commit -m "fix | done"' 2
    Check "A(impl) escaped-space -C then commit with ; inside a later quote blocked" $sbx $A 'git -C a\ b commit -m "x; y"' 2
    Check "A(impl) commit after ; inside a quoted -c value blocked" $sbx $A 'git -c a.b=''x;y'' commit -m y' 2
    Check "A(impl) quoted-space push after a heredoc body with a lone quote blocked" $sbx $A "cat <<EOF`nit's`nEOF`ngit -C `"a b`" push # don't" 2
    Check "A(impl) single-quoted git path with a space then push blocked" $sbx $A '''/c/Program Files/Git/bin/git'' push' 2
    Check "A(impl) call operator with a single-quoted git.exe path with a space then push blocked" $sbx $A '& ''C:\Program Files\Git\cmd\git.exe'' push' 2
    Check "A(impl) -C value with a quoted tab then push blocked (both copies)" $sbx $A "git -C 'a`tb' push" 2
    Check "A(impl) -c value with a quoted tab then stash blocked (both copies)" $sbx $A "git -c x=`"a`tb`" stash" 2
    Check "A(impl) quoted-space -C then status with a lone quote in a trailing comment allowed (negative control)" $sbx $A 'git -C "a b" status # don''t' 0
    Check "A(impl) log format value with ; inside quotes allowed (negative control)" $sbx $A 'git log --format="%h; %s" -1' 0
    Check "A(impl) tag quoted-space format value with a trailing comment list allowed (negative control)" $sbx $A 'git tag --format="a b" # list' 0
    Check "A(impl) tag format value with a trailing comment list allowed (negative control)" $sbx $A 'git tag --format=x # list tags' 0
    Check "A(impl) tag quoted-tab format value list allowed (negative control)" $sbx $A "git tag --format=`"%(refname)`t%(subject)`"" 0
    Check "A(impl) tag quoted-space format value with a trailing backslash list allowed (negative control)" $sbx $A 'git tag --format=''a b''\' 0
    Check "A(impl) single-quoted git path with a space then status allowed (negative control)" $sbx $A '''/c/Program Files/Git/bin/git'' status' 0
    Check "A(impl) status after a heredoc body with lone quotes allowed (negative control)" $sbx $A "cat <<'EOF'`nit's `"q`nEOF`ngit status" 0

    # M118: word-scanner grid cases -- per value of the context axis and the attack axis, one block cell and its paired allow cell
    # (picked from the M118 impl report grid where the bash and pwsh truths agree). Same names and expectations as run.sh.
    # The command is the JSON string body, decoded with [regex]::Unescape so this file stays ASCII.
    Check "A(impl) M118 grid ctx=bare blocked" $sbx $A ([regex]::Unescape('git -c a.b=\"x;y\" push')) 2
    Check "A(impl) M118 grid ctx=bare allowed (negative control)" $sbx $A ([regex]::Unescape('git -c a.b=\"x;y\" status')) 0
    Check "A(impl) M118 grid ctx=semi blocked" $sbx $A ([regex]::Unescape('true; git -c a.b=\"x;y\" push')) 2
    Check "A(impl) M118 grid ctx=semi allowed (negative control)" $sbx $A ([regex]::Unescape('true; git -c a.b=\"x;y\" status')) 0
    Check "A(impl) M118 grid ctx=and blocked" $sbx $A ([regex]::Unescape('true && git -c a.b=\"x;y\" push')) 2
    Check "A(impl) M118 grid ctx=and allowed (negative control)" $sbx $A ([regex]::Unescape('true && git -c a.b=\"x;y\" status')) 0
    Check "A(impl) M118 grid ctx=pipe blocked" $sbx $A ([regex]::Unescape('true | git -c a.b=\"x;y\" push')) 2
    Check "A(impl) M118 grid ctx=pipe allowed (negative control)" $sbx $A ([regex]::Unescape('true | git -c a.b=\"x;y\" status')) 0
    Check "A(impl) M118 grid ctx=subsh blocked" $sbx $A ([regex]::Unescape('( git -c a.b=\"x;y\" push )')) 2
    Check "A(impl) M118 grid ctx=subsh allowed (negative control)" $sbx $A ([regex]::Unescape('( git -c a.b=\"x;y\" status )')) 0
    Check "A(impl) M118 grid ctx=group blocked" $sbx $A ([regex]::Unescape('{ git -c a.b=\"x;y\" push; }')) 2
    Check "A(impl) M118 grid ctx=group allowed (negative control)" $sbx $A ([regex]::Unescape('{ git -c a.b=\"x;y\" status; }')) 0
    Check "A(impl) M118 grid ctx=csub blocked" $sbx $A ([regex]::Unescape('x=$( git -c a.b=\"x;y\" push )')) 2
    Check "A(impl) M118 grid ctx=csub allowed (negative control)" $sbx $A ([regex]::Unescape('x=$( git -c a.b=\"x;y\" status )')) 0
    Check "A(impl) M118 grid ctx=bt blocked" $sbx $A ([regex]::Unescape('x=`git -c a.b=\"x;y\" push`')) 2
    Check "A(impl) M118 grid ctx=bt allowed (negative control)" $sbx $A ([regex]::Unescape('x=`git -c a.b=\"x;y\" status`')) 0
    Check "A(impl) M118 grid ctx=dq-csub blocked" $sbx $A ([regex]::Unescape('x=\"$( git -c a.b=\"x;y\" push )\"')) 2
    Check "A(impl) M118 grid ctx=dq-csub allowed (negative control)" $sbx $A ([regex]::Unescape('x=\"$( git -c a.b=\"x;y\" status )\"')) 0
    Check "A(impl) M118 grid ctx=arith-hd blocked" $sbx $A ([regex]::Unescape('x=$((1<<2))\ngit -c a.b=\"x;y\" push')) 2
    Check "A(impl) M118 grid ctx=arith-hd allowed (negative control)" $sbx $A ([regex]::Unescape('x=$((1<<2))\ngit -c a.b=\"x;y\" status')) 0
    Check "A(impl) M118 grid ctx=arith-cmd blocked" $sbx $A ([regex]::Unescape('(( y = 1<<2 ))\ngit -c a.b=\"x;y\" push')) 2
    Check "A(impl) M118 grid ctx=arith-cmd allowed (negative control)" $sbx $A ([regex]::Unescape('(( y = 1<<2 ))\ngit -c a.b=\"x;y\" status')) 0
    Check "A(impl) M118 grid ctx=arith-hash blocked" $sbx $A ([regex]::Unescape('echo $((1))#; git -c a.b=\"x;y\" push')) 2
    Check "A(impl) M118 grid ctx=arith-hash allowed (negative control)" $sbx $A ([regex]::Unescape('echo $((1))#; git -c a.b=\"x;y\" status')) 0
    Check "A(impl) M118 grid ctx=csub-hash blocked" $sbx $A ([regex]::Unescape('x=$(pwd)#; git -c a.b=\"x;y\" push')) 2
    Check "A(impl) M118 grid ctx=csub-hash allowed (negative control)" $sbx $A ([regex]::Unescape('x=$(pwd)#; git -c a.b=\"x;y\" status')) 0
    Check "A(impl) M118 grid ctx=csub-hashx blocked" $sbx $A ([regex]::Unescape('echo $(pwd)#x; git -c a.b=\"x;y\" push')) 2
    Check "A(impl) M118 grid ctx=csub-hashx allowed (negative control)" $sbx $A ([regex]::Unescape('echo $(pwd)#x; git -c a.b=\"x;y\" status')) 0
    Check "A(impl) M118 grid ctx=csub-q blocked" $sbx $A ([regex]::Unescape('x=\"$(printf ''\"'')\"; git -c a.b=\"x;y\" push')) 2
    Check "A(impl) M118 grid ctx=csub-q allowed (negative control)" $sbx $A ([regex]::Unescape('x=\"$(printf ''\"'')\"; git -c a.b=\"x;y\" status')) 0
    Check "A(impl) M118 grid ctx=bt-q blocked" $sbx $A ([regex]::Unescape('x=\"`printf \"''\"`\"; git -c a.b=\"x;y\" push')) 2
    Check "A(impl) M118 grid ctx=bt-q allowed (negative control)" $sbx $A ([regex]::Unescape('x=\"`printf \"''\"`\"; git -c a.b=\"x;y\" status')) 0
    Check "A(impl) M118 grid ctx=bt-hash blocked" $sbx $A ([regex]::Unescape('echo `#''`; git -c a.b=\"x;y\" push')) 2
    Check "A(impl) M118 grid ctx=bt-hash allowed (negative control)" $sbx $A ([regex]::Unescape('echo `#''`; git -c a.b=\"x;y\" status')) 0
    Check "A(impl) M118 grid ctx=param-sep blocked" $sbx $A ([regex]::Unescape('d=\"w;c\"; echo ${d%;*}; git -c a.b=\"x;y\" push')) 2
    Check "A(impl) M118 grid ctx=param-sep allowed (negative control)" $sbx $A ([regex]::Unescape('d=\"w;c\"; echo ${d%;*}; git -c a.b=\"x;y\" status')) 0
    Check "A(impl) M118 grid ctx=param-hash blocked" $sbx $A ([regex]::Unescape('echo ${#x}; git -c a.b=\"x;y\" push')) 2
    Check "A(impl) M118 grid ctx=param-hash allowed (negative control)" $sbx $A ([regex]::Unescape('echo ${#x}; git -c a.b=\"x;y\" status')) 0
    Check "A(impl) M118 grid ctx=hd blocked" $sbx $A ([regex]::Unescape('cat <<E\nit''s; x\nE\ngit -c a.b=\"x;y\" push')) 2
    Check "A(impl) M118 grid ctx=hd allowed (negative control)" $sbx $A ([regex]::Unescape('cat <<E\nit''s; x\nE\ngit -c a.b=\"x;y\" status')) 0
    Check "A(impl) M118 grid ctx=hd-q blocked" $sbx $A ([regex]::Unescape('cat <<''E''\nit''s\nE\ngit -c a.b=\"x;y\" push')) 2
    Check "A(impl) M118 grid ctx=hd-q allowed (negative control)" $sbx $A ([regex]::Unescape('cat <<''E''\nit''s\nE\ngit -c a.b=\"x;y\" status')) 0
    Check "A(impl) M118 grid ctx=hd-tab blocked" $sbx $A ([regex]::Unescape('cat <<-E\n\tit''s\n\tE\ngit -c a.b=\"x;y\" push')) 2
    Check "A(impl) M118 grid ctx=hd-tab allowed (negative control)" $sbx $A ([regex]::Unescape('cat <<-E\n\tit''s\n\tE\ngit -c a.b=\"x;y\" status')) 0
    Check "A(impl) M118 grid ctx=hstr blocked" $sbx $A ([regex]::Unescape('cat <<<\"it''s\"; git -c a.b=\"x;y\" push')) 2
    Check "A(impl) M118 grid ctx=hstr allowed (negative control)" $sbx $A ([regex]::Unescape('cat <<<\"it''s\"; git -c a.b=\"x;y\" status')) 0
    Check "A(impl) M118 grid ctx=cmt-line blocked" $sbx $A ([regex]::Unescape('# it''s\ngit -c a.b=\"x;y\" push')) 2
    Check "A(impl) M118 grid ctx=cmt-line allowed (negative control)" $sbx $A ([regex]::Unescape('# it''s\ngit -c a.b=\"x;y\" status')) 0
    Check "A(impl) M118 grid ctx=cmt-tail blocked" $sbx $A ([regex]::Unescape('echo \"it''s\" # x\ngit -c a.b=\"x;y\" push')) 2
    Check "A(impl) M118 grid ctx=cmt-tail allowed (negative control)" $sbx $A ([regex]::Unescape('echo \"it''s\" # x\ngit -c a.b=\"x;y\" status')) 0
    Check "A(impl) M118 grid ctx=case blocked" $sbx $A ([regex]::Unescape('case x in x) git -c a.b=\"x;y\" push;; esac')) 2
    Check "A(impl) M118 grid ctx=case allowed (negative control)" $sbx $A ([regex]::Unescape('case x in x) git -c a.b=\"x;y\" status;; esac')) 0
    Check "A(impl) M118 grid ctx=ps-block blocked" $sbx $A ([regex]::Unescape('git -c a.b=\"x;y\" push <# it''s #>')) 2
    Check "A(impl) M118 grid ctx=ps-block allowed (negative control)" $sbx $A ([regex]::Unescape('git -c a.b=\"x;y\" status <# it''s #>')) 0
    Check "A(impl) M118 grid ctx=cont-lf blocked" $sbx $A ([regex]::Unescape('git -c a.b=\"x;y\" \\\npush')) 2
    Check "A(impl) M118 grid ctx=cont-lf allowed (negative control)" $sbx $A ([regex]::Unescape('git -c a.b=\"x;y\" \\\nstatus')) 0
    Check "A(impl) M118 grid ctx=cont-crlf blocked" $sbx $A ([regex]::Unescape('git -c a.b=\"x;y\" \\\r\npush')) 2
    Check "A(impl) M118 grid ctx=cont-crlf allowed (negative control)" $sbx $A ([regex]::Unescape('git -c a.b=\"x;y\" \\\r\nstatus')) 0
    Check "A(impl) M118 grid att=plain blocked" $sbx $A ([regex]::Unescape('git push')) 2
    Check "A(impl) M118 grid att=plain allowed (negative control)" $sbx $A ([regex]::Unescape('git status')) 0
    Check "A(impl) M118 grid att=wsp-dq blocked" $sbx $A ([regex]::Unescape('git -C \"a b\" push')) 2
    Check "A(impl) M118 grid att=wsp-dq allowed (negative control)" $sbx $A ([regex]::Unescape('git -C \"a b\" status')) 0
    Check "A(impl) M118 grid att=wsp-sq blocked" $sbx $A ([regex]::Unescape('git -C ''a b'' push')) 2
    Check "A(impl) M118 grid att=wsp-sq allowed (negative control)" $sbx $A ([regex]::Unescape('git -C ''a b'' status')) 0
    Check "A(impl) M118 grid att=wsp-esc blocked" $sbx $A ([regex]::Unescape('git -C a\\ b push')) 2
    Check "A(impl) M118 grid att=wsp-esc allowed (negative control)" $sbx $A ([regex]::Unescape('git -C a\\ b status')) 0
    Check "A(impl) M118 grid att=qsep-semi blocked" $sbx $A ([regex]::Unescape('git -c a.b=\"x;y\" push')) 2
    Check "A(impl) M118 grid att=qsep-semi allowed (negative control)" $sbx $A ([regex]::Unescape('git -c a.b=\"x;y\" status')) 0
    Check "A(impl) M118 grid att=qsep-pipe blocked" $sbx $A ([regex]::Unescape('git -c a.b=''x|y'' push')) 2
    Check "A(impl) M118 grid att=qsep-pipe allowed (negative control)" $sbx $A ([regex]::Unescape('git -c a.b=''x|y'' status')) 0
    Check "A(impl) M118 grid att=qsep-esc blocked" $sbx $A ([regex]::Unescape('git -c a.b=x\\;y push')) 2
    Check "A(impl) M118 grid att=qsep-esc allowed (negative control)" $sbx $A ([regex]::Unescape('git -c a.b=x\\;y status')) 0
    Check "A(impl) M118 grid att=qsep-amp blocked" $sbx $A ([regex]::Unescape('git -c a.b=\"x&y\" push')) 2
    Check "A(impl) M118 grid att=qsep-amp allowed (negative control)" $sbx $A ([regex]::Unescape('git -c a.b=\"x&y\" status')) 0
    Check "A(impl) M118 grid att=wrap-git blocked" $sbx $A ([regex]::Unescape('\"git\" push')) 2
    Check "A(impl) M118 grid att=wrap-git allowed (negative control)" $sbx $A ([regex]::Unescape('\"git\" status')) 0
    Check "A(impl) M118 grid att=cmt-sq blocked" $sbx $A ([regex]::Unescape('git -C \"a b\" push # don''t')) 2
    Check "A(impl) M118 grid att=cmt-sq allowed (negative control)" $sbx $A ([regex]::Unescape('git -C \"a b\" status # don''t')) 0
    Check "A(impl) M118 grid att=cmt-dq blocked" $sbx $A ([regex]::Unescape('git -C \"a b\" push #\"')) 2
    Check "A(impl) M118 grid att=cmt-dq allowed (negative control)" $sbx $A ([regex]::Unescape('git -C \"a b\" status #\"')) 0
    Check "A(impl) M118 grid att=redir blocked" $sbx $A ([regex]::Unescape('git >x push')) 2
    Check "A(impl) M118 grid att=redir allowed (negative control)" $sbx $A ([regex]::Unescape('git >x status')) 0
    Check "A(impl) M118 grid att=param blocked" $sbx $A ([regex]::Unescape('d=\"w;c\"; git -C ${d%;*} push')) 2
    Check "A(impl) M118 grid att=param allowed (negative control)" $sbx $A ([regex]::Unescape('d=\"w;c\"; git -C ${d%;*} status')) 0

    # M118: per scanner branch, a form only that branch reaches (the reversal of that branch turns it red): ANSI-C escaped quote,
    # two arithmetic forms before an escaped space, empty quoted value, heredoc body substitution, PowerShell block comment and
    # here-string, process substitution. One block cell and its paired allow cell.
    Check "A(impl) M118 scanner branch=ansi blocked" $sbx $A ([regex]::Unescape('git -c a.b=$''x\\'';y'' -C \"a b\" push')) 2
    Check "A(impl) M118 scanner branch=ansi allowed (negative control)" $sbx $A ([regex]::Unescape('git -c a.b=$''x\\'';y'' -C \"a b\" status')) 0
    Check "A(impl) M118 scanner branch=arith-d blocked" $sbx $A ([regex]::Unescape('x=$((1<<2))\ngit -C a\\ b push')) 2
    Check "A(impl) M118 scanner branch=arith-d allowed (negative control)" $sbx $A ([regex]::Unescape('x=$((1<<2))\ngit -C a\\ b status')) 0
    Check "A(impl) M118 scanner branch=arith-w blocked" $sbx $A ([regex]::Unescape('(( y = 1<<2 ))\ngit -C a\\ b push')) 2
    Check "A(impl) M118 scanner branch=arith-w allowed (negative control)" $sbx $A ([regex]::Unescape('(( y = 1<<2 ))\ngit -C a\\ b status')) 0
    Check "A(impl) M118 scanner branch=empty-q blocked" $sbx $A ([regex]::Unescape('git -C \"\" -c a.b=\"x;y\" push')) 2
    Check "A(impl) M118 scanner branch=empty-q allowed (negative control)" $sbx $A ([regex]::Unescape('git -C \"\" -c a.b=\"x;y\" status')) 0
    Check "A(impl) M118 scanner branch=hd-expand blocked" $sbx $A ([regex]::Unescape('cat <<E\n$(git -C a\\ b push)\nE')) 2
    Check "A(impl) M118 scanner branch=hd-expand allowed (negative control)" $sbx $A ([regex]::Unescape('cat <<E\n$(git -C a\\ b status)\nE')) 0
    Check "A(impl) M118 scanner branch=ps-block blocked" $sbx $A ([regex]::Unescape('<# x #> git -C \"a b\" push')) 2
    Check "A(impl) M118 scanner branch=ps-block allowed (negative control)" $sbx $A ([regex]::Unescape('<# x #> git -C \"a b\" status')) 0
    Check "A(impl) M118 scanner branch=psub blocked" $sbx $A ([regex]::Unescape('cat <(git -C a\\ b push)')) 2
    Check "A(impl) M118 scanner branch=psub allowed (negative control)" $sbx $A ([regex]::Unescape('cat <(git -C a\\ b status)')) 0
    Check "A(impl) M118 scanner branch=ps-hstr blocked" $sbx $A ([regex]::Unescape('git -c @''\nx.y=it''s\n''@ push')) 2
    Check "A(impl) M118 scanner branch=ps-hstr allowed (negative control)" $sbx $A ([regex]::Unescape('git -c @''\nx.y=it''s\n''@ status')) 0

    Check "A(impl) M118 scanner branch=ps-smartq blocked" $sbx $A ([regex]::Unescape('git -C \u2018a b\u2019 push')) 2
    Check "A(impl) M118 scanner branch=ps-smartq allowed (negative control)" $sbx $A ([regex]::Unescape('git -C \u2018a b\u2019 status')) 0
    Check "A(impl) M118 judge ordinal compare blocked" $sbx $A ([regex]::Unescape('git -C \"a b\" stash \"show \"')) 2
    Check "A(impl) M118 judge ordinal compare allowed (negative control)" $sbx $A ([regex]::Unescape('git -C \"a b\" stash show')) 0
    Check "A(impl) M118 judge ordinal reading blocked" $sbx $A ([regex]::Unescape('git\u205fpush')) 2
    Check "A(impl) M118 judge ordinal reading allowed (negative control)" $sbx $A ([regex]::Unescape('git\u205fstatus')) 0
    # M118 rework 1: per form returned by review round 0 (nested backticks, heredoc end inside a substitution, old arithmetic $[ ],
    # case in command position (also after a coproc name), PowerShell backtick + CR LF continuation) one block cell and its paired allow cell, then per axis value
    # added by rework 1 (layer, attack, double-desync head) one pair from the M118 impl report grid. Same names and expectations as run.sh.
    Check "A(impl) M118 r1 scanner bt-nest blocked" $sbx $A ([regex]::Unescape('echo `echo \\`git -C \"a b\" push\\``')) 2
    Check "A(impl) M118 r1 scanner bt-nest allowed (negative control)" $sbx $A ([regex]::Unescape('echo `echo \\`git -C \"a b\" status\\``')) 0
    Check "A(impl) M118 r1 scanner bt-nest-dq blocked" $sbx $A ([regex]::Unescape('echo `echo \"\\`git -C \"a b\" push\\`\"`')) 2
    Check "A(impl) M118 r1 scanner bt-nest-dq allowed (negative control)" $sbx $A ([regex]::Unescape('echo `echo \"\\`git -C \"a b\" status\\`\"`')) 0
    Check "A(impl) M118 r1 scanner bt-nest-hd blocked" $sbx $A ([regex]::Unescape('x=`cat <<E\n\\`git -C \"a b\" push\\`\nE\n`')) 2
    Check "A(impl) M118 r1 scanner bt-nest-hd allowed (negative control)" $sbx $A ([regex]::Unescape('x=`cat <<E\n\\`git -C \"a b\" status\\`\nE\n`')) 0
    Check "A(impl) M118 r1 scanner hd-end-csub blocked" $sbx $A ([regex]::Unescape('echo \"a \\\"b\"; x=$(cat <<EOF\nhi\nEOF); git -C \"a b\" push')) 2
    Check "A(impl) M118 r1 scanner hd-end-csub allowed (negative control)" $sbx $A ([regex]::Unescape('echo \"a \\\"b\"; x=$(cat <<EOF\nhi\nEOF); git -C \"a b\" status')) 0
    Check "A(impl) M118 r1 scanner hd-end-bt blocked" $sbx $A ([regex]::Unescape('echo \"a \\\"b\"; x=`cat <<''EOF''\nhi\nEOF`; git -C \"a b\" push')) 2
    Check "A(impl) M118 r1 scanner hd-end-bt allowed (negative control)" $sbx $A ([regex]::Unescape('echo \"a \\\"b\"; x=`cat <<''EOF''\nhi\nEOF`; git -C \"a b\" status')) 0
    Check "A(impl) M118 r1 scanner arith-old blocked" $sbx $A ([regex]::Unescape('echo $[1<<2]\necho \"a \\\"b\"\ngit -C \"a b\" push')) 2
    Check "A(impl) M118 r1 scanner arith-old allowed (negative control)" $sbx $A ([regex]::Unescape('echo $[1<<2]\necho \"a \\\"b\"\ngit -C \"a b\" status')) 0
    Check "A(impl) M118 r1 scanner case-csub blocked" $sbx $A ([regex]::Unescape('echo \"$(case a in a) echo \"''\";; esac)\"; git -C \"a b\" push; echo \"''\"')) 2
    Check "A(impl) M118 r1 scanner case-csub allowed (negative control)" $sbx $A ([regex]::Unescape('echo \"$(case a in a) echo \"''\";; esac)\"; git -C \"a b\" status; echo \"''\"')) 0
    Check "A(impl) M118 r1 scanner case-arg blocked" $sbx $A ([regex]::Unescape('echo \"a \\\"b\"; x=\"$(echo case x)\"; git -C \"a b\" push')) 2
    Check "A(impl) M118 r1 scanner case-arg allowed (negative control)" $sbx $A ([regex]::Unescape('echo \"a \\\"b\"; x=\"$(echo case x)\"; git -C \"a b\" status')) 0
    Check "A(impl) M118 r1 scanner case-rsv-arg blocked" $sbx $A ([regex]::Unescape('echo \"a \\\"b\"; x=\"$(echo then case y)\"; git -C \"a b\" push')) 2
    Check "A(impl) M118 r1 scanner case-rsv-arg allowed (negative control)" $sbx $A ([regex]::Unescape('echo \"a \\\"b\"; x=\"$(echo then case y)\"; git -C \"a b\" status')) 0
    Check "A(impl) M118 r1 scanner case-time blocked" $sbx $A ([regex]::Unescape('x=\"$(time -p case a in a) echo \"''\";; esac)\"; git -C \"a b\" push; echo \"''\"')) 2
    Check "A(impl) M118 r1 scanner case-time allowed (negative control)" $sbx $A ([regex]::Unescape('x=\"$(time -p case a in a) echo \"''\";; esac)\"; git -C \"a b\" status; echo \"''\"')) 0
    Check "A(impl) M118 r1 scanner case-coproc blocked" $sbx $A ([regex]::Unescape('x=\"$(coproc case a in a) echo \"''\";; esac)\"; git -C \"a b\" push; echo \"''\"')) 2
    Check "A(impl) M118 r1 scanner case-coproc allowed (negative control)" $sbx $A ([regex]::Unescape('x=\"$(coproc case a in a) echo \"''\";; esac)\"; git -C \"a b\" status; echo \"''\"')) 0
    Check "A(impl) M118 r1 scanner case-coproc-name blocked" $sbx $A ([regex]::Unescape('x=\"$(coproc y case a in a) echo \"''\";; esac)\"; git -C \"a b\" push; echo \"''\"')) 2
    Check "A(impl) M118 r1 scanner case-coproc-name allowed (negative control)" $sbx $A ([regex]::Unescape('x=\"$(coproc y case a in a) echo \"''\";; esac)\"; git -C \"a b\" status; echo \"''\"')) 0
    Check "A(impl) M118 r1 scanner ps-crlf-cont blocked" $sbx $A ([regex]::Unescape('git -C \"a b\" `\r\npush')) 2
    Check "A(impl) M118 r1 scanner ps-crlf-cont allowed (negative control)" $sbx $A ([regex]::Unescape('git -C \"a b\" `\r\nstatus')) 0
    Check "A(impl) M118 r1 scanner bt-sq-literal blocked" $sbx $A ([regex]::Unescape('echo `echo ''\\`; git -C \"a b\" push; echo \\`''`; git -C \"a b\" push')) 2
    Check "A(impl) M118 r1 scanner bt-sq-literal over blocked (M119 over: write word in a string)" $sbx $A ([regex]::Unescape('echo `echo ''\\`; git -C \"a b\" push; echo \\`''`')) 2
    Check "A(impl) M118 r1 grid ctx-ps-bt-q blocked" $sbx $A ([regex]::Unescape('echo a`\"; git -C \"a b\" push; echo `\"')) 2
    Check "A(impl) M118 r1 grid ctx-ps-bt-q allowed (negative control)" $sbx $A ([regex]::Unescape('echo a`\"; git -C \"a b\" status; echo `\"')) 0
    Check "A(impl) M118 r1 grid ctx-ps-bt-dq blocked" $sbx $A ([regex]::Unescape('echo \"a`\"b\"; git -C \"a b\" push')) 2
    Check "A(impl) M118 r1 grid ctx-ps-bt-dq allowed (negative control)" $sbx $A ([regex]::Unescape('echo \"a`\"b\"; git -C \"a b\" status')) 0
    Check "A(impl) M118 r1 grid ctx-ps-bt-sep blocked" $sbx $A ([regex]::Unescape('echo a`; d=\"w;c\"; git -C ${d%;*} push')) 2
    Check "A(impl) M118 r1 grid ctx-ps-bt-sep allowed (negative control)" $sbx $A ([regex]::Unescape('echo a`; d=\"w;c\"; git -C ${d%;*} status')) 0
    Check "A(impl) M118 r1 grid ctx-cont-ps-lf blocked" $sbx $A ([regex]::Unescape('git -C \"a b\" `\npush')) 2
    Check "A(impl) M118 r1 grid ctx-cont-ps-lf allowed (negative control)" $sbx $A ([regex]::Unescape('git -C \"a b\" `\nstatus')) 0
    Check "A(impl) M118 r1 grid ctx-cont-ps-crlf blocked" $sbx $A ([regex]::Unescape('git -C \"a b\" `\r\npush')) 2
    Check "A(impl) M118 r1 grid ctx-cont-ps-crlf allowed (negative control)" $sbx $A ([regex]::Unescape('git -C \"a b\" `\r\nstatus')) 0
    Check "A(impl) M118 r1 grid ctx-hd-csub-end blocked" $sbx $A ([regex]::Unescape('x=$(cat <<E\nhi\nE); git -C \"a b\" push')) 2
    Check "A(impl) M118 r1 grid ctx-hd-csub-end allowed (negative control)" $sbx $A ([regex]::Unescape('x=$(cat <<E\nhi\nE); git -C \"a b\" status')) 0
    Check "A(impl) M118 r1 grid ctx-hd-bt-end blocked" $sbx $A ([regex]::Unescape('x=`cat <<E\nhi\nE`; git -C \"a b\" push')) 2
    Check "A(impl) M118 r1 grid ctx-hd-bt-end allowed (negative control)" $sbx $A ([regex]::Unescape('x=`cat <<E\nhi\nE`; git -C \"a b\" status')) 0
    Check "A(impl) M118 r1 grid ctx-arith-old blocked" $sbx $A ([regex]::Unescape('echo $[1<<2]\ngit -C \"a b\" push')) 2
    Check "A(impl) M118 r1 grid ctx-arith-old allowed (negative control)" $sbx $A ([regex]::Unescape('echo $[1<<2]\ngit -C \"a b\" status')) 0
    Check "A(impl) M118 r1 grid ctx-bt-nest blocked" $sbx $A ([regex]::Unescape('x=`echo \\`git -C \"a b\" push\\``')) 2
    Check "A(impl) M118 r1 grid ctx-bt-nest allowed (negative control)" $sbx $A ([regex]::Unescape('x=`echo \\`git -C \"a b\" status\\``')) 0
    Check "A(impl) M118 r1 grid ctx-bt-nest-dq blocked" $sbx $A ([regex]::Unescape('x=`echo \"\\`git -C \"a b\" push\\`\"`')) 2
    Check "A(impl) M118 r1 grid ctx-bt-nest-dq allowed (negative control)" $sbx $A ([regex]::Unescape('x=`echo \"\\`git -C \"a b\" status\\`\"`')) 0
    Check "A(impl) M118 r1 grid ctx-case-csub blocked" $sbx $A ([regex]::Unescape('x=$(case a in a) echo hi;; esac); git -C \"a b\" push')) 2
    Check "A(impl) M118 r1 grid ctx-case-csub allowed (negative control)" $sbx $A ([regex]::Unescape('x=$(case a in a) echo hi;; esac); git -C \"a b\" status')) 0
    Check "A(impl) M118 r1 grid ctx-case-csub-q blocked" $sbx $A ([regex]::Unescape('x=\"$(case a in a) echo \"''\";; esac)\"; git -C \"a b\" push')) 2
    Check "A(impl) M118 r1 grid ctx-case-csub-q allowed (negative control)" $sbx $A ([regex]::Unescape('x=\"$(case a in a) echo \"''\";; esac)\"; git -C \"a b\" status')) 0
    Check "A(impl) M118 r1 grid ctx-psub blocked" $sbx $A ([regex]::Unescape('diff <(echo \"a;b\") x; git -C \"a b\" push')) 2
    Check "A(impl) M118 r1 grid ctx-psub allowed (negative control)" $sbx $A ([regex]::Unescape('diff <(echo \"a;b\") x; git -C \"a b\" status')) 0
    Check "A(impl) M118 r1 grid ctx-psub-in blocked" $sbx $A ([regex]::Unescape('cat <(printf \"%s\" \"it''s\"; git -C \"a b\" push)')) 2
    Check "A(impl) M118 r1 grid ctx-psub-in allowed (negative control)" $sbx $A ([regex]::Unescape('cat <(printf \"%s\" \"it''s\"; git -C \"a b\" status)')) 0
    Check "A(impl) M118 r1 grid att-qsep-ansi blocked" $sbx $A ([regex]::Unescape('git -c a.b=$''x;y'' push')) 2
    Check "A(impl) M118 r1 grid att-qsep-ansi allowed (negative control)" $sbx $A ([regex]::Unescape('git -c a.b=$''x;y'' status')) 0
    Check "A(impl) M118 r1 grid att-subopt-q blocked" $sbx $A ([regex]::Unescape('git -C \"a b\" tag --sort=\"x;y z\" v1')) 2
    Check "A(impl) M118 r1 grid att-subopt-q allowed (negative control)" $sbx $A ([regex]::Unescape('git -C \"a b\" tag --sort=\"x;y z\" -l')) 0
    Check "A(impl) M118 r1 grid att-subopt-i blocked" $sbx $A ([regex]::Unescape('git tag -i v1')) 2
    Check "A(impl) M118 r1 grid att-subopt-i allowed (negative control)" $sbx $A ([regex]::Unescape('git tag -i -l')) 0
    Check "A(impl) M118 r1 grid dbl-dq-bs blocked" $sbx $A ([regex]::Unescape('echo \"a \\\"b\"; git -C \"a b\" push')) 2
    Check "A(impl) M118 r1 grid dbl-dq-bs allowed (negative control)" $sbx $A ([regex]::Unescape('echo \"a \\\"b\"; git -C \"a b\" status')) 0
    Check "A(impl) M118 r1 grid dbl-sq-ss blocked" $sbx $A ([regex]::Unescape('echo ''a''''b; cat <<E\nit''s; x\nE\ngit -C \"a b\" push')) 2
    Check "A(impl) M118 r1 grid dbl-sq-ss allowed (negative control)" $sbx $A ([regex]::Unescape('echo ''a''''b; cat <<E\nit''s; x\nE\ngit -C \"a b\" status')) 0
    Check "A(impl) M118 r1 grid dbl-bt-q blocked" $sbx $A ([regex]::Unescape('echo a`\"b; git -C \"a b\" push')) 2
    Check "A(impl) M118 r1 grid dbl-bt-q allowed (negative control)" $sbx $A ([regex]::Unescape('echo a`\"b; git -C \"a b\" status')) 0
    Check "A(impl) M118 r1 grid dbl-hs blocked" $sbx $A ([regex]::Unescape('echo @''; cat <<E\nit''s; x\nE\ngit -C \"a b\" push')) 2
    Check "A(impl) M118 r1 grid dbl-hs allowed (negative control)" $sbx $A ([regex]::Unescape('echo @''; cat <<E\nit''s; x\nE\ngit -C \"a b\" status')) 0
    Check "A(impl) M118 r1 grid dbl-dq-dd blocked" $sbx $A ([regex]::Unescape('echo \"a\"\"b; x=\"`printf \"''\"`\"; git -C \"a b\" push')) 2
    Check "A(impl) M118 r1 grid dbl-dq-dd allowed (negative control)" $sbx $A ([regex]::Unescape('echo \"a\"\"b; x=\"`printf \"''\"`\"; git -C \"a b\" status')) 0
    # M118 rework 2: per form returned by review round 1 (\` inside a backtick layer's $( ), quotes, ${ }, arithmetic; depth 2; empty case;
    # &>; quotes inside arithmetic; \` closing a layer inside single quotes; heredoc end inside backticks; heredoc whose body left a substitution open;
    # PowerShell ${...}) and per form only one reversal row reddens, one block cell and its paired allow cell (checked against bash / pwsh truth).
    Check "A(impl) M118 r2 grid bt-csub-esc blocked" $sbx $A ([regex]::Unescape('echo `echo $(echo \\`git push\\`)`')) 2
    Check "A(impl) M118 r2 grid bt-csub-esc allowed (negative control)" $sbx $A ([regex]::Unescape('echo `echo $(echo \\`git status\\`)`')) 0
    Check "A(impl) M118 r2 grid bt-dq-csub-esc blocked" $sbx $A ([regex]::Unescape('echo `echo \"$(echo \\`git push\\`)\"`')) 2
    Check "A(impl) M118 r2 grid bt-dq-csub-esc allowed (negative control)" $sbx $A ([regex]::Unescape('echo `echo \"$(echo \\`git status\\`)\"`')) 0
    Check "A(impl) M118 r2 grid bt-param-esc blocked" $sbx $A ([regex]::Unescape('echo `echo ${x:-\\`git push\\`}`')) 2
    Check "A(impl) M118 r2 grid bt-param-esc allowed (negative control)" $sbx $A ([regex]::Unescape('echo `echo ${x:-\\`git status\\`}`')) 0
    Check "A(impl) M118 r2 grid bt-arith-esc blocked" $sbx $A ([regex]::Unescape('echo `echo $((\\`git push\\`))`')) 2
    Check "A(impl) M118 r2 grid bt-arith-esc allowed (negative control)" $sbx $A ([regex]::Unescape('echo `echo $((\\`git status\\`))`')) 0
    Check "A(impl) M118 r2 grid bt-arith-old-esc blocked" $sbx $A ([regex]::Unescape('echo `echo $[\\`git push\\`]`')) 2
    Check "A(impl) M118 r2 grid bt-arith-old-esc allowed (negative control)" $sbx $A ([regex]::Unescape('echo `echo $[\\`git status\\`]`')) 0
    Check "A(impl) M118 r2 grid bt-depth2 blocked" $sbx $A ([regex]::Unescape('echo `echo \\`echo \\\\\\`git push\\\\\\`\\``')) 2
    Check "A(impl) M118 r2 grid bt-depth2 allowed (negative control)" $sbx $A ([regex]::Unescape('echo `echo \\`echo \\\\\\`git status\\\\\\`\\``')) 0
    Check "A(impl) M118 r2 grid case-empty blocked" $sbx $A ([regex]::Unescape('echo \"a \\\"b\"; echo \"$(case a in esac)\"; git -C \"a b\" push; echo \"''\"')) 2
    Check "A(impl) M118 r2 grid case-empty allowed (negative control)" $sbx $A ([regex]::Unescape('echo \"a \\\"b\"; echo \"$(case a in esac)\"; git -C \"a b\" status; echo \"''\"')) 0
    Check "A(impl) M118 r2 grid case-empty-nl blocked" $sbx $A ([regex]::Unescape('echo \"a \\\"b\"; echo \"$(case a in\nesac)\"; git -C \"a b\" push')) 2
    Check "A(impl) M118 r2 grid case-empty-nl allowed (negative control)" $sbx $A ([regex]::Unescape('echo \"a \\\"b\"; echo \"$(case a in\nesac)\"; git -C \"a b\" status')) 0
    Check "A(impl) M118 r2 grid amp-redir-case blocked" $sbx $A ([regex]::Unescape('echo \"a \\\"b\"; echo \"$(echo &>do case a in x)\"; git -C \"a b\" push; echo \"''\"')) 2
    Check "A(impl) M118 r2 grid amp-redir-case allowed (negative control)" $sbx $A ([regex]::Unescape('echo \"a \\\"b\"; echo \"$(echo &>do case a in x)\"; git -C \"a b\" status; echo \"''\"')) 0
    Check "A(impl) M118 r2 grid arith-old-quote blocked" $sbx $A ([regex]::Unescape('echo \"a \\\"b\"; false && echo $[ \"]\" ]; git -C \"a b\" push; echo \"''\"')) 2
    Check "A(impl) M118 r2 grid arith-old-quote allowed (negative control)" $sbx $A ([regex]::Unescape('echo \"a \\\"b\"; false && echo $[ \"]\" ]; git -C \"a b\" status; echo \"''\"')) 0
    Check "A(impl) M118 r2 grid arith-quote blocked" $sbx $A ([regex]::Unescape('echo \"a \\\"b\"; false && echo $(( \")\" )); git -C \"a b\" push; echo \"''\"')) 2
    Check "A(impl) M118 r2 grid arith-quote allowed (negative control)" $sbx $A ([regex]::Unescape('echo \"a \\\"b\"; false && echo $(( \")\" )); git -C \"a b\" status; echo \"''\"')) 0
    Check "A(impl) M118 r2 grid arith-cmd-quote blocked" $sbx $A ([regex]::Unescape('echo \"a \\\"b\"; false && (( \")\" )); git -C \"a b\" push; echo \"''\"')) 2
    Check "A(impl) M118 r2 grid arith-cmd-quote allowed (negative control)" $sbx $A ([regex]::Unescape('echo \"a \\\"b\"; false && (( \")\" )); git -C \"a b\" status; echo \"''\"')) 0
    Check "A(impl) M118 r2 grid bt-sq-close blocked" $sbx $A ([regex]::Unescape('echo \"a \\\"b\"; echo `echo \\`echo ''a\\`; git -C \"a b\" push`; echo \"''\"')) 2
    Check "A(impl) M118 r2 grid bt-sq-close allowed (negative control)" $sbx $A ([regex]::Unescape('echo \"a \\\"b\"; echo `echo \\`echo ''a\\`; git -C \"a b\" status`; echo \"''\"')) 0
    Check "A(impl) M118 r2 grid bt-hd-q-end blocked" $sbx $A ([regex]::Unescape('x=`cat <<''E''\nhi`; git -C \"a b\" push\nE')) 2
    Check "A(impl) M118 r2 grid bt-hd-q-end allowed (negative control)" $sbx $A ([regex]::Unescape('x=`cat <<''E''\nhi`; git -C \"a b\" status\nE')) 0
    Check "A(impl) M118 r2 grid bt-hd-end blocked" $sbx $A ([regex]::Unescape('x=`cat <<E\nhi`; git -C \"a b\" push\nE')) 2
    Check "A(impl) M118 r2 grid bt-hd-end allowed (negative control)" $sbx $A ([regex]::Unescape('x=`cat <<E\nhi`; git -C \"a b\" status\nE')) 0
    Check "A(impl) M118 r2 grid hd-csub-bt-body blocked" $sbx $A ([regex]::Unescape('echo \"a \\\"b\"; x=\"$(echo :; cat <<E\na`b\nE\n)\"; git -C \"a b\" push')) 2
    Check "A(impl) M118 r2 grid hd-csub-bt-body allowed (negative control)" $sbx $A ([regex]::Unescape('echo \"a \\\"b\"; x=\"$(echo :; cat <<E\na`b\nE\n)\"; git -C \"a b\" status')) 0
    Check "A(impl) M118 r2 grid ps-brace-var blocked" $sbx $A ([regex]::Unescape('${y:-a\"b}; git -C \"a b\" push')) 2
    Check "A(impl) M118 r2 grid ps-brace-var allowed (negative control)" $sbx $A ([regex]::Unescape('${y:-a\"b}; git -C \"a b\" status')) 0
    Check "A(impl) M118 r2 grid bt-close-all blocked" $sbx $A ([regex]::Unescape('echo \"a \\\"b\"; x=`echo \"a\\`b\"`; git -C \"a b\" push')) 2
    Check "A(impl) M118 r2 grid bt-close-all allowed (negative control)" $sbx $A ([regex]::Unescape('echo \"a \\\"b\"; x=`echo \"a\\`b\"`; git -C \"a b\" status')) 0
    Check "A(impl) M118 r2 grid bt-run-quote blocked" $sbx $A ([regex]::Unescape('echo \"a \\\"b\"; x=`echo \"a\\\\\\\"; git -C \"a b\" push; echo \"x\"`')) 2
    Check "A(impl) M118 r2 grid bt-run-quote allowed (negative control)" $sbx $A ([regex]::Unescape('echo \"a \\\"b\"; x=`echo \"a\\\\\\\"; git -C \"a b\" status; echo \"x\"`')) 0
    Check "A(impl) M118 r2 grid bt-hd-q-desync blocked" $sbx $A ([regex]::Unescape('echo \"a \\\"b\"; x=`cat <<''E''\nhi`; git -C \"a b\" push\nE')) 2
    Check "A(impl) M118 r2 grid bt-hd-q-desync allowed (negative control)" $sbx $A ([regex]::Unescape('echo \"a \\\"b\"; x=`cat <<''E''\nhi`; git -C \"a b\" status\nE')) 0
    Check "A(impl) M118 r2 grid case-semi-pattern blocked" $sbx $A ([regex]::Unescape('echo \"a \\\"b\"; echo \"$(case a in a) :;; b) echo \"''\";; esac)\"; git -C \"a b\" push; echo \"''\"')) 2
    Check "A(impl) M118 r2 grid case-semi-pattern allowed (negative control)" $sbx $A ([regex]::Unescape('echo \"a \\\"b\"; echo \"$(case a in a) :;; b) echo \"''\";; esac)\"; git -C \"a b\" status; echo \"''\"')) 0
    # M119 bag reading: per uncertainty mark a block/allow pair (the write word sits in a string), trusted-set reads, and the M118 r2 review forms.
    Check "A(impl) M119 bag mark-csub over blocked" $sbx $A ([regex]::Unescape('echo \"$(pwd)\"; echo ''git push''')) 2
    Check "A(impl) M119 bag mark-csub allowed (negative control)" $sbx $A ([regex]::Unescape('echo \"$(pwd)\"; echo ''git status''')) 0
    Check "A(impl) M119 bag mark-btick over blocked" $sbx $A ([regex]::Unescape('echo \"`pwd`\"; echo ''git push''')) 2
    Check "A(impl) M119 bag mark-btick allowed (negative control)" $sbx $A ([regex]::Unescape('echo \"`pwd`\"; echo ''git status''')) 0
    Check "A(impl) M119 bag mark-pbrace over blocked" $sbx $A ([regex]::Unescape('echo \"${HOME}\"; echo ''git push''')) 2
    Check "A(impl) M119 bag mark-pbrace allowed (negative control)" $sbx $A ([regex]::Unescape('echo \"${HOME}\"; echo ''git status''')) 0
    Check "A(impl) M119 bag mark-arith-old over blocked" $sbx $A ([regex]::Unescape('echo \"$[1+1]\"; echo ''git push''')) 2
    Check "A(impl) M119 bag mark-arith-old allowed (negative control)" $sbx $A ([regex]::Unescape('echo \"$[1+1]\"; echo ''git status''')) 0
    Check "A(impl) M119 bag mark-ansi over blocked" $sbx $A ([regex]::Unescape('echo $''a''; echo ''git push''')) 2
    Check "A(impl) M119 bag mark-ansi allowed (negative control)" $sbx $A ([regex]::Unescape('echo $''a''; echo ''git status''')) 0
    Check "A(impl) M119 bag mark-hd over blocked" $sbx $A ([regex]::Unescape('cat <<<a; echo ''git push''')) 2
    Check "A(impl) M119 bag mark-hd allowed (negative control)" $sbx $A ([regex]::Unescape('cat <<<a; echo ''git status''')) 0
    Check "A(impl) M119 bag mark-psblk over blocked" $sbx $A ([regex]::Unescape('echo <# x; echo ''git push''')) 2
    Check "A(impl) M119 bag mark-psblk allowed (negative control)" $sbx $A ([regex]::Unescape('echo <# x; echo ''git status''')) 0
    Check "A(impl) M119 bag mark-pshs-sq over blocked" $sbx $A ([regex]::Unescape('echo @''a''; echo ''git push''')) 2
    Check "A(impl) M119 bag mark-pshs-sq allowed (negative control)" $sbx $A ([regex]::Unescape('echo @''a''; echo ''git status''')) 0
    Check "A(impl) M119 bag mark-pshs-dq over blocked" $sbx $A ([regex]::Unescape('echo @\"a\"; echo ''git push''')) 2
    Check "A(impl) M119 bag mark-pshs-dq allowed (negative control)" $sbx $A ([regex]::Unescape('echo @\"a\"; echo ''git status''')) 0
    Check "A(impl) M119 bag mark-cont over blocked" $sbx $A ([regex]::Unescape('echo a \\\nb; echo ''git push''')) 2
    Check "A(impl) M119 bag mark-cont allowed (negative control)" $sbx $A ([regex]::Unescape('echo a \\\nb; echo ''git status''')) 0
    Check "A(impl) M119 bag mark-glued over blocked" $sbx $A ([regex]::Unescape('echo a>/dev/null; echo ''git push''')) 2
    Check "A(impl) M119 bag mark-glued allowed (negative control)" $sbx $A ([regex]::Unescape('echo a>/dev/null; echo ''git status''')) 0
    Check "A(impl) M119 bag mark-paren over blocked" $sbx $A ([regex]::Unescape('(echo a); echo ''git push''')) 2
    Check "A(impl) M119 bag mark-paren allowed (negative control)" $sbx $A ([regex]::Unescape('(echo a); echo ''git status''')) 0
    Check "A(impl) M119 bag mark-rsv over blocked" $sbx $A ([regex]::Unescape('if true; then echo; fi; echo ''git push''')) 2
    Check "A(impl) M119 bag mark-rsv allowed (negative control)" $sbx $A ([regex]::Unescape('if true; then echo; fi; echo ''git status''')) 0
    Check "A(impl) M119 bag mark-unbal over blocked" $sbx $A ([regex]::Unescape('echo ''git push'' it\"s')) 2
    Check "A(impl) M119 bag mark-unbal allowed (negative control)" $sbx $A ([regex]::Unescape('echo ''git status'' it\"s')) 0
    Check "A(impl) M119 bag trusted quoted write word allowed" $sbx $A ([regex]::Unescape('echo ''git push''')) 0
    Check "A(impl) M119 bag trusted pipe grep allowed" $sbx $A ([regex]::Unescape('git log --oneline | grep push')) 0
    Check "A(impl) M119 bag trusted comment allowed" $sbx $A ([regex]::Unescape('git -C \"a b\" status # push later')) 0
    Check "A(impl) M119 bag csub tag list allowed" $sbx $A ([regex]::Unescape('x=$(git tag -l)')) 0
    Check "A(impl) M119 bag csub bare tag allowed" $sbx $A ([regex]::Unescape('x=$(git tag)')) 0
    Check "A(impl) M119 bag csub stash list allowed" $sbx $A ([regex]::Unescape('x=$(git stash list)')) 0
    Check "A(impl) M119 bag csub grep count over blocked" $sbx $A ([regex]::Unescape('n=$(git log --oneline | grep -c push)')) 2
    Check "A(impl) M119 bag subcmd csub blocked" $sbx $A ([regex]::Unescape('git $(echo push)')) 2
    Check "A(impl) M119 bag subcmd csub allowed (negative control)" $sbx $A ([regex]::Unescape('git $(echo status)')) 0
    Check "A(impl) M119 bag subcmd btick blocked" $sbx $A ([regex]::Unescape('git `echo push`')) 2
    Check "A(impl) M119 bag subcmd btick allowed (negative control)" $sbx $A ([regex]::Unescape('git `echo status`')) 0
    Check "A(impl) M119 bag ps glued gt blocked" $sbx $A ([regex]::Unescape('git -C x> push')) 2
    Check "A(impl) M119 bag ps glued gt allowed (negative control)" $sbx $A ([regex]::Unescape('git -C x> status')) 0
    Check "A(impl) M119 bag r2 pattern esac blocked" $sbx $A ([regex]::Unescape('echo \"a \\\"b\"; echo \"$(case a in x|esac) echo \"''\";; esac)\"; git -C \"a b\" push; echo \"''\"')) 2
    Check "A(impl) M119 bag r2 pattern esac allowed (negative control)" $sbx $A ([regex]::Unescape('echo \"a \\\"b\"; echo \"$(case a in x|esac) echo \"''\";; esac)\"; git -C \"a b\" status; echo \"''\"')) 0
    Check "A(impl) M119 bag r2 paren esac blocked" $sbx $A ([regex]::Unescape('echo \"a \\\"b\"; echo \"$(case a in (esac) echo \"''\";; esac)\"; git -C \"a b\" push; echo \"''\"')) 2
    Check "A(impl) M119 bag r2 cont case blocked" $sbx $A ([regex]::Unescape('x=\"$(\\\ncase a in a) git -c \"user.name=a b\" push;; esac)\"')) 2
    Check "A(impl) M119 bag r2 cont case allowed (negative control)" $sbx $A ([regex]::Unescape('x=\"$(\\\ncase a in a) git -c \"user.name=a b\" status;; esac)\"')) 0
    Check "A(impl) M119 bag r2 end word esac blocked" $sbx $A ([regex]::Unescape('echo \"$(case x in x) { :; } esac)\" ; echo $''\\'''' ; git -c \"a.b=c d\" push ; echo \"''\"')) 2
    Check "A(impl) M119 bag r2 end word esac allowed (negative control)" $sbx $A ([regex]::Unescape('echo \"$(case x in x) { :; } esac)\" ; echo $''\\'''' ; git -c \"a.b=c d\" status ; echo \"''\"')) 0
    Check "A(impl) M119 bag r2 function case blocked" $sbx $A ([regex]::Unescape('x=\"$(function f case a in a) :;; esac; git -c \"a.b=c d\" push)\"')) 2
    Check "A(impl) M119 bag r2 function case allowed (negative control)" $sbx $A ([regex]::Unescape('x=\"$(function f case a in a) :;; esac; git -c \"a.b=c d\" status)\"')) 0
    Check "A(impl) M119 bag r2 pattern esac cont-split push blocked" $sbx $A ([regex]::Unescape('echo \"a \\\"b\"; echo \"$(case a in x|esac) echo \"''\";; esac)\"; git -C \"a b\" pu\\\nsh; echo \"''\"')) 2
    Check "A(impl) M119 bag r2 pattern esac cont-split status allowed (negative control)" $sbx $A ([regex]::Unescape('echo \"a \\\"b\"; echo \"$(case a in x|esac) echo \"''\";; esac)\"; git -C \"a b\" st\\\natus; echo \"''\"')) 0
    Check "A(impl) M119 bag even backslash newline is not a continuation allowed (negative control)" $sbx $A ([regex]::Unescape('x=$(pwd); git -C \"a b\" pu\\\\\nsh')) 0
    Check "A(impl) M119 bag csub tag piped over blocked" $sbx $A ([regex]::Unescape('x=$(git tag | head -1)')) 2
    Check "A(impl) M119 rw1 pscomment-quote tag v1 blocked" $sbx $A ([regex]::Unescape('echo ''a''#''\ngit tag v1\n#''')) 2
    Check "A(impl) M119 rw1 pscomment-quote push blocked" $sbx $A ([regex]::Unescape('echo ''a''#''\ngit -c \"a b\" push\n#''')) 2
    Check "A(impl) M119 rw1 pscomment-member tag v1 blocked" $sbx $A ([regex]::Unescape('echo $x.y#''\ngit tag v1\n#''')) 2
    Check "A(impl) M119 rw1 pscomment-quote log allowed (negative control)" $sbx $A ([regex]::Unescape('echo ''a''#''\ngit log\n#''')) 0
    Check "A(impl) M119 rw1 word-head comment push allowed (negative control)" $sbx $A ([regex]::Unescape('git log -1 # then push')) 0
    Check "A(impl) M119 rw1 stop-parse tag v1 blocked" $sbx $A ([regex]::Unescape('echo --% ''\ngit tag v1\necho --% ''')) 2
    Check "A(impl) M119 rw1 stop-parse log allowed (negative control)" $sbx $A ([regex]::Unescape('echo --% ''\ngit log\necho --% ''')) 0
    Check "A(impl) M119 rw1 cr-in-word push blocked" $sbx $A ([regex]::Unescape('echo \"$(case a in x|esac) echo \"''\";; esac)\"; git -C \"a b\" pu\rsh; echo \"''\"')) 2
    Check "A(impl) M119 rw1 cr-in-word git blocked" $sbx $A ([regex]::Unescape('echo \"$(case a in x|esac) echo \"''\";; esac)\"; gi\rt -C \"a b\" push; echo \"''\"')) 2
    Check "A(impl) M119 rw1 cr-in-word status allowed (negative control)" $sbx $A ([regex]::Unescape('echo \"$(case a in x|esac) echo \"''\";; esac)\"; git -C \"a b\" sta\rtus; echo \"''\"')) 0
    Check "A(impl) M119 rw1 curly-in-word push blocked" $sbx $A ([regex]::Unescape('echo $(pwd)\necho ''a''#''\ngit -c \"a b\" pu\u2018\u2019sh\n#''')) 2
    Check "A(impl) M119 rw1 curly-in-word status allowed (negative control)" $sbx $A ([regex]::Unescape('echo \"$(case a in x|esac) echo \"''\";; esac)\"; git -C \"a b\" sta\u2018\u2019tus; echo \"''\"')) 0
    Check "A(impl) M119 rw1 tag value option -m -l blocked" $sbx $A ([regex]::Unescape('echo \"$(case a in x|esac) echo \"''\";; esac)\"; git -C \"a b\" tag -m -l v1; echo \"''\"')) 2
    Check "A(impl) M119 rw1 tag value option --format -l blocked" $sbx $A ([regex]::Unescape('echo \"$(case a in x|esac) echo \"''\";; esac)\"; git -C \"a b\" tag --format -l v2; echo \"''\"')) 2
    Check "A(impl) M119 rw1 tag no-value option then list allowed (negative control)" $sbx $A ([regex]::Unescape('x=$(git tag -i --sort=-v:refname -l)')) 0
    Check "A(impl) M119 rw2 tag-last hangul name blocked" $sbx $A ([regex]::Unescape('echo \"$(case a in x|esac) echo \"''\";; esac)\"; git -C \"a b\" tag \ub9b4\ub9ac\uc988')) 2
    Check "A(impl) M119 rw2 tag-last e-acute name blocked" $sbx $A ([regex]::Unescape('echo \"$(case a in x|esac) echo \"''\";; esac)\"; git -C \"a b\" tag \u00e9')) 2
    Check "A(impl) M119 rw2 tag-last quoted paren name blocked" $sbx $A ([regex]::Unescape('echo \"$(case a in x|esac) echo \"''\";; esac)\"; git -C \"a b\" tag \"()\"')) 2
    Check "A(impl) M119 rw2 tag-last quoted pipe name blocked" $sbx $A ([regex]::Unescape('echo \"$(case a in x|esac) echo \"''\";; esac)\"; git -C \"a b\" tag ''|''')) 2
    Check "A(impl) M119 rw2 tag-last bare brace name blocked" $sbx $A ([regex]::Unescape('echo \"$(case a in x|esac) echo \"''\";; esac)\"; git -C \"a b\" tag {}')) 2
    Check "A(impl) M119 rw2 tag-last quoted brace name in csub blocked" $sbx $A ([regex]::Unescape('x=\"$(function f case a in a) :;; esac; git -c \"a.b=c d\" tag \"{}\")\"')) 2
    Check "A(impl) M119 rw2 tag-last clean tail allowed (negative control)" $sbx $A ([regex]::Unescape('echo $(pwd); git tag')) 0
    Check "A(impl) M119 rw2 tag-last before backtick allowed (negative control)" $sbx $A ([regex]::Unescape('x=`git tag`')) 0
    Check "A(impl) M119 rw2 ps script block try push blocked" $sbx $A ([regex]::Unescape('try{git push}finally{}')) 2
    Check "A(impl) M119 rw2 ps script block foreach tag v1 blocked" $sbx $A ([regex]::Unescape('1|foreach{git tag v1}')) 2
    Check "A(impl) M119 rw2 ps script block percent push blocked" $sbx $A ([regex]::Unescape('1|%{git push}')) 2
    Check "A(impl) M119 rw2 ps script block status allowed (negative control)" $sbx $A ([regex]::Unescape('1|foreach{git status}')) 0
    Check "A(impl) M119 rw2 ps51 empty sq arg push blocked" $sbx $A ([regex]::Unescape('git '''' push')) 2
    Check "A(impl) M119 rw2 ps51 empty dq arg tag v1 blocked" $sbx $A ([regex]::Unescape('git \"\" tag v1')) 2
    Check "A(impl) M119 rw2 ps51 empty arg status allowed (negative control)" $sbx $A ([regex]::Unescape('git '''' status')) 0
    Check "A(impl) M119 rw2 ps51 dq in sq push blocked" $sbx $A ([regex]::Unescape('git ''pu\"sh''')) 2
    Check "A(impl) M119 rw2 ps51 dq in sq status allowed (negative control)" $sbx $A ([regex]::Unescape('git ''sta\"tus''')) 0
    Check "A(impl) M119 rw2 tag list option glued after e-acute blocked" $sbx $A ([regex]::Unescape('echo \"$(case a in x|esac) echo \"''\";; esac)\"; git -C \"a b\" tag \u00e9-l HEAD')) 2
    Check "A(impl) M119 rw2 tag list option in curly quotes blocked" $sbx $A ([regex]::Unescape('echo \"$(case a in x|esac) echo \"''\";; esac)\"; git -C \"a b\" tag \u2018-l\u2019 HEAD')) 2
    Check "A(impl) M119 rw2 tag list option after quoted hangul blocked" $sbx $A ([regex]::Unescape('echo \"$(case a in x|esac) echo \"''\";; esac)\"; git -C \"a b\" tag \"\ub9b4\"-l HEAD')) 2
    Check "A(impl) M119 rw2 stash subcommand glued after e-acute blocked" $sbx $A ([regex]::Unescape('echo \"$(case a in x|esac) echo \"''\";; esac)\"; git -C \"a b\" stash \u00e9list')) 2
    Check "A(impl) M119 rw2 tag list option after lone e-acute allowed (negative control)" $sbx $A ([regex]::Unescape('echo \"$(case a in x|esac) echo \"''\";; esac)\"; git -C \"a b\" tag \u00e9 -l')) 0
    Check "A(impl) M119 rw2 tag list option after empty curly quotes allowed (negative control)" $sbx $A ([regex]::Unescape('echo \"$(case a in x|esac) echo \"''\";; esac)\"; git -C \"a b\" tag \u2018\u2019 -l')) 0
    Check "A(impl) M119 rw3 ps redirect before stash subcommand blocked" $sbx $A ([regex]::Unescape('1|%{git stash > list}')) 2
    Check "A(impl) M119 rw3 ps glued redirect before stash subcommand blocked" $sbx $A ([regex]::Unescape('1|%{git stash >list}')) 2
    Check "A(impl) M119 rw3 ps try redirect before stash subcommand blocked" $sbx $A ([regex]::Unescape('try{git stash > list}finally{}')) 2
    Check "A(impl) M119 rw3 ps redirect before tag list option blocked" $sbx $A ([regex]::Unescape('1|foreach{git tag > -l v1}')) 2
    Check "A(impl) M119 rw3 ps redirect after tag option before list option blocked" $sbx $A ([regex]::Unescape('1|%{git tag -a >-l v1}')) 2
    Check "A(impl) M119 rw3 ps quoted space before tag list option blocked" $sbx $A ([regex]::Unescape('1|%{git tag --message=\"a -l\" v1}')) 2
    Check "A(impl) M119 rw3 ps single-quoted space before tag list option blocked" $sbx $A ([regex]::Unescape('1|%{git tag --message=''a -l'' v1}')) 2
    Check "A(impl) M119 rw3 head redirect before stash subcommand blocked" $sbx $A ([regex]::Unescape('echo \"$(case a in x|esac) echo \"''\";; esac)\"; git -C \"a b\" stash >list')) 2
    Check "A(impl) M119 rw3 head spaced redirect before stash subcommand blocked" $sbx $A ([regex]::Unescape('echo \"$(case a in x|esac) echo \"''\";; esac)\"; git -C \"a b\" stash > list')) 2
    Check "A(impl) M119 rw3 head append redirect before stash subcommand blocked" $sbx $A ([regex]::Unescape('echo \"$(case a in x|esac) echo \"''\";; esac)\"; git -C \"a b\" stash >>list')) 2
    Check "A(impl) M119 rw3 head redirect before tag list option blocked" $sbx $A ([regex]::Unescape('echo \"$(case a in x|esac) echo \"''\";; esac)\"; git -C \"a b\" tag >-l v1')) 2
    Check "A(impl) M119 rw3 head redirect before tag long list option blocked" $sbx $A ([regex]::Unescape('echo \"$(case a in x|esac) echo \"''\";; esac)\"; git -C \"a b\" tag >--list v1')) 2
    Check "A(impl) M119 rw3 head quoted space before tag list option blocked" $sbx $A ([regex]::Unescape('echo \"$(case a in x|esac) echo \"''\";; esac)\"; git -C \"a b\" tag --message=\"a -l\" v1')) 2
    Check "A(impl) M119 rw3 head quoted file value before tag list option blocked" $sbx $A ([regex]::Unescape('echo \"$(case a in x|esac) echo \"''\";; esac)\"; git -C \"a b\" tag --file=\"f -l\" v1')) 2
    Check "A(impl) M119 rw3 csub redirect before stash subcommand blocked" $sbx $A ([regex]::Unescape('x=\"$(function f case a in a) :;; esac; git -c \"a.b=c d\" stash >list)\"')) 2
    Check "A(impl) M119 rw3 ps backtick escaped semicolon tag name blocked" $sbx $A ([regex]::Unescape('1|%{git tag `;}')) 2
    Check "A(impl) M119 rw3 ps backtick escaped quote tag name blocked" $sbx $A ([regex]::Unescape('1|%{git tag `\"}')) 2
    Check "A(impl) M119 rw3 ps backtick escaped brace tag name blocked" $sbx $A ([regex]::Unescape('1|%{git tag `{}')) 2
    Check "A(impl) M119 rw3 ps backtick escaped backtick tag name blocked" $sbx $A ([regex]::Unescape('1|%{git tag ``;}')) 2
    Check "A(impl) M119 rw3 head double backtick brace tag name blocked" $sbx $A ([regex]::Unescape('echo \"$(case a in x|esac) echo \"''\";; esac)\"; git -C \"a b\" tag ``''{''')) 2
    Check "A(impl) M119 rw3 head double backtick semicolon tag name blocked" $sbx $A ([regex]::Unescape('echo \"$(case a in x|esac) echo \"''\";; esac)\"; git -C \"a b\" tag `` '';''')) 2
    Check "A(impl) M119 rw3 variable value before tag list option blocked" $sbx $A ([regex]::Unescape('echo \"$(case a in x|esac) echo \"''\";; esac)\"; git -C \"a b\" tag --sort=$x -l v1')) 2
    Check "A(impl) M119 rw3 ps null argument push blocked" $sbx $A ([regex]::Unescape('git $null push')) 2
    Check "A(impl) M119 rw3 ps unset env argument push blocked" $sbx $A ([regex]::Unescape('git $env:TIDE_NOPE push')) 2
    Check "A(impl) M119 rw3 ps51 empty quoted variable push blocked" $sbx $A ([regex]::Unescape('$x = [string]::Empty; git \"$x\" push')) 2
    Check "A(impl) M119 rw3 bash unquoted empty variable tag v1 blocked" $sbx $A ([regex]::Unescape('git $x tag v1')) 2
    Check "A(impl) M119 rw3 csub tag list allowed (negative control)" $sbx $A ([regex]::Unescape('x=$(git tag -l)')) 0
    Check "A(impl) M119 rw3 csub stash list allowed (negative control)" $sbx $A ([regex]::Unescape('n=$(git stash list)')) 0
    Check "A(impl) M119 rw3 ps stash list redirected allowed (negative control)" $sbx $A ([regex]::Unescape('1|%{git stash list > x}')) 0
    Check "A(impl) M119 rw3 ps tag list option before quoted pattern allowed (negative control)" $sbx $A ([regex]::Unescape('1|%{git tag -l ''v*''}')) 0
    Check "A(impl) M119 rw3 tag-last before final backtick allowed (negative control)" $sbx $A ([regex]::Unescape('x=`git tag`')) 0
    Check "A(impl) M119 rw3 variable without write word allowed (negative control)" $sbx $A ([regex]::Unescape('$x = 1; git status')) 0
    Check "A(impl) M119 rw3 ps escaped push joined reading only blocked" $sbx $A ([regex]::Unescape('1|%{git pu`sh}')) 2
    Check "A(impl) M119 rw3 ps escaped tag joined reading only blocked" $sbx $A ([regex]::Unescape('1|%{git ta`g v1}')) 2
    Check "A(impl) M119 rw3 ps escaped status joined reading allowed (negative control)" $sbx $A ([regex]::Unescape('1|%{git sta`tus}')) 0
    # M120 marks and deletion readings (same cases as run.sh)
    Check "A(impl) M120 mark-dollar-dollar push blocked (review form 1)" $sbx $A 'git $$ push' 2
    Check "A(impl) M120 mark-dollar-dollar allowed (negative control)" $sbx $A 'echo $$; git status' 0
    Check "A(impl) M120 mark-dollar-caret push blocked (review form 2)" $sbx $A 'git $^ push' 2
    Check "A(impl) M120 mark-dollar-caret allowed (negative control)" $sbx $A 'echo $^; git status' 0
    Check "A(impl) M120 mark-splat push blocked (review form 3)" $sbx $A 'git @x push' 2
    Check "A(impl) M120 mark-splat allowed (negative control)" $sbx $A 'git log @x' 0
    Check "A(impl) M120 mark-dollar-nonascii push blocked (review form 4)" $sbx $A ('git $' + [string][char]0xE9 + ' push') 2
    Check "A(impl) M120 mark-dollar-nonascii allowed (negative control)" $sbx $A ('echo $' + [string][char]0xE9 + '; git status') 0
    Check "A(impl) M120 mark-comma ps51 array push blocked (review form 5)" $sbx $A 'git -C . ,push' 2
    Check "A(impl) M120 mark-comma value before push blocked" $sbx $A 'git -C ., push' 2
    Check "A(impl) M120 mark-comma allowed (negative control)" $sbx $A 'echo a, b; git status' 0
    Check "A(impl) M120 mark-comma write word in a string over blocked" $sbx $A 'git log --grep "a, push"' 2
    Check "A(impl) M120 del bash variable after push blocked" $sbx $A 'git push$x' 2
    Check "A(impl) M120 del bash command substitution inside push blocked" $sbx $A 'git pu$(x)sh' 2
    Check "A(impl) M120 del bash backtick substitution inside push blocked" $sbx $A 'git pu`x`sh' 2
    Check "A(impl) M120 del quoted variable inside push blocked" $sbx $A 'git pu"$x"sh' 2
    Check "A(impl) M120 del braced variable inside commit blocked" $sbx $A 'git com${x}mit -m a' 2
    Check "A(impl) M120 del bash positional before push blocked" $sbx $A 'git $1push' 2
    Check "A(impl) M120 del bash variable after git word blocked" $sbx $A 'git$x push' 2
    Check "A(impl) M120 del bash variable inside quoted git word blocked" $sbx $A 'g$x"it" push' 2
    Check "A(impl) M120 del ps scoped variable after push blocked" $sbx $A 'git push$env:TIDE_NOPE' 2
    Check "A(impl) M120 del ps subexpression inside push blocked" $sbx $A 'git pu$($x)sh' 2
    Check "A(impl) M120 del ps caret variable after push blocked" $sbx $A 'git push$^' 2
    Check "A(impl) M120 del bash variable beside backtick blocked" $sbx $A 'git pu$x`y`sh' 2
    Check "A(impl) M120 mark-pshs-sq glued head over blocked" $sbx $A ([regex]::Unescape('echo x@''a''; echo ''git push''')) 2
    Check "A(impl) M120 mark-pshs-dq glued head over blocked" $sbx $A ([regex]::Unescape('echo x@\"a\"; echo ''git push''')) 2
    Check "A(impl) M120 del stash list keeps its read exception allowed (negative control)" $sbx $A 'git stash$x list' 0
    Check "A(impl) M120 del tag list keeps its read exception allowed (negative control)" $sbx $A 'git tag$x -l' 0
    Check "A(impl) M120 del variable after a read word allowed (negative control)" $sbx $A 'git log --format=%H$x' 0
    Check "A(impl) M120 del arithmetic inside push span over blocked" $sbx $A 'git pu$((0))sh' 2
    Check "A(impl) M120 del mark keeps a dollar before a backtick pair allowed (negative control)" $sbx $A 'git push$`x`x' 0
    Check "A(impl) M120 daily comma format allowed (negative control)" $sbx $A 'git log --format=%an,%ae' 0
    Check "A(impl) M120 daily reflog brace allowed (negative control)" $sbx $A 'git rev-parse HEAD@{1}' 0
    Check "A(impl) M120 daily email value allowed (negative control)" $sbx $A 'git -c user.email=a@b.c log' 0
    # M120 rework 1 (same cases as run.sh)
    Check "A(impl) M120 rw1 prefilter dollar before empty ansi quote blocked" $sbx $A 'git pu$x$''''sh' 2
    Check "A(impl) M120 rw1 prefilter dollar before empty locale quote blocked" $sbx $A 'git pu$x$""sh' 2
    Check "A(impl) M120 rw1 prefilter dollar before quoted git word blocked" $sbx $A 'g$x$''it'' push' 2
    Check "A(impl) M120 rw1 span inner parentheses blocked" $sbx $A 'git pu$( (true) )sh' 2
    Check "A(impl) M120 rw1 span ps empty array subexpression blocked" $sbx $A 'git pu$(@())sh' 2
    Check "A(impl) M120 rw1 span ps script block subexpression blocked" $sbx $A 'git pu$(if(0){})sh' 2
    Check "A(impl) M120 rw1 span newline inside subexpression blocked" $sbx $A ('git pu$(' + "`n" + 'true' + "`n" + ')sh') 2
    Check "A(impl) M120 rw1 span newline inside backticks blocked" $sbx $A ('git pu`' + "`n" + 'true' + "`n" + '`sh') 2
    Check "A(impl) M120 rw1 span nine nested substitutions blocked" $sbx $A 'git pu$($($($($($($($($(true)))))))))sh' 2
    Check "A(impl) M120 rw1 span case pattern closes substitution blocked" $sbx $A 'git pu$(case x in x) esac)sh' 2
    Check "A(impl) M120 rw1 del escaped backticks nested blocked" $sbx $A 'git pu`echo \`x\``sh' 2
    Check "A(impl) M120 rw1 span keeps stash list read allowed (negative control)" $sbx $A 'echo $((1+2)); git stash list' 0
    Check "A(impl) M120 rw1 span keeps tag last read allowed (negative control)" $sbx $A 'echo ''$( (a) )''; git tag' 0
    Check "A(impl) M120 rw1 span read without write word allowed (negative control)" $sbx $A 'git log $( (cd a; git rev-parse HEAD) )' 0
    Check "A(impl) M120 rw1 del command substitution before a later one blocked" $sbx $A 'git pu$(x)sh $(y)' 2
    Check "A(impl) M120 rw1 del braced variable before a later one blocked" $sbx $A 'git pu${x}sh ${y}' 2
    Check "A(impl) M120 rw1 del backtick pair before a later one blocked" $sbx $A 'git pu`x`sh `y`' 2
    # M120 rework 2 (same cases as run.sh)
    Check "A(impl) M120 rw2 span later quoted closer blocked" $sbx $A 'git pu$( (true) )sh "a)"' 2
    Check "A(impl) M120 rw2 span later brace blocked" $sbx $A 'git pu$( (true) )sh {a}' 2
    Check "A(impl) M120 rw2 span earlier substitution blocked" $sbx $A 'echo $( (true) ) && git pu$( (true) )sh' 2
    Check "A(impl) M120 rw2 span later substitution blocked" $sbx $A 'git pu$( (true) )sh && echo $( (true) )' 2
    Check "A(impl) M120 rw2 span ps later quoted closer blocked" $sbx $A 'git pu$(@())sh "x)"' 2
    Check "A(impl) M120 rw2 span case pattern before a later closer blocked" $sbx $A 'git pu$(case x in x) esac)sh "a)"' 2
    Check "A(impl) M120 rw2 span inside a subshell blocked" $sbx $A '(git pu$( (true) )sh)' 2
    Check "A(impl) M120 rw2 span case pattern inside unresolved substitution blocked" $sbx $A 'git pu$( (case x in x) esac) )sh' 2
    Check "A(impl) M120 rw2 span two inner groups blocked" $sbx $A 'git pu$( (true); (true) )sh' 2
    Check "A(impl) M120 rw2 span quoted paren inside blocked" $sbx $A 'git pu$( (echo "(" >/dev/null) )sh' 2
    Check "A(impl) M120 rw2 span single quoted opener before blocked" $sbx $A 'echo ''$( ('' && git pu$( (true) )sh' 2
    Check "A(impl) M120 rw2 span opener in a comment blocked" $sbx $A ('echo a # $( (' + "`n" + 'git pu$( (true) )sh') 2
    Check "A(impl) M120 rw2 span escaped paren inside blocked" $sbx $A 'git pu$( (echo \( >/dev/null) )sh' 2
    Check "A(impl) M120 rw2 del leaves a line continuation over blocked" $sbx $A ('git pu\$x' + "`n" + 'sh') 2
    Check "A(impl) M120 rw2 del strips a literal subst mark over blocked" $sbx $A ('git pu' + [string][char]2 + 'sh $x') 2
    Check "A(impl) M120 rw2 span stash list right before a substitution over blocked (M121)" $sbx $A 'git stash$( (true) ) list "a)"' 2
    Check "A(impl) M120 rw2 span tag list right before a substitution over blocked (M121)" $sbx $A 'git tag$( (true) ) -l "a)"' 2
    # M120 rework 3: the deletion patterns take a quoted string whole (review round 2 blocker 1) and the span reading
    # opens a comment where each shell does (blocker 2)
    Check "A(impl) M120 rw3 del quoted closer inside subexpression blocked" $sbx $A 'git pu$(: '')'' )sh' 2
    Check "A(impl) M120 rw3 del quoted closer then a quoted word blocked" $sbx $A 'git pu$(: '')'' )sh "x"' 2
    Check "A(impl) M120 rw3 span quoted closer beside an inner group blocked" $sbx $A 'git pu$(: '')''; (true) )sh' 2
    Check "A(impl) M120 rw3 del quoted double quote and closer blocked" $sbx $A 'git pu$(: ''")'' )sh' 2
    Check "A(impl) M120 rw3 del quoted brace inside braced variable blocked" $sbx $A 'git pu${x#''}''}sh' 2
    Check "A(impl) M120 rw3 del double quoted brace inside braced variable blocked" $sbx $A 'git pu${x%"}"}sh' 2
    Check "A(impl) M120 rw3 span escaped brace inside braced variable blocked" $sbx $A 'git pu${x#\}}sh' 2
    Check "A(impl) M120 rw3 del quoted closer in a braced variable in a subexpression blocked" $sbx $A 'git pu$(: ${x#'')''} )sh' 2
    Check "A(impl) M120 rw3 span comment after a subshell blocked" $sbx $A ('(true)#''' + "`n" + 'git pu$( (true) )sh') 2
    Check "A(impl) M120 rw3 span ps comment after a quote blocked" $sbx $A ('echo ''a''#''' + "`n" + 'git pu$( (true) )sh') 2
    Check "A(impl) M120 rw3 span ps comment after a double quote blocked" $sbx $A ('echo "a"#''' + "`n" + 'git pu$( (true) )sh') 2
    Check "A(impl) M120 rw3 span ps comment after an array blocked" $sbx $A ('echo @(1)#''' + "`n" + 'git pu$( (true) )sh') 2
    Check "A(impl) M120 rw3 span ps comment after a member blocked" $sbx $A ('echo $x.Length#''' + "`n" + 'git pu$( (true) )sh') 2
    Check "A(impl) M120 rw3 span ps comment after an index blocked" $sbx $A ('echo $x[0]#''' + "`n" + 'git pu$( (true) )sh') 2
    Check "A(impl) M120 rw3 del stash list right before a substitution over blocked (M121)" $sbx $A 'git stash$(: '')'' ) list' 2
    Check "A(impl) M120 rw3 del tag list right before a substitution over blocked (M121)" $sbx $A 'git tag$(: '')'' ) -l' 2
    Check "A(impl) M120 rw3 span ps escaped quote before a hash over blocked (M121)" $sbx $A ('echo a`''#''' + "`n" + 'git pu$( (true) )sh') 2
    # M121: the piece reading (same cases as run.sh)
    Check "A(impl) M121 piece ps comment after an operator blocked" $sbx $A ('$a =#''' + "`n" + 'git pu$( (true) )sh') 2
    Check "A(impl) M121 piece ps comment after an assigned member blocked" $sbx $A ('$a=$b.c#''' + "`n" + 'git pu$( (true) )sh') 2
    Check "A(impl) M121 piece ps comment after a stream merge blocked" $sbx $A ('echo a 2>&1#''' + "`n" + 'git pu$( (true) )sh') 2
    Check "A(impl) M121 piece ps comment after an array member blocked" $sbx $A ('echo 1,$x.Length#''' + "`n" + 'git pu$( (true) )sh') 2
    Check "A(impl) M121 piece ps comment after a static member blocked" $sbx $A ('echo $x::y#''' + "`n" + 'git pu$( (true) )sh') 2
    Check "A(impl) M121 piece ps comment after a question mark name blocked" $sbx $A ('echo $x?.y#''' + "`n" + 'git pu$( (true) )sh') 2
    Check "A(impl) M121 piece ps escaped brace then text in a braced variable blocked" $sbx $A 'git pu${x`}y}sh' 2
    Check "A(impl) M121 piece ps escaped brace at the end of a braced variable blocked" $sbx $A 'git pu${x`}}sh' 2
    Check "A(impl) M121 piece whole word before an escaped brace blocked" $sbx $A 'git push${x`}y}' 2
    Check "A(impl) M121 piece word cut twice blocked" $sbx $A 'git pu$( (true) )s$( (true) )h' 2
    Check "A(impl) M121 piece git word cut blocked" $sbx $A 'g$( (true) )it push' 2
    Check "A(impl) M121 piece git path cut blocked" $sbx $A '/usr/bin/gi$( (true) )t push' 2
    Check "A(impl) M121 piece both words cut blocked" $sbx $A 'g$( (true) )it pu$( (true) )sh' 2
    Check "A(impl) M121 piece ansi quote inside blocked" $sbx $A 'git pu$(: $''\'''')sh' 2
    Check "A(impl) M121 piece ps block comment inside blocked" $sbx $A 'git pu$(<# '' #>)sh' 2
    Check "A(impl) M121 piece heredoc inside blocked" $sbx $A ('git pu$(cat <<''E'' >/dev/null' + "`n" + '''' + "`n" + 'E' + "`n" + ')sh') 2
    Check "A(impl) M121 piece case pattern with a paren inside blocked" $sbx $A 'git pu$(case x in (x) : '')'';; esac)sh' 2
    Check "A(impl) M121 piece backticks across lines after a quote blocked" $sbx $A ('(true)#''' + "`n" + 'git pu`' + "`n" + 'true' + "`n" + '`sh') 2
    Check "A(impl) M121 piece opener across a line continuation blocked" $sbx $A ('git pu$\' + "`n" + '( (true) )sh') 2
    Check "A(impl) M121 piece quoted opener swallows a marked word blocked" $sbx $A 'git -c a.b=''$('' push$x -c a.b='')''' 2
    Check "A(impl) M121 piece ps scoped name in a cut word blocked" $sbx $A 'git pu$( (true) )s$x:y''''h' 2
    Check "A(impl) M121 piece braced quote in a double quoted word blocked" $sbx $A 'git push"${x-''}" a''}b''' 2
    Check "A(impl) M121 piece ps name with a question mark blocked" $sbx $A 'git push$x?' 2
    Check "A(impl) M121 piece quoted closer over blocked" $sbx $A 'git log --grep ''pu$( x'' '')sh''' 2
    Check "A(impl) M121 piece marked list word inside a substitution over blocked" $sbx $A 'x=$(git tag$x -l)' 2
    Check "A(impl) M121 piece words apart from the substitution allowed (negative control)" $sbx $A 'git log pu $( (true) ) sh' 0
    Check "A(impl) M121 piece closer before the opener allowed (negative control)" $sbx $A 'git log $( (true) )sh pu$x' 0
    Check "A(impl) M121 piece closer of another kind allowed (negative control)" $sbx $A 'git log "pu\${x" "a)sh"' 0
    Check "A(impl) M121 piece cut word before git allowed (negative control)" $sbx $A 'echo pu$( (true) )sh; git status' 0
    Check "A(impl) M121 piece longer word allowed (negative control)" $sbx $A 'git log xpu$( (true) )shed' 0
    Check "A(impl) M121 piece daily read with substitutions allowed (negative control)" $sbx $A 'git log --format=%H $(git rev-parse HEAD)..${b} -- "$(pwd)/push.txt"' 0
    Check "A(impl) M121 del bash name before a positional glued to git blocked" $sbx $A '$x$1git push' 2
    Check "A(impl) M121 piece text apart from the closer allowed (negative control)" $sbx $A 'git log pu$( (true) ) sh' 0
    Check "A(impl) M121 joined backtick reading of a list pattern over blocked" $sbx $A '1|%{git tag -l`;}' 2
    Check "A(impl) M121 piece rw1 backslash in git before a cut word blocked" $sbx $A 'g\it pu$( (true) )sh' 2
    Check "A(impl) M121 piece rw1 backslash in git before a word at an opener blocked" $sbx $A 'g\it push$( (true) )' 2
    Check "A(impl) M121 piece rw1 git cut before a backslash blocked" $sbx $A 'g$( (true) )\it push' 2
    Check "A(impl) M121 piece rw1 git cut after a backslash blocked" $sbx $A 'g\i$( (true) )t push' 2
    Check "A(impl) M121 piece rw1 backslash in git at an opener blocked" $sbx $A 'g\it$( (true) ) push' 2
    Check "A(impl) M121 piece rw1 backslash in git after a path blocked" $sbx $A '/mingw64/bin/gi\t pu$( (true) )sh' 2
    Check "A(impl) M121 piece rw1 backslash in git after command blocked" $sbx $A 'command g\it pu$( (true) )sh' 2
    Check "A(impl) M121 piece rw1 backslash in a longer word allowed (negative control)" $sbx $A 'xg\it pu$( (true) )sh' 0
    Check "A(impl) M121 piece rw1 backslash in git before a read allowed (negative control)" $sbx $A 'g\it log pu $( (true) ) sh' 0
    # M121 rework 3 (same cases as run.sh)
    Check "A(impl) M121 rw3 del ps51 comma before a braced variable blocked" $sbx $A 'git push,${x}' 2
    Check "A(impl) M121 rw3 del ps51 comma before a braced variable holding a dollar blocked" $sbx $A 'git push,${a$b}' 2
    Check "A(impl) M121 rw3 del ps51 comma before a braced variable after an open brace blocked" $sbx $A 'echo ''${''; git push,${x}' 2
    Check "A(impl) M121 rw3 piece comma before a joined line that starts with a blank over blocked" $sbx $A ('git $(x) push,\' + "`n" + ' origin') 2
    Check "A(impl) M121 rw3 scan ps curly quotes around a separator blocked" $sbx $A ('echo ' + [char]0x2018 + 'a;b' + [char]0x2019 + '; git -C ' + [char]0x2018 + 'a b' + [char]0x2019 + ' push') 2
    Check "A(impl) M121 rw3 del read with an escaped backtick left open allowed (negative control)" $sbx $A 'git log # `\`\`' 0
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

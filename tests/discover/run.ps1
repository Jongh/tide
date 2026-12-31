# tide discover live test (Windows PowerShell 5.1) -- multi-repo context detection hint + command-count drift guard
#
# The status/kickoff multi-repo detection hint (M21) is a prompt-skill behavior with no executable.
# This exercises a REFERENCE of its deterministic core (fleet discovery rule reused + detection
# threshold >=2 -> hint|none) against fixtures; the single source is docs/conventions.md "multi-repo
# orchestration" (discovery) + the discoverability-hint clause. Advisory narrative -> README manual.
#
# It also closes M20-review #6 (site command-count drift, 8 <-> 11) with a guard that FAILS when the
# actual count of skills/*/SKILL.md diverges from the "N <jong>" declared by canonical docs/site pages.
#
# Part C (M30) enforces one more drift of the same class -- several files declaring ONE fact, where
# fixing only one lets them silently diverge (isomorphic to Part B's command count). Targets: the debug
# item STATUS SET (conventions + debug SKILL + debug template) and the change-summary BASELINE
# (milestone + impl + debug templates).
#
# Part F (M33) enforces what a document says ABOUT ITSELF -- the harness case count (this harness's own
# README 'cases: N' declaration vs its actual case count) and command ROLE ANCHORS (canonical
# 'role-anchors:' map -> canonical table row presence + consumer propagation). Single source:
# conventions "document self-description consistency".
#
# Part G (M34, generalized in M35) enforces the REFERENCES BETWEEN documents -- it extracts the citations
# in the living docs and checks each one PER FILE against the ## / ### anchors of the conventions
# DOCUMENT SET (glob 'docs/conventions*.md'), plus empty-extraction, set-wide duplicate-name and
# wrapped-citation controls. Single source: the "cross-reference integrity" clause of the same section.
#
# ASCII-only source (BOM-independent). Korean tokens (the counter <jong> U+C885, the status values, the
# baseline) are built from code points so the source carries no byte > 127. git mutating verbs live only
# in setup (init only).
#
# Usage: & tests\discover\run.ps1              (full run -- exit 0 if all pass, 1 if any fail)
#        & tests\discover\run.ps1 -Part W      (partial -- one part label only, M64-T03)
#
# PART SELECTION (M64-T03): with no argument the FULL run is unchanged -- backward compatibility is the
# contract. With one, only that part's case-computation blocks run and the rest is REALLY skipped --
# filtering the `Chk` calls alone would leave the computation running and save nothing, so the guards
# wrap the COMPUTATION, not the assertion. Function definitions and the path constants that cross part
# boundaries stay OUTSIDE the guards (a later part uses an earlier part's helper).

param([string]$Part = '')

$ErrorActionPreference = 'SilentlyContinue'

# Korean counter suffix "<jong>" (U+C885) -- e.g. the "11<jong>" command-count declaration.
$JONG = [string][char]0xC885

# Same rule for multi-syllable tokens: build them from code points so this source stays ASCII-only.
# NOTE: do not name this helper 'Cp' -- that is a built-in alias for Copy-Item, and aliases outrank
# functions in PowerShell command resolution, so the token would silently become empty.
function Uni { param([int[]]$Points) return (-join ($Points | ForEach-Object { [string][char]$_ })) }

# debug item status values -- the four-value set of conventions "debug session" (romanized in comments).
$ST_FIXED   = Uni 0xC218,0xC815,0xD568                        # su-jeong-ham       = fixed
$ST_OPEN    = Uni 0xBBF8,0xD574,0xACB0                        # mi-hae-gyeol       = unresolved
$ST_CAUSE   = Uni 0xC6D0,0xC778,0xB9CC,0x0020,0xADDC,0xBA85   # won-in-man gyu-myeong = cause identified only
$ST_CONFIRM = Uni 0xD655,0xC778,0xD568                        # hwak-in-ham        = confirmed
$ST_BOGUS   = Uni 0xBCF4,0xB958,0xD568                        # bo-ryu-ham         = "on hold" -- NOT a real
                                                              #   status (negative control, like N+1<jong>)
$BASELINE   = Uni 0xAE30,0xC900,0xC120                        # gi-jun-seon        = baseline

# Resolve repo root from the script location (like tests/fleet).
$ROOT = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
. (Join-Path $ROOT 'tests\lib\discover.ps1')

$sbx = Join-Path ([System.IO.Path]::GetTempPath()) "tide-discover-live.$PID"
if (Test-Path $sbx) { Remove-Item -Recurse -Force $sbx }
New-Item -ItemType Directory -Force -Path $sbx | Out-Null

$script:pass = 0; $script:fail = 0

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

# M42-T03: the verdict is pinned to ORDINAL. PowerShell's `-eq` on strings is CULTURE comparison
# (measured: 'A'+U+030A -eq U+00C5 is True, and so is -ceq -- `-ceq` is case-SENSITIVE but still
# culture-aware, so it is NOT an ordinal substitute), while the .sh twin's `[ "$got" = "$want" ]` is
# byte-exact. Every assertion in this file flows through here, so a case-only or
# canonically-equivalent difference between got and want would pass here and fail there.
# The [string] casts also close a second hazard: with an ARRAY $got, `-eq` returns the FILTERED
# SUBARRAY and a non-empty one is truthy -- a vacuous pass.
# (M95 / rf-123) every emitted case ID (the label before its first colon) is recorded in order. F52-F54 read it to compare the
# RUN COUNT of a loop over a declaration-derived list with the declaration's item count -- counting inside the loop would make
# a control that is deleted together with the loop (the M88 `partial` lesson), so the count is taken where cases are EMITTED.
$script:idsRun = New-Object System.Collections.Generic.List[string]
function Chk($desc, $got, $want) {
    $ci = ([string]$desc).IndexOf(':'); if ($ci -gt 0) { $script:idsRun.Add(([string]$desc).Substring(0, $ci)) }   # a label without a colon is outside the case-line rule and is not recorded (same as sh `chk`, M95 round 1)
    if ([string]::Equals([string]$got, [string]$want, [System.StringComparison]::Ordinal)) { $script:pass++; Write-Host ("PASS  {0,-56} ({1})" -f $desc, $got) }
    else { $script:fail++; Write-Host ("FAIL  {0,-56} (got {1}, want {2})" -f $desc, $got, $want) }
}
# --- part selection (M64-T03) ------------------------------------------
# The roster is a RUNNER-SIDE PROBE (same shape as the canonical command names of C-3): the declaration
# site is the `cases:` line of that harness README, and `F18` binds this roster to the part labels on
# that line. An unknown label is a LOUD FAILURE, never a quiet zero-case green (same positive-control
# shape as F3/F4).
$script:PART_SEL = $Part
$PART_LABELS = 'A B C D E F G H I J K L M N O P Q R S T U V W X'
function PartKnown($label) {   # <label> -> yes|no
    if ((' ' + $PART_LABELS + ' ').Contains(' ' + $label + ' ')) { return 'yes' } else { return 'no' }
}
function PartOn($label) {      # true when no selection (full run) or when the selection matches
    return ($script:PART_SEL -eq '' -or [string]::Equals($script:PART_SEL, $label, [System.StringComparison]::Ordinal))
}
function PartFull() { return ($script:PART_SEL -eq '') }
# THE RESULT LINE HAS A DIFFERENT SHAPE IN A PARTIAL RUN (M64-T03) -- with the same shape a partial
# total could be copied into a report and nobody would notice. A different prefix closes that path, and
# `F20` checks the difference THROUGH THE SAME FUNCTION that prints it.
$RESULT_FULL_PREFIX = '# result:'
function ResultPrefix($label) {   # [label] -> the result-line prefix (full prefix when no label)
    if ($null -eq $label -or $label -eq '') { return $RESULT_FULL_PREFIX }
    return ("# partial result (Part {0}):" -f $label)
}
if ($script:PART_SEL -ne '' -and (PartKnown $script:PART_SEL) -eq 'no') {
    Write-Host ("FAIL  {0,-56} (got {1}, want one of {2})" -f 'part-select: unknown part label', $script:PART_SEL, $PART_LABELS)
    Write-Host ("`n{0} PASS=0 FAIL=1" -f (ResultPrefix $script:PART_SEL))
    exit 1
}

function W($path, $text) { $d = Split-Path $path -Parent; if (-not (Test-Path $d)) { New-Item -ItemType Directory -Force -Path $d | Out-Null }; Set-Content -Path $path -Value $text -Encoding utf8 }
function GitInit($d) { New-Item -ItemType Directory -Force -Path $d | Out-Null; & git -C $d init -q }   # dir must exist before init

    # === SHARED HELPERS (M93) -- functions used across parts, declaration-key constants, the declaration verdict registry ====
    # Each definition used to sit inside the part block that first used it, and a later part's cases had to come after it, so some
    # G / K / M / F cases sat outside their own block. M93 hoisted the definitions here and moved the cases into their part blocks;
    # the bodies are unchanged and the case lines of both runners are the same before and after (M93 impl report). Definitions
    # only: this block holds no part guard and no case line.
    function DeclLines($path, $key) {
        $raw = ReadUtf8 $path
        if ($null -eq $raw) { return @() }
        $re = '^[ \t]*-[ \t]+`' + [regex]::Escape($key) + '`'
        return @($raw -split "`r?`n" | Where-Object { $_ -cmatch $re })
    }
    function DeclCount($path, $key) { return [string](@(DeclLines $path $key)).Count }
    # The tail after the key on the declaration line -- the ONE place the tail is read. The separator check reads the RAW tail
    # (`DeclTailRaw`); the marker extraction and the other consumers read it with the trailing run of tab / VT / FF / CR removed
    # (M95 round 1) and every other blank run holding one of them turned into one space (`DeclTail`, M96). The two differ only in
    # those characters, and the separator check reddens them on the raw tail, so "a consumer strips a character the check cannot
    # see" (M42 blocker 1) does not arise. The RAW tail is cut the same way by the .sh twin `decl_tail_raw`
    # with awk index()+substr() (literal, no regex on either side); only the consumer normalization in `DeclTail` is a regex,
    # and the .sh `decl_tail` uses the same pattern.
    # (M95 round 1 / rf-124) CONSUMERS READ THE TAIL WITH ITS TRAILING RUN OF TAB / VT / FF / CR REMOVED. Dozens of places in both
    # runners split the tail into tokens and the split width differs per place (sh awk default splitting drops a tab, ps1
    # `-split ' '` keeps it), so one trailing tab on a declaration line reddened different cases in the two runners (M94 `f39-tab`,
    # the M95 review blocker 2 `start-point-map:` repro). So it is trimmed in the shared reader instead of per place -- the sh twin
    # `decl_tail` does the same. The M42 lesson (when the stripped and the forbidden characters overlap, the ban is not enforced)
    # still holds: the forbidden-separator check reads the RAW tail (`DeclTailRaw`), so a trailing tab is still red.
    # (M96 / rf-125) A RUN OF BLANKS THAT HOLDS A TAB / VT / FF / CR ANYWHERE ELSE IN THE TAIL (right after the key, or between two
    # tokens) BECOMES ONE ASCII SPACE. Trimming only the end left the same split-width gap one place over: a tab between two
    # tokens of `start-point-map:` reddened sh {W138} and ps1 {W118, W119, W137, W138} (M95 round 1 review, minor 1), and a tab
    # inside `sep-cps:` aborted ps1 Part I while sh read on. A run of plain spaces is left as it is. The separator check still
    # reads the RAW tail, so every such tab is still red in both runners -- only the consumers' tokens become the same.
    # The sh twin `decl_tail` applies the same pattern.
    function DeclTail($path, $key) {
        $t = DeclTailRaw $path $key
        if ($null -eq $t) { return $null }
        $t = $t.TrimEnd([char[]]@([char]0x09, [char]0x0B, [char]0x0C, [char]0x0D))
        return [regex]::Replace($t, '[ \t\v\f\r]*[\t\v\f\r][ \t\v\f\r]*', ' ')
    }
    function DeclTailRaw($path, $key) {
        $line = @(DeclLines $path $key) | Select-Object -First 1
        if ($null -eq $line) { return $null }
        $w = '`' + $key + '`'
        $i = $line.IndexOf($w, [System.StringComparison]::Ordinal)
        if ($i -lt 0) { return $null }
        return $line.Substring($i + $w.Length)
    }
    # SEPARATOR SET -- every character EITHER shell may treat as whitespace, minus the ASCII space.
    # .NET \s is [\f\n\r\t\v\x85\p{Z}] and \p{Z} carries NBSP / OGHAM / U+2000-200A / U+2028 / U+2029 /
    # U+202F / U+205F / U+3000. The .sh twin spells the same set as UTF-8 bytes (octal escapes).
    $SEP_RE = '[\t\v\f\r\u0085\u00A0\u1680\u2000-\u200A\u2028\u2029\u202F\u205F\u3000]'
    function BadSeps($path, $key) {
        $tail = DeclTailRaw $path $key
        if ($null -eq $tail) { return '0' }
        if ([regex]::IsMatch($tail, $SEP_RE)) { return '1' } else { return '0' }
    }
    # FIRST match is pinned by DeclTail above on both sides (sed's greedy leading `.*` used to take the
    # LAST occurrence while IndexOf takes the FIRST -- M42 review blocker 2).
    # SPLIT WIDTH is pinned too: a single ASCII space, exactly like the .sh twin's `tr ' ' '\n'`.
    # This used to be `-split '\s+'`, which made the two shells disagree on TAB and NBSP: one trailing
    # tab on the declaration line killed the last marker in sh ONLY, and sh then stayed GREEN over a
    # real contradiction that this runner caught (M42 review blocker 1). Matching the width is not
    # enough on its own -- a character outside BOTH widths kills the marker in BOTH shells -- so
    # I10..I13 below forbid every such character outright.
    function MarkersOf($key) {
        $tail = DeclTail $CONV $key
        if ($null -eq $tail) { return @() }
        return @(($tail -replace '[`*]', '') -split ' ' | Where-Object { $_ -ne '' })
    }
    # (M78) THE SAFETY FLOOR LIST IS A NAME DECLARATION -- `floor-items:` holds the floor names; `floor-mark-map:`, `floor-unmarked:`
    # and `floor-excluded:` hold each name's slot (covered by a mark / no mark / deliberately excluded). The runner only READS the
    # names and never spells them in source. What is asked is whether declaration, definition items, slots and the mark set agree;
    # the meaning of a definition sentence and whether the map matches the real skill window are not asked (the conventions item).
    # Helpers live OUTSIDE the part guard (rf-60). Parameters are NOT named `$conv` (case-insensitive shadowing of `$CONV`).
    # (M79) The name-declaration helpers (Dn*) take a key and a conventions file -- floor names (`floor-items:`) and notice names
    # (`floor-asks:`) are read by the same functions.
    $FLI_KEY = 'floor-items:'
    $FLM_KEY = 'floor-mark-map:'
    $FLU_KEY = 'floor-unmarked:'
    $FLX_KEY = 'floor-excluded:'
    $FAS_KEY = 'floor-asks:'
    $FAC_KEY = 'floor-ask-cases:'
    $FAF_KEY = 'floor-ask-from:'
    # (M86) $key may hold several keys joined by single spaces -- names are concatenated in declaration order, so the two
    # start-point predicate declarations (one shared definition list) are read by the SAME functions (the old Sp* helpers are
    # absorbed). A single key behaves as before.
    function DnNames([string]$key, [string]$flConv = '') {
        if ($flConv -eq '') { $flConv = $CONV }
        $ws = [char[]]@([char]0x20, [char]0x09, [char]0x0D, [char]0x0B, [char]0x0C)
        $out = New-Object System.Collections.Generic.List[string]
        foreach ($k in ($key -split ' ' | Where-Object { $_ -ne '' })) {
            $tail = DeclTail $flConv $k
            if ($null -eq $tail) { continue }
            # (M95 / rf-124) the token is TRIMMED of tab / CR / VT / FF before it is added -- the sh twin (`dn_names`) emits the same
            # string. The old version kept a trailing tab on the token; sh consumers dropped it by word splitting while ps1 compared it
            # as is, so the same input reddened different case sets (M94 `f39-tab`). Forbidden tail separators are still caught on the
            # RAW tail (`DeclTailRaw`) by F26 and each axis's `seps` row -- only name extraction trims (`F55` asks it).
            foreach ($t in ($tail -split ' ')) { if ($t.Trim($ws) -ne '') { $out.Add($t.Trim($ws)) } }
        }
        return @($out)
    }
    # Backtick spans of a declaration, one "name=value" each (split at the FIRST `=`; spans without one are dropped).
    function DnPairs([string]$key, [string]$flConv = '') {
        if ($flConv -eq '') { $flConv = $CONV }
        $t = DeclTail $flConv $key
        $out = New-Object System.Collections.Generic.List[string]
        if ($null -eq $t) { return @() }
        $parts = $t.Split([char]0x60)
        for ($i = 1; $i -lt $parts.Count; $i += 2) {
            $j = $parts[$i].IndexOf('=', [System.StringComparison]::Ordinal)
            if ($j -gt 0 -and $j -lt ($parts[$i].Length - 1)) { [void]$out.Add($parts[$i]) }
        }
        return @($out)
    }
    function FlPairName([string]$p) { return $p.Substring(0, $p.IndexOf('=', [System.StringComparison]::Ordinal)) }
    function FlPairMark([string]$p) { return $p.Substring($p.IndexOf('=', [System.StringComparison]::Ordinal) + 1) }
    # Definition ITEM names in order -- from the declaration line up to (not including) the first non-blank line indented LESS
    # than it (or a heading), the lines at the SAME depth as the declaration line whose space/tab-stripped text starts with
    # "- **`name`**" (M79 -- deeper lines are not items, so notice definitions nested inside the floor range do not mix in).
    # Indentation counts spaces only (same as the .sh twin).
    function DnDefs([string]$key, [string]$flConv = '') {
        if ($flConv -eq '') { $flConv = $CONV }
        # (M86) several keys -> the window runs from the line after the FIRST key's declaration line up to the next heading ('#')
        # at ANY depth -- the window of the absorbed SpDefs, as the convention's start-point section states. One key keeps the M79 window.
        $dnKeys = @($key -split ' ' | Where-Object { $_ -ne '' })
        $any = ($dnKeys.Count -gt 1)
        $k = '- `' + ($dnKeys | Select-Object -First 1) + '`'
        $ws = [char[]]@([char]0x20, [char]0x09)
        $on = $false; $d = 0
        $out = New-Object System.Collections.Generic.List[string]
        foreach ($ln in [System.IO.File]::ReadAllLines($flConv)) {
            $t = $ln.TrimStart($ws)
            $ind = $ln.Length - $ln.TrimStart([char]0x20).Length
            if (-not $on) { if ($t.StartsWith($k, [System.StringComparison]::Ordinal)) { $on = $true; $d = $ind }; continue }
            if ($ln.StartsWith('#', [System.StringComparison]::Ordinal)) { break }
            if ($any) {
                if ($t.StartsWith('- **`', [System.StringComparison]::Ordinal)) {
                    $r = $t.Substring(5); $j = $r.IndexOf('`**', [System.StringComparison]::Ordinal)
                    if ($j -gt 0) { $out.Add($r.Substring(0, $j)) }
                }
                continue
            }
            if ($t -eq '') { continue }
            if ($ind -lt $d) { break }
            if ($ind -eq $d -and $t.StartsWith('- **`', [System.StringComparison]::Ordinal)) {
                $r = $t.Substring(5); $j = $r.IndexOf('`**', [System.StringComparison]::Ordinal)
                if ($j -gt 0) { $out.Add($r.Substring(0, $j)) }
            }
        }
        return $out
    }
    function OrdSet($items) {
        $s = New-Object System.Collections.Generic.HashSet[string]([System.StringComparer]::Ordinal)
        foreach ($x in @($items)) { if ($null -ne $x) { [void]$s.Add([string]$x) } }
        return ,$s
    }
    function DnDup([string]$key, [string]$flConv = '') {
        $seen = New-Object System.Collections.Generic.HashSet[string]([System.StringComparer]::Ordinal)
        $dup = New-Object System.Collections.Generic.HashSet[string]([System.StringComparer]::Ordinal)
        foreach ($nm in @(DnNames $key $flConv)) { if (-not $seen.Add($nm)) { [void]$dup.Add($nm) } }
        return [string]$dup.Count
    }
    function DnDefBad([string]$key, [string]$flConv = '') {
        $defs = @(DnDefs $key $flConv)
        $bad = 0
        foreach ($nm in @(DnNames $key $flConv)) {
            $c = @($defs | Where-Object { [string]::Equals($_, $nm, [System.StringComparison]::Ordinal) }).Count
            if ($c -ne 1) { $bad++ }
        }
        return [string]$bad
    }
    function DnDefOrphan([string]$key, [string]$flConv = '') {
        $names = OrdSet @(DnNames $key $flConv)
        return [string]@(@(DnDefs $key $flConv) | Where-Object { -not $names.Contains($_) }).Count
    }
    # Definition order equals declaration name order -- count how often the declaration position steps back (normal 0).
    # Undeclared definitions are skipped (that is the orphan check's place).
    function DnDefOrder([string]$key, [string]$flConv = '') {
        $idx = New-Object 'System.Collections.Generic.Dictionary[string,int]'([System.StringComparer]::Ordinal)
        $i = 0
        foreach ($nm in @(DnNames $key $flConv)) { $i++; if (-not $idx.ContainsKey($nm)) { $idx[$nm] = $i } }
        $p = 0; $c = 0
        foreach ($d in @(DnDefs $key $flConv)) {
            if ($idx.ContainsKey($d)) { $v = $idx[$d]; if ($p -gt 0 -and $v -lt $p) { $c++ }; $p = $v }
        }
        return [string]$c
    }
    # Per `floor-items:` name, "name=<number of slots it sits in>" (normal 1 -- in the map at least once / unmarked / excluded).
    function FlClass([string]$flConv = '') {
        $m = OrdSet @(@(DnPairs $FLM_KEY $flConv) | ForEach-Object { FlPairName $_ })
        $u = OrdSet @(DnNames $FLU_KEY $flConv)
        $x = OrdSet @(DnNames $FLX_KEY $flConv)
        $out = New-Object System.Collections.Generic.List[string]
        foreach ($nm in @(DnNames $FLI_KEY $flConv)) {
            $k = 0
            if ($m.Contains($nm)) { $k++ }
            if ($u.Contains($nm)) { $k++ }
            if ($x.Contains($nm)) { $k++ }
            $out.Add($nm + '=' + $k)
        }
        return $out
    }
    function FlClassBad([string]$flConv = '') {
        return [string]@(@(FlClass $flConv) | Where-Object { -not $_.EndsWith('=1', [System.StringComparison]::Ordinal) }).Count
    }
    function FlStray([string]$flConv = '') {
        $names = OrdSet @(DnNames $FLI_KEY $flConv)
        $all = OrdSet (@(@(DnPairs $FLM_KEY $flConv) | ForEach-Object { FlPairName $_ }) + @(DnNames $FLU_KEY $flConv) + @(DnNames $FLX_KEY $flConv))
        return [string]@($all | Where-Object { -not $names.Contains($_) }).Count
    }
    function FlMarkMissing([string]$flConv = '') {
        $mapped = OrdSet @(@(DnPairs $FLM_KEY $flConv) | ForEach-Object { FlPairMark $_ })
        return [string]@((OrdSet @(FloorMarks $flConv)) | Where-Object { -not $mapped.Contains($_) }).Count
    }
    function FlMarkExtra([string]$flConv = '') {
        $marks = OrdSet @(FloorMarks $flConv)
        return [string]@((OrdSet @(@(DnPairs $FLM_KEY $flConv) | ForEach-Object { FlPairMark $_ })) | Where-Object { -not $marks.Contains($_) }).Count
    }
    # (M79) NOTICE JUDGMENTS AND THEIR CASES -- `floor-asks:` holds the judgment names, `floor-ask-cases:` the "name=case" tokens and
    # `floor-ask-from:` the first case of this axis. Case lines are read from BOTH runners' source -- a line whose space/tab-stripped
    # text starts with a case call (`chk "` / `Chk "`); comment lines start with `#` and are not counted. The mapping asks only
    # "this judgment has this case", not how wide the case bites.
    $RUN_SH = Join-Path $ROOT 'tests/discover/run.sh'
    $RUN_PS1 = Join-Path $ROOT 'tests/discover/run.ps1'
    # (M88) The verdicts below are NOT tied to one axis -- the Ak* bodies take the ask / case / from keys and the part letter as
    # arguments; Fa* are thin wrappers fixing the safety-floor axis (floor-asks: / Part N). The common-control axis (hc-asks: / Part K)
    # uses the same bodies. That Part N gives identical output before and after is recorded in the impl report ("same window").
    function AkPairs([string]$key, [string]$akConv = '') {
        return @(@(DnNames $key $akConv) | Where-Object { $j = $_.IndexOf('=', [System.StringComparison]::Ordinal); $j -gt 0 -and $j -lt ($_.Length - 1) })
    }
    function AkFrom([string]$key, [string]$part, [string]$akConv = '') {
        $t = @(DnNames $key $akConv) | Select-Object -First 1
        if ($null -ne $t -and $t.Length -gt 1 -and $t.StartsWith($part, [System.StringComparison]::Ordinal) -and [regex]::IsMatch($t.Substring(1), '^[0-9]+$')) { return [string][int]$t.Substring(1) }
        return ''
    }
    function AkCaseIds([string]$part, [string]$path) {
        $q = [string][char]0x22
        $ws = [char[]]@([char]0x20, [char]0x09)
        $out = New-Object System.Collections.Generic.List[string]
        foreach ($ln in [System.IO.File]::ReadAllLines($path)) {
            $t = $ln.TrimStart($ws)
            if ($t.StartsWith('chk ' + $q, [System.StringComparison]::Ordinal) -or $t.StartsWith('Chk ' + $q, [System.StringComparison]::Ordinal)) {
                $r = $t.Substring(5); $j = $r.IndexOf(':', [System.StringComparison]::Ordinal)
                # An ID is <part> + digits with an optional lowercase suffix (this harness uses F1b / G8a forms -- M79 review blocker 1) (M91) A digit tail after the suffix is taken too -- G8b0.
                if ($j -gt 0) { $id = $r.Substring(0, $j); if ($id.Length -gt 1 -and $id.StartsWith($part, [System.StringComparison]::Ordinal) -and [regex]::IsMatch($id.Substring(1), '^[0-9]+[a-z]*[0-9]*$')) { $out.Add($id) } }
                continue
            }
            # (M88) A declaration-registry case row (<part>|<ID>|<check>|...) is a case too -- same shape as SrcCaseIds (F29). The common-control
            # axis gets its declaration hygiene from registry rows. Part N has no registry case rows, so the safety-floor axis is unchanged.
            if ($t.StartsWith($part + '|', [System.StringComparison]::Ordinal) -and [regex]::IsMatch($t, '^[A-Z]\|[A-Z][0-9]+[a-z]*\|[a-z-]+\|')) { $id = ($t -split '\|')[1]; if ($id.StartsWith($part, [System.StringComparison]::Ordinal)) { $out.Add($id) } }
        }
        return $out
    }
    function AkAskNoCase([string]$asks, [string]$cases, [string]$akConv = '') {
        $mapped = OrdSet @(@(AkPairs $cases $akConv) | ForEach-Object { FlPairName $_ })
        return [string]@(@(DnNames $asks $akConv) | Where-Object { -not $mapped.Contains($_) }).Count
    }
    function AkAskUnknown([string]$asks, [string]$cases, [string]$akConv = '') {
        $names = OrdSet @(DnNames $asks $akConv)
        return [string]@((OrdSet @(@(AkPairs $cases $akConv) | ForEach-Object { FlPairName $_ })) | Where-Object { -not $names.Contains($_) }).Count
    }
    function AkCaseMissing([string]$cases, [string]$part, [string]$akConv = '', [string]$shRun = '', [string]$psRun = '') {
        if ($shRun -eq '') { $shRun = $RUN_SH }
        if ($psRun -eq '') { $psRun = $RUN_PS1 }
        $s = OrdSet @(AkCaseIds $part $shRun); $p = OrdSet @(AkCaseIds $part $psRun)
        return [string]@((OrdSet @(@(AkPairs $cases $akConv) | ForEach-Object { FlPairMark $_ })) | Where-Object { -not ($s.Contains($_) -and $p.Contains($_)) }).Count
    }
    # (M89 rf-114) <skip> names a declaration of cases that sit in the same part but belong to ANOTHER section's verdict
    # (cc-ask-skip: on the completion-criteria axis). An empty skip key means no skip -- AkCaseUnmapped is that shape, and Part N / K
    # give the same values as before the widening (the impl report's "same window" comparison).
    function AkCaseUnmappedX([string]$cases, [string]$from, [string]$skip, [string]$part, [string]$akConv = '', [string]$shRun = '', [string]$psRun = '') {
        if ($shRun -eq '') { $shRun = $RUN_SH }
        if ($psRun -eq '') { $psRun = $RUN_PS1 }
        $f = AkFrom $from $part $akConv
        if ($f -eq '') { $f = '0' }
        $mapped = OrdSet @(@(AkPairs $cases $akConv) | ForEach-Object { FlPairMark $_ })
        $skipped = OrdSet @(if ($skip -ne '') { DnNames $skip $akConv })
        $all = OrdSet (@(AkCaseIds $part $shRun) + @(AkCaseIds $part $psRun))
        return [string]@($all | Where-Object { [int]([regex]::Match($_.Substring(1), '^([0-9]+)').Groups[1].Value) -ge [int]$f -and -not $mapped.Contains($_) -and -not $skipped.Contains($_) }).Count
    }
    function AkCaseUnmapped([string]$cases, [string]$from, [string]$part, [string]$akConv = '', [string]$shRun = '', [string]$psRun = '') {
        return (AkCaseUnmappedX $cases $from '' $part $akConv $shRun $psRun)
    }
    # -> the number of cases in the skip declaration missing as a case from either runner (counted as distinct cases).
    function AkSkipMissing([string]$skip, [string]$part, [string]$akConv = '', [string]$shRun = '', [string]$psRun = '') {
        if ($shRun -eq '') { $shRun = $RUN_SH }
        if ($psRun -eq '') { $psRun = $RUN_PS1 }
        $s = OrdSet @(AkCaseIds $part $shRun); $p = OrdSet @(AkCaseIds $part $psRun)
        return [string]@((OrdSet @(DnNames $skip $akConv)) | Where-Object { -not ($s.Contains($_) -and $p.Contains($_)) }).Count
    }
    function FaPairs([string]$flConv = '') { return @(AkPairs $FAC_KEY $flConv) }
    function FaFrom([string]$flConv = '') { return (AkFrom $FAF_KEY 'N' $flConv) }
    function CaseIds([string]$path) { return (AkCaseIds 'N' $path) }
    function FaAskNoCase([string]$flConv = '') { return (AkAskNoCase $FAS_KEY $FAC_KEY $flConv) }
    function FaAskUnknown([string]$flConv = '') { return (AkAskUnknown $FAS_KEY $FAC_KEY $flConv) }
    function FaCaseMissing([string]$flConv = '', [string]$shRun = '', [string]$psRun = '') { return (AkCaseMissing $FAC_KEY 'N' $flConv $shRun $psRun) }
    function FaCaseUnmapped([string]$flConv = '', [string]$shRun = '', [string]$psRun = '') { return (AkCaseUnmapped $FAC_KEY $FAF_KEY 'N' $flConv $shRun $psRun) }
    # Case-line control -- a synthetic runner with one commented case, one indented case, one case outside Part N and one suffixed ID.
    function FaRunnerFixture {
        $f = Join-Path $sbx 'runner-fa.txt'
        $q = [string][char]0x22
        $lines = @(('# chk ' + $q + 'N30: commented' + $q), ('    chk ' + $q + 'N99: indented' + $q), ('chk ' + $q + 'O1: other part' + $q), ('    # Chk ' + $q + 'N31: commented' + $q), ('chk ' + $q + 'N98b: suffixed' + $q))
        [System.IO.File]::WriteAllLines($f, [string[]]$lines, (New-Object System.Text.UTF8Encoding($false)))
        return $f
    }
    # Boundary-filter control fixture -- a synthetic runner holding ONE suffixed case only (N63 / M82 rf-87).
    function FaSuffixFixture([string]$mode) {
        $f = Join-Path $sbx ('runner-fas-' + $mode + '.txt')
        $q = [string][char]0x22
        if ($mode -eq 'ps1') { $ln = '    Chk ' + $q + 'N98b: suffixed' + $q } else { $ln = 'chk ' + $q + 'N98b: suffixed' + $q }
        [System.IO.File]::WriteAllLines($f, [string[]]@($ln), (New-Object System.Text.UTF8Encoding($false)))
        return $f
    }
    # --- READ ITEMS (M98 / E5 cycle allocation "gather the read paths") --------------------------------------------------
    # The tracker contract fragment (`docs/conventions-tracker.md`) declares in `tracker-read-items:` the names skills use when
    # they read the plan, and its "local document adapter" table says how each name is read. Four things are asked: table rows
    # are one-to-one with the declaration (RdTableBad); every backticked `rd-` token in the consumers (skill documents and the
    # conventions body) is a declared name and every declared name has a consumer (RdStray / RdUnused); the skills that spell a
    # plan document path are the same set as the skills in `tracker-path-sites:` (RdSiteBad); the op tokens of
    # `tracker-phase-writes:` are names of `tracker-ops:` and its phase names are `skills/` directory names (RdPhaseBad).
    # TARGET SET: skill documents are `skills/{name}/*.md` (one level deep, lowercase extension `.md`, names starting with a dot
    # excluded). Consumers are those files plus `docs/conventions.md` alone (the fragment is the declaring place, not a consumer).
    # The path check only asks whether a line holds `docs/milestones` or `docs/epics` literally -- per skill, lines are not
    # counted. Helpers live OUTSIDE the part guard (rf-60).
    $RDI_KEY = 'tracker-read-items:'
    $RDS_KEY = 'tracker-path-sites:'
    $RDO_KEY = 'tracker-ops:'
    $RDP_KEY = 'tracker-phase-writes:'
    function RdTrk([string]$f) { if ($f -eq '') { return $CONV_TRK } else { return $f } }
    function RdRows([string]$f = '') {
        # -> item names of table rows. A row is a line that starts with `|` once leading spaces and tabs are trimmed; the name is
        #    the first cell with spaces, tabs and backticks removed, kept when it starts with `rd-` (the whole fragment is read).
        $bt = [string][char]0x60
        $ws = [char[]]@([char]0x20, [char]0x09)
        $out = New-Object System.Collections.Generic.List[string]
        $path = RdTrk $f
        if (-not (Test-Path -LiteralPath $path)) { return @() }
        foreach ($l in [System.IO.File]::ReadAllLines($path)) {
            $t = $l.TrimStart($ws)
            if (-not $t.StartsWith('|', [System.StringComparison]::Ordinal)) { continue }
            $t = $t.Substring(1)
            $j = $t.IndexOf('|', [System.StringComparison]::Ordinal)
            if ($j -lt 0) { continue }
            $c = $t.Substring(0, $j).Replace(' ', '').Replace([string][char]0x09, '').Replace($bt, '')
            if ($c.StartsWith('rd-', [System.StringComparison]::Ordinal)) { [void]$out.Add($c) }
        }
        return @($out)
    }
    function RdTableBad([string]$f = '') {
        # -> per declared adapter table (read-item names without exactly one row + rows carrying an undeclared name)
        #    + `rd-` rows that sit in no declared adapter table.
        # (M99) PER TABLE: a table is what TbLines yields; `rd-` rows outside the tables (a table without a marker, or under a
        # marker of an undeclared name) are the whole-fragment count of RdRows minus the count inside the tables.
        $names = @(DnNames $RDI_KEY (RdTrk $f))
        $ns = OrdSet $names
        $bad = 0
        $inside = 0
        foreach ($a in (OrdSet @(DnNames $ADP_KEY (RdTrk $f)))) {
            $rows = @(TbRows ($ADP_MARK + $a + ' -->') 'rd-' $f)
            $inside += $rows.Count
            foreach ($n in $ns) { if (@($rows | Where-Object { $_ -ceq $n }).Count -ne 1) { $bad++ } }
            foreach ($r in $rows) { if (-not $ns.Contains($r)) { $bad++ } }
        }
        $all = @(RdRows $f).Count
        if ($all -gt $inside) { $bad += ($all - $inside) }
        return [string]$bad
    }
    function RdSkillFiles([string]$skBase = '') {
        if ($skBase -eq '') { $skBase = $ROOT }
        $out = New-Object System.Collections.Generic.List[string]
        $sk = Join-Path $skBase 'skills'
        if (-not (Test-Path -LiteralPath $sk)) { return @() }
        foreach ($d in @(Get-ChildItem -LiteralPath $sk -Directory -Force -ErrorAction SilentlyContinue)) {
            if ($d.Name.StartsWith('.', [System.StringComparison]::Ordinal)) { continue }
            foreach ($x in @(Get-ChildItem -LiteralPath $d.FullName -File -Force -ErrorAction SilentlyContinue)) {
                if ($x.Name.StartsWith('.', [System.StringComparison]::Ordinal)) { continue }
                if ($x.Name.EndsWith('.md', [System.StringComparison]::Ordinal)) { [void]$out.Add($x.FullName) }
            }
        }
        return @($out)
    }
    function RdTokens([string]$skBase = '') {
        # -> distinct backticked `rd-...` tokens in the consumers.
        if ($skBase -eq '') { $skBase = $ROOT }
        $files = New-Object System.Collections.Generic.List[string]
        foreach ($p in @(RdSkillFiles $skBase)) { [void]$files.Add($p) }
        [void]$files.Add((Join-Path $skBase 'docs/conventions.md'))
        $bt = [string][char]0x60
        $seen = New-Object System.Collections.Generic.HashSet[string]([System.StringComparer]::Ordinal)
        foreach ($p in $files) {
            if (-not (Test-Path -LiteralPath $p)) { continue }
            foreach ($ln in [System.IO.File]::ReadAllLines($p)) {
                $s = $ln
                while (($i = $s.IndexOf($bt + 'rd-', [System.StringComparison]::Ordinal)) -ge 0) {
                    $s = $s.Substring($i + 1)
                    $j = $s.IndexOf($bt, [System.StringComparison]::Ordinal)
                    if ($j -lt 0) { break }
                    [void]$seen.Add($s.Substring(0, $j))
                    $s = $s.Substring($j + 1)
                }
            }
        }
        return @($seen)
    }
    function RdStray([string]$f = '', [string]$skBase = '') {
        # -> consumer `rd-` tokens that are not declared.
        $ns = OrdSet @(DnNames $RDI_KEY (RdTrk $f))
        $bad = 0
        foreach ($t in @(RdTokens $skBase)) { if ($t -ne '' -and -not $ns.Contains($t)) { $bad++ } }
        return [string]$bad
    }
    function RdUnused([string]$f = '', [string]$skBase = '') {
        # -> declared names with no token in the consumers.
        $ts = OrdSet @(RdTokens $skBase)
        $bad = 0
        foreach ($n in @(DnNames $RDI_KEY (RdTrk $f))) { if (-not $ts.Contains($n)) { $bad++ } }
        return [string]$bad
    }
    function RdPathSkills([string]$skBase = '') {
        # -> distinct skill names that have a skill document spelling a plan document path.
        $seen = New-Object System.Collections.Generic.HashSet[string]([System.StringComparer]::Ordinal)
        foreach ($p in @(RdSkillFiles $skBase)) {
            $txt = [System.IO.File]::ReadAllText($p)
            if ($txt.Contains('docs/milestones') -or $txt.Contains('docs/epics')) { [void]$seen.Add((Split-Path (Split-Path $p -Parent) -Leaf)) }
        }
        return @($seen)
    }
    function RdSiteBad([string]$f = '', [string]$skBase = '') {
        # -> symmetric difference of (skills spelling a path) and (skills in the declaration) + tokens naming a skill twice
        #    + tokens that are not `{skill}={class,...}` or carry a class outside the three (write signal cite).
        $ps = OrdSet @(RdPathSkills $skBase)
        $toks = @(DnNames $RDS_KEY (RdTrk $f))
        $pn = New-Object System.Collections.Generic.HashSet[string]([System.StringComparer]::Ordinal)
        $cls = 0
        foreach ($t in $toks) {
            $i = $t.IndexOf('=', [System.StringComparison]::Ordinal)
            if ($i -ge 0) { [void]$pn.Add($t.Substring(0, $i)) } else { [void]$pn.Add($t) }
            if ($i -lt 1 -or $i -eq ($t.Length - 1)) { $cls++; continue }
            foreach ($c in $t.Substring($i + 1).Split(',')) { if (-not ($c -ceq 'write' -or $c -ceq 'signal' -or $c -ceq 'cite')) { $cls++; break } }
        }
        $sym = 0
        foreach ($s in $ps) { if (-not $pn.Contains($s)) { $sym++ } }
        foreach ($s in $pn) { if (-not $ps.Contains($s)) { $sym++ } }
        return [string]($sym + ($toks.Count - $pn.Count) + $cls)
    }
    function RdSkillNames([string]$skBase = '') {
        # -> names of the directories directly under `skills/` (names starting with a dot excluded, like the .sh glob).
        if ($skBase -eq '') { $skBase = $ROOT }
        $out = New-Object System.Collections.Generic.List[string]
        $sk = Join-Path $skBase 'skills'
        if (-not (Test-Path -LiteralPath $sk)) { return @() }
        foreach ($d in @(Get-ChildItem -LiteralPath $sk -Directory -Force -ErrorAction SilentlyContinue)) {
            if ($d.Name.StartsWith('.', [System.StringComparison]::Ordinal)) { continue }
            [void]$out.Add($d.Name)
        }
        return @($out)
    }
    function RdPhaseBad([string]$f = '', [string]$skBase = '') {
        # -> `tracker-phase-writes:` tokens without `=`, or whose op (after `=`, before the first `:`) is not a `tracker-ops:` name,
        #    or whose name before `=` is not a `skills/` directory name (a token is counted once).
        $ops = OrdSet @(DnNames $RDO_KEY (RdTrk $f))
        $sn = OrdSet @(RdSkillNames $skBase)
        $bad = 0
        foreach ($t in @(DnNames $RDP_KEY (RdTrk $f))) {
            $i = $t.IndexOf('=', [System.StringComparison]::Ordinal)
            if ($i -lt 0) { $bad++; continue }
            $op = $t.Substring($i + 1)
            $j = $op.IndexOf(':', [System.StringComparison]::Ordinal)
            if ($j -ge 0) { $op = $op.Substring(0, $j) }
            if (-not $ops.Contains($op)) { $bad++; continue }
            if (-not $sn.Contains($t.Substring(0, $i))) { $bad++ }
        }
        return [string]$bad
    }
    function RdConvFixture([string]$mode) {
        # <droprow|addrow|rowtight|rowindent|rowbare|addname|dropsite|badop|badphase> -> a fragment copy (the real file is not touched).
        $bt = [string][char]0x60
        $ws = [char[]]@([char]0x20, [char]0x09)
        $fx = Join-Path $sbx ('conv-trk-' + $mode + '.md')
        $src = [System.IO.File]::ReadAllLines($CONV_TRK)
        $out = New-Object System.Collections.Generic.List[string]
        $first = ''
        if ($mode -eq 'droprow') { $first = [string](@(DnNames $RDI_KEY $CONV_TRK) | Select-Object -First 1) }
        if ($mode -eq 'dropsite') { $first = [string](@(DnNames $RDS_KEY $CONV_TRK) | Select-Object -First 1) }
        if ($mode -eq 'badop' -or $mode -eq 'badphase') { $first = [string](@(DnNames $RDP_KEY $CONV_TRK) | Select-Object -First 1) }
        $key = if ($mode -eq 'addname') { $RDI_KEY } elseif ($mode -eq 'dropsite') { $RDS_KEY } elseif ($mode -eq 'badop' -or $mode -eq 'badphase') { $RDP_KEY } else { '' }
        $kc = '- ' + $bt + $key + $bt
        $dropped = $false   # (M99) droprow drops the first match only -- there are two adapter tables with the same row names
        foreach ($l in $src) {
            $isDecl = ($key -ne '') -and $l.TrimStart($ws).StartsWith($kc, [System.StringComparison]::Ordinal)
            if ($mode -eq 'droprow' -and $first -ne '' -and -not $dropped -and $l.StartsWith('| ' + $bt + $first + $bt + ' ', [System.StringComparison]::Ordinal)) { $dropped = $true; continue }
            if ($isDecl -and $mode -eq 'addname') { [void]$out.Add($l + ' rd-zz-fixture'); continue }
            if ($isDecl -and $first -ne '' -and ($mode -eq 'dropsite' -or $mode -eq 'badop' -or $mode -eq 'badphase')) {
                $o = ' ' + $first
                $i = $l.IndexOf($o, [System.StringComparison]::Ordinal)
                if ($i -ge 0) {
                    $rep = ''
                    if ($mode -eq 'badop') { $e = $first.IndexOf('=', [System.StringComparison]::Ordinal); $nm = if ($e -ge 0) { $first.Substring(0, $e) } else { $first }; $rep = ' ' + $nm + '=zz-op' }
                    if ($mode -eq 'badphase') { $e = $first.IndexOf('=', [System.StringComparison]::Ordinal); $rep = ' zz-phase' + $(if ($e -ge 0) { $first.Substring($e) } else { '' }) }
                    [void]$out.Add($l.Substring(0, $i) + $rep + $l.Substring($i + $o.Length)); continue
                }
            }
            [void]$out.Add($l)
        }
        if ($mode -eq 'addrow') { [void]$out.Add('| ' + $bt + 'rd-zz-fixture' + $bt + ' | x |') }
        if ($mode -eq 'rowtight') { [void]$out.Add('|' + $bt + 'rd-zz-fixture' + $bt + '| x |') }
        if ($mode -eq 'rowindent') { [void]$out.Add('  | ' + $bt + 'rd-zz-fixture' + $bt + ' | x |') }
        if ($mode -eq 'rowbare') { [void]$out.Add('| rd-zz-fixture | x |') }
        [System.IO.File]::WriteAllLines($fx, [string[]]$out, (New-Object System.Text.UTF8Encoding($false)))
        return $fx
    }
    function RdRootFixture([string]$mode) {
        # <stray|path> -> a root copy of the skills directory and the conventions body with one skill document added
        #    (stray: an undeclared `rd-` token; path: one plan document path line).
        $bt = [string][char]0x60
        $fx = Join-Path $sbx ('rdroot-' + $mode)
        if (Test-Path -LiteralPath $fx) { Remove-Item -LiteralPath $fx -Recurse -Force }
        New-Item -ItemType Directory -Force -Path (Join-Path $fx 'docs') | Out-Null
        Copy-Item -LiteralPath (Join-Path $ROOT 'skills') -Destination $fx -Recurse -Force
        Copy-Item -LiteralPath $CONV -Destination (Join-Path $fx 'docs/conventions.md') -Force
        $zd = Join-Path $fx 'skills/zz-fixture'
        New-Item -ItemType Directory -Force -Path $zd | Out-Null
        # (M99) rdnodetect: a skill document holding only a declared read-item token / tdstray: an undeclared `td-` token /
        # dropptr: the detection pointer removed from the first skill of `tracker-detect-sites:` (no document is added).
        $enc = New-Object System.Text.UTF8Encoding($false)
        if ($mode -eq 'dropptr') {
            $s1 = [string](@(DnNames $TDK_KEY $CONV_TRK) | Select-Object -First 1)
            if ($s1 -ne '') {
                foreach ($x in @(Get-ChildItem -LiteralPath (Join-Path $fx ('skills/' + $s1)) -File -Force -ErrorAction SilentlyContinue)) {
                    if (-not $x.Name.EndsWith('.md', [System.StringComparison]::Ordinal)) { continue }
                    [System.IO.File]::WriteAllText($x.FullName, [System.IO.File]::ReadAllText($x.FullName).Replace('tracker-detect-steps:', 'tracker-detect-zz:'), $enc)
                }
            }
            return $fx
        }
        $line = 'x docs/milestones/M1.md x'
        if ($mode -eq 'stray') { $line = 'x ' + $bt + 'rd-zz-stray' + $bt + ' x' }
        if ($mode -eq 'rdnodetect') { $line = 'x ' + $bt + [string](@(DnNames $RDI_KEY $CONV_TRK) | Select-Object -First 1) + $bt + ' x' }
        if ($mode -eq 'tdstray') { $line = 'x ' + $bt + 'td-zz-stray' + $bt + ' x' }
        if ($mode -eq 'tlstray') { $line = 'x ' + $bt + 'tl-zz-stray' + $bt + ' x' }   # (M100) an undeclared `tl-` token
        if ($mode -eq 'ptrextra') { $line = 'x ' + $TDP_TOKEN + ' x' }                   # (M100) an undeclared skill holding the detection pointer
        [System.IO.File]::WriteAllLines((Join-Path $zd 'template.md'), [string[]]@($line), $enc)
        return $fx
    }
    # --- DETECTION / ADAPTER TABLES / RESPONSE RECORDS (M99 / front half of the third E5 cycle allocation) ----------------
    # The fragment now holds two adapter tables (local documents / GitHub), so row extraction is PER TABLE. A table is the run of
    # rows that follows an ASCII marker line: blank lines between the marker and the first row are skipped, and the table ends at
    # the first non-row line once rows have started (TbLines). A marker line is a line that equals the marker string exactly once
    # leading/trailing spaces and tabs are trimmed. Adapter tables are marked `<!-- tracker-adapter:{name} -->` with a name of
    # `tracker-adapters:`; the detection procedure table is marked `<!-- tracker-detect-table -->`. What is asked: adapter markers
    # are one-to-one with the declaration (AdMarkBad); detection table rows are one-to-one with `tracker-detect-steps:`
    # (DtTableBad); the backticked `tl-` tokens of that table are the same set as `tracker-local-reasons:` (DtReasonBad); the
    # skills holding the detection pointer (backticked `tracker-detect-steps:`) are the same set as `tracker-detect-sites:` and
    # every skill holding a backticked `rd-` token is in it (DsSiteBad); backticked `td-` / `tl-` tokens in skill documents are
    # declared names (DxStray); each directory in `tracker-record-dirs:` has record files one-to-one with the names its README
    # carries (RcReadmeBad). Helpers live OUTSIDE the part guard (rf-60).
    $ADP_KEY = 'tracker-adapters:'
    $TDS_KEY = 'tracker-detect-steps:'
    $TLR_KEY = 'tracker-local-reasons:'
    $TDK_KEY = 'tracker-detect-sites:'
    $RCD_KEY = 'tracker-record-dirs:'
    $ADP_MARK = '<!-- tracker-adapter:'
    $TDT_MARK = '<!-- tracker-detect-table -->'
    $TDP_TOKEN = ([string][char]0x60) + 'tracker-detect-steps:' + ([string][char]0x60)
    function TbIsRow([string]$l) {
        $t = $l.TrimStart([char[]]@([char]0x20, [char]0x09))
        if (-not $t.StartsWith('|', [System.StringComparison]::Ordinal)) { return $false }
        return ($t.Substring(1).IndexOf('|', [System.StringComparison]::Ordinal) -ge 0)
    }
    function TbFirstCell([string]$l) {
        # -> first cell of a row with spaces, tabs and backticks removed.
        $t = $l.TrimStart([char[]]@([char]0x20, [char]0x09)).Substring(1)
        $j = $t.IndexOf('|', [System.StringComparison]::Ordinal)
        return $t.Substring(0, $j).Replace(' ', '').Replace([string][char]0x09, '').Replace([string][char]0x60, '')
    }
    function TbLines([string]$mark, [string]$f = '') {
        # -> the row run after that marker line (raw lines; when the marker occurs several times the tables are concatenated).
        $ws = [char[]]@([char]0x20, [char]0x09)
        $out = New-Object System.Collections.Generic.List[string]
        $path = RdTrk $f
        if (-not (Test-Path -LiteralPath $path)) { return @() }
        $st = 0
        foreach ($l in [System.IO.File]::ReadAllLines($path)) {
            $t = $l.TrimStart($ws)
            $u = $t.TrimEnd($ws)
            if ($u -ceq $mark) { $st = 1; continue }
            if ($st -eq 0) { continue }
            if ($t -eq '' -and $st -eq 1) { continue }
            if (TbIsRow $l) { $st = 2; [void]$out.Add($l); continue }
            $st = 0
        }
        return @($out)
    }
    function TbRows([string]$mark, [string]$prefix, [string]$f = '') {
        # -> first-cell values of that table's rows that start with the prefix.
        $out = New-Object System.Collections.Generic.List[string]
        foreach ($l in @(TbLines $mark $f)) {
            $c = TbFirstCell $l
            if ($c.StartsWith($prefix, [System.StringComparison]::Ordinal)) { [void]$out.Add($c) }
        }
        return @($out)
    }
    function TbMarkCount([string]$mark, [string]$f = '') {
        $ws = [char[]]@([char]0x20, [char]0x09)
        $path = RdTrk $f
        if (-not (Test-Path -LiteralPath $path)) { return 0 }
        $c = 0
        foreach ($l in [System.IO.File]::ReadAllLines($path)) { if ($l.Trim($ws) -ceq $mark) { $c++ } }
        return $c
    }
    function AdMarks([string]$f = '') {
        # -> names carried by adapter marker lines (one per marker; a name marked twice yields two entries).
        $ws = [char[]]@([char]0x20, [char]0x09)
        $out = New-Object System.Collections.Generic.List[string]
        $path = RdTrk $f
        if (-not (Test-Path -LiteralPath $path)) { return @() }
        foreach ($l in [System.IO.File]::ReadAllLines($path)) {
            $t = $l.Trim($ws)
            if ($t.Length -gt ($ADP_MARK.Length + 4) -and $t.StartsWith($ADP_MARK, [System.StringComparison]::Ordinal) -and $t.EndsWith(' -->', [System.StringComparison]::Ordinal)) {
                $n = $t.Substring($ADP_MARK.Length, $t.Length - $ADP_MARK.Length - 4)
                if ($n.IndexOf(' ', [System.StringComparison]::Ordinal) -lt 0 -and $n.IndexOf([string][char]0x09, [System.StringComparison]::Ordinal) -lt 0) { [void]$out.Add($n) }
            }
        }
        return @($out)
    }
    function AdMarkBad([string]$f = '') {
        # -> declared adapters without exactly one marker + markers carrying an undeclared name.
        $ns = OrdSet @(DnNames $ADP_KEY (RdTrk $f))
        $marks = @(AdMarks $f)
        $bad = 0
        foreach ($n in $ns) { if (@($marks | Where-Object { $_ -ceq $n }).Count -ne 1) { $bad++ } }
        foreach ($m in $marks) { if (-not $ns.Contains($m)) { $bad++ } }
        return [string]$bad
    }
    function DtTableBad([string]$f = '') {
        # -> (1 when the detection table marker is not exactly one) + step names without exactly one row + rows of an undeclared step.
        $bad = 0
        if ((TbMarkCount $TDT_MARK $f) -ne 1) { $bad = 1 }
        $ns = OrdSet @(DnNames $TDS_KEY (RdTrk $f))
        $rows = @(TbRows $TDT_MARK 'td-' $f)
        foreach ($n in $ns) { if (@($rows | Where-Object { $_ -ceq $n }).Count -ne 1) { $bad++ } }
        foreach ($r in $rows) { if (-not $ns.Contains($r)) { $bad++ } }
        return [string]$bad
    }
    function BtTokens([string[]]$lines, [string]$prefix) {
        # -> distinct backticked tokens starting with the prefix in those lines.
        $bt = [string][char]0x60
        $seen = New-Object System.Collections.Generic.HashSet[string]([System.StringComparer]::Ordinal)
        foreach ($ln in $lines) {
            $s = $ln
            while (($i = $s.IndexOf($bt + $prefix, [System.StringComparison]::Ordinal)) -ge 0) {
                $s = $s.Substring($i + 1)
                $j = $s.IndexOf($bt, [System.StringComparison]::Ordinal)
                if ($j -lt 0) { break }
                [void]$seen.Add($s.Substring(0, $j))
                $s = $s.Substring($j + 1)
            }
        }
        return @($seen)
    }
    function DtReasons([string]$f = '') { return @(BtTokens ([string[]]@(TbLines $TDT_MARK $f)) 'tl-') }
    function DtReasonBad([string]$f = '') {
        # -> symmetric difference of the table's `tl-` tokens and the `tracker-local-reasons:` names.
        $ns = OrdSet @(DnNames $TLR_KEY (RdTrk $f))
        $ts = OrdSet @(DtReasons $f)
        $bad = 0
        foreach ($t in $ts) { if (-not $ns.Contains($t)) { $bad++ } }
        foreach ($n in $ns) { if (-not $ts.Contains($n)) { $bad++ } }
        return [string]$bad
    }
    function SkTokens([string]$prefix, [string]$skBase = '') {
        # -> distinct backticked tokens starting with the prefix in the skill documents.
        $all = New-Object System.Collections.Generic.List[string]
        foreach ($p in @(RdSkillFiles $skBase)) { foreach ($ln in [System.IO.File]::ReadAllLines($p)) { [void]$all.Add($ln) } }
        return @(BtTokens ([string[]]@($all)) $prefix)
    }
    function SkWith([string]$needle, [string]$skBase = '') {
        # -> distinct skill names that have a skill document holding that literal string.
        $seen = New-Object System.Collections.Generic.HashSet[string]([System.StringComparer]::Ordinal)
        foreach ($p in @(RdSkillFiles $skBase)) {
            $txt = [System.IO.File]::ReadAllText($p)
            if ($txt.IndexOf($needle, [System.StringComparison]::Ordinal) -ge 0) { [void]$seen.Add((Split-Path (Split-Path $p -Parent) -Leaf)) }
        }
        return @($seen)
    }
    function DxStray([string]$f = '', [string]$skBase = '') {
        # -> skill `td-` tokens that are not declared detection steps + skill `tl-` tokens that are not declared local reasons.
        $ds = OrdSet @(DnNames $TDS_KEY (RdTrk $f))
        $ls = OrdSet @(DnNames $TLR_KEY (RdTrk $f))
        $bad = 0
        foreach ($t in @(SkTokens 'td-' $skBase)) { if ($t -ne '' -and -not $ds.Contains($t)) { $bad++ } }
        foreach ($t in @(SkTokens 'tl-' $skBase)) { if ($t -ne '' -and -not $ls.Contains($t)) { $bad++ } }
        return [string]$bad
    }
    function DsSiteBad([string]$f = '', [string]$skBase = '') {
        # -> symmetric difference of (skills holding the detection pointer) and (declared skills)
        #    + skills holding a backticked `rd-` token that are not declared (the declaration is read as distinct names --
        #    duplicates are the registry `dup` row's job).
        $ns = OrdSet @(DnNames $TDK_KEY (RdTrk $f))
        $hs = OrdSet @(SkWith $TDP_TOKEN $skBase)
        $rs = OrdSet @(SkWith (([string][char]0x60) + 'rd-') $skBase)
        $bad = 0
        foreach ($h in $hs) { if (-not $ns.Contains($h)) { $bad++ } }
        foreach ($n in $ns) { if (-not $hs.Contains($n)) { $bad++ } }
        foreach ($r in $rs) { if (-not $ns.Contains($r)) { $bad++ } }
        return [string]$bad
    }
    function RcFiles([string]$dir) {
        # -> record file names (README.md and names starting with a dot excluded; one level).
        $out = New-Object System.Collections.Generic.List[string]
        if (-not (Test-Path -LiteralPath $dir)) { return @() }
        foreach ($x in @(Get-ChildItem -LiteralPath $dir -File -Force -ErrorAction SilentlyContinue)) {
            if ($x.Name.StartsWith('.', [System.StringComparison]::Ordinal)) { continue }
            if ($x.Name -ceq 'README.md') { continue }
            [void]$out.Add($x.Name)
        }
        return @($out)
    }
    function RcNames([string]$readme) {
        # -> distinct backtick spans shaped like a record file name (alphanumerics, dot, underscore, hyphen only, ending in
        #    `.json` or `.txt`).
        $bt = [char]0x60
        $seen = New-Object System.Collections.Generic.HashSet[string]([System.StringComparer]::Ordinal)
        if (-not (Test-Path -LiteralPath $readme)) { return @() }
        foreach ($ln in [System.IO.File]::ReadAllLines($readme)) {
            $a = $ln.Split($bt)
            for ($i = 1; $i -lt $a.Length; $i += 2) {
                $v = $a[$i]
                if ($v -cmatch '^[A-Za-z0-9._-]+$' -and ($v.EndsWith('.json', [System.StringComparison]::Ordinal) -or $v.EndsWith('.txt', [System.StringComparison]::Ordinal))) { [void]$seen.Add($v) }
            }
        }
        return @($seen)
    }
    function RcReadmeBad([string]$dir = '') {
        # [dir -- all directories of `tracker-record-dirs:` when empty] -> directories without a README
        #    + symmetric difference of the record file names and the names the README carries.
        $dirs = New-Object System.Collections.Generic.List[string]
        if ($dir -ne '') { [void]$dirs.Add($dir) } else { foreach ($d in @(DnNames $RCD_KEY $CONV_TRK)) { if ($d -ne '') { [void]$dirs.Add((Join-Path $ROOT $d)) } } }
        $bad = 0
        foreach ($d in $dirs) {
            $rm = Join-Path $d 'README.md'
            if (-not (Test-Path -LiteralPath $rm)) { $bad++; continue }
            $fs = OrdSet @(RcFiles $d)
            $ts = OrdSet @(RcNames $rm)
            foreach ($x in $fs) { if (-not $ts.Contains($x)) { $bad++ } }
            foreach ($x in $ts) { if (-not $fs.Contains($x)) { $bad++ } }
        }
        return [string]$bad
    }
    function RcFixture([string]$mode) {
        # <addfile|addtoken> -> a copy of the first declared record directory (addfile: one file the README does not name;
        #    addtoken: one name without a file).
        $bt = [string][char]0x60
        $fx = Join-Path $sbx ('rcfx-' + $mode)
        if (Test-Path -LiteralPath $fx) { Remove-Item -LiteralPath $fx -Recurse -Force }
        New-Item -ItemType Directory -Force -Path $fx | Out-Null
        $first = [string](@(DnNames $RCD_KEY $CONV_TRK) | Select-Object -First 1)
        $src = if ($first -ne '') { Join-Path $ROOT $first } else { '' }
        if ($src -ne '' -and (Test-Path -LiteralPath $src)) {
            foreach ($x in @(Get-ChildItem -LiteralPath $src -File -Force)) { Copy-Item -LiteralPath $x.FullName -Destination (Join-Path $fx $x.Name) -Force }
        }
        $enc = New-Object System.Text.UTF8Encoding($false)
        if ($mode -eq 'addfile') { [System.IO.File]::WriteAllText((Join-Path $fx 'zz-fixture.json'), '{}', $enc) }
        if ($mode -eq 'addtoken') {
            $rm = Join-Path $fx 'README.md'
            $old = if (Test-Path -LiteralPath $rm) { [System.IO.File]::ReadAllText($rm) } else { '' }
            [System.IO.File]::WriteAllText($rm, ($old + "`n" + 'x ' + $bt + 'zz-fixture.txt' + $bt + ' x' + "`n"), $enc)
        }
        if ($mode -eq 'noreadme') {   # (M100) a record directory without a README
            $rm = Join-Path $fx 'README.md'
            if (Test-Path -LiteralPath $rm) { Remove-Item -LiteralPath $rm -Force }
        }
        return $fx
    }
    function TkFixture([string]$mode) {
        # <mode> -> a fragment copy (the real file is not touched). Modes -- ghdrop (drop the first rd- row of the second adapter
        # table) / moverow (move the first rd- row of the first adapter table into the second) / dropmark (drop the second adapter
        # marker) / addmark (add a marker of an undeclared name with a row) / in-{first|second}-{tight|indent|bare} (add a row of an
        # undeclared name in that shape after that table's first rd- row) / dtdrop (drop the first td- row of the detection table) /
        # dtadd (add a row of an undeclared step there) / dtreason (rename the first local-reason token in that table).
        $bt = [string][char]0x60
        $ws = [char[]]@([char]0x20, [char]0x09)
        $fx = Join-Path $sbx ('conv-tk-' + $mode + '.md')
        $ad = @(DnNames $ADP_KEY $CONV_TRK)
        $m1 = if ($ad.Count -ge 1) { $ADP_MARK + $ad[0] + ' -->' } else { '' }
        $m2 = if ($ad.Count -ge 2) { $ADP_MARK + $ad[1] + ' -->' } else { '' }
        $rs = [string](@(DnNames $TLR_KEY $CONV_TRK) | Select-Object -First 1)
        $tgt = ''; $shape = ''
        if ($mode.StartsWith('in-', [System.StringComparison]::Ordinal)) { $mm = $mode.Split('-'); $tgt = if ($mm[1] -ceq 'first') { '1' } else { '2' }; $shape = $mm[2] }
        $out = New-Object System.Collections.Generic.List[string]
        $cur = ''; $done = $false; $held = ''; $hd = $false
        foreach ($l in [System.IO.File]::ReadAllLines($CONV_TRK)) {
            $u = $l.Trim($ws)
            if ($m1 -ne '' -and $u -ceq $m1) { $cur = '1' } elseif ($m2 -ne '' -and $u -ceq $m2) { $cur = '2' } elseif ($u -ceq $TDT_MARK) { $cur = 'd' }
            $isRd = (TbIsRow $l) -and (TbFirstCell $l).StartsWith('rd-', [System.StringComparison]::Ordinal)
            $isTd = (TbIsRow $l) -and (TbFirstCell $l).StartsWith('td-', [System.StringComparison]::Ordinal)
            if ($mode -ceq 'dropmark' -and $m2 -ne '' -and $u -ceq $m2 -and -not $done) { $done = $true; continue }
            if ($mode -ceq 'ghdrop' -and $cur -ceq '2' -and -not $done -and $isRd) { $done = $true; continue }
            if ($mode -ceq 'moverow' -and $cur -ceq '1' -and -not $hd -and $isRd) { $held = $l; $hd = $true; continue }
            if ($mode -ceq 'moverow' -and $cur -ceq '2' -and $hd -and -not $done -and $isRd) { [void]$out.Add($l); [void]$out.Add($held); $done = $true; continue }
            if ($tgt -ne '' -and $cur -ceq $tgt -and -not $done -and $isRd) {
                [void]$out.Add($l)
                if ($shape -ceq 'tight') { [void]$out.Add('|' + $bt + 'rd-zz-fixture' + $bt + '| x |') }
                elseif ($shape -ceq 'indent') { [void]$out.Add('  | ' + $bt + 'rd-zz-fixture' + $bt + ' | x |') }
                else { [void]$out.Add('| rd-zz-fixture | x |') }
                $done = $true; continue
            }
            if ($mode -ceq 'dtdrop' -and $cur -ceq 'd' -and -not $done -and $isTd) { $done = $true; continue }
            if ($mode -ceq 'dtadd' -and $cur -ceq 'd' -and -not $done -and $isTd) { [void]$out.Add($l); [void]$out.Add('| ' + $bt + 'td-zz-fixture' + $bt + ' | x | x | x |'); $done = $true; continue }
            if ($mode -ceq 'dtreason' -and $cur -ceq 'd' -and -not $done -and $rs -ne '') {
                $i = $l.IndexOf($bt + $rs + $bt, [System.StringComparison]::Ordinal)
                if ($i -ge 0) { [void]$out.Add($l.Substring(0, $i) + $bt + 'tl-zz-fixture' + $bt + $l.Substring($i + $rs.Length + 2)); $done = $true; continue }
            }
            [void]$out.Add($l)
        }
        if ($mode -ceq 'addmark') { [void]$out.Add('<!-- tracker-adapter:zz-fixture -->'); [void]$out.Add(''); [void]$out.Add('| ' + $bt + 'rd-zz-fixture' + $bt + ' | x |') }
        if ($mode -ceq 'dtmark2') { [void]$out.Add($TDT_MARK) }   # (M100) the detection table marker written once more
        [System.IO.File]::WriteAllLines($fx, [string[]]$out, (New-Object System.Text.UTF8Encoding($false)))
        return $fx
    }
    # --- WRITE ITEMS (M100 / writes and closing, from the back half of the third E5 cycle allocation) ---------------------
    # The fragment declares in `tracker-write-items:` the names skills use when they write the plan, and one write table per
    # adapter (marker `<!-- tracker-write:{name} -->`) says how each name is written. `tracker-write-ranges:` gives every write
    # item one range of the per-phase write ranges (the `to-write` ranges of `tracker-phase-writes:`), and
    # `tracker-range-pending:` holds the ranges that have no write item yet. What is asked: write markers are one-to-one with
    # the adapter declaration (WrMarkBad); in every write table the rows are one-to-one with the write-item declaration and no
    # `wr-` row sits outside the tables (WrTableBad); the range mapping is closed (WrRangeBad); backticked `wr-` tokens in skill
    # documents are declared names (WrStray); the range of a write item a skill holds is within that skill's (phase's) ranges
    # (WrScopeBad); every write item is held by a skill (WrUnused); every skill holding a `wr-` token is in
    # `tracker-detect-sites:` (WrDetectBad). The skill document set is the one of the read-item checks (RdSkillFiles). Consumers
    # are the skill documents only -- the conventions body is not counted as a consumer of write items. Helpers live OUTSIDE
    # the part guard (rf-60).
    $WRI_KEY = 'tracker-write-items:'
    $WRR_KEY = 'tracker-write-ranges:'
    $WRP_KEY = 'tracker-range-pending:'
    $WR_MARK = '<!-- tracker-write:'
    function MkNames([string]$markPrefix, [string]$f = '') {
        # -> names carried by marker lines of that prefix (one per marker; a name marked twice yields two entries).
        $ws = [char[]]@([char]0x20, [char]0x09)
        $out = New-Object System.Collections.Generic.List[string]
        $path = RdTrk $f
        if (-not (Test-Path -LiteralPath $path)) { return @() }
        foreach ($l in [System.IO.File]::ReadAllLines($path)) {
            $t = $l.Trim($ws)
            if ($t.Length -gt ($markPrefix.Length + 4) -and $t.StartsWith($markPrefix, [System.StringComparison]::Ordinal) -and $t.EndsWith(' -->', [System.StringComparison]::Ordinal)) {
                $n = $t.Substring($markPrefix.Length, $t.Length - $markPrefix.Length - 4)
                if ($n.IndexOf(' ', [System.StringComparison]::Ordinal) -lt 0 -and $n.IndexOf([string][char]0x09, [System.StringComparison]::Ordinal) -lt 0) { [void]$out.Add($n) }
            }
        }
        return @($out)
    }
    function WrMarkBad([string]$f = '') {
        # -> declared adapters without exactly one write marker + write markers carrying an undeclared name.
        $ns = OrdSet @(DnNames $ADP_KEY (RdTrk $f))
        $marks = @(MkNames $WR_MARK $f)
        $bad = 0
        foreach ($n in $ns) { if (@($marks | Where-Object { $_ -ceq $n }).Count -ne 1) { $bad++ } }
        foreach ($m in $marks) { if (-not $ns.Contains($m)) { $bad++ } }
        return [string]$bad
    }
    function WrRows([string]$f = '') {
        # -> first-cell values (spaces, tabs and backticks removed) of the fragment's table rows that start with `wr-`
        #    (the row shape is the one of RdRows).
        $bt = [string][char]0x60
        $ws = [char[]]@([char]0x20, [char]0x09)
        $out = New-Object System.Collections.Generic.List[string]
        $path = RdTrk $f
        if (-not (Test-Path -LiteralPath $path)) { return @() }
        foreach ($l in [System.IO.File]::ReadAllLines($path)) {
            $t = $l.TrimStart($ws)
            if (-not $t.StartsWith('|', [System.StringComparison]::Ordinal)) { continue }
            $t = $t.Substring(1)
            $j = $t.IndexOf('|', [System.StringComparison]::Ordinal)
            if ($j -lt 0) { continue }
            $c = $t.Substring(0, $j).Replace(' ', '').Replace([string][char]0x09, '').Replace($bt, '')
            if ($c.StartsWith('wr-', [System.StringComparison]::Ordinal)) { [void]$out.Add($c) }
        }
        return @($out)
    }
    function WrTableBad([string]$f = '') {
        # -> per declared adapter write table (write-item names without exactly one row + rows carrying an undeclared name)
        #    + `wr-` rows that sit in no declared adapter write table.
        $ns = OrdSet @(DnNames $WRI_KEY (RdTrk $f))
        $bad = 0
        $inside = 0
        foreach ($a in (OrdSet @(DnNames $ADP_KEY (RdTrk $f)))) {
            $rows = @(TbRows ($WR_MARK + $a + ' -->') 'wr-' $f)
            $inside += $rows.Count
            foreach ($n in $ns) { if (@($rows | Where-Object { $_ -ceq $n }).Count -ne 1) { $bad++ } }
            foreach ($r in $rows) { if (-not $ns.Contains($r)) { $bad++ } }
        }
        $all = @(WrRows $f).Count
        if ($all -gt $inside) { $bad += ($all - $inside) }
        return [string]$bad
    }
    function WrPhaseRanges([string]$f = '', [string]$phase = '') {
        # -> distinct ranges of the `tracker-phase-writes:` tokens whose op is `to-write` (only that phase's when one is given).
        $seen = New-Object System.Collections.Generic.HashSet[string]([System.StringComparer]::Ordinal)
        foreach ($t in @(DnNames $RDP_KEY (RdTrk $f))) {
            $i = $t.IndexOf('=', [System.StringComparison]::Ordinal)
            if ($i -lt 1) { continue }
            if ($phase -ne '' -and -not ($t.Substring(0, $i) -ceq $phase)) { continue }
            $r = $t.Substring($i + 1)
            $j = $r.IndexOf(':', [System.StringComparison]::Ordinal)
            if ($j -lt 0) { continue }
            if (-not ($r.Substring(0, $j) -ceq 'to-write')) { continue }
            foreach ($x in $r.Substring($j + 1).Split(',')) { if ($x -ne '') { [void]$seen.Add($x) } }
        }
        return @($seen)
    }
    function WrRangeOf([string]$item, [string]$f = '') {
        # -> the ranges mapped to that write item (several entries when there are several pairs).
        $out = New-Object System.Collections.Generic.List[string]
        foreach ($t in @(DnNames $WRR_KEY (RdTrk $f))) {
            $i = $t.IndexOf('=', [System.StringComparison]::Ordinal)
            if ($i -gt 0 -and ($t.Substring(0, $i) -ceq $item)) { [void]$out.Add($t.Substring($i + 1)) }
        }
        return @($out)
    }
    function WrRangeBad([string]$f = '') {
        # -> write items without exactly one (distinct) mapped range + pair tokens not shaped `{name}={range}` or naming an
        #    undeclared item + pair tokens whose range is not a `to-write` range of the phase declaration + the symmetric
        #    difference of (phase `to-write` ranges no pair carries) and (`tracker-range-pending:`).
        #    Ranges are counted as distinct values -- the same pair token written twice is the registry `dup` row's job.
        $items = OrdSet @(DnNames $WRI_KEY (RdTrk $f))
        $phase = OrdSet @(WrPhaseRanges $f)
        $bad = 0
        foreach ($n in $items) { if ((OrdSet @(WrRangeOf $n $f)).Count -ne 1) { $bad++ } }
        $used = New-Object System.Collections.Generic.HashSet[string]([System.StringComparer]::Ordinal)
        foreach ($t in @(DnNames $WRR_KEY (RdTrk $f))) {
            $i = $t.IndexOf('=', [System.StringComparison]::Ordinal)
            if ($i -lt 1 -or $i -eq ($t.Length - 1)) { $bad++; continue }
            if (-not $items.Contains($t.Substring(0, $i))) { $bad++; continue }
            $r = $t.Substring($i + 1)
            [void]$used.Add($r)
            if (-not $phase.Contains($r)) { $bad++ }
        }
        $pend = OrdSet @(DnNames $WRP_KEY (RdTrk $f))
        foreach ($p in $phase) { if (-not $used.Contains($p) -and -not $pend.Contains($p)) { $bad++ } }
        foreach ($p in $pend) { if ($used.Contains($p) -or -not $phase.Contains($p)) { $bad++ } }
        return [string]$bad
    }
    function SkTokensOf([string]$prefix, [string]$skill, [string]$skBase = '') {
        # -> distinct backticked tokens starting with the prefix in that skill's documents.
        if ($skBase -eq '') { $skBase = $ROOT }
        $all = New-Object System.Collections.Generic.List[string]
        $d = Join-Path $skBase ('skills/' + $skill)
        if (-not (Test-Path -LiteralPath $d)) { return @() }
        foreach ($x in @(Get-ChildItem -LiteralPath $d -File -Force -ErrorAction SilentlyContinue)) {
            if ($x.Name.StartsWith('.', [System.StringComparison]::Ordinal)) { continue }
            if (-not $x.Name.EndsWith('.md', [System.StringComparison]::Ordinal)) { continue }
            foreach ($ln in [System.IO.File]::ReadAllLines($x.FullName)) { [void]$all.Add($ln) }
        }
        return @(BtTokens ([string[]]@($all)) $prefix)
    }
    function WrStray([string]$f = '', [string]$skBase = '') {
        # -> skill `wr-` tokens that are not declared write items.
        $ns = OrdSet @(DnNames $WRI_KEY (RdTrk $f))
        $bad = 0
        foreach ($t in @(SkTokens 'wr-' $skBase)) { if ($t -ne '' -and -not $ns.Contains($t)) { $bad++ } }
        return [string]$bad
    }
    function WrUnused([string]$f = '', [string]$skBase = '') {
        # -> declared write items with no token in the skill documents (the declaration is read as distinct names --
        #    duplicates are the registry `dup` row's job).
        $ts = OrdSet @(SkTokens 'wr-' $skBase)
        $bad = 0
        foreach ($n in (OrdSet @(DnNames $WRI_KEY (RdTrk $f)))) { if (-not $ts.Contains($n)) { $bad++ } }
        return [string]$bad
    }
    function WrScopeBad([string]$f = '', [string]$skBase = '') {
        # -> per skill, its declared `wr-` tokens that have no mapped range or whose range is not a `to-write` range of that
        #    skill (phase). Undeclared tokens are WrStray's job and are skipped.
        $items = OrdSet @(DnNames $WRI_KEY (RdTrk $f))
        $bad = 0
        foreach ($s in @(RdSkillNames $skBase)) {
            $pr = OrdSet @(WrPhaseRanges $f $s)
            foreach ($t in @(SkTokensOf 'wr-' $s $skBase)) {
                if ($t -eq '' -or -not $items.Contains($t)) { continue }
                $g = [string](@(WrRangeOf $t $f) | Select-Object -First 1)
                if ($g -eq '' -or -not $pr.Contains($g)) { $bad++ }
            }
        }
        return [string]$bad
    }
    function WrDetectBad([string]$f = '', [string]$skBase = '') {
        # -> skills holding a backticked `wr-` token that are not in `tracker-detect-sites:`.
        $ns = OrdSet @(DnNames $TDK_KEY (RdTrk $f))
        $bad = 0
        foreach ($s in @(SkWith (([string][char]0x60) + 'wr-') $skBase)) { if (-not $ns.Contains($s)) { $bad++ } }
        return [string]$bad
    }
    # --- INTAKE WRITES (M101 / intake, the last part of the third E5 cycle allocation) --------------------------------
    # `tracker-intake-writes:` maps every intake verdict (`tracker-intake-verdicts:`) to the write item it calls, or to
    # `none`. What is asked (IwBad): every verdict has exactly one pair (counted as distinct values); every pair token is
    # shaped `{verdict}={value}`, names a declared verdict, and its value is `none` or a declared write item whose range is
    # `intake`; every write item whose range is `intake` is the value of at least one pair.
    $IWV_KEY = 'tracker-intake-verdicts:'
    $IWW_KEY = 'tracker-intake-writes:'
    function IwBad([string]$f = '') {
        $vs = OrdSet @(DnNames $IWV_KEY (RdTrk $f))
        $items = OrdSet @(DnNames $WRI_KEY (RdTrk $f))
        $pairs = @(DnNames $IWW_KEY (RdTrk $f))
        $bad = 0
        foreach ($v in $vs) {
            $vals = New-Object System.Collections.Generic.HashSet[string]([System.StringComparer]::Ordinal)
            foreach ($t in $pairs) { $i = $t.IndexOf('=', [System.StringComparison]::Ordinal); if ($i -gt 0 -and ($t.Substring(0, $i) -ceq $v)) { [void]$vals.Add($t.Substring($i + 1)) } }
            if ($vals.Count -ne 1) { $bad++ }
        }
        $used = New-Object System.Collections.Generic.HashSet[string]([System.StringComparer]::Ordinal)
        foreach ($t in $pairs) {
            $i = $t.IndexOf('=', [System.StringComparison]::Ordinal)
            if ($i -lt 1 -or $i -eq ($t.Length - 1)) { $bad++; continue }
            if (-not $vs.Contains($t.Substring(0, $i))) { $bad++; continue }
            $w = $t.Substring($i + 1)
            if ($w -ceq 'none') { continue }
            [void]$used.Add($w)
            if (-not $items.Contains($w)) { $bad++; continue }
            $g = [string](@(WrRangeOf $w $f) | Select-Object -First 1)
            if (-not ($g -ceq 'intake')) { $bad++ }
        }
        foreach ($n in $items) {
            $g = [string](@(WrRangeOf $n $f) | Select-Object -First 1)
            if ($g -ceq 'intake' -and -not $used.Contains($n)) { $bad++ }
        }
        return [string]$bad
    }
    function IwFixture([string]$mode) {
        # <dropverdict|dupverdict|noeq|badverdict|badvalue|wrongrange|unusedintake> -> a fragment copy. dropverdict (the first
        # pair removed) / dupverdict (one more pair of the first verdict with a different value) / noeq (a token without `=`) /
        # badverdict (a pair of an undeclared verdict) / badvalue (a new verdict and its one pair whose value is an undeclared
        # write item) / wrongrange (a new verdict and its one pair whose value is the first write item whose range is not
        # `intake`) / unusedintake (a new write item with range `intake` that no pair names). The dupverdict value is `none`,
        # a valid value, so only the pair count moves. Values are read from the declarations.
        $bt = [string][char]0x60
        $ws = [char[]]@([char]0x20, [char]0x09)
        $fx = Join-Path $sbx ('conv-iw-' + $mode + '.md')
        $p1 = [string](@(DnNames $IWW_KEY $CONV_TRK) | Select-Object -First 1)
        $v1 = if ($p1.IndexOf('=', [System.StringComparison]::Ordinal) -gt 0) { $p1.Substring(0, $p1.IndexOf('=', [System.StringComparison]::Ordinal)) } else { '' }
        $nonI = ''
        foreach ($n in @(DnNames $WRI_KEY $CONV_TRK)) { if (-not ([string](@(WrRangeOf $n $CONV_TRK) | Select-Object -First 1) -ceq 'intake')) { $nonI = $n; break } }
        $kw = '- ' + $bt + $IWW_KEY + $bt; $ki = '- ' + $bt + $WRI_KEY + $bt; $kr = '- ' + $bt + $WRR_KEY + $bt; $kv = '- ' + $bt + $IWV_KEY + $bt
        $out = New-Object System.Collections.Generic.List[string]
        foreach ($l0 in [System.IO.File]::ReadAllLines($CONV_TRK)) {
            $l = $l0
            $t = $l.TrimStart($ws)
            $isW = $t.StartsWith($kw, [System.StringComparison]::Ordinal); $isI = $t.StartsWith($ki, [System.StringComparison]::Ordinal); $isR = $t.StartsWith($kr, [System.StringComparison]::Ordinal)
            $isV = $t.StartsWith($kv, [System.StringComparison]::Ordinal)
            if ($isV -and ($mode -ceq 'badvalue' -or $mode -ceq 'wrongrange')) { $l = $l + ' ti-zz-new' }
            if ($isW -and $p1 -ne '') {
                if ($mode -ceq 'dropverdict') { $l = $l.Replace(' ' + $p1, '') }
                if ($mode -ceq 'dupverdict') { $l = $l + ' ' + $v1 + '=none' }
                if ($mode -ceq 'noeq') { $l = $l + ' zz-noeq' }
                if ($mode -ceq 'badverdict') { $l = $l + ' ti-zz-fixture=none' }
                if ($mode -ceq 'badvalue') { $l = $l + ' ti-zz-new=wr-zz-fixture' }
                if ($mode -ceq 'wrongrange' -and $nonI -ne '') { $l = $l + ' ti-zz-new=' + $nonI }
            }
            if ($mode -ceq 'unusedintake' -and $isI) { $l = $l + ' wr-zz-fixture' }
            if ($mode -ceq 'unusedintake' -and $isR) { $l = $l + ' wr-zz-fixture=intake' }
            [void]$out.Add($l)
        }
        [System.IO.File]::WriteAllLines($fx, [string[]]$out, (New-Object System.Text.UTF8Encoding($false)))
        return $fx
    }
    # --- TOKEN ENV (M104 / E5 cycle allocation 4 -- GitLab detection and read) ------------------------------------------
    # `tracker-token-env:` names, per adapter, the environment variable a token is read from (`{adapter}={NAME}`). Asked
    # (TeBad): every token has `=` with both sides non-empty; the adapter is a name of `tracker-adapters:`; NAME is upper
    # case ASCII letters, digits and underscores starting with a letter; an adapter has at most one pair (counted by distinct NAME, so an identical duplicate token is the registry dup row's alone; the rows are asked with the first NAME either way, so a second NAME does not hide a row already missing it); and for an adapter
    # with exactly one pair every row of its read table (adapter marker) holds NAME literally -- the table names the
    # variable instead of a value. Only rows whose first cell starts with `rd-` are asked (header and separator rows hold no name). TvBad counts lines that hold a GitLab personal access token shape (`glpat-` and 20 or
    # more of [A-Za-z0-9_-]) in the fragment and in every file one level under each `tracker-record-dirs:` directory.
    $TKE_KEY = 'tracker-token-env:'
    $TV_RX = '(glpat-[A-Za-z0-9_-]{20,}|GR1348941[A-Za-z0-9_-]{20,})'
    function TeBad([string]$f = '') {
        $ad = OrdSet @(DnNames $ADP_KEY (RdTrk $f))
        $pairs = @(DnNames $TKE_KEY (RdTrk $f))
        $bad = 0
        $per = @{}
        foreach ($t in $pairs) {
            $i = $t.IndexOf('=', [System.StringComparison]::Ordinal)
            if ($i -lt 1 -or $i -eq ($t.Length - 1)) { $bad++; continue }
            $a = $t.Substring(0, $i); $n = $t.Substring($i + 1)
            if (-not $ad.Contains($a)) { $bad++; continue }
            if (-not ($n -cmatch '^[A-Z][A-Z0-9_]*$')) { $bad++; continue }
            if ($per.ContainsKey($a)) { if (-not (@($per[$a]) -ccontains $n)) { $per[$a] = @($per[$a]) + @($n) } } else { $per[$a] = @($n) }
        }
        foreach ($a in @($per.Keys)) {
            if (@($per[$a]).Count -ne 1) { $bad++ }
            $n = [string]@($per[$a])[0]
            foreach ($l in @(TbLines ($ADP_MARK + $a + ' -->') $f)) { if ((TbFirstCell $l).StartsWith('rd-', [System.StringComparison]::Ordinal) -and $l.IndexOf($n, [System.StringComparison]::Ordinal) -lt 0) { $bad++ } }
        }
        return [string]$bad
    }
    function TeFixture([string]$mode) {
        # <noeq|badadapter|badname|dupadapter|dropname> -> a fragment copy. noeq (a token without `=`) / badadapter (a pair of an
        # undeclared adapter) / badname (a pair of the first declared adapter with no pair, NAME not upper case) / dupadapter (a
        # second pair of the first paired adapter) / dropname (NAME removed from the first row of that adapter's read table that
        # holds it). Values are read from the declarations.
        $bt = [string][char]0x60
        $ws = [char[]]@([char]0x20, [char]0x09)
        $fx = Join-Path $sbx ('conv-te-' + $mode + '.md')
        $p1 = [string](@(DnNames $TKE_KEY $CONV_TRK) | Select-Object -First 1)
        $i1 = $p1.IndexOf('=', [System.StringComparison]::Ordinal)
        $a1 = if ($i1 -gt 0) { $p1.Substring(0, $i1) } else { '' }
        $n1 = if ($i1 -gt 0) { $p1.Substring($i1 + 1) } else { '' }
        $free = ''
        foreach ($a in @(DnNames $ADP_KEY $CONV_TRK)) { if ($a -cne $a1) { $free = $a; break } }
        $kt = '- ' + $bt + $TKE_KEY + $bt
        $mk = $ADP_MARK + $a1 + ' -->'
        $out = New-Object System.Collections.Generic.List[string]
        $st = 0; $done = $false
        foreach ($l0 in [System.IO.File]::ReadAllLines($CONV_TRK)) {
            $l = $l0
            $t = $l.TrimStart($ws)
            if ($t.StartsWith($kt, [System.StringComparison]::Ordinal)) {
                if ($mode -ceq 'noeq') { $l = $l + ' zz-noeq' }
                if ($mode -ceq 'badadapter') { $l = $l + ' zz-none=ZZ_TOKEN' }
                if ($mode -ceq 'badname' -and $free -ne '') { $l = $l + ' ' + $free + '=bad-name' }
                if ($mode -ceq 'dupadapter') { $l = $l + ' ' + $a1 + '=ZZ_OTHER' }
            }
            if ($mode -ceq 'dropname' -and -not $done) {
                if ($t.TrimEnd($ws) -ceq $mk) { $st = 1 }
                elseif ($st -eq 1 -and (TbIsRow $l) -and $n1 -ne '' -and $l.IndexOf($n1, [System.StringComparison]::Ordinal) -ge 0) { $l = $l.Replace($n1, 'ZZ'); $done = $true }
            }
            [void]$out.Add($l)
        }
        [System.IO.File]::WriteAllLines($fx, [string[]]$out, (New-Object System.Text.UTF8Encoding($false)))
        return $fx
    }
    function TvBad([string]$f = '', [string]$extraDir = '') {
        $files = New-Object System.Collections.Generic.List[string]
        [void]$files.Add((RdTrk $f))
        foreach ($d in @(DnNames $RCD_KEY $CONV_TRK)) {
            if ($d -eq '') { continue }
            $p = Join-Path $ROOT $d
            if (Test-Path -LiteralPath $p -PathType Container) { foreach ($x in @(Get-ChildItem -LiteralPath $p -File)) { [void]$files.Add($x.FullName) } }
        }
        if ($extraDir -ne '' -and (Test-Path -LiteralPath $extraDir -PathType Container)) { foreach ($x in @(Get-ChildItem -LiteralPath $extraDir -File)) { [void]$files.Add($x.FullName) } }
        $c = 0
        foreach ($p in $files) {
            if (-not (Test-Path -LiteralPath $p)) { continue }
            foreach ($l in [System.IO.File]::ReadAllLines($p)) { if ($l -cmatch $TV_RX) { $c++ } }
        }
        return [string]$c
    }
    function TvFixture([string]$mode) {
        # <frag|rec> -> frag: a fragment copy with one line holding a synthetic token shape; rec: a new directory with one record
        # file holding it (passed to TvBad as the extra directory).
        # fragr / recr (M105): the same with a GitLab runner registration token shape, assembled the same way.
        $syn = 'glpat-' + ('x' * 20)
        if ($mode -ceq 'fragr' -or $mode -ceq 'recr') { $syn = 'GR1348941' + ('x' * 20) }
        if ($mode -ceq 'frag' -or $mode -ceq 'fragr') {
            $fx = Join-Path $sbx ('conv-tv-' + $mode + '.md')
            $ls = @([System.IO.File]::ReadAllLines($CONV_TRK)) + @('token ' + $syn)
            [System.IO.File]::WriteAllLines($fx, [string[]]$ls, (New-Object System.Text.UTF8Encoding($false)))
            return $fx
        }
        $dx = Join-Path $sbx ('rec-tv-' + $mode)
        if (Test-Path -LiteralPath $dx) { Remove-Item -LiteralPath $dx -Recurse -Force }
        [void](New-Item -ItemType Directory -Force -Path $dx)
        [System.IO.File]::WriteAllLines((Join-Path $dx 'tv-01.json'), [string[]]@('{"token":"' + $syn + '"}'), (New-Object System.Text.UTF8Encoding($false)))
        return $dx
    }
    # --- TOKEN NAME IN WRITE TABLES (M105 / E5 cycle allocation 4, back half -- GitLab writes) ---------------------------
    # TwBad: in the write table (write marker) of every adapter with a token-env pair, every row whose first cell starts with
    # `wr-` and that holds `curl` names the adapter's first NAME literally. Rows without `curl` are not asked -- a write table
    # has rows that call no API (the closing line).
    function TwBad([string]$f = '') {
        $bad = 0
        $seen = @{}
        foreach ($t in @(DnNames $TKE_KEY (RdTrk $f))) {
            $i = $t.IndexOf('=', [System.StringComparison]::Ordinal)
            if ($i -lt 1 -or $i -eq ($t.Length - 1)) { continue }
            $a = $t.Substring(0, $i); $n = $t.Substring($i + 1)
            if ($seen.ContainsKey($a)) { continue }
            $seen[$a] = $true
            foreach ($l in @(TbLines ($WR_MARK + $a + ' -->') $f)) {
                if ((TbFirstCell $l).StartsWith('wr-', [System.StringComparison]::Ordinal) -and $l.IndexOf('curl', [System.StringComparison]::Ordinal) -ge 0 -and $l.IndexOf($n, [System.StringComparison]::Ordinal) -lt 0) { $bad++ }
            }
        }
        return [string]$bad
    }
    function TwFixture([string]$mode) {
        # <dropname|addcurl> -> a fragment copy. dropname (NAME removed from the first row of the first paired adapter's write
        # table that holds it) / addcurl (the word curl appended to the first wr- row of that table without curl).
        $ws = [char[]]@([char]0x20, [char]0x09)
        $fx = Join-Path $sbx ('conv-tw-' + $mode + '.md')
        $p1 = [string](@(DnNames $TKE_KEY $CONV_TRK) | Select-Object -First 1)
        $i1 = $p1.IndexOf('=', [System.StringComparison]::Ordinal)
        $a1 = if ($i1 -gt 0) { $p1.Substring(0, $i1) } else { '' }
        $n1 = if ($i1 -gt 0) { $p1.Substring($i1 + 1) } else { '' }
        $mk = $WR_MARK + $a1 + ' -->'
        $out = New-Object System.Collections.Generic.List[string]
        $st = 0; $seen = $false; $done = $false
        foreach ($l0 in [System.IO.File]::ReadAllLines($CONV_TRK)) {
            $l = $l0
            $t = $l.TrimStart($ws)
            $isRow = TbIsRow $l
            if ($t.TrimEnd($ws) -ceq $mk) { $st = 1; [void]$out.Add($l); continue }
            if ($st -eq 1 -and -not $isRow -and ($t -ne '' -or $seen)) { $st = 0 }
            if ($st -eq 1 -and $isRow) {
                $seen = $true
                if (-not $done) {
                    if ($mode -ceq 'dropname' -and $n1 -ne '' -and $l.IndexOf($n1, [System.StringComparison]::Ordinal) -ge 0) { $l = $l.Replace($n1, 'ZZ'); $done = $true }
                    elseif ($mode -ceq 'addcurl' -and (TbFirstCell $l).StartsWith('wr-', [System.StringComparison]::Ordinal) -and $l.IndexOf('curl', [System.StringComparison]::Ordinal) -lt 0) { $l = $l + ' curl'; $done = $true }
                }
            }
            [void]$out.Add($l)
        }
        [System.IO.File]::WriteAllLines($fx, [string[]]$out, (New-Object System.Text.UTF8Encoding($false)))
        return $fx
    }
    function WtFixture([string]$mode) {
        # <mode> -> a fragment copy (the real file is not touched). Modes -- wdrop (drop the first wr- row of the second write
        # table) / wmove (move the first wr- row of the first write table into the second) / in-{tight|indent|bare} (add a row of
        # an undeclared name in that shape after the first wr- row of the second write table) / wout (add one wr- row at the end
        # of the fragment, outside the tables) / wdropmark (drop the second write marker) / waddmark (add only a write marker of
        # an undeclared name).
        $bt = [string][char]0x60
        $ws = [char[]]@([char]0x20, [char]0x09)
        $fx = Join-Path $sbx ('conv-wt-' + $mode + '.md')
        $ad = @(DnNames $ADP_KEY $CONV_TRK)
        $m1 = if ($ad.Count -ge 1) { $WR_MARK + $ad[0] + ' -->' } else { '' }
        $m2 = if ($ad.Count -ge 2) { $WR_MARK + $ad[1] + ' -->' } else { '' }
        $shape = ''
        if ($mode.StartsWith('in-', [System.StringComparison]::Ordinal)) { $shape = $mode.Split('-')[1] }
        $out = New-Object System.Collections.Generic.List[string]
        $cur = ''; $done = $false; $held = ''; $hd = $false
        foreach ($l in [System.IO.File]::ReadAllLines($CONV_TRK)) {
            $u = $l.Trim($ws)
            if ($m1 -ne '' -and $u -ceq $m1) { $cur = '1' } elseif ($m2 -ne '' -and $u -ceq $m2) { $cur = '2' }
            $isWr = (TbIsRow $l) -and (TbFirstCell $l).StartsWith('wr-', [System.StringComparison]::Ordinal)
            if ($mode -ceq 'wdropmark' -and $m2 -ne '' -and $u -ceq $m2 -and -not $done) { $done = $true; continue }
            if ($mode -ceq 'wdrop' -and $cur -ceq '2' -and -not $done -and $isWr) { $done = $true; continue }
            if ($mode -ceq 'wmove' -and $cur -ceq '1' -and -not $hd -and $isWr) { $held = $l; $hd = $true; continue }
            if ($mode -ceq 'wmove' -and $cur -ceq '2' -and $hd -and -not $done -and $isWr) { [void]$out.Add($l); [void]$out.Add($held); $done = $true; continue }
            if ($shape -ne '' -and $cur -ceq '2' -and -not $done -and $isWr) {
                [void]$out.Add($l)
                if ($shape -ceq 'tight') { [void]$out.Add('|' + $bt + 'wr-zz-fixture' + $bt + '| x |') }
                elseif ($shape -ceq 'indent') { [void]$out.Add('  | ' + $bt + 'wr-zz-fixture' + $bt + ' | x |') }
                else { [void]$out.Add('| wr-zz-fixture | x |') }
                $done = $true; continue
            }
            [void]$out.Add($l)
        }
        if ($mode -ceq 'wout') { [void]$out.Add(''); [void]$out.Add('| ' + $bt + 'wr-zz-fixture' + $bt + ' | x |') }
        if ($mode -ceq 'waddmark') { [void]$out.Add('<!-- tracker-write:zz-fixture -->') }
        [System.IO.File]::WriteAllLines($fx, [string[]]$out, (New-Object System.Text.UTF8Encoding($false)))
        return $fx
    }
    function WrrFixture([string]$mode) {
        # <additem|duppair|badname|nopair|badrange|addrange|addpending> -> a fragment copy. additem (one name without a pair in
        # the write-item declaration) / duppair (one more pair with a different range for the first item) / badname (a pair of an
        # undeclared name) / nopair (a token without `=`) / badrange (one new item and its pair with a range the phase
        # declaration does not have) / addrange (one more range on the first `to-write` token of the phase declaration) /
        # addpending (one range the phase declaration does not have, added to `tracker-range-pending:`). Values are read from
        # the declarations, so the count grows by one whatever the declarations hold.
        $bt = [string][char]0x60
        $ws = [char[]]@([char]0x20, [char]0x09)
        $fx = Join-Path $sbx ('conv-wrr-' + $mode + '.md')
        $n1 = [string](@(DnNames $WRI_KEY $CONV_TRK) | Select-Object -First 1)
        $r1 = [string](@(WrRangeOf $n1 $CONV_TRK) | Select-Object -First 1)
        $r2 = ''
        foreach ($t in @(DnNames $WRR_KEY $CONV_TRK)) {
            $i = $t.IndexOf('=', [System.StringComparison]::Ordinal)
            if ($i -gt 0 -and -not ($t.Substring($i + 1) -ceq $r1)) { $r2 = $t.Substring($i + 1); break }
        }
        $p1 = ''
        foreach ($t in @(DnNames $RDP_KEY $CONV_TRK)) {
            $i = $t.IndexOf('=', [System.StringComparison]::Ordinal)
            if ($i -gt 0 -and $t.Substring($i + 1).StartsWith('to-write:', [System.StringComparison]::Ordinal)) { $p1 = $t; break }
        }
        $ki = '- ' + $bt + $WRI_KEY + $bt; $kr = '- ' + $bt + $WRR_KEY + $bt; $kp = '- ' + $bt + $RDP_KEY + $bt; $kn = '- ' + $bt + $WRP_KEY + $bt
        $out = New-Object System.Collections.Generic.List[string]
        foreach ($l0 in [System.IO.File]::ReadAllLines($CONV_TRK)) {
            $l = $l0
            $t = $l.TrimStart($ws)
            $isI = $t.StartsWith($ki, [System.StringComparison]::Ordinal); $isR = $t.StartsWith($kr, [System.StringComparison]::Ordinal)
            $isP = $t.StartsWith($kp, [System.StringComparison]::Ordinal); $isN = $t.StartsWith($kn, [System.StringComparison]::Ordinal)
            if ($mode -ceq 'additem' -and $isI) { $l = $l + ' wr-zz-fixture' }
            if ($mode -ceq 'duppair' -and $isR) { $l = $l + ' ' + $n1 + '=' + $r2 }
            if ($mode -ceq 'badname' -and $isR) { $l = $l + ' wr-zz-fixture=' + $r2 }
            if ($mode -ceq 'nopair' -and $isR) { $l = $l + ' zz-noeq' }
            if ($mode -ceq 'badrange' -and $isI) { $l = $l + ' wr-zz-fixture' }
            if ($mode -ceq 'badrange' -and $isR) { $l = $l + ' wr-zz-fixture=zz-range' }
            if ($mode -ceq 'addrange' -and $isP -and $p1 -ne '') {
                $o = ' ' + $p1
                $i = $l.IndexOf($o, [System.StringComparison]::Ordinal)
                if ($i -ge 0) { $l = $l.Substring(0, $i + $o.Length) + ',zz-range' + $l.Substring($i + $o.Length) }
            }
            if ($mode -ceq 'addpending' -and $isN) { $l = $l + ' zz-pending' }
            [void]$out.Add($l)
        }
        [System.IO.File]::WriteAllLines($fx, [string[]]$out, (New-Object System.Text.UTF8Encoding($false)))
        return $fx
    }
    function WrRootFixture([string]$mode) {
        # <stray|nodetect|noop|cross|unused> -> a root copy of the skills directory and the conventions body. stray (a new skill
        # holding an undeclared `wr-` token) / nodetect (a new skill holding only the first declared write-item token) / noop (a
        # document holding the first write-item token added to the skill of the first phase whose op is not `to-write`) / cross
        # (a document holding a write-item token outside that phase's ranges added to the skill of a `to-write` phase) / unused
        # (the backticks removed from the first write item's token in every skill document).
        $bt = [string][char]0x60
        $enc = New-Object System.Text.UTF8Encoding($false)
        $fx = Join-Path $sbx ('wrroot-' + $mode)
        if (Test-Path -LiteralPath $fx) { Remove-Item -LiteralPath $fx -Recurse -Force }
        New-Item -ItemType Directory -Force -Path (Join-Path $fx 'docs') | Out-Null
        Copy-Item -LiteralPath (Join-Path $ROOT 'skills') -Destination $fx -Recurse -Force
        Copy-Item -LiteralPath $CONV -Destination (Join-Path $fx 'docs/conventions.md') -Force
        $n1 = [string](@(DnNames $WRI_KEY $CONV_TRK) | Select-Object -First 1)
        if ($mode -ceq 'stray' -or $mode -ceq 'nodetect') {
            $zd = Join-Path $fx 'skills/zz-fixture'
            New-Item -ItemType Directory -Force -Path $zd | Out-Null
            $tok = if ($mode -ceq 'stray') { 'wr-zz-stray' } else { $n1 }
            [System.IO.File]::WriteAllLines((Join-Path $zd 'template.md'), [string[]]@('x ' + $bt + $tok + $bt + ' x'), $enc)
        }
        if ($mode -ceq 'noop') {
            $s = ''
            foreach ($t in @(DnNames $RDP_KEY $CONV_TRK)) {
                $i = $t.IndexOf('=', [System.StringComparison]::Ordinal)
                if ($i -lt 1) { continue }
                $r = $t.Substring($i + 1)
                $j = $r.IndexOf(':', [System.StringComparison]::Ordinal)
                if ($j -ge 0) { $r = $r.Substring(0, $j) }
                if (-not ($r -ceq 'to-write')) { $s = $t.Substring(0, $i); break }
            }
            $sd = Join-Path $fx ('skills/' + $s)
            if ($s -ne '' -and (Test-Path -LiteralPath $sd)) { [System.IO.File]::WriteAllLines((Join-Path $sd 'zz-fixture.md'), [string[]]@('x ' + $bt + $n1 + $bt + ' x'), $enc) }
        }
        if ($mode -ceq 'cross') {
            $cs = ''; $ci = ''
            foreach ($t in @(DnNames $RDP_KEY $CONV_TRK)) {
                if ($cs -ne '') { break }
                $i = $t.IndexOf('=', [System.StringComparison]::Ordinal)
                if ($i -lt 1 -or -not $t.Substring($i + 1).StartsWith('to-write:', [System.StringComparison]::Ordinal)) { continue }
                $s = $t.Substring(0, $i)
                $pr = OrdSet @(WrPhaseRanges $CONV_TRK $s)
                foreach ($it in @(DnNames $WRI_KEY $CONV_TRK)) {
                    $g = [string](@(WrRangeOf $it $CONV_TRK) | Select-Object -First 1)
                    if ($g -ne '' -and -not $pr.Contains($g)) { $cs = $s; $ci = $it; break }
                }
            }
            $sd = Join-Path $fx ('skills/' + $cs)
            if ($cs -ne '' -and (Test-Path -LiteralPath $sd)) { [System.IO.File]::WriteAllLines((Join-Path $sd 'zz-fixture.md'), [string[]]@('x ' + $bt + $ci + $bt + ' x'), $enc) }
        }
        if ($mode -ceq 'unused' -and $n1 -ne '') {
            foreach ($p in @(RdSkillFiles $fx)) {
                [System.IO.File]::WriteAllText($p, [System.IO.File]::ReadAllText($p).Replace($bt + $n1 + $bt, $n1), $enc)
            }
        }
        return $fx
    }
    # (M90) NAME DECLARATION + SITE PAIRS: CO-PRESENCE AND STRAY CHECKS -- `retro-flow:` / `retro-flow-sites:` (Part O, O90 / O92) and
    # `epic-flow:` / `epic-flow-sites:` (Part M, M24 / M26) share one body. It takes the keys and the token prefix as arguments; Part O's
    # RtSiteBad / RtStray are thin wrappers pinning their keys. Part O output of both runners was byte-identical before and after the move
    # (M90 impl report). The site names `retro` / `milestone` and their two files (SKILL.md / template.md) are the same map for both
    # declarations (conventions section on consuming retro follow-ups).
    function FlowSiteBad([string]$nameKey, [string]$siteKey, [string]$f = '', [string]$skRoot = '') {
        # -> names without exactly one site pair + pair names not declared + unknown sites + site files (of the two) not carrying the backticked name.
        if ($f -eq '') { $f = $CONV }
        if ($skRoot -eq '') { $skRoot = $ROOT }
        $names = @(DnNames $nameKey $f)
        $pairs = @(DnPairs $siteKey $f)
        $bad = 0
        $bt = [string][char]0x60
        foreach ($n in $names) {
            $hit = @($pairs | Where-Object { (FlPairName $_) -ceq $n })
            if ($hit.Count -ne 1) { $bad++; continue }
            $site = FlPairMark $hit[0]
            if (-not ($site -ceq 'retro' -or $site -ceq 'milestone')) { $bad++; continue }
            foreach ($x in @('SKILL.md', 'template.md')) {
                $p = Join-Path $skRoot ('skills/' + $site + '/' + $x)
                if (-not (Test-Path -LiteralPath $p) -or -not ([System.IO.File]::ReadAllText($p).Contains($bt + $n + $bt))) { $bad++ }
            }
        }
        $nset = OrdSet $names
        foreach ($p in $pairs) { if (-not $nset.Contains((FlPairName $p))) { $bad++ } }
        return [string]$bad
    }
    function FlowStray([string]$nameKey, [string]$prefix, [string]$f = '', [string]$skRoot = '') {
        # -> backtick tokens starting with the prefix (the part before `=` for site pairs) in the conventions (the whole conventions set
        #    when no file argument) and the retro / milestone skills and templates that are not declared names (distinct tokens).
        $conv = if ($f -eq '') { $CONV } else { $f }
        if ($skRoot -eq '') { $skRoot = $ROOT }
        $names = OrdSet @(DnNames $nameKey $conv)
        $files = New-Object System.Collections.Generic.List[string]
        if ($f -ne '') { [void]$files.Add($f) } else {
            $cf = @(Get-ChildItem (Join-Path $ROOT 'docs') -File -Force -ErrorAction SilentlyContinue |
                Where-Object { $_.Name.StartsWith('conventions', [System.StringComparison]::Ordinal) -and $_.Name.EndsWith('.md', [System.StringComparison]::Ordinal) } |
                ForEach-Object { $_.FullName })
            foreach ($c in $cf) { [void]$files.Add($c) }
        }
        foreach ($s in @('retro', 'milestone')) { foreach ($x in @('SKILL.md', 'template.md')) { [void]$files.Add((Join-Path $skRoot ('skills/' + $s + '/' + $x))) } }
        $bt = [string][char]0x60
        $seen = New-Object System.Collections.Generic.HashSet[string]([System.StringComparer]::Ordinal)
        foreach ($p in $files) {
            if (-not (Test-Path -LiteralPath $p)) { continue }
            foreach ($ln in [System.IO.File]::ReadAllLines($p)) {
                $s = $ln
                while (($i = $s.IndexOf($bt + $prefix, [System.StringComparison]::Ordinal)) -ge 0) {
                    $s = $s.Substring($i + 1)
                    $j = $s.IndexOf($bt, [System.StringComparison]::Ordinal)
                    if ($j -lt 0) { break }
                    $t = $s.Substring(0, $j)
                    $e = $t.IndexOf('=', [System.StringComparison]::Ordinal)
                    if ($e -ge 0) { $t = $t.Substring(0, $e) }
                    [void]$seen.Add($t)
                    $s = $s.Substring($j + 1)
                }
            }
        }
        return [string]@($seen | Where-Object { $_ -ne '' -and -not $names.Contains($_) }).Count
    }
    # (M75) Start-point predicate NAMES are read from the declarations -- the block and form verdicts get one name per value from
    # `start-point-block-predicates:` / `start-point-form-predicates:` and the runner emits `name=value` (names are NOT spelled
    # in this source -- that would make a second declaration site). Name order = value position. W156/W157 go red when the
    # declared count differs from the number of values a verdict emits. Helpers live OUTSIDE the part guard (rf-60).
    $SPB_KEY = 'start-point-block-predicates:'
    $SPF_KEY = 'start-point-form-predicates:'
    # (M87, rest of retro rf-104) The old Sp* wrappers (three) and fixtures (two) moved to shared name-declaration helper names (Dn*)
    # -- they take the KEY as an argument, so any other name declaration labels its values with the same function. Bodies are the old
    # ones; only the names and the "B|F letter -> key" argument changed (same input, same output -- M87 impl report T06 copy check).
    # Parameter is NOT named `$conv` -- PowerShell variables are case-insensitive, so it would shadow the global `$CONV`.
    function DnCount([string]$key, [string]$dcConv = '') { return [string](@(DnNames $key $dcConv).Count) }
    function DnLabel([string]$key, [string]$vals, [string]$spConv = '') {
        $n = @(DnNames $key $spConv)
        $v = @(($vals.Trim(' ')) -split ' +' | Where-Object { $_ -ne '' })
        $k = [Math]::Max($n.Count, $v.Count)
        $parts = New-Object System.Collections.Generic.List[string]
        for ($i = 0; $i -lt $k; $i++) {
            $nm = if ($i -lt $n.Count) { $n[$i] } else { '?' }
            $vv = if ($i -lt $v.Count) { $v[$i] } else { '?' }
            $parts.Add($nm + '=' + $vv)
        }
        return ($parts -join ' ')
    }
    # (M86) NAME / DEFINITION / ORPHAN / UNIQUE / ORDER verdicts come from the shared Dn* helpers -- pass the two declarations as
    # one space-joined key list ($SP_KEYS). With several keys DnDefs' window runs from the block declaration line to the next
    # heading at ANY depth -- the window of the absorbed SpDefs (M86 review blocker 1: round 0 narrowed it to the SAME depth and
    # left an indented orphan definition green). Control: W164.
    $SP_KEYS = $SPB_KEY + ' ' + $SPF_KEY
    # Order control fixture -- a SYNTHETIC conventions file holding only the two declaration lines and three definition items;
    # 'swap' reverses the first two definitions. Not a copy of the real conventions: if the real order is already broken, swapping
    # its first two items can REDUCE the violations and the control would measure the baseline (M76 reversal measurement).
    function DnOrderFixture([string]$mode, [string]$k1, [string]$k2) {
        # (M86 round 1) 'deep' indents the second definition deeper and puts a column-0 prose line before it -- the control that
        # the several-key window ignores depth (W164). 'deepx' adds one deeper-indented orphan definition 'zz-od'.
        $f = Join-Path $sbx ('conv-spo-' + $mode + '.md')
        if ($mode -eq 'swap') { $d1 = 'zz-ob'; $d2 = 'zz-oa' } else { $d1 = 'zz-oa'; $d2 = 'zz-ob' }
        $bt = [string][char]0x60
        $lines = @('## fixture', '', ('  - ' + $bt + $k1 + $bt + ' zz-oa zz-ob'), '', ('  - ' + $bt + $k2 + $bt + ' zz-oc'), '',
            ('  - **' + $bt + $d1 + $bt + '** - x'), ('  - **' + $bt + $d2 + $bt + '** - x'), ('  - **' + $bt + 'zz-oc' + $bt + '** - x'))
        if ($mode -eq 'deep' -or $mode -eq 'deepx') {
            $lines = @('## fixture', '', ('  - ' + $bt + $k1 + $bt + ' zz-oa zz-ob'), '', ('  - ' + $bt + $k2 + $bt + ' zz-oc'), '',
                ('  - **' + $bt + 'zz-oa' + $bt + '** - x'), 'zz prose', ('      - **' + $bt + 'zz-ob' + $bt + '** - x'), ('  - **' + $bt + 'zz-oc' + $bt + '** - x'))
            if ($mode -eq 'deepx') { $lines += ('      - **' + $bt + 'zz-od' + $bt + '** - x') }
        }
        [System.IO.File]::WriteAllLines($f, [string[]]$lines, (New-Object System.Text.UTF8Encoding($false)))
        return $f
    }
    function DnWireFixture([string]$key) {
        $f = Join-Path $sbx 'conv-spw.md'
        $first = @(DnNames $key) | Select-Object -First 1
        $w = '`' + $key + '`'
        $lines = New-Object System.Collections.ArrayList
        foreach ($l in [System.IO.File]::ReadAllLines($CONV)) {
            $i = $l.IndexOf($w, [System.StringComparison]::Ordinal)
            if ($null -ne $first -and $i -ge 0) {
                $head = $l.Substring(0, $i + $w.Length); $t = $l.Substring($i + $w.Length)
                $j = $t.IndexOf(' ' + $first, [System.StringComparison]::Ordinal)
                if ($j -ge 0) { $l = $head + $t.Substring(0, $j + 1) + 'zzz-wired' + $t.Substring($j + 1 + $first.Length) }
            }
            [void]$lines.Add($l)
        }
        [System.IO.File]::WriteAllLines($f, $lines.ToArray(), (New-Object System.Text.UTF8Encoding($false)))
        return $f
    }
    # --- DECLARATION VERDICT REGISTRY (M86) ---------------------------------------------------------------------
    # Declaration hygiene and the name-declaration main checks come from ONE row of this table -- "part|case ID|check|conventions
    # file|keys|label". Checks: count (exactly one declaration line) / seps (no forbidden separator per key; several keys concatenate
    # the values) / dup def orphan order (the shared Dn* helpers; several keys are read as one name list) / their -sum forms (summed
    # per key -- the two docs-commit declarations). IDs, labels and expected values equal the hand-written case lines they replace
    # (M86 impl report T02/T03 -- label lists compared before and after). Rows run only in their own part (PartOn). `cover` rows emit
    # no case; they only list a declaration key this harness knows -- the coverage check (F27) compares the key set discovered in the
    # conventions document set with this table's key set. Part N's declaration cases are NOT in this table: at M79 CaseIds read only the runner
    # source case lines to check the `floor-ask-cases:` mapping (those keys are `cover` rows). From M88 AkCaseIds also reads this table's case rows,
    # so the Part K (`hc-asks:`) declaration hygiene lives here. The keys are literals in source and the
    # declaration's original is the conventions line itself -- the table only decides WHICH case ID asks WHICH key.
    $DECL_REG = @'
G|G9|count|CONV|xr-asks:|exactly one xr-asks declaration line
G|G10|count|CONV|xr-ask-cases:|exactly one xr-ask-cases declaration line
G|G11|count|CONV|xr-ask-from:|exactly one xr-ask-from declaration line
G|G12|seps|CONV|xr-asks: xr-ask-cases: xr-ask-from:|no forbidden separators at the tail of the three cross-reference judgment declaration lines
G|G13|dup|CONV|xr-asks:|main check - cross-reference judgment names are unique
G|G14|def|CONV|xr-asks:|main check - exactly one definition item per judgment name
G|G15|orphan|CONV|xr-asks:|main check - every judgment definition item has a declared name (0 orphans)
G|G16|order|CONV|xr-asks:|main check - judgment definition items follow the declared name order
F|F37|count|CONV|nc-asks:|exactly one nc-asks declaration line
F|F38|count|CONV|nc-ask-cases:|exactly one nc-ask-cases declaration line
F|F39|seps|CONV|nc-asks: nc-ask-cases:|no forbidden separators at the tail of the two new-check checklist judgment declaration lines
F|F40|dup|CONV|nc-asks:|main check - new-check checklist judgment names are unique
F|F41|def|CONV|nc-asks:|main check - exactly one definition item per judgment name
F|F42|orphan|CONV|nc-asks:|main check - every judgment definition item has a declared name (0 orphans)
F|F43|order|CONV|nc-asks:|main check - judgment definition items follow the declared name order
F|F61|count|CONV_TRK|tracker-ops:|exactly one tracker-ops declaration line
F|F62|seps|CONV_TRK|tracker-ops:|no forbidden separator in the tracker-ops declaration tail
F|F63|dup|CONV_TRK|tracker-ops:|main check - tracker op names are unique
F|F64|def|CONV_TRK|tracker-ops:|main check - exactly one definition item per tracker op name
F|F65|orphan|CONV_TRK|tracker-ops:|main check - every tracker op definition item has a declared name (0 orphans)
F|F66|order|CONV_TRK|tracker-ops:|main check - tracker op definition items follow the declared name order
F|F67|count|CONV_TRK|tracker-detect-steps:|exactly one tracker-detect-steps declaration line
F|F68|seps|CONV_TRK|tracker-detect-steps:|no forbidden separator in the tracker-detect-steps declaration tail
F|F69|dup|CONV_TRK|tracker-detect-steps:|main check - detect step names are unique
F|F70|def|CONV_TRK|tracker-detect-steps:|main check - exactly one definition item per detect step name
F|F71|orphan|CONV_TRK|tracker-detect-steps:|main check - every detect step definition item has a declared name (0 orphans)
F|F72|order|CONV_TRK|tracker-detect-steps:|main check - detect step definition items follow the declared name order
F|F73|count|CONV_TRK|tracker-intake-verdicts:|exactly one tracker-intake-verdicts declaration line
F|F74|seps|CONV_TRK|tracker-intake-verdicts:|no forbidden separator in the tracker-intake-verdicts declaration tail
F|F75|dup|CONV_TRK|tracker-intake-verdicts:|main check - intake verdict names are unique
F|F76|def|CONV_TRK|tracker-intake-verdicts:|main check - exactly one definition item per intake verdict name
F|F77|orphan|CONV_TRK|tracker-intake-verdicts:|main check - every intake verdict definition item has a declared name (0 orphans)
F|F78|order|CONV_TRK|tracker-intake-verdicts:|main check - intake verdict definition items follow the declared name order
F|F79|count|CONV_TRK|tracker-labels:|exactly one tracker-labels declaration line
F|F80|seps|CONV_TRK|tracker-labels:|no forbidden separator in the tracker-labels declaration tail
F|F81|count|CONV_TRK|tracker-phase-writes:|exactly one tracker-phase-writes declaration line
F|F82|seps|CONV_TRK|tracker-phase-writes:|no forbidden separator in the tracker-phase-writes declaration tail
F|F83|count|CONV_TRK|tracker-read-items:|exactly one tracker-read-items declaration line
F|F84|seps|CONV_TRK|tracker-read-items:|no forbidden separator in the tracker-read-items declaration tail
F|F85|dup|CONV_TRK|tracker-read-items:|main check - read-item names are unique
F|F86|def|CONV_TRK|tracker-read-items:|main check - exactly one definition item per read-item name
F|F87|orphan|CONV_TRK|tracker-read-items:|main check - every read-item definition item has a declared name (0 orphans)
F|F88|order|CONV_TRK|tracker-read-items:|main check - read-item definition items follow the declared name order
F|F89|count|CONV_TRK|tracker-path-sites:|exactly one tracker-path-sites declaration line
F|F90|seps|CONV_TRK|tracker-path-sites:|no forbidden separator in the tracker-path-sites declaration tail
F|F102|count|CONV_TRK|tracker-adapters:|exactly one tracker-adapters declaration line
F|F103|seps|CONV_TRK|tracker-adapters:|no forbidden separator in the tracker-adapters declaration tail
F|F104|dup|CONV_TRK|tracker-adapters:|main check - adapter names are unique
F|F105|count|CONV_TRK|tracker-connect:|exactly one tracker-connect declaration line
F|F106|seps|CONV_TRK|tracker-connect:|no forbidden separator in the tracker-connect declaration tail
F|F107|count|CONV_TRK|tracker-local-reasons:|exactly one tracker-local-reasons declaration line
F|F108|seps|CONV_TRK|tracker-local-reasons:|no forbidden separator in the tracker-local-reasons declaration tail
F|F109|dup|CONV_TRK|tracker-local-reasons:|main check - local-reason names are unique
F|F110|def|CONV_TRK|tracker-local-reasons:|main check - every local-reason name has exactly one definition item
F|F111|orphan|CONV_TRK|tracker-local-reasons:|main check - every local-reason definition item has a declared name (0 orphans)
F|F112|order|CONV_TRK|tracker-local-reasons:|main check - local-reason definition items follow the declared name order
F|F113|count|CONV_TRK|tracker-detect-sites:|exactly one tracker-detect-sites declaration line
F|F114|seps|CONV_TRK|tracker-detect-sites:|no forbidden separator in the tracker-detect-sites declaration tail
F|F115|dup|CONV_TRK|tracker-detect-sites:|main check - detection skill names are unique
F|F116|count|CONV_TRK|tracker-record-steps:|exactly one tracker-record-steps declaration line
F|F117|seps|CONV_TRK|tracker-record-steps:|no forbidden separator in the tracker-record-steps declaration tail
F|F118|dup|CONV_TRK|tracker-record-steps:|main check - record step names are unique
F|F119|def|CONV_TRK|tracker-record-steps:|main check - every record step name has exactly one definition item
F|F120|orphan|CONV_TRK|tracker-record-steps:|main check - every record step definition item has a declared name (0 orphans)
F|F121|order|CONV_TRK|tracker-record-steps:|main check - record step definition items follow the declared name order
F|F122|count|CONV_TRK|tracker-record-dirs:|exactly one tracker-record-dirs declaration line
F|F123|seps|CONV_TRK|tracker-record-dirs:|no forbidden separator in the tracker-record-dirs declaration tail
F|F124|dup|CONV_TRK|tracker-record-dirs:|main check - record directory names are unique
F|F137|count|CONV_TRK|tracker-write-items:|exactly one tracker-write-items declaration line
F|F138|seps|CONV_TRK|tracker-write-items:|no forbidden separator in the tracker-write-items declaration tail
F|F139|dup|CONV_TRK|tracker-write-items:|main check - write-item names are unique
F|F140|def|CONV_TRK|tracker-write-items:|main check - every write-item name has exactly one definition item
F|F141|orphan|CONV_TRK|tracker-write-items:|main check - every write-item definition item has a declared name (0 orphans)
F|F142|order|CONV_TRK|tracker-write-items:|main check - write-item definition items follow the declared name order
F|F143|count|CONV_TRK|tracker-write-ranges:|exactly one tracker-write-ranges declaration line
F|F144|seps|CONV_TRK|tracker-write-ranges:|no forbidden separator in the tracker-write-ranges declaration tail
F|F145|dup|CONV_TRK|tracker-write-ranges:|main check - write-range pair tokens are unique
F|F146|count|CONV_TRK|tracker-range-pending:|exactly one tracker-range-pending declaration line
F|F147|seps|CONV_TRK|tracker-range-pending:|no forbidden separator in the tracker-range-pending declaration tail
F|F148|dup|CONV_TRK|tracker-range-pending:|main check - names of ranges without a write item are unique
F|F149|dup|CONV_TRK|tracker-labels:|main check - label names are unique
F|F165|count|CONV_TRK|tracker-intake-writes:|exactly one tracker-intake-writes declaration line
F|F166|seps|CONV_TRK|tracker-intake-writes:|no forbidden separator in the tracker-intake-writes declaration tail
F|F167|dup|CONV_TRK|tracker-intake-writes:|main check - intake-write pair tokens are unique
F|F171|count|CONV_TRK|tracker-token-env:|exactly one tracker-token-env declaration line
F|F172|seps|CONV_TRK|tracker-token-env:|no forbidden separator in the tracker-token-env declaration tail
F|F173|dup|CONV_TRK|tracker-token-env:|main check - token-env pair tokens are unique
I|I7|count|CONV|state-neg:|exactly one state-neg declaration line in the convention
I|I8|count|CONV|state-past:|exactly one state-past declaration line in the convention
I|I10|seps|CONV|state-neg:|no forbidden separator in the state-neg declaration tail
I|I11|seps|CONV|state-past:|no forbidden separator in the state-past declaration tail
I|I18|count|CONV|sep-cps:|exactly one sep-cps declaration line in the convention
I|I19|count|CONV|sep-ok-cps:|exactly one sep-ok-cps declaration line in the convention
K|K7|count|CONV|hc-asks:|exactly one hc-asks declaration line
K|K8|count|CONV|hc-ask-cases:|exactly one hc-ask-cases declaration line
K|K9|count|CONV|hc-ask-from:|exactly one hc-ask-from declaration line
K|K11|seps|CONV|hc-asks: hc-ask-cases: hc-ask-from:|no forbidden separator in the three common-control judgment declaration tails
K|K12|dup|CONV|hc-asks:|main check - common-control judgment names are unique
K|K13|def|CONV|hc-asks:|main check - every judgment name has exactly one definition item
K|K14|orphan|CONV|hc-asks:|main check - every judgment definition item has a declared name (orphan definitions 0)
K|K15|order|CONV|hc-asks:|main check - judgment definition items follow the declared name order
L|L1|count|CONV|count-word:|exactly one count-word declaration line
L|L2|count|CONV|count-copula:|exactly one count-copula declaration line
M|M1|count|CONV|epic-status:|epic-status declaration line is exactly 1
M|M2|count|CONV|epic-since:|epic-since declaration line is exactly 1
M|M11|count|CONV|epic-members:|epic-members declaration line is exactly 1
M|M16|count|CONV|epic-flow:|exactly one epic-flow declaration line
M|M17|count|CONV|epic-flow-sites:|exactly one epic-flow-sites declaration line
M|M18|seps|CONV|epic-flow: epic-flow-sites:|no forbidden separators at the tail of the two trunk-emergence declaration lines
M|M19|dup|CONV|epic-flow:|main check - trunk-emergence names are unique
M|M20|def|CONV|epic-flow:|main check - exactly one definition item per name
M|M21|orphan|CONV|epic-flow:|main check - every definition item has a declared name (0 orphans)
M|M22|order|CONV|epic-flow:|main check - definition items follow the declared name order
O|O1|count|CONV|retro-status:|retro-status declaration line is exactly 1
O|O2|count|CONV|retro-block:|retro-block declaration line is exactly 1
O|O15|count|CONV|retro-cadence:|retro-cadence declaration line is exactly 1
O|O16|count|CONV|retro-pick:|retro-pick declaration line is exactly 1
O|O26|seps|CONV|retro-cadence:|no forbidden separator in the retro-cadence declaration tail
O|O27|seps|CONV|retro-pick:|no forbidden separator in the retro-pick declaration tail
O|O46|count|CONV|retro-release-mark:|retro-release-mark declaration line is exactly 1
O|O47|count|CONV|retro-mark-since:|retro-mark-since declaration line is exactly 1
O|O52|seps|CONV|retro-release-mark: retro-mark-since: retro-mark-derive:|no forbidden separator in the three declaration tails
O|O58|count|CONV|retro-mark-derive:|retro-mark-derive declaration line is exactly 1
O|O60|count|CONV|retro-order-branches:|retro-order-branches declaration line is exactly 1
O|O61|count|CONV|retro-order-verdict:|retro-order-verdict declaration line is exactly 1
O|O63|seps|CONV|retro-order-branches: retro-order-verdict:|no forbidden separator in the tails of the two branch declarations
O|O64|dup|CONV|retro-order-branches:|main check -- branch names are unique
O|O65|def|CONV|retro-order-branches:|main check -- every branch name has exactly one definition item
O|O66|orphan|CONV|retro-order-branches:|main check -- every branch definition item has a declared name (0 orphans)
O|O67|order|CONV|retro-order-branches:|main check -- branch definition order equals declaration name order
O|O100|count|CONV|mark-since-steps:|mark-since-steps declaration line is exactly 1
O|O101|seps|CONV|mark-since-steps:|no forbidden separator in the mark-since-steps declaration tail
O|O102|dup|CONV|mark-since-steps:|main check -- since-derivation step names are unique
O|O103|def|CONV|mark-since-steps:|main check -- every step name has exactly one definition item
O|O104|orphan|CONV|mark-since-steps:|main check -- every step definition item has a declared name (0 orphans)
O|O105|order|CONV|mark-since-steps:|main check -- step definition order equals declaration name order
P|P1|count|CONV|criteria-verdict:|criteria-verdict declaration line is exactly 1
P|P2|count|CONV|criteria-since:|criteria-since declaration line is exactly 1
P|P20|count|CONV|metrics-filled-since:|exactly one metrics-filled-since declaration line
P|P24|count|CONV|cc-asks:|exactly one cc-asks declaration line
P|P25|count|CONV|cc-ask-cases:|exactly one cc-ask-cases declaration line
P|P26|count|CONV|cc-ask-from:|exactly one cc-ask-from declaration line
P|P27|count|CONV|cc-ask-skip:|exactly one cc-ask-skip declaration line
P|P28|seps|CONV|cc-asks: cc-ask-cases: cc-ask-from: cc-ask-skip:|no forbidden separators at the tail of the four completion-criteria judgment declaration lines
P|P29|dup|CONV|cc-asks:|main check - completion-criteria judgment names are unique
P|P30|def|CONV|cc-asks:|main check - exactly one definition item per judgment name
P|P31|orphan|CONV|cc-asks:|main check - every judgment definition item has a declared name (0 orphans)
P|P32|order|CONV|cc-asks:|main check - judgment definition items follow the declared name order
R|R1|count|CONV|coverage-bookkeeping:|coverage-bookkeeping declaration line is exactly 1
S|S1|count|CONV_REL|push-availability:|push-availability declaration line is exactly 1
S|S2|count|CONV_REL|terminal-state:|terminal-state declaration line is exactly 1
S|S8|count|CONV_REL|docs-commit-paths:|exactly one docs-commit-paths declaration line
S|S9|seps|CONV_REL|docs-commit-paths:|no forbidden separator in the docs-commit-paths declaration tail
S|S20|count|CONV_REL|docs-commit-deny:|exactly one docs-commit-deny declaration line
S|S22|seps|CONV_REL|docs-commit-deny:|no forbidden separator in the docs-commit-deny declaration tail
S|S23|count|CONV_REL|docs-commit-parts:|exactly one docs-commit-parts declaration line
S|S24|seps|CONV_REL|docs-commit-parts:|no forbidden separator in the docs-commit-parts declaration tail
S|S31|count|CONV_REL|docs-commit-preconds:|exactly one docs-commit-preconds declaration line
S|S32|count|CONV_REL|docs-commit-epic-cases:|exactly one docs-commit-epic-cases declaration line
S|S35|dup-sum|CONV_REL|docs-commit-preconds: docs-commit-epic-cases:|main check -- names of both declarations are unique
S|S36|def-sum|CONV_REL|docs-commit-preconds: docs-commit-epic-cases:|main check -- every name has exactly one definition item
S|S37|orphan-sum|CONV_REL|docs-commit-preconds: docs-commit-epic-cases:|main check -- no definition item outside the declarations
S|S38|order-sum|CONV_REL|docs-commit-preconds: docs-commit-epic-cases:|main check -- definition order equals declaration name order
S|S48|count|CONV|release-preflights:|exactly one release-preflights declaration line
S|S49|seps|CONV|release-preflights:|no forbidden separator in the release-preflights declaration tail
S|S51|dup|CONV|release-preflights:|main check -- preflight names are unique
S|S52|def|CONV|release-preflights:|main check -- every name has exactly one definition item
S|S53|orphan|CONV|release-preflights:|main check -- no definition item outside the declaration
S|S54|order|CONV|release-preflights:|main check -- definition order equals declaration name order
S|S74|count|CONV|review-released-decl:|review-released-decl declaration line is exactly 1
S|S75|count|CONV|review-released-sites:|review-released-sites declaration line is exactly 1
S|S76|seps|CONV|review-released-decl: review-released-sites:|no forbidden separator in the two declaration tails
S|S77|def|CONV|review-released-decl:|main check -- the review-report release name has exactly one definition item
S|S78|orphan|CONV|review-released-decl:|main check -- no definition item outside the declaration
T|T1|count|CONV|source-eol:|source-eol declaration line is exactly 1
U|U1|count|CONV|measure-order:|measure-order declaration line is exactly 1
V|V1|count|CONV|control-form:|control-form declaration line is exactly 1
V|V2|count|CONV|reversal-block:|reversal-block declaration line is exactly 1
V|V3|count|CONV|reversal-columns:|reversal-columns declaration line is exactly 1
V|V4|count|CONV|reversal-sep:|reversal-sep declaration line is exactly 1
V|V5|count|CONV|reversal-since:|reversal-since declaration line is exactly 1
V|V34|count|CONV|retire-ways:|exactly one retire-ways declaration line
V|V35|seps|CONV|retire-ways:|no forbidden separators at the tail of the retire-ways declaration line
V|V36|dup|CONV|retire-ways:|main check - retirement way names are unique
V|V37|def|CONV|retire-ways:|main check - exactly one definition item per retirement way
V|V38|orphan|CONV|retire-ways:|main check - every retirement way definition item has a declared name (0 orphans)
V|V39|order|CONV|retire-ways:|main check - retirement way definition items follow the declared name order
W|W1|count|CONV|scope-decl:|scope-decl declaration line is exactly 1
W|W7|count|CONV|scope-limits:|scope-limits declaration line is exactly 1
W|W13|count|CONV|measure-cache:|measure-cache declaration line is exactly 1
W|W19|count|CONV|verify-scope:|verify-scope declaration line is exactly 1
W|W26|seps|CONV|scope-decl:|no forbidden separator in the scope-decl declaration tail
W|W49|count|CONV|infeasible-decl:|infeasible-decl declaration line is exactly 1
W|W57|seps|CONV|infeasible-decl:|no forbidden separator in the infeasible-decl declaration tail
W|W58|count|CONV|lean-decl:|lean-decl declaration line is exactly 1
W|W66|seps|CONV|lean-decl:|no forbidden separator in the lean-decl declaration tail
W|W67|count|CONV|scan-control:|scan-control declaration line is exactly 1
W|W72|seps|CONV|scan-control:|no forbidden separator in the scan-control declaration tail
W|W73|count|CONV|absent-job:|absent-job declaration line is exactly 1
W|W78|seps|CONV|absent-job:|no forbidden separator in the absent-job declaration tail
W|W79|count|CONV|scan-control-anchor:|scan-control-anchor declaration line is exactly 1
W|W84|seps|CONV|scan-control-anchor:|no forbidden separator in the scan-control-anchor declaration tail
W|W85|count|CONV|absent-job-anchor:|absent-job-anchor declaration line is exactly 1
W|W90|seps|CONV|absent-job-anchor:|no forbidden separator in the absent-job-anchor declaration tail
W|W91|count|CONV|lifecycle-decl:|lifecycle-decl declaration line is exactly 1
W|W98|seps|CONV|lifecycle-decl:|no forbidden separator in the lifecycle-decl declaration tail
W|W99|count|CONV|lifecycle-transitions:|lifecycle-transitions declaration line is exactly 1
W|W101|seps|CONV|lifecycle-transitions:|no forbidden separator in the lifecycle-transitions declaration tail
W|W27|seps|CONV|measure-cache:|no forbidden separator in the measure-cache declaration tail
W|W28|seps|CONV|scope-limits:|no forbidden separator in the scope-limits declaration tail
W|W29|seps|CONV|verify-scope:|no forbidden separator in the verify-scope declaration tail
W|W127|count|CONV|start-point-map:|exactly one start-point-map declaration line
W|W138|seps|CONV|start-point-map:|no forbidden separator in the start-point-map declaration tail
W|W139|count|CONV|start-point-parent:|exactly one start-point-parent declaration line
W|W140|seps|CONV|start-point-parent:|no forbidden separator in the start-point-parent declaration tail
W|W148|count|CONV|start-point-pointer:|exactly one start-point-pointer declaration line
W|W149|seps|CONV|start-point-pointer:|no forbidden separator in the start-point-pointer declaration tail
W|W152|count|CONV|start-point-block-predicates:|exactly one start-point-block-predicates declaration line
W|W153|count|CONV|start-point-form-predicates:|exactly one start-point-form-predicates declaration line
W|W155|seps|CONV|start-point-block-predicates: start-point-form-predicates:|no forbidden separator in either predicate declaration tail
W|W158|def|CONV|start-point-block-predicates: start-point-form-predicates:|main check -- exactly one definition item per predicate name
W|W160|orphan|CONV|start-point-block-predicates: start-point-form-predicates:|main check -- every definition item has a declared name (orphan definitions 0)
W|W161|dup|CONV|start-point-block-predicates: start-point-form-predicates:|main check -- names are unique across both predicate declarations
W|W162|order|CONV|start-point-block-predicates: start-point-form-predicates:|main check -- definition item order equals the declaration name order
W|W31|count|CONV|measure-axis:|measure-axis declaration line is exactly 1
W|W32|count|CONV|measure-axis-job:|measure-axis-job declaration line is exactly 1
W|W40|seps|CONV|measure-axis:|no forbidden separator in the measure-axis declaration tail
W|W41|seps|CONV|measure-axis-job:|no forbidden separator in the measure-axis-job declaration tail
W|W44|count|CONV|measure-axis-names:|measure-axis-names declaration line is exactly 1
W|W48|seps|CONV|measure-axis-names:|no forbidden separator in the measure-axis-names declaration tail
X|X1|count|CONV_TRK|tracker-fake-dir:|exactly one tracker-fake-dir declaration line
X|X2|seps|CONV_TRK|tracker-fake-dir:|no forbidden separator in the tracker-fake-dir declaration tail
X|X3|count|CONV_TRK|tracker-convert-results:|exactly one tracker-convert-results declaration line
X|X4|seps|CONV_TRK|tracker-convert-results:|no forbidden separator in the tracker-convert-results declaration tail
X|X5|dup|CONV_TRK|tracker-convert-results:|main check - convert-result names are unique
X|X6|def|CONV_TRK|tracker-convert-results:|main check - every convert-result name has exactly one definition item
X|X7|orphan|CONV_TRK|tracker-convert-results:|main check - every convert-result definition item has a declared name (0 orphans)
X|X8|order|CONV_TRK|tracker-convert-results:|main check - convert-result definition items follow the declared name order
X|X33|count|CONV_TRK|tracker-intake-items:|exactly one tracker-intake-items declaration line
X|X34|seps|CONV_TRK|tracker-intake-items:|no forbidden separator in the tracker-intake-items declaration tail
X|X35|dup|CONV_TRK|tracker-intake-items:|main check - intake item names are unique
X|X36|count|CONV_TRK|tracker-intake-alerts:|exactly one tracker-intake-alerts declaration line
X|X37|seps|CONV_TRK|tracker-intake-alerts:|no forbidden separator in the tracker-intake-alerts declaration tail
X|X38|dup|CONV_TRK|tracker-intake-alerts:|main check - intake alert names are unique
X|X39|def|CONV_TRK|tracker-intake-alerts:|main check - every intake alert name has exactly one definition item
X|X40|orphan|CONV_TRK|tracker-intake-alerts:|main check - every intake alert definition item has a declared name (0 orphans)
X|X41|order|CONV_TRK|tracker-intake-alerts:|main check - intake alert definition items follow the declared name order
X|X55|count|CONV_TRK|plan-input-sources:|exactly one plan-input-sources declaration line
X|X56|seps|CONV_TRK|plan-input-sources:|0 forbidden separators in the plan-input-sources tail
X|X57|count|CONV_TRK|plan-input-switches:|exactly one plan-input-switches declaration line
X|X58|seps|CONV_TRK|plan-input-switches:|0 forbidden separators in the plan-input-switches tail
X|X59|count|CONV_TRK|plan-input-sections:|exactly one plan-input-sections declaration line
X|X60|seps|CONV_TRK|plan-input-sections:|0 forbidden separators in the plan-input-sections tail
-|-|cover|CONV|status-items:|N1
-|-|cover|CONV|autonomy-level:|N2
-|-|cover|CONV|autonomy-default:|N10
-|-|cover|CONV|autonomy-lines:|N11 N12
-|-|cover|CONV|floor-marks:|N18
-|-|cover|CONV|floor-items:|N30
-|-|cover|CONV|floor-mark-map:|N31
-|-|cover|CONV|floor-unmarked:|N32
-|-|cover|CONV|floor-excluded:|N33
-|-|cover|CONV|floor-asks:|N46
-|-|cover|CONV|floor-ask-cases:|N47
-|-|cover|CONV|floor-ask-from:|N48
-|-|cover|CONV|retro-flow:|O88
-|-|cover|CONV|retro-flow-sites:|O88
-|-|cover|CONV|retro-gate-since:|O88
-|-|cover|CONV|retro-review-after:|O88
-|-|cover|CONV|tr-draft:|W102 W103 W106
-|-|cover|CONV|tr-impl:|W102 W103 W106
-|-|cover|CONV|tr-review:|W102 W103 W106
-|-|cover|CONV|tr-release-commit:|W102 W103 W106
-|-|cover|CONV|tr-tag:|W102 W103 W106
-|-|cover|CONV|tr-retro:|W102 W103 W106
-|-|cover|CONV|tr-retro-skip:|W102 W103 W106
-|-|cover|CONV|tr-forced:|W102 W103 W106
-|-|cover|CONV|tr-debug-open:|W102 W103 W106
-|-|cover|CONV|tr-debug-done:|W102 W103 W106
-|-|cover|CONV|tr-debug-release:|W102 W103 W106
-|-|cover|CONV|tr-pr-create:|W102 W103 W106
-|-|cover|CONV|tr-pr-finalize:|W102 W103 W106
-|-|cover|CONV|tr-continuous-stop:|W102 W103 W106
-|-|cover|CONV|tr-downstream:|W102 W103 W106
-|-|cover|CONV|tr-part-select:|W102 W103 W106
-|-|cover|CONV|mutation-axes:|N24
'@
    function DeclReg { return @($DECL_REG -split "`r?`n" | Where-Object { $_ -ne '' }) }
    # (F24-F28, M86) COVERAGE -- discover the declaration lines of the conventions document set (glob 'docs/conventions*.md') in ONE
    # pass and ask that each key has exactly one declaration line, that no tail carries a forbidden separator, and that the
    # discovered key set equals this table's key set. The line shape equals DeclLines (leading spaces/tabs, '-', one or more
    # spaces/tabs, the backticked key); only keys of the form [a-z][a-z0-9-]*: are counted.
    function DeclDiscFiles([string]$dir) {
        $fs = @(Get-ChildItem $dir -File -Force -ErrorAction SilentlyContinue |
                Where-Object { $_.Name.StartsWith('conventions', [System.StringComparison]::Ordinal) -and
                               $_.Name.EndsWith('.md', [System.StringComparison]::Ordinal) } | ForEach-Object { $_.FullName })
        $lst = New-Object 'System.Collections.Generic.List[string]'
        foreach ($f in $fs) { [void]$lst.Add($f) }
        $lst.Sort([System.StringComparer]::Ordinal)
        return @($lst.ToArray())
    }
    function DeclDisc([string]$dir = '', [string]$what = 'k') {
        if ($dir -eq '') { $dir = Join-Path $ROOT 'docs' }
        $out = New-Object System.Collections.Generic.List[string]
        foreach ($f in (DeclDiscFiles $dir)) {
            $raw = ReadUtf8 $f
            if ($null -eq $raw) { continue }
            foreach ($ln in ($raw -split "`r?`n")) {
                $m = [regex]::Match($ln, '^[ \t]*-[ \t]+`([a-z][a-z0-9-]*:)`(.*)$')
                if ($m.Success) { if ($what -eq 'k') { $out.Add($m.Groups[1].Value) } else { $out.Add($m.Groups[2].Value) } }
            }
        }
        return @($out)
    }
    function DeclRegKeys {
        $s = New-Object 'System.Collections.Generic.SortedSet[string]'([System.StringComparer]::Ordinal)
        foreach ($row in (DeclReg)) { foreach ($k in (($row -split '\|', 6)[4] -split ' ')) { if ($k -ne '') { [void]$s.Add($k) } } }
        return @($s)
    }
    function DeclDiscDup([string]$dir = '') {
        $seen = New-Object System.Collections.Generic.HashSet[string]([System.StringComparer]::Ordinal)
        $dup = New-Object System.Collections.Generic.HashSet[string]([System.StringComparer]::Ordinal)
        foreach ($k in (DeclDisc $dir 'k')) { if (-not $seen.Add($k)) { [void]$dup.Add($k) } }
        return [string]$dup.Count
    }
    function DeclDiscSeps([string]$dir = '') {
        return [string]@(DeclDisc $dir 't' | Where-Object { [regex]::IsMatch($_, $SEP_RE) }).Count
    }
    function DeclDiscUnreg([string]$dir = '') {
        $d = New-Object System.Collections.Generic.HashSet[string]([System.StringComparer]::Ordinal)
        foreach ($k in (DeclDisc $dir 'k')) { [void]$d.Add($k) }
        $r = New-Object System.Collections.Generic.HashSet[string]([System.StringComparer]::Ordinal)
        foreach ($k in (DeclRegKeys)) { [void]$r.Add($k) }
        $n = 0
        foreach ($k in $d) { if (-not $r.Contains($k)) { $n++ } }
        foreach ($k in $r) { if (-not $d.Contains($k)) { $n++ } }
        return [string]$n
    }
    function DeclFixture([string]$mode) {
        $fx = Join-Path $sbx ('declfx-' + $mode)
        if (Test-Path $fx) { Remove-Item -Recurse -Force $fx }
        [void](New-Item -ItemType Directory -Path $fx)
        foreach ($f in (DeclDiscFiles (Join-Path $ROOT 'docs'))) { Copy-Item $f $fx }
        $fc = Join-Path $fx 'conventions.md'
        $bt = [string][char]0x60
        $enc = New-Object System.Text.UTF8Encoding($false)
        $lines = New-Object System.Collections.Generic.List[string]
        foreach ($l in ((ReadUtf8 $fc) -split "`r?`n")) { $lines.Add($l) }
        $k = '- ' + $bt + 'retro-status:' + $bt
        $out = New-Object System.Collections.Generic.List[string]
        foreach ($l in $lines) {
            $t = $l.TrimStart([char[]]@([char]0x20, [char]0x09))
            $hit = $t.StartsWith($k, [System.StringComparison]::Ordinal)
            if ($mode -eq 'drop' -and $hit) { continue }
            if ($mode -eq 'sep' -and $hit) {
                $w = $bt + 'retro-status:' + $bt + ' '
                $i = $l.IndexOf($w, [System.StringComparison]::Ordinal)
                if ($i -ge 0) { $l = $l.Substring(0, $i + $w.Length - 1) + [string][char]0x09 + $l.Substring($i + $w.Length) }
            }
            $out.Add($l)
            if ($mode -eq 'dup' -and $hit) { $out.Add($l) }
        }
        if ($mode -eq 'add') { $out.Add(''); $out.Add('  - ' + $bt + 'zz-m86-unreg:' + $bt + ' zz') }
        [System.IO.File]::WriteAllText($fc, ($out -join "`n"), $enc)
        if ($mode -eq 'frag') {
            [System.IO.File]::WriteAllText((Join-Path $fx 'conventions-zz-m86.md'), ('# fixture' + "`n`n" + '  - ' + $bt + 'zz-m86-frag:' + $bt + ' zz' + "`n"), $enc)
        }
        return $fx
    }
    # (F29-F31, M87, retro rf-108) A `cover` row names the case IDs that ask its key -- one or more, space-separated, in the row's last
    # field (the label field of a case row). No field is added, so rows of the other check kinds read unchanged. Every ID must have a case
    # in BOTH runner sources -- a case is a line whose space/tab-stripped text starts with `chk "ID:` / `Chk "ID:`, or a case row of that
    # source's registry ("part|ID|check|..."); comment lines are not cases. What is re-checked is that the ID EXISTS -- whether that case
    # really asks that key (its meaning) is not asked (the conventions' "what the machine asks" item).
    function SrcCaseIds([string]$src) {
        $q = [string][char]0x22
        $O = [System.StringComparison]::Ordinal
        $s = New-Object 'System.Collections.Generic.SortedSet[string]'([System.StringComparer]::Ordinal)
        foreach ($ln in [System.IO.File]::ReadAllLines($src)) {
            $t = $ln.TrimStart([char[]]@([char]0x20, [char]0x09))
            if ($t.StartsWith('chk ' + $q, $O) -or $t.StartsWith('Chk ' + $q, $O)) {
                $r = $t.Substring(5); $j = $r.IndexOf(':', $O)
                if ($j -gt 0) { $id = $r.Substring(0, $j); if ([regex]::IsMatch($id, '^[A-Z][0-9]+[a-z]*$')) { [void]$s.Add($id) } }
                continue
            }
            if ([regex]::IsMatch($t, '^[A-Z]\|[A-Z][0-9]+[a-z]*\|[a-z-]+\|')) { [void]$s.Add(($t -split '\|')[1]) }
        }
        return @($s)
    }
    function CoverIdBad([string]$regFile = '', [string]$shSrc = '', [string]$psSrc = '') {
        if ($shSrc -eq '') { $shSrc = $RUN_SH }
        if ($psSrc -eq '') { $psSrc = $RUN_PS1 }
        $rows = if ($regFile -ne '') { @([System.IO.File]::ReadAllLines($regFile) | Where-Object { $_ -ne '' }) } else { @(DeclReg) }
        $S = OrdSet @(SrcCaseIds $shSrc); $P = OrdSet @(SrcCaseIds $psSrc)
        $c = 0
        foreach ($row in $rows) {
            $f = $row -split '\|', 6
            if ($f.Count -lt 6 -or $f[2] -cne 'cover') { continue }
            $k = 0; $bad = $false
            foreach ($id in ($f[5] -split ' +')) {
                if ($id -eq '' -or $id -eq '-') { continue }
                $k++
                if (-not $S.Contains($id) -or -not $P.Contains($id)) { $bad = $true }
            }
            if ($k -eq 0 -or $bad) { $c++ }
        }
        return [string]$c
    }
    # noid / empty / oneside: a registry copy (the real rows + one synthetic cover row -- oneside names F29). oneside-src: a ps1 source copy
    # without the F29 case line (no real row is relied on -- a real row going off does not leak into the control).
    function CoverFixture([string]$mode) {
        $enc = New-Object System.Text.UTF8Encoding($false)
        if ($mode -eq 'oneside-src') {
            $pfx = 'Chk "F29:'
            $out = New-Object System.Collections.Generic.List[string]
            foreach ($l in [System.IO.File]::ReadAllLines($RUN_PS1)) { if (-not $l.TrimStart([char[]]@([char]0x20, [char]0x09)).StartsWith($pfx, [System.StringComparison]::Ordinal)) { $out.Add($l) } }
            $fx = Join-Path $sbx 'cov-fx-ps1.txt'
            [System.IO.File]::WriteAllLines($fx, $out.ToArray(), $enc)
            return $fx
        }
        $extra = if ($mode -eq 'noid') { '-|-|cover|CONV|zz-cov:|Z999' } elseif ($mode -eq 'oneside') { '-|-|cover|CONV|zz-cov:|F29' } else { '-|-|cover|CONV|zz-cov:|' }
        $fx = Join-Path $sbx ('cov-fx-' + $mode + '.txt')
        [System.IO.File]::WriteAllLines($fx, [string[]](@(DeclReg) + $extra), $enc)
        return $fx
    }
# === Part A -- detection threshold =====================================

# IsTideRepo/Discover: tests\lib\discover.ps1 (single source)

# --- detection hint reference: count child tide repos; >=2 -> "hint N=<count>", else "none" ---
function DetectHint($parent) {
    $n = @(Discover $parent).Count
    if ($n -ge 2) { return "hint N=$n" } else { return 'none' }
}

function MkTideRepo($d) { GitInit $d; W (Join-Path $d 'docs\milestones\M1.md') '# M1' }

try {
    if (PartOn 'A') {
    Write-Host "# tide discover live test (PowerShell)"
    Write-Host "# sandbox: $sbx`n"

    # (A1) parent with 2 child tide repos -> hint N=2
    $P2 = Join-Path $sbx 'parent2'; New-Item -ItemType Directory -Force -Path $P2 | Out-Null
    MkTideRepo (Join-Path $P2 'svc-auth')
    MkTideRepo (Join-Path $P2 'svc-orders')

    # (A2) parent with 1 child tide repo -> none
    $P1 = Join-Path $sbx 'parent1'; New-Item -ItemType Directory -Force -Path $P1 | Out-Null
    MkTideRepo (Join-Path $P1 'only-svc')

    # (A3) parent with 0 child tide repos -> none (non-tide folder only)
    $P0 = Join-Path $sbx 'parent0'; New-Item -ItemType Directory -Force -Path (Join-Path $P0 'just-a-folder') | Out-Null
    W (Join-Path $P0 'just-a-folder\readme.txt') 'x'

    # (A4) single repo root whose children are src/ etc (non-tide) -> none (normal single-repo session)
    $SR = Join-Path $sbx 'single-repo'; GitInit $SR
    W (Join-Path $SR 'docs\milestones\M1.md') '# M1'
    W (Join-Path $SR 'src\index.ts') 'export const x = 1;'
    # the single repo IS a tide repo, but its immediate children (src/docs) are not git+tide repos.

    # (A5) parent with 2 child tide repos + a hidden tide child (.hidden-svc) -> hint N=2 (hidden NOT counted)
    $PH = Join-Path $sbx 'parenthidden'; New-Item -ItemType Directory -Force -Path $PH | Out-Null
    MkTideRepo (Join-Path $PH 'svc-a')
    MkTideRepo (Join-Path $PH 'svc-b')
    MkTideRepo (Join-Path $PH '.hidden-svc')    # hidden (dot) -> excluded from discovery

    Chk "A1: 2 child tide repos -> hint N=2"            (DetectHint $P2) 'hint N=2'
    Chk "A2: 1 child tide repo -> none"                (DetectHint $P1) 'none'
    Chk "A3: 0 child tide repos -> none"               (DetectHint $P0) 'none'
    Chk "A4: single repo root (children src etc, non-tide) -> none" (DetectHint $SR) 'none'
    Chk "A5: 2 children + hidden tide child -> hint N=2 (hidden not counted)" (DetectHint $PH) 'hint N=2'
    Chk "A6: hidden child (.hidden-svc) not discovered" ([bool]((Discover $PH) -match 'hidden')).ToString() 'False'
    Chk "A7: discover = svc-a,svc-b (hidden excluded)" ((Discover $PH) -join ',') 'svc-a,svc-b'
    }

    # === Part B -- single-source freeze: canonical catalog + drift guard ====
    # (M22) the command catalog is single-sourced in docs/commands.md; the site page is a snippet shell.
    # The guard checks (B1) count-declaration consistency, (B2) the site catalog page is a shell (not a
    # re-duplication), (B3) catalog completeness (each command name present). Extends M20-review #6.

    # actual command skill count = number of skills/*/SKILL.md files
    #
    # (M38-T04) The dot filter is the MEANING, not an implementation detail: a directory whose name
    # starts with '.' is NOT a command skill. `run.sh` gets that for free -- its POSIX glob
    # `skills/*/SKILL.md` never matches a leading-dot component -- while `Get-ChildItem -Directory`
    # DOES return `.spare`, so without this filter the two shells scan different sets. Measured
    # divergence before the fix, with a single `skills/.spare/SKILL.md` present: sh 85/0 exit 0 vs
    # ps1 79/6 exit 1. Part G of this same runner already carried the dot filter, so the two parts
    # of ONE runner disagreed on the same question. Ordinal per M38-T03 (culture comparison skips
    # ignorable characters, which would make ps1 scan LESS than the glob).
    $N = @(Get-ChildItem (Join-Path $ROOT 'skills') -Directory -ErrorAction SilentlyContinue |
        Where-Object { -not $_.Name.StartsWith('.', [System.StringComparison]::Ordinal) } |
        Where-Object { Test-Path (Join-Path $_.FullName 'SKILL.md') }).Count
    if (PartOn 'B') {
    Chk "B4: actual command skill count measured (>0)" $(if ($N -gt 0) { 'ok' } else { 'no' }) 'ok'
    }

    $README    = Join-Path $ROOT 'README.md'
    $CONV      = Join-Path $ROOT 'docs\conventions.md'
    $CONV_TRK  = Join-Path $ROOT 'docs\conventions-tracker.md'   # (M97) conventions FRAGMENT -- tracker contract; registry file column CONV_TRK
    # --- plan input root (M116) ---------------------------------------------
    # Every read of this repo's plans (milestones, epics) goes through `$PLAN_DIR` (holding `milestones/` and `epics/`) -- the rules
    # are the fragment's "harness plan input" clause and the code is tests/lib/plan-input.ps1. With a local setting it is `$ROOT/docs`
    # itself (verdicts byte-identical); with a snapshot it is a temp tree of the tracker's rendered docs merged with the local history.
    # On a failed fetch it is an empty directory and `X61` goes red whatever part was selected (M122). The switch env var names are the VALUES of the first and second
    # tokens of `plan-input-switches:` -- the runner does not spell them. Same as the sh twin.
    . (Join-Path $ROOT 'tests\lib\plan-input.ps1')
    $piSwVals = @(PiPairValues (PiDecl $CONV_TRK 'plan-input-switches:'))
    $piRec = ''; $piForce = ''
    if ($piSwVals.Count -ge 1 -and $piSwVals[0] -match '^[A-Za-z_][A-Za-z0-9_]*$') { $v = [Environment]::GetEnvironmentVariable($piSwVals[0]); if ($null -ne $v) { $piRec = $v } }
    if ($piSwVals.Count -ge 2 -and $piSwVals[1] -match '^[A-Za-z_][A-Za-z0-9_]*$') { $v = [Environment]::GetEnvironmentVariable($piSwVals[1]); if ($null -ne $v) { $piForce = $v } }
    $piRes = PiResolve $ROOT (Join-Path $sbx 'plan-input') (Join-Path $ROOT 'docs') $piRec $piForce
    $PLAN_DIR = $piRes.Dir; $PLAN_SRC = $piRes.Src; $PLAN_ERR = $piRes.Err
    $piHead = $PLAN_SRC; if ($piHead -eq '') { $piHead = '-' }
    if ($PLAN_ERR -ne '') { $piHead += ' FAILED (' + $PLAN_ERR + ')' }
    Write-Host ('# plan input: ' + $piHead)
    $CANON_CMD = Join-Path $ROOT 'docs\commands.md'        # new canonical command catalog (single source)
    if (PartOn 'B') {
    $SITE_CMD  = Join-Path $ROOT 'site\docs\commands.md'   # site shell (snippet include)
    }
    $SITE_GS   = Join-Path $ROOT 'site\docs\getting-started.md'
    $ORCH      = Join-Path $ROOT 'docs\orchestration.md'      # included into the site body; carries a count declaration

    # PS 5.1 Get-Content mis-decodes UTF-8-without-BOM; read with explicit UTF-8 so the Korean counter
    # token (U+C885) and other multibyte content match byte-correctly.
    function ReadUtf8($file) {
        if (-not (Test-Path $file)) { return $null }
        return [System.IO.File]::ReadAllText($file, [System.Text.Encoding]::UTF8)
    }

    # (B1) count-declaration consistency -- "N<jong>" sites match the actual skill count; divergence -> FAIL.
    #      site/docs/commands.md is now a shell (no count) -> replaced by canonical docs/commands.md.
    function DeclaredHasCount($file, $count) {
        $raw = ReadUtf8 $file
        if ($null -eq $raw) { return 'no' }
        if ($raw.Contains("$count$JONG")) { return 'yes' } else { return 'no' }
    }
    if (PartOn 'B') {
    Chk "B1: docs/commands.md declares N$JONG (canonical)" (DeclaredHasCount $CANON_CMD $N) 'yes'
    Chk "B5: README.md declares N$JONG"                    (DeclaredHasCount $README $N)    'yes'
    Chk "B6: docs/conventions.md declares N$JONG"          (DeclaredHasCount $CONV $N)      'yes'
    Chk "B7: site/docs/getting-started.md declares N$JONG" (DeclaredHasCount $SITE_GS $N)   'yes'
    Chk "B8: docs/orchestration.md declares N$JONG"        (DeclaredHasCount $ORCH $N)      'yes'
    }

    # (B2) the site catalog page is a snippet shell -- has the include AND re-declares neither the count
    #      nor the catalog table. Re-duplication (catalog regression) -> FAIL, enforcing single-sourcing.
    function IsSnippetShell($file, $count) {
        $raw = ReadUtf8 $file
        if ($null -eq $raw) { return 'no' }
        if (-not $raw.Contains('8<-- "docs/commands.md:body"')) { return 'no' }   # include present
        if ($raw.Contains("$count$JONG")) { return 'no' }                          # count re-declared
        if ($raw.Contains('|---|---|---|---|')) { return 'no' }                     # catalog table re-declared
        return 'yes'
    }
    if (PartOn 'B') {
    Chk "B2: site/docs/commands.md is a snippet shell (not re-duplicated)" (IsSnippetShell $SITE_CMD $N) 'yes'
    }

    # (B3) catalog completeness -- each command name appears as /tide:<name> in the canonical catalog.
    #      Catches name-level drift (missing/renamed command) that the count-only guard could not.
    #      Require a boundary after the name (not a letter/hyphen) so /tide:fleet is NOT satisfied by
    #      /tide:fleet-cycle alone (fleet != fleet-cycle) -- the assertion targets intent, not substring.
    function HasCommand($file, $name) {
        $raw = ReadUtf8 $file
        if ($null -eq $raw) { return 'no' }
        $pat = '/tide:' + $name + '([^a-z-]|$)'
        if ($raw -match $pat) { return 'yes' } else { return 'no' }
    }
    if (PartOn 'B') {
    $allNamesOk = 'yes'
    # same dot filter as the count above (M38-T04) -- one meaning, both places.
    foreach ($d in (Get-ChildItem (Join-Path $ROOT 'skills') -Directory -ErrorAction SilentlyContinue |
                    Where-Object { -not $_.Name.StartsWith('.', [System.StringComparison]::Ordinal) })) {
        if (Test-Path (Join-Path $d.FullName 'SKILL.md')) {
            if ((HasCommand $CANON_CMD $d.Name) -ne 'yes') { $allNamesOk = 'no' }
        }
    }
    Chk "B3: all command names appear in docs/commands.md catalog" $allNamesOk 'yes'

    # name negative control: a bogus command (/tide:bogus) must NOT appear (name check discriminates).
    Chk "B14: name control -- /tide:bogus not in catalog" (HasCommand $CANON_CMD 'bogus') 'no'

    # count negative control: a different count (N+1) must NOT appear in any count-declaration file.
    $WRONG = $N + 1
    Chk "B9: drift control -- docs/commands.md has no $WRONG$JONG"     (DeclaredHasCount $CANON_CMD $WRONG) 'no'
    Chk "B10: drift control -- README has no $WRONG$JONG"               (DeclaredHasCount $README $WRONG)    'no'
    Chk "B11: drift control -- conventions has no $WRONG$JONG"          (DeclaredHasCount $CONV $WRONG)      'no'
    Chk "B12: drift control -- site/getting-started has no $WRONG$JONG" (DeclaredHasCount $SITE_GS $WRONG)   'no'
    Chk "B13: drift control -- orchestration has no $WRONG$JONG"        (DeclaredHasCount $ORCH $WRONG)      'no'
    }

    # === Part C -- declaration-consistency drift guard ======================
    # (M30) Part B enforces drift across documents declaring the same fact (command count); these two are
    # exactly the same class -- several files declare one fact and fixing only one lets them diverge.
    # (C1) the debug item status set (four values) appears in conventions + debug SKILL + debug template;
    # (C2) the change-summary baseline appears in the milestone/impl/debug templates.
    # Single source: docs/conventions.md "debug session" (item status) + "change-summary baseline". The
    # guard binds the DECLARATION's presence (not prose quality), pinning divergence as a regression.

    $DBG_SKILL = Join-Path $ROOT 'skills\debug\SKILL.md'
    $DBG_TPL   = Join-Path $ROOT 'skills\debug\template.md'
    $MS_TPL    = Join-Path $ROOT 'skills\milestone\template.md'
    $IMPL_TPL  = Join-Path $ROOT 'skills\impl\template.md'

    function HasToken($file, $token) {
        $raw = ReadUtf8 $file
        if ($null -eq $raw) { return 'no' }
        if ($raw.Contains($token)) { return 'yes' } else { return 'no' }
    }
    function InAllThree($token, $f1, $f2, $f3) {
        foreach ($f in @($f1, $f2, $f3)) { if ((HasToken $f $token) -ne 'yes') { return 'no' } }
        return 'yes'
    }

    # (C1) status-set consistency -- all four values in all three files; fixing only one -> FAIL.
    if (PartOn 'C') {
    # (M94 rf-121) The loop over the four values used to emit the same ID C1 four times. Each value now has its own numbered line (C35-C37 -- renames).
    Chk "C1: status '$ST_FIXED' in all three files" (InAllThree $ST_FIXED $CONV $DBG_SKILL $DBG_TPL) 'yes'
    Chk "C35: status '$ST_OPEN' in all three files" (InAllThree $ST_OPEN $CONV $DBG_SKILL $DBG_TPL) 'yes'
    Chk "C36: status '$ST_CAUSE' in all three files" (InAllThree $ST_CAUSE $CONV $DBG_SKILL $DBG_TPL) 'yes'
    Chk "C37: status '$ST_CONFIRM' in all three files" (InAllThree $ST_CONFIRM $CONV $DBG_SKILL $DBG_TPL) 'yes'

    # status negative control: a non-existent status ($ST_BOGUS) must appear in NONE of the three files,
    # proving the guard discriminates -- same intent as B1's N+1<jong> absence control.
    Chk "C7: status control -- conventions has no '$ST_BOGUS'"    (HasToken $CONV $ST_BOGUS)      'no'
    Chk "C8: status control -- debug SKILL has no '$ST_BOGUS'"    (HasToken $DBG_SKILL $ST_BOGUS) 'no'
    Chk "C9: status control -- debug template has no '$ST_BOGUS'" (HasToken $DBG_TPL $ST_BOGUS)   'no'

    # (C2) baseline-declaration consistency -- the three templates sharing the add/modify/delete table all
    #      state the baseline. Fixing one template alone splits the table's meaning per file (the drift).
    Chk "C2: skills/milestone/template.md declares '$BASELINE'" (HasToken $MS_TPL $BASELINE)   'yes'
    Chk "C10: skills/impl/template.md declares '$BASELINE'"      (HasToken $IMPL_TPL $BASELINE) 'yes'
    Chk "C11: skills/debug/template.md declares '$BASELINE'"     (HasToken $DBG_TPL $BASELINE)  'yes'

    # (C3) phase-writing command ROSTER (M37) -- conventions declares its own "state file" section the
    # SOLE place enumerating this roster, with the published page site/docs/concepts.md as the ONLY
    # exception. This part enforces that declaration. Background: M36 got this fact wrong THREE times on
    # the same axis because the roster was replicated in five files and each round fixed only some.
    # The conventions declaration covers BOTH lists (the seven that write phase -- M109 added convert -- and the six that do not),
    # so the enforcement covers both as well -- declaration width == enforcement width (M37 review
    # blocker #1).
    #   - WRITER roster line = one line holding all the roster's command names AND the word 'phase'
    #     (command-catalog rows are not phase context, so they do not match).
    #   - NON-WRITER roster = prose spread over SEVERAL lines in both files, so it is extracted as the
    #     SHORTEST run of consecutive lines (window, max 4) holding all six names.
    # The canonical NAMES ARE written in this runner as needles (writer names below, non-writer names in
    # $NONWRITER_NEEDLES). The drift surface did not disappear -- it MOVED here (renaming a command means
    # fixing both runner copies too). What the runner does not do is DECLARE the roster: it only probes,
    # and if a name drifts the extraction drops to 0 and the count cases fail loudly (no vacuous pass).
    # Checks: counts, set equality across the two files, the set of enumerating files, writer/non-writer
    # disjointness, and negative controls.
    $CONCEPTS = Join-Path $ROOT 'site\docs\concepts.md'
    $ROSTER_NEEDLES = @('phase','milestone','impl','review','release','debug','cycle')
    $NONWRITER_NEEDLES = @('`status`','`fleet`','`retro`','`fleet-verify`','`kickoff`','`fleet-cycle`')
    }

    function RosterLine($file) {
        $raw = ReadUtf8 $file
        if ($null -eq $raw) { return '' }
        foreach ($ln in ($raw -split "`r?`n")) {
            $ok = $true
            foreach ($n in $ROSTER_NEEDLES) { if (-not $ln.Contains($n)) { $ok = $false; break } }
            if ($ok) { return $ln }
        }
        return ''
    }
    # Ordinal sort + dedupe. Sort-Object -CaseSensitive is CULTURE-aware, not ordinal: it orders
    # 'docs/...' before 'README.md' (letter first, case second) while run.sh's `LC_ALL=C sort` is
    # byte-ordinal and puts 'README.md' first. The two copies must mean the same thing, so this helper
    # pins the ps1 side to ordinal -- the same fix M40 applied when a missing LC_ALL=C split the two
    # shells on BSD. It was latent until C-4 compared a list mixing upper- and lower-case initials.
    function OrdinalSortUnique($items) {
        $set = New-Object 'System.Collections.Generic.SortedSet[string]' ([System.StringComparer]::Ordinal)
        foreach ($it in $items) { [void]$set.Add([string]$it) }
        return @($set)
    }
    # (M42-T03) Same ordinal pin, DUPLICATES PRESERVED -- the sibling of the above for the seats whose
    # .sh twin is `LC_ALL=C sort` WITHOUT `-u` (Part H's env-axes / exempt-jobs / ci-job-names). Folding
    # those through OrdinalSortUnique instead would silently swallow a duplicated declaration that the
    # shell twin still reports, i.e. it would make the two shells disagree -- the exact failure this
    # audit exists to remove. Same List+Ordinal idiom ConvFiles already uses below.
    function OrdinalSort($items) {
        $lst = New-Object 'System.Collections.Generic.List[string]'
        foreach ($it in $items) { [void]$lst.Add([string]$it) }
        $lst.Sort([System.StringComparer]::Ordinal)
        return @($lst.ToArray())
    }
    function RosterSet($file) {
        $ln = RosterLine $file
        if ($ln -eq '') { return '' }
        $names = @()
        foreach ($m in [regex]::Matches($ln, '`([a-z][a-z-]*)`')) { $names += $m.Groups[1].Value }
        if ($names.Count -eq 0) { return '' }
        return ((OrdinalSortUnique $names) -join ' ')
    }
    function RosterCount($file) {
        $s = RosterSet $file
        if ($s -eq '') { return 0 }
        return ($s -split ' ').Count
    }
    # M42-T03: membership is pinned to ORDINAL. `-like` is culture-aware AND case-insensitive, while
    # the .sh twin is `case " $(roster_set) " in *" $2 "*)` -- byte-exact. String.Contains(string) is
    # ordinal by definition, so it says exactly what the shell twin says. Same change in
    # NonWriterHas / StableHas / RostersDisjoint below (all four are the same idiom).
    function RosterHas($file, $name) {
        if ((' ' + (RosterSet $file) + ' ').Contains(' ' + $name + ' ')) { return 'yes' } else { return 'no' }
    }
    # C-3's own scan set (living docs + skills + hooks) -- BOTH rosters sweep the SAME range. The name is
    # deliberately NOT 'LivingDocs': Part G defines its own LivingDocs with a DIFFERENT range
    # (tests/*/README.md in, hooks out), and two same-named functions would make C-3's range depend on
    # which definition ran last (M37 review recommendation #2). The range means RECURSIVE PLUS
    # DOT-EXCLUDED PLUS CASE-SENSITIVE '.md' -- the axes measured to agree in both shells are: dot names,
    # dot directories (nested included), a dot component ABOVE the repo root, the Hidden attribute, and
    # extension case. Each is listed in tests/discover/README.md's range table; nothing here claims axes
    # beyond those. Per branch:
    #   - docs and site\docs (flat): -Force plus a NAME check mirrors the POSIX glob in run.sh -- a glob
    #     does not match '.foo.md' but Get-ChildItem does, and a glob DOES match Hidden-attribute files
    #     but Get-ChildItem without -Force does not. The ordinal EndsWith('.md') is there because
    #     -Filter is CASE-INSENSITIVE on Windows while the glob and find are not: without it 'X.MD'
    #     would be scanned here and skipped by run.sh.
    #   - skills (recursive): mirrors run.sh's `find ... -name '.*' -prune`. The check runs on the path
    #     RELATIVE TO $ROOT, one segment at a time. Testing $_.FullName instead was the M37 review
    #     blocker: a dot directory ANYWHERE ABOVE the repo (~/.config, .worktrees, CI caches) dropped
    #     the whole skills subtree from the scan and this runner went silently green while run.sh failed.
    # docs/milestones and docs/reports are point-in-time records and are not in the range.
    function RosterScanFiles {
        $cands = @((Join-Path $ROOT 'README.md'))
        foreach ($d in @('docs', 'site\docs')) {
            $dir = Join-Path $ROOT $d
            if (Test-Path -LiteralPath $dir) {
                $cands += (Get-ChildItem -LiteralPath $dir -Filter '*.md' -File -Force -ErrorAction SilentlyContinue |
                            Where-Object { -not $_.Name.StartsWith('.', [System.StringComparison]::Ordinal) -and $_.Name.EndsWith('.md', [System.StringComparison]::Ordinal) } |
                            ForEach-Object { $_.FullName })
            }
        }
        $sk = Join-Path $ROOT 'skills'
        if (Test-Path -LiteralPath $sk) {
            $cands += (Get-ChildItem -LiteralPath $sk -Recurse -Filter '*.md' -File -Force -ErrorAction SilentlyContinue |
                        Where-Object {
                            $rel = $_.FullName.Substring($ROOT.Length + 1)
                            $_.Name.EndsWith('.md', [System.StringComparison]::Ordinal) -and
                                @($rel -split '[\\/]' | Where-Object { $_.StartsWith('.', [System.StringComparison]::Ordinal) }).Count -eq 0
                        } | ForEach-Object { $_.FullName })
        }
        # Nested two-arg Join-Path, NOT the three-arg form: -AdditionalChildPath is PowerShell 6+, and
        # this file's declared runtime is Windows PowerShell 5.1, where a third argument is a binding
        # error. That was the M37 rework 3 blocker -- it aborted the run and still exited 0.
        $hooks = Join-Path $ROOT 'hooks'
        $cands += (Join-Path $hooks 'tide-guard.sh')
        $cands += (Join-Path $hooks 'tide-guard.ps1')
        $out = @()
        foreach ($f in $cands) { if (Test-Path -LiteralPath $f) { $out += $f } }
        return $out
    }
    # A path OUTSIDE the repo root is returned as-is. The .sh twin already guards this
    # (the awk index/substr pair below its ROOT var); this copy did not, so Substring threw whenever a diagnostic
    # named a file under the sandbox -- invisible locally because the live root is SHORTER than the
    # sandbox path (garbage out, no throw) and fatal in a tree copy whose root is longer.
    function RelPath($f) {
        if (-not $f.StartsWith($ROOT, [System.StringComparison]::Ordinal)) { return $f.Replace([string][char]92, '/') }
        return (($f.Substring($ROOT.Length + 1)).Replace([string][char]92, '/'))
    }
    function RosterFiles {
        $hits = @()
        foreach ($f in (RosterScanFiles)) {
            if ((RosterLine $f) -ne '') { $hits += (RelPath $f) }
        }
        if ($hits.Count -eq 0) { return '' }
        return ((OrdinalSortUnique $hits) -join ' ')
    }

    # Non-writer roster -- shortest window (max 4 consecutive lines) holding all six names. Measured
    # spans: conventions 2 lines, published page 3. Beyond the bound the window is NOT found and the
    # count case fails loudly -- the bound is the enforced boundary, identical in both runners.
    # The bound variable is NOT named $W: PowerShell variable names are CASE-INSENSITIVE, so $W and the
    # loop's $w would be ONE variable, the condition would always hold and the window would grow to the
    # whole file (M37 review blocker #1 -- run.sh's awk is case-sensitive, so the two shells split).
    # Unrelated backtick tokens on the window's lines (e.g. `.gitignore`) are dropped by the extraction
    # regex below, not by the window being minimal.
    function NonWriterWindow($file) {
        $raw = ReadUtf8 $file
        if ($null -eq $raw) { return '' }
        foreach ($n in $NONWRITER_NEEDLES) { if (-not $raw.Contains($n)) { return '' } }
        $L = @($raw -split "`r?`n")
        $WMAX = 4
        for ($w = 1; $w -le $WMAX; $w++) {
            for ($i = 0; ($i + $w) -le $L.Count; $i++) {
                $s = ($L[$i..($i + $w - 1)] -join "`n")
                $ok = $true
                foreach ($n in $NONWRITER_NEEDLES) { if (-not $s.Contains($n)) { $ok = $false; break } }
                if ($ok) { return $s }
            }
        }
        return ''
    }
    function NonWriterSet($file) {
        $win = NonWriterWindow $file
        if ($win -eq '') { return '' }
        $names = @()
        foreach ($m in [regex]::Matches($win, '`([a-z][a-z-]*)`')) { $names += $m.Groups[1].Value }
        if ($names.Count -eq 0) { return '' }
        return ((OrdinalSortUnique $names) -join ' ')
    }
    function NonWriterCount($file) {
        $s = NonWriterSet $file
        if ($s -eq '') { return 0 }
        return ($s -split ' ').Count
    }
    function NonWriterHas($file, $name) {
        if ((' ' + (NonWriterSet $file) + ' ').Contains(' ' + $name + ' ')) { return 'yes' } else { return 'no' }
    }
    function NonWriterFiles {
        $hits = @()
        foreach ($f in (RosterScanFiles)) {
            if ((NonWriterWindow $f) -ne '') { $hits += (RelPath $f) }
        }
        if ($hits.Count -eq 0) { return '' }
        return ((OrdinalSortUnique $hits) -join ' ')
    }
    # Set equality -- BOTH empty must be 'no'. '' -eq '' is true, so the day extraction breaks entirely
    # this assertion would pass vacuously (M37 review minor #4).
    # (M42-T03) the equality itself is ORDINAL -- culture `-eq` would call two sets equal that the .sh
    # twin's `[ "$1" = "$2" ]` calls different. The `-ne ''` emptiness guard is left as-is: only a
    # string made purely of culture-ignorable characters can equal '', and these sets are built from
    # `[a-z][a-z-]*` tokens joined by spaces, so that class is unreachable here.
    function SetsEqual($a, $b) {
        if ($a -ne '' -and [string]::Equals($a, $b, [System.StringComparison]::Ordinal)) { return 'yes' } else { return 'no' }
    }
    # Writer and non-writer rosters must be DISJOINT -- if either extractor grabs the wrong side, the
    # count and set-equality cases still pass but this one catches it.
    function RostersDisjoint($file) {
        $a = RosterSet $file
        $b = NonWriterSet $file
        if ($a -eq '' -or $b -eq '') { return 'no' }
        foreach ($n in ($b -split ' ')) {
            if ((' ' + $a + ' ').Contains(' ' + $n + ' ')) { return 'no' }
        }
        return 'yes'
    }

    # (M88) Roster-size EXPECTATIONS are read from the number the conventions sentence carries -- a hand
    # constant 6 / 11 in the runner makes a normal roster edit fix the conventions AND the runner to go green
    # (rf-97 class). The number is the first "<prefix><digits><Uni 0xC885>" in the conventions body. Prefixes are
    # three: writer roster "**phase <Uni 0xAE30,0xB85D> <Uni 0xCEE4,0xB9E8,0xB4DC> " / non-writer "**<Uni 0xB098,0xBA38,0xC9C0> " /
    # stable "**<Uni 0xCEE4,0xB9E8,0xB4DC> ". Unreadable -> empty, and the positive control below goes red (an empty
    # expectation equal to an empty measure must not pass -- vacuous-pass).
    $DN_KIND     = Uni 0xC885
    $DN_CMD      = Uni 0xCEE4,0xB9E8,0xB4DC
    $DN_WRITER    = '**phase ' + (Uni 0xAE30,0xB85D) + ' ' + $DN_CMD + ' '
    $DN_NONWRITER = '**' + (Uni 0xB098,0xBA38,0xC9C0) + ' '
    $DN_STABLE    = '**' + $DN_CMD + ' '
    function DeclN($file, $prefix) {
        $raw = ReadUtf8 $file
        if ($null -eq $raw) { return '' }
        # Only the FIRST LINE whose HEAD (leading blanks and a "- " list mark stripped) starts with the prefix is read -- no digits
        # there means empty, never a slide to a later restatement. (M89 rf-115) The same prefix in mid-line is not a source: the
        # prefixes are plain words, so a first-occurrence read took an unrelated "<prefix><digits><kind>" in an earlier section.
        # Restatements of the same number are asked by DeclNRepeatBad.
        $ws = [char[]]@([char]0x20, [char]0x09)
        foreach ($ln in ($raw -split "`r?`n")) {
            $t = $ln.TrimStart($ws)
            if ($t.StartsWith('- ', [System.StringComparison]::Ordinal)) { $t = $t.Substring(2) }
            if ($t.StartsWith($prefix, [System.StringComparison]::Ordinal)) {
                $r = $t.Substring($prefix.Length)
                $m = [regex]::Match($r, '^[0-9]+')
                if ($m.Success -and $r.Substring($m.Length).StartsWith($DN_KIND, [System.StringComparison]::Ordinal)) { return $m.Value }
                return ''
            }
        }
        return ''
    }
    # -> in the conventions set under <root> (default the repo), the number of "<prefix><digits><kind>" occurrences (line head
    # or not) whose digits differ from <value>.
    function DeclNRepeatBad($prefix, $value, $dnRoot = '') {
        if ($dnRoot -eq '') { $dnRoot = $ROOT }
        $c = 0
        foreach ($f in @(Get-ChildItem -LiteralPath (Join-Path $dnRoot 'docs') -Filter 'conventions*.md' -File)) {
            $raw = ReadUtf8 $f.FullName
            if ($null -eq $raw) { continue }
            $from = 0
            while (($i = $raw.IndexOf($prefix, $from, [System.StringComparison]::Ordinal)) -ge 0) {
                $r = $raw.Substring($i + $prefix.Length)
                $m = [regex]::Match($r, '^[0-9]+')
                if ($m.Success -and $r.Substring($m.Length).StartsWith($DN_KIND, [System.StringComparison]::Ordinal) -and $m.Value -cne [string]$value) { $c++ }
                $from = $i + $prefix.Length
            }
        }
        return [string]$c
    }
    # base: a copy of the conventions set / bump: the SECOND occurrence of the writer-count sentence gets +1 (the first line-head one stays).
    function DeclNRepeatRoot($mode) {
        $r = Join-Path $sbx ('dnrep-' + $mode)
        $d = Join-Path $r 'docs'
        [void](New-Item -ItemType Directory -Force -Path $d)
        foreach ($f in @(Get-ChildItem -LiteralPath (Join-Path $ROOT 'docs') -Filter 'conventions*.md' -File)) { Copy-Item -LiteralPath $f.FullName -Destination (Join-Path $d $f.Name) -Force }
        if ($mode -eq 'bump') {
            $w = DeclN $CONV $DN_WRITER
            $p = $DN_WRITER + $w
            $raw = ReadUtf8 $CONV
            $i = $raw.IndexOf($p, [System.StringComparison]::Ordinal)
            if ($i -ge 0) { $i = $raw.IndexOf($p, $i + $p.Length, [System.StringComparison]::Ordinal) }
            if ($i -ge 0) { $raw = $raw.Substring(0, $i) + $DN_WRITER + ([int]$w + 1) + $raw.Substring($i + $p.Length) }
            [System.IO.File]::WriteAllText((Join-Path $d 'conventions.md'), $raw, (New-Object System.Text.UTF8Encoding($false)))
        }
        return $r
    }
    # (M89 rf-115) -> "found|bad": C3 / C4 case lines (sh and ps1 shape) whose actual-value slot is ONE roster-count helper call, and
    # of those the lines whose expected slot is NOT the helper's own derived variable. It looks at the place that USES the derived
    # value -- a control that only re-derives the value stayed green when a case line went back to a hand number (M88 review
    # recommendation 2). (M89 review rec 1) "bad" is "not that variable", not "a number literal": listing literal shapes missed the
    # quote forms outside the house style (a double-quoted "6" in ps1, a bare 6 in sh), and accepting any variable let another
    # derived variable with the same value today pass (writer and non-writer are both 6). The variable is pinned per helper:
    # roster -> NWRITER / non-writer -> NNONWRITER / stable -> NSTABLE.
    function CntCaseScan([string]$path) {
        $q = [string][char]0x22; $sq = [string][char]0x27
        $ws = [char[]]@([char]0x20, [char]0x09)
        $n = 0; $b = 0; $kinds = New-Object 'System.Collections.Generic.HashSet[string]'([System.StringComparer]::Ordinal)
        foreach ($ln in [System.IO.File]::ReadAllLines($path)) {
            $t = $ln.TrimStart($ws)
            $ok = $false
            # (M93) do not pick case lines by ID (C3 / C4) -- after M93 gave each shared-ID line its own number, the ID-picking version saw
            # one count case of six and stayed green (both runners found the same non-zero number, so C5 did not redden). Only the shape of
            # the measured cell picks a line.
            foreach ($h in @(('chk ' + $q), ('Chk ' + $q))) { if ($t.StartsWith($h, [System.StringComparison]::Ordinal)) { $ok = $true } }
            if (-not $ok) { continue }
            $r = $t.Substring(5); $j = $r.IndexOf($q, [System.StringComparison]::Ordinal); if ($j -lt 0) { continue }; $r = $r.Substring($j + 1)
            if ($t.StartsWith('c', [System.StringComparison]::Ordinal)) {
                $m = [regex]::Match($r, '^ +"\$\((roster|nonwriter|stable)_count "[^"]*"\)" +'); if (-not $m.Success) { continue }
                $v = @{ 'roster' = 'NWRITER'; 'nonwriter' = 'NNONWRITER'; 'stable' = 'NSTABLE' }[$m.Groups[1].Value]
                $bad = ($r.Substring($m.Length).TrimEnd($ws) -cne ($q + '$' + $v + $q))
            } else {
                $m = [regex]::Match($r, '^ +\((RosterCount|NonWriterCount|StableCount) \$[A-Za-z]+\) +'); if (-not $m.Success) { continue }
                $v = @{ 'RosterCount' = 'NWRITER'; 'NonWriterCount' = 'NNONWRITER'; 'StableCount' = 'NSTABLE' }[$m.Groups[1].Value]
                $bad = ($r.Substring($m.Length).TrimEnd($ws) -cne ('$' + $v))
            }
            $n++; if ($bad) { $b++ }; [void]$kinds.Add($v)
        }
        return ([string]$n + '|' + [string]$b + '|' + [string]$kinds.Count)
    }
    # sh-lit / sh-var / ps1-lit / ps1-var -> a synthetic runner holding one count case line (lit: a number literal / var: the derived variable).
    function CntCaseFixture([string]$mode) {
        $f = Join-Path $sbx ('runner-cnt-' + $mode + '.txt')
        $q = [string][char]0x22; $sq = [string][char]0x27; $d = [string][char]0x24
        $ln = switch ($mode) {
            'sh-lit' { 'chk ' + $q + 'C3: zz' + $q + ' ' + $q + $d + '(roster_count ' + $q + $d + 'CONV' + $q + ')' + $q + ' ' + $q + '6' + $q }
            'sh-var' { 'chk ' + $q + 'C3: zz' + $q + ' ' + $q + $d + '(roster_count ' + $q + $d + 'CONV' + $q + ')' + $q + ' ' + $q + $d + 'NWRITER' + $q }
            'ps1-lit' { 'Chk ' + $q + 'C3: zz' + $q + ' (RosterCount ' + $d + 'CONV) ' + $sq + '6' + $sq }
            'ps1-var' { 'Chk ' + $q + 'C3: zz' + $q + ' (RosterCount ' + $d + 'CONV) ' + $d + 'NWRITER' }
        }
        [System.IO.File]::WriteAllLines($f, [string[]]@($ln), (New-Object System.Text.UTF8Encoding($false)))
        return $f
    }
    # grow: writer-count sentence +1 and one more name after `cycle` on that line / drop: the digits removed at
    # EVERY occurrence of the prefix (the same prefix appears once more in a later section).
    function DeclNFixture($mode) {
        $out = Join-Path $sbx "conv-dn-$mode.md"
        $w = DeclN $CONV $DN_WRITER
        $p = $DN_WRITER + $w
        $raw = ReadUtf8 $CONV
        if ($mode -eq 'grow') {
            $i = $raw.IndexOf($p, [System.StringComparison]::Ordinal)
            if ($i -ge 0) {
                $raw = $raw.Substring(0, $i) + $DN_WRITER + ([int]$w + 1) + $raw.Substring($i + $p.Length)
                $j = $raw.IndexOf('`cycle`', $i, [System.StringComparison]::Ordinal)
                if ($j -ge 0) { $raw = $raw.Substring(0, $j + 7) + (Uni 0x00B7) + '`zz-grow`' + $raw.Substring($j + 7) }
            }
        } elseif ($mode -eq 'stray') {
            # (M89) a non-writer prefix with another number in the middle of a new first line
            $raw = 'zz ' + $DN_NONWRITER + '3' + $DN_KIND + ' zz' + "`n" + $raw
        } else {
            $raw = $raw.Replace($p, $DN_WRITER)
        }
        [System.IO.File]::WriteAllText($out, $raw, (New-Object System.Text.UTF8Encoding($false)))
        return $out
    }
    $NWRITER    = DeclN $CONV $DN_WRITER
    $NNONWRITER = DeclN $CONV $DN_NONWRITER
    $NSTABLE    = DeclN $CONV $DN_STABLE

    if (PartOn 'C') {
    Chk "C3: roster-size declaration extraction positive control (writer / non-writer / stable numbers read from the conventions sentences)" `
        $(if ($NWRITER -ne '' -and $NNONWRITER -ne '' -and $NSTABLE -ne '') { 'ok' } else { 'no' }) 'ok'
    $dnGrow = DeclNFixture 'grow'
    $dnDrop = DeclNFixture 'drop'
    Chk "C12: control -- a copy with one more writer name and the number +1 counts equal to the declared number; a copy with the number removed extracts nothing" `
        ($(if ([string](RosterCount $dnGrow) -eq [string](DeclN $dnGrow $DN_WRITER)) { 'same' } else { 'diff' }) + '|' + (DeclN $dnDrop $DN_WRITER)) 'same|'
    # (C5 / C6, M89 rf-115) ask the place that USES the derived value and the source boundary directly -- the control above only
    # checked that the derivation is right.
    $ccs = CntCaseScan (Join-Path $ROOT 'tests/discover/run.sh'); $ccp = CntCaseScan (Join-Path $ROOT 'tests/discover/run.ps1')
    # (C5, M93) all three count helpers (writer / non-writer / stable) must be found in both runners -- reverting to the version that picked
    # case lines by ID finds, after M93 renumbered the shared IDs, only the stable helper's lines, and "same non-zero number" stayed green.
    # 3 is the number of helpers this function's regex knows.
    Chk "C5: count-case line extraction positive control -- both runners find the same non-zero number and all three count helpers" $(if ([int]($ccs.Split('|')[0]) -gt 0 -and $ccs.Split('|')[0] -ceq $ccp.Split('|')[0] -and $ccs.Split('|')[2] -ceq '3' -and $ccp.Split('|')[2] -ceq '3') { 'ok' } else { 'no' }) 'ok'
    Chk "C27: main check -- every count case in both runners expects its own helper's derived variable" ([string]([int]($ccs.Split('|')[1]) + [int]($ccp.Split('|')[1]))) '0'
    Chk "C28: control -- literal counts of synthetic runners (sh-shape literal / sh-shape variable / ps1-shape literal / ps1-shape variable)" ((@('sh-lit', 'sh-var', 'ps1-lit', 'ps1-var') | ForEach-Object { (CntCaseScan (CntCaseFixture $_)).Split('|')[1] }) -join '|') '1|0|1|0'
    Chk "C6: main check -- every restatement of the writer / non-writer / stable numbers under the same bold prefix equals the first line-head occurrence" ([string]([int](DeclNRepeatBad $DN_WRITER $NWRITER) + [int](DeclNRepeatBad $DN_NONWRITER $NNONWRITER) + [int](DeclNRepeatBad $DN_STABLE $NSTABLE))) '0'
    Chk "C29: control -- a copy with another number planted mid-line keeps the derived value; a copy bumping only the second writer-count occurrence adds one" `
        ($(if ([string](DeclN (DeclNFixture 'stray') $DN_NONWRITER) -ceq [string]$NNONWRITER) { 'same' } else { 'diff' }) + '|' + [string]([int](DeclNRepeatBad $DN_WRITER $NWRITER (DeclNRepeatRoot 'bump')) - [int](DeclNRepeatBad $DN_WRITER $NWRITER (DeclNRepeatRoot 'base')))) 'same|1'
    Chk "C13: conventions roster holds 6 names"    (RosterCount $CONV)     $NWRITER
    Chk "C14: published page roster holds 6 names" (RosterCount $CONCEPTS) $NWRITER
    Chk "C15: the two rosters are identical" (SetsEqual (RosterSet $CONV) (RosterSet $CONCEPTS)) 'yes'
    Chk "C16: only conventions + published page enumerate" (RosterFiles) 'docs/conventions.md site/docs/concepts.md'

    # The non-writer half is bitten at the same width -- the conventions declaration binds both lists.
    Chk "C17: conventions non-writer roster holds 6 names"    (NonWriterCount $CONV)     $NNONWRITER
    Chk "C18: published page non-writer roster holds 6 names" (NonWriterCount $CONCEPTS) $NNONWRITER
    Chk "C19: the two non-writer rosters are identical" (SetsEqual (NonWriterSet $CONV) (NonWriterSet $CONCEPTS)) 'yes'
    Chk "C20: only conventions + published page enumerate non-writers" (NonWriterFiles) 'docs/conventions.md site/docs/concepts.md'
    Chk "C21: conventions writer/non-writer rosters are disjoint"    (RostersDisjoint $CONV)     'yes'
    Chk "C22: published page writer/non-writer rosters are disjoint" (RostersDisjoint $CONCEPTS) 'yes'

    # Negative control -- a non-existent name is in neither roster (same intent as C1's bogus status).
    Chk "C23: roster control -- conventions has no 'phantom-cmd'"    (RosterHas $CONV 'phantom-cmd')     'no'
    Chk "C24: roster control -- published page has no 'phantom-cmd'" (RosterHas $CONCEPTS 'phantom-cmd') 'no'
    Chk "C25: non-writer control -- conventions has no 'phantom-cmd'"    (NonWriterHas $CONV 'phantom-cmd')     'no'
    Chk "C26: non-writer control -- published page has no 'phantom-cmd'" (NonWriterHas $CONCEPTS 'phantom-cmd') 'no'

    # (C4) 2.0 stable command ROSTER (M41) -- same class as C-3, so it lives in this part instead of a
    # new one. The conventions section "2.0 stability" fixes the roster's enumerators at TWO files
    # (conventions + README); every other living document points at that section instead of restating
    # the names. This case enforces that declaration.
    #   "13 commands" and "11 commands" are DIFFERENT FACTS -- the former is the actual count of
    #   skills/*/SKILL.md files (B1 counts and compares it), the latter is a FROZEN DECLARATION that no
    #   filesystem can count, so it is only enforceable by roster comparison. That is why this cannot be
    #   bolted onto B1 and needs its own extractor.
    #   Extraction unit = window (max 4 lines): the shortest run of consecutive lines holding all eleven
    #   names. Measured spans are conventions 3 lines / README 1 line; the cap is 4, same as C-3 -- go
    #   past it and the window is not found, so the count case fails loudly (that cap IS the enforcement
    #   boundary and run.sh uses the same value).
    #   Needles include the CLOSING backtick so that `/tide:fleet` cannot match inside
    #   `/tide:fleet-cycle` (same reason B3 demands boundaries).
    #   /tide:debug is NOT in the frozen set -- if it drifts into the window the count goes one above the
    #   declared number and this fails. Promotion is a major-version decision, and paying for it in the
    #   conventions (roster and number) + README at the same time is the intended cost (from M88 the
    #   expectation is read from the conventions sentence, so this runner does not change).
    $STABLE_NEEDLES = @('`/tide:kickoff`','`/tide:milestone`','`/tide:impl`','`/tide:review`',
                        '`/tide:cycle`','`/tide:release`','`/tide:retro`','`/tide:status`',
                        '`/tide:fleet`','`/tide:fleet-cycle`','`/tide:fleet-verify`')
    }
    function StableWindow($file) {
        $raw = ReadUtf8 $file
        if ($null -eq $raw) { return '' }
        foreach ($n in $STABLE_NEEDLES) { if (-not $raw.Contains($n)) { return '' } }
        $L = @($raw -split "`r?`n")
        $WMAX = 4
        for ($w = 1; $w -le $WMAX; $w++) {
            for ($i = 0; ($i + $w) -le $L.Count; $i++) {
                $s = ($L[$i..($i + $w - 1)] -join "`n")
                $ok = $true
                foreach ($n in $STABLE_NEEDLES) { if (-not $s.Contains($n)) { $ok = $false; break } }
                if ($ok) { return $s }
            }
        }
        return ''
    }
    function StableSet($file) {
        $win = StableWindow $file
        if ($win -eq '') { return '' }
        $names = @()
        foreach ($m in [regex]::Matches($win, '`/tide:([a-z][a-z-]*)`')) { $names += $m.Groups[1].Value }
        if ($names.Count -eq 0) { return '' }
        return ((OrdinalSortUnique $names) -join ' ')
    }
    function StableCount($file) {
        $s = StableSet $file
        if ($s -eq '') { return 0 }
        return ($s -split ' ').Count
    }
    function StableHas($file, $name) {
        if ((' ' + (StableSet $file) + ' ').Contains(' ' + $name + ' ')) { return 'yes' } else { return 'no' }
    }
    function StableFiles {
        $hits = @()
        foreach ($f in (RosterScanFiles)) {
            if ((StableWindow $f) -ne '') { $hits += (RelPath $f) }
        }
        if ($hits.Count -eq 0) { return '' }
        return ((OrdinalSortUnique $hits) -join ' ')
    }

    if (PartOn 'C') {
    Chk "C4: conventions stable roster holds 11 names" (StableCount $CONV)   $NSTABLE
    Chk "C30: README stable roster holds 11 names"      (StableCount $README) $NSTABLE
    Chk "C31: the two stable rosters are identical" (SetsEqual (StableSet $CONV) (StableSet $README)) 'yes'
    Chk "C32: only conventions + README enumerate the stable roster" (StableFiles) 'README.md docs/conventions.md'
    Chk "C33: stable control -- conventions has no 'phantom-stable'" (StableHas $CONV 'phantom-stable')   'no'
    Chk "C34: stable control -- README has no 'phantom-stable'"      (StableHas $README 'phantom-stable') 'no'
    }

    # === Part D -- cross-branch collaboration safety (M31) declaration consistency ==========
    # (M31) Same class as Part B/C -- bind the conventions single source and the skill that wires it.
    # The two checks (release coverage / milestone number pre-warning) are prompt discipline, so runtime
    # firing is not harness-enforceable, but the conventions<->skill DECLARATION consistency is. Enforced
    # via ASCII mechanism tokens (git read commands), keeping this source ASCII-only.
    # (D1) release coverage check: 'git diff --name-only' in BOTH conventions and release SKILL;
    # (D2) milestone number pre-warning: 'git log --all' in BOTH conventions and milestone SKILL.
    # (D3/M39) the coverage check's UNCOMMITTED half: 'git status --porcelain' in BOTH conventions and
    # release SKILL. Without it the check sees only the committed diff while release stages the working
    # tree into the tag -- what the check looks at and what actually ships would diverge (the origin of
    # M39). It is a separate token from D1 because D1 alone passes even if scope (2) is dropped whole.

    $REL_SKILL = Join-Path $ROOT 'skills\release\SKILL.md'
    $MS_SKILL  = Join-Path $ROOT 'skills\milestone\SKILL.md'
    $CONV_REL  = Join-Path $ROOT 'docs\conventions-release.md'   # conventions FRAGMENT (M35 split)
    if (PartOn 'D') {
    $COV_TOK  = 'git diff --name-only'
    $UNCOMMITTED_TOK = 'git status --porcelain'
    $WARN_TOK = 'git log --all'
    $PRCI_TOK = 'gh pr checks'

    Chk "D1: conventions declares coverage check ($COV_TOK)"      (HasToken $CONV $COV_TOK)      'yes'
    Chk "D8: release SKILL wires coverage check"                  (HasToken $REL_SKILL $COV_TOK) 'yes'
    Chk "D2: conventions declares number pre-warning ($WARN_TOK)" (HasToken $CONV $WARN_TOK)     'yes'
    Chk "D9: milestone SKILL wires number pre-warning"            (HasToken $MS_SKILL $WARN_TOK) 'yes'
    Chk "D3: conventions declares uncommitted scope ($UNCOMMITTED_TOK)" (HasToken $CONV $UNCOMMITTED_TOK)      'yes'
    Chk "D10: release SKILL wires uncommitted scope"                     (HasToken $REL_SKILL $UNCOMMITTED_TOK) 'yes'

    # (D4/M39 review rec.2) the user-facing CANONICAL CATALOG must declare the same scope. M39 fixed the
    # conventions and the skill but left the catalog on the old scope, so the published page (the site
    # includes this body) went stale -- the conventions<->skill binding (D1/D3) could not see it. Binding
    # the consumer doc closes that class (same intent as Part F's role-anchor consumer propagation).
    Chk "D4: canonical catalog declares uncommitted scope" (HasToken $CANON_CMD $UNCOMMITTED_TOK) 'yes'

    # (D5/M40 review rec.1) The `workflow-syntax` axis wiring (the `pr` finalize PR-CI lookup) is the
    # same conventions<->skill class as D1..D4, but M40 added the prose without the binding -- measured:
    # deleting the wiring from the release skill still scored 107/0 green. The conventions single source
    # here is a FRAGMENT (conventions-release.md), so only the bound file differs; the technique is D1's.
    Chk "D5: conventions fragment declares PR CI check ($PRCI_TOK)" (HasToken $CONV_REL $PRCI_TOK)  'yes'
    Chk "D11: release SKILL wires PR CI check"                       (HasToken $REL_SKILL $PRCI_TOK) 'yes'

    # (D6/D7/M46) The two MATCHING axes of the coverage check, bound conventions<->skill. D1 (scope 1)
    # and D3 (scope 2) anchor WHAT IS COLLECTED; these anchor HOW THE COLLECTED SET IS COMPARED --
    # fixing only one side makes the check narrower or wider than the conventions, and D1/D3 cannot see
    # that split because both only look at collection tokens.
    # (D6) brace expansion: without it a legitimately declared file shows up as uncovered (M46 measured:
    # all 7 uncovered entries in the v2.18.0 range were this form; 0 after expanding).
    # (D7) reverse declared-set check: files the impl report's change-file table declares but that were
    # not actually changed. The boundary (do NOT widen to report-wide prose) lives in the same section
    # (M46 measured 90% false positives for the prose axis).
    # Single source: conventions "release coverage check" section. Tokens are ASCII, matching this
    # runner's ASCII-only rule.
    $BRACE_TOK = 'brace-expansion'
    $DECL_TOK  = 'declared-change-set'

    Chk "D6: conventions declares brace expansion ($BRACE_TOK)" (HasToken $CONV $BRACE_TOK)      'yes'
    Chk "D12: release SKILL wires brace expansion"               (HasToken $REL_SKILL $BRACE_TOK) 'yes'
    Chk "D7: conventions declares reverse check ($DECL_TOK)"    (HasToken $CONV $DECL_TOK)       'yes'
    Chk "D13: release SKILL wires reverse check"                 (HasToken $REL_SKILL $DECL_TOK)  'yes'

    # cross control: each mechanism must be ABSENT from the opposite skill (token discriminates).
    Chk "D14: control -- milestone SKILL has no coverage token"  (HasToken $MS_SKILL $COV_TOK)  'no'
    Chk "D15: control -- milestone SKILL has no uncommitted-scope token" (HasToken $MS_SKILL $UNCOMMITTED_TOK) 'no'
    Chk "D16: control -- release SKILL has no number-warn token" (HasToken $REL_SKILL $WARN_TOK) 'no'
    Chk "D17: control -- milestone SKILL has no PR CI token"      (HasToken $MS_SKILL $PRCI_TOK) 'no'
    Chk "D18: control -- milestone SKILL has no brace-expansion token" (HasToken $MS_SKILL $BRACE_TOK) 'no'
    Chk "D19: control -- milestone SKILL has no declared-set token"    (HasToken $MS_SKILL $DECL_TOK)  'no'

    # negative control: a bogus mechanism token must NOT appear in conventions (guard discriminates).
    Chk "D20: control -- conventions has no bogus token" (HasToken $CONV 'git diff --bogus-only') 'no'
    }

    # === Part E -- review verification discipline (M32) declaration consistency =============
    # (M32) Same class as Part C/D -- bind the conventions single source to the skill AND template that
    # wire it. Whether the refutation pass is actually dispatched at runtime is prompt discipline and not
    # harness-enforceable, but the conventions <-> skill <-> template DECLARATION consistency is (same
    # split as Part C/D). The tokens are the ASCII spellings decided in conventions "review verification
    # discipline", so this ps1 copy anchors them directly -- no code-point assembly needed (ASCII-only).
    # (E1) refutation pass: 'refutation' in BOTH conventions and review SKILL;
    # (E2) verdict metrics: 'in-review' in conventions + review SKILL + review template;
    # (E3) rework round: 'rework' in conventions + review template + impl template.
    # (E6) precedent class (M36): 'vacuous-pass' in BOTH conventions and review SKILL;
    # (E7) precedent waiver (M36): 'precedent-waiver' in conventions + review SKILL + review template.

    $REV_SKILL  = Join-Path $ROOT 'skills\review\SKILL.md'
    $REV_TPL    = Join-Path $ROOT 'skills\review\template.md'
    $REFUT_TOK    = 'refutation'
    $MEAS_TOK     = 'in-review'
    $REWORK_TOK   = 'rework'
    $REVERIFY_TOK = 're-verify'
    $VACUOUS_TOK  = 'vacuous-pass'
    $WAIVER_TOK   = 'precedent-waiver'

    function InBoth($token, $f1, $f2) {
        foreach ($f in @($f1, $f2)) { if ((HasToken $f $token) -ne 'yes') { return 'no' } }
        return 'yes'
    }

    # (E1) the refutation mechanism is declared in BOTH the convention and the review skill.
    if (PartOn 'E') {
    Chk "E1: refutation ($REFUT_TOK) conventions <-> review SKILL" (InBoth $REFUT_TOK $CONV $REV_SKILL) 'yes'

    # (E2) the metrics token is declared in all three (the metrics line needs a slot in the template too).
    Chk "E2: verdict metrics ($MEAS_TOK) in all three files" (InAllThree $MEAS_TOK $CONV $REV_SKILL $REV_TPL) 'yes'

    # (E3) review metrics line and impl overview carry the same rework value -> three-way declaration bind.
    Chk "E3: rework round ($REWORK_TOK) in all three files" (InAllThree $REWORK_TOK $CONV $REV_TPL $IMPL_TPL) 'yes'
    }

    # (E4) metrics-line FORMAT consistency -- token presence anywhere in the file is not enough. During the
    # M32 implementation the three files actually diverged into two spellings of the same fixed line (with
    # and without the '(rework)' ASCII gloss) while E1-E3 all passed, and a human caught it. Bind the ASCII
    # SKELETON of the fixed line ('in-review' and '(rework)' on the SAME single line) to catch that drift --
    # no Korean body text is anchored, so this ps1 copy stays ASCII-only.
    function SameLine($file, $tokA, $tokB) {   # yes if some ONE line holds both tokens
        $raw = ReadUtf8 $file
        if ($null -eq $raw) { return 'no' }
        foreach ($line in ($raw -split "`r?`n")) {
            if ($line.Contains($tokA) -and $line.Contains($tokB)) { return 'yes' }
        }
        return 'no'
    }
    if (PartOn 'E') {
    # (M94 rf-121) The loop over the three files used to emit the same ID E4 three times. Each file now has its own numbered line (E25 / E26 -- renames).
    Chk "E4: metrics-line skeleton ($MEAS_TOK...($REWORK_TOK)) in conventions" (SameLine $CONV $MEAS_TOK "($REWORK_TOK)") 'yes'
    Chk "E25: metrics-line skeleton ($MEAS_TOK...($REWORK_TOK)) in review SKILL" (SameLine $REV_SKILL $MEAS_TOK "($REWORK_TOK)") 'yes'
    Chk "E26: metrics-line skeleton ($MEAS_TOK...($REWORK_TOK)) in review template" (SameLine $REV_TPL $MEAS_TOK "($REWORK_TOK)") 'yes'

    # (E5) re-verify rule declaration consistency -- 'in-review' alone cannot anchor this rule: that token
    # also lives in the metrics line (dual use), so DELETING the whole re-verify clause still passes E2
    # (proven on a scratch copy by the M32 review's refutation pass). Bind the dedicated ASCII gloss instead.
    Chk "E5: re-verify ($REVERIFY_TOK) in all three files" (InAllThree $REVERIFY_TOK $CONV $REV_SKILL $REV_TPL) 'yes'

    # (E6) blocking-grade precedent (M36) -- the precedent class name is declared in BOTH the convention
    # (the criterion) and the review skill (the procedure). Same two-way layer as E1's refutation: the
    # report template gets no slot for it, so no duplicate declaration is added needlessly.
    Chk "E6: precedent class ($VACUOUS_TOK) conventions <-> review SKILL" (InBoth $VACUOUS_TOK $CONV $REV_SKILL) 'yes'

    # (E7) precedent waiver (M36) -- the waiver only actually gets recorded if all three carry it:
    # conventions (the duty), review SKILL (the procedure), review template (the record slot). Deleting it
    # from the template ALONE must bite here (same three-way bind as E2/E5).
    Chk "E7: precedent waiver ($WAIVER_TOK) in all three files" (InAllThree $WAIVER_TOK $CONV $REV_SKILL $REV_TPL) 'yes'

    # (E8/E9 -- M44) The two rules M43 added to this section carried NO ASCII gloss, so this part had
    # nothing to bind and the three restatements that flatly CONTRADICTED the exit condition stayed green
    # (M43 review issue 1). M44-T01 measured that mechanism; the glosses now exist, so bind them. Layer
    # choice follows the existing rule: a rule that needs a RECORD SLOT in the report binds three files,
    # one that is only criterion+procedure binds two.
    $RESIDUAL_TOK = 'residual-risk-acceptance'
    $REACH_TOK = 'reachability-weighting'

    # (E8) the exit condition leaves an acceptance-rationale block in the review REPORT -> three-way bind
    # (same layer as E7: deleting it from the template ALONE must bite here).
    Chk "E8: exit condition ($RESIDUAL_TOK) in all three files" (InAllThree $RESIDUAL_TOK $CONV $REV_SKILL $REV_TPL) 'yes'

    # (E9) reachability weighting is grading RATIONALE -> criterion (conventions) + procedure (skill) only.
    # A template slot would add a duplicate declaration for nothing (same reasoning as E6).
    Chk "E9: reachability weighting ($REACH_TOK) conventions <-> review SKILL" (InBoth $REACH_TOK $CONV $REV_SKILL) 'yes'

    # (E10 / M46) consecutive-fallback metric. The value is a SLOT written into the review report's
    # metrics line, so it binds in three places like E8/E3 (conventions = definition, skill = procedure,
    # template = recording slot). Without an ASCII term the field could be deleted and stay green, so
    # this follows the binding rule M44 established. E4 already guards the metrics-line skeleton itself;
    # E10 guards the presence of the NEW FIELD.
    $STREAK_TOK = 'fallback-streak'
    Chk "E10: fallback streak ($STREAK_TOK) present in all three files" (InAllThree $STREAK_TOK $CONV $REV_SKILL $REV_TPL) 'yes'
    Chk "E12: metrics-line skeleton carries streak field (conventions)" (SameLine $CONV $MEAS_TOK "($STREAK_TOK)") 'yes'
    Chk "E13: metrics-line skeleton carries streak field (template)"    (SameLine $REV_TPL $MEAS_TOK "($STREAK_TOK)") 'yes'

    # (E11 / M58) precedent-waiver metric. E7 already binds `precedent-waiver` across the three
    # files, but that guards the `next steps` RECORDING slot -- it never asks whether the token
    # reached the METRICS LINE. E7 stayed green while four cycles of waivers (six of them) went
    # uncounted (measured by the 2026-08-31 retro). Two things are bitten here: (1) the waiver
    # COUNT field sits inside the metrics line (a different layer than E7) and (2) the streak
    # field's ASCII term binds across all three files (same shape as E10).
    $WAIVER_STREAK_TOK = 'waiver-streak'
    Chk "E11: waiver streak ($WAIVER_STREAK_TOK) present in all three files" (InAllThree $WAIVER_STREAK_TOK $CONV $REV_SKILL $REV_TPL) 'yes'
    Chk "E14: metrics-line skeleton carries waiver-count field (conventions)" (SameLine $CONV $MEAS_TOK "($WAIVER_TOK)") 'yes'
    Chk "E15: metrics-line skeleton carries waiver-count field (template)"    (SameLine $REV_TPL $MEAS_TOK "($WAIVER_TOK)") 'yes'
    Chk "E16: metrics-line skeleton carries waiver-streak field (conventions)" (SameLine $CONV $MEAS_TOK "($WAIVER_STREAK_TOK)") 'yes'
    Chk "E17: metrics-line skeleton carries waiver-streak field (template)"    (SameLine $REV_TPL $MEAS_TOK "($WAIVER_STREAK_TOK)") 'yes'

    # negative control: a bogus exit-condition token must NOT appear in conventions (same shape as the
    # bogus precedent token control below -- proves this new bind discriminates).
    Chk "E18: control -- conventions has no bogus exit-condition token" (HasToken $CONV "$RESIDUAL_TOK-bogus") 'no'

    # negative control: a bogus precedent token must NOT appear in conventions (same shape as the bogus
    # refutation token control -- proves this guard discriminates rather than passing vacuously).
    Chk "E19: control -- conventions has no bogus precedent token" (HasToken $CONV "$VACUOUS_TOK-bogus") 'no'

    # cross control: refutation is a review asset -> must be ABSENT from the impl template (discriminates).
    Chk "E20: control -- impl template has no refutation token" (HasToken $IMPL_TPL $REFUT_TOK) 'no'

    # cross control: the metrics line is a review asset -> the impl template carries only the rework value.
    Chk "E21: control -- impl template has no metrics-line skeleton" (SameLine $IMPL_TPL $MEAS_TOK "($REWORK_TOK)") 'no'

    # negative control: a bogus streak token must NOT appear in conventions (same shape as E8's control).
    Chk "E22: control -- conventions has no bogus streak token" (HasToken $CONV "$STREAK_TOK-bogus") 'no'
    Chk "E23: control -- conventions has no bogus waiver-streak token" (HasToken $CONV "$WAIVER_STREAK_TOK-bogus") 'no'

    # negative control: a bogus token must NOT appear in conventions (same intent as B1's N+1 absence).
    Chk "E24: control -- conventions has no bogus refutation token" (HasToken $CONV "$REFUT_TOK-bogus") 'no'
    }

    # === Part F -- document self-description consistency (M33) ==============
    # (M33) Part B-E enforce drift ACROSS documents declaring one fact; this part enforces what a document
    # says ABOUT ITSELF -- the two layers that had no guard at all.
    # (F2) role-anchor propagation: EXTRACT anchors from the canonical 'role-anchors:' map in
    #      docs/commands.md, then assert (a) the anchor really lives on that command's canonical table row
    #      and (b) every consumer doc (README, site getting-started) that MENTIONS the command also carries
    #      the anchor. Data-driven, so no Korean literal enters this source (ASCII-only rule preserved) --
    #      same shape as the term extraction in tests/site-includes.
    # (F3) controls: zero extracted anchors -> FAIL (empty-pass guard, the M27 positive-control precedent);
    #      map names must be real command skills; a bogus anchor must be absent.
    # (F1) case-count self-consistency: this harness compares its OWN README declaration ('cases: N') with
    #      its OWN actual case count. F1 is itself a case, so F1 runs LAST and compares against
    #      'running total + 1' (the chosen route, restated in the README). Extraction failure is a FAIL,
    #      never a silent skip. Single source: conventions "document self-description consistency".

    $DISC_README = Join-Path $ROOT 'tests\discover\README.md'

    # anchor map extraction -- '<!-- role-anchors: name=token ... -->' on one line.
    function AnchorPairs() {
        $raw = ReadUtf8 $CANON_CMD
        if ($null -eq $raw) { return @() }
        $m = [regex]::Match($raw, 'role-anchors:([^>]*)')
        if (-not $m.Success) { return @() }
        return @($m.Groups[1].Value -split '\s+' | Where-Object { $_ -match '^[a-z-]+=[A-Za-z-]+$' })
    }

    # anchors are matched on letter/hyphen boundaries so a short anchor (gh) cannot hit inside a word.
    function HasAnchor($file, $token) {
        $raw = ReadUtf8 $file
        if ($null -eq $raw) { return 'no' }
        $pat = '(^|[^A-Za-z-])' + [regex]::Escape($token) + '([^A-Za-z-]|$)'
        if ($raw -match $pat) { return 'yes' } else { return 'no' }
    }

    # canonical self-consistency -- the anchor must live on that command's TABLE ROW (line starts with '|').
    function CanonRowHas($name, $token) {
        $raw = ReadUtf8 $CANON_CMD
        if ($null -eq $raw) { return 'no' }
        $namePat = '/tide:' + $name + '([^a-z-]|$)'
        $tokPat  = '(^|[^A-Za-z-])' + [regex]::Escape($token) + '([^A-Za-z-]|$)'
        foreach ($line in ($raw -split "`r?`n")) {
            if ($line.StartsWith('|', [System.StringComparison]::Ordinal) -and ($line -match $namePat) -and ($line -match $tokPat)) { return 'yes' }
        }
        return 'no'
    }

    # consumer propagation -- if the file MENTIONS the command it must carry the anchor (else not a target).
    function ConsumerOk($file, $name, $token) {
        if (-not (Test-Path $file)) { return 'no' }
        if ((HasCommand $file $name) -eq 'yes') { return (HasAnchor $file $token) }
        return 'yes'
    }

    if (PartOn 'F') {
    $pairs = AnchorPairs
    foreach ($p in $pairs) {
        $aname = $p.Split('=')[0]; $atok = $p.Split('=')[1]
        Chk "F2: anchor '$atok' on canonical /tide:$aname row" (CanonRowHas $aname $atok)          'yes'
        Chk "F32: README propagation ($aname=$atok, if mentioned)"       (ConsumerOk $README $aname $atok)  'yes'
        Chk "F33: site getting-started propagation ($aname=$atok, if mentioned)" (ConsumerOk $SITE_GS $aname $atok) 'yes'
    }

    # positive control -- with zero anchors extracted the loop above passes vacuously (extraction = FAIL).
    Chk "F3: anchor extraction positive control (>0)" $(if (@($pairs).Count -gt 0) { 'ok' } else { 'no' }) 'ok'

    # map hygiene -- every declared anchor name must be a real command skill (typo / removed command).
    $namesReal = 'yes'
    foreach ($p in $pairs) {
        if (-not (Test-Path (Join-Path $ROOT ('skills\' + $p.Split('=')[0] + '\SKILL.md')))) { $namesReal = 'no' }
    }
    Chk "F34: anchor map names are all real command skills" $namesReal 'yes'

    # negative control -- a bogus anchor must NOT appear in the canonical catalog (same intent as B1 N+1).
    Chk "F35: control -- canonical has no bogus anchor" (HasAnchor $CANON_CMD 'bogusanchor') 'no'

    # (F52-F54, F56, F57 / M95 `rf-123`) RUN COUNT OF A LOOP OVER A DECLARATION-DERIVED LIST. The loop above emits F2 / F32 / F33
    # once per `role-anchors:` pair. Each is one case line, so the number ledger (conventions "case retirement") cannot see how
    # many times the loop ran -- cutting it short or filtering a pair stayed green (boundary 5). So each ID's count of cases
    # ACTUALLY EMITTED (`idsRun`) is compared with the pair count of the declaration. The expected value counts the tokens holding
    # `=` in the RAW declaration -- it skips the shape filter of `AnchorPairs`, so a filter dropping a pair is red too.
    function AnchorDeclN([string]$file = '') {
        if ($file -eq '') { $file = $CANON_CMD }
        $raw = ReadUtf8 $file
        if ($null -eq $raw) { return '0' }
        $m = [regex]::Match($raw, 'role-anchors:([^>]*)')
        if (-not $m.Success) { return '0' }
        return [string]@($m.Groups[1].Value.Split([char]0x20) | Where-Object { $_.Contains('=') }).Count
    }
    function IdRuns([string]$id, $list = $null) {
        if ($null -eq $list) { $list = $script:idsRun }
        return [string]@($list | Where-Object { [string]::Equals([string]$_, $id, [System.StringComparison]::Ordinal) }).Count
    }
    Chk "F52: F2 run count equals the role-anchors pair count" (IdRuns 'F2') (AnchorDeclN)
    Chk "F53: F32 run count equals the role-anchors pair count" (IdRuns 'F32') (AnchorDeclN)
    Chk "F54: F33 run count equals the role-anchors pair count" (IdRuns 'F33') (AnchorDeclN)
    # (F56) control -- a catalog copy with one pair dropped lowers the expected count by one (the expectation is derived, control-reads-delta).
    $cmdDrop = Join-Path $sbx 'cmd-drop-pair.md'
    [System.IO.File]::WriteAllText($cmdDrop, ([regex]::new('role-anchors: [^ ]* ')).Replace((ReadUtf8 $CANON_CMD), 'role-anchors: ', 1), (New-Object System.Text.UTF8Encoding($false)))
    Chk "F56: control - a catalog copy with one pair dropped lowers the expected run count by one" ([string]([int](AnchorDeclN) - [int](AnchorDeclN $cmdDrop))) '1'
    # (F57) control -- dropping one F2 from the run ID list lowers the count by one (the same input as a loop cut one pass short;
    # the count reads the real record).
    $f57 = New-Object System.Collections.Generic.List[string]; $f57d = $false
    foreach ($x in $script:idsRun) { if (-not $f57d -and [string]::Equals($x, 'F2', [System.StringComparison]::Ordinal)) { $f57d = $true; continue }; $f57.Add($x) }
    Chk "F57: control - dropping one F2 from the run ID list lowers the count by one" ([string]([int](IdRuns 'F2') - [int](IdRuns 'F2' $f57))) '1'
    }

    # --- (M43+) document self-description + runner-source discipline ----
    # These are F cases too (F1b, F4-F20). They used to sit after Part I; M93 moved them into the Part F block. THE CASE
    # LABEL IS THE PART, and that is also the unit the part-selection argument bites (M64-T03).
    function DeclaredCases() {
        # FIRST match, deliberately -- the sh side now pins the same end (M38 review minor 4: sed's
        # greedy leading `.*` took the LAST `cases:` on a line while .NET takes the FIRST).
        $raw = ReadUtf8 $DISC_README
        if ($null -eq $raw) { return '' }
        $m = [regex]::Match($raw, 'cases:[^0-9\r\n]*([0-9]+)')
        if ($m.Success) { return $m.Groups[1].Value } else { return '' }
    }

    # (F1b) per-part breakdown sums to the declared total -- F1 only checks the TOTAL. Bumping the total
    # while leaving the breakdown ('Part A 7 + Part B 14 + ...') stale splits the same line silently (one
    # layer below the self-description drift F1 catches). The breakdown is an ASCII skeleton, so both
    # shells sum it identically. Scope the sum to the DECLARATION LINE: scanning the whole file also
    # picks up the same skeleton quoted in the README prose (that really happened in review: 83 vs 62).
    function PartSum() {
        $raw = ReadUtf8 $DISC_README
        if ($null -eq $raw) { return '' }
        $line = ($raw -split "`r?`n" | Where-Object { $_.Contains('cases:') } | Select-Object -First 1)
        if ($null -eq $line) { return '' }
        $s = 0
        foreach ($m in [regex]::Matches($line, 'Part [A-Z] ([0-9]+)')) { $s += [int]$m.Groups[1].Value }
        return [string]$s
    }
    if (PartOn 'F') {
    Chk "F36: per-part breakdown sums to declared total" (PartSum) (DeclaredCases)
    }

    # (F4~F5) MACHINE-BITE THE byte>127 = 0 RULE FOR THIS FILE AND ITS SIBLINGS (M42 rework 3, self-raised).
    # The convention and this harness's README have long said the rule "holds", but NO case and no CI job
    # bit it. This round met that fact head-on: a Korean word slipped into a comment in this very file and
    # all 138 cases stayed green -- a human had to count bytes to find it. A rule that lives only in prose
    # is not a rule. F4 is the positive control: if discovery returns nothing, F5 passes 0==0 vacuously.
    # Anchor on $ROOT, never on the caller's cwd -- a relative 'tests' would scan whatever directory the
    # runner happened to be invoked from and could pass over a clean tree while the copy under test is
    # broken (measured while wiring this: the .sh twin went 139/1 and this one stayed 140/0).
    # DISCOVERY SPEC -- THE ONE DEFINITION BOTH COPIES IMPLEMENT: every regular file at any depth under
    # <dir> whose name ends in '.ps1', where (1) the extension compares CASE-SENSITIVELY ('.PS1' is NOT
    # discovered), (2) HIDDEN items are included, (3) directories are not counted. This copy used to get
    # (1) and (2) wrong: -Filter is case-insensitive on Windows and Get-ChildItem skips hidden entries
    # (and does not descend into hidden directories) without -Force. Same tree, different verdict --
    # measured in M42 review blocker 1: a non-ASCII 'extra.PS1' went sh 145/0 (green) vs 144/1 on both
    # PowerShell runtimes, and a hidden 'hid.ps1' went sh 144/1 vs 145/0 (green) on both. The convention's
    # "execution environment axis" section already rules that path-API semantics are a CODE DEFECT, not an
    # axis -- there are not two poles, one side is wrong. The .sh twin is canonical here because `find`
    # does all three by construction; this side matches it with -Force plus an ordinal EndsWith.
    # F7 bites the spec with a fixture. Taking <dir> as a parameter is what lets F7 run THIS function over
    # that fixture -- measuring a fixture with different code than the code under test proves nothing.
    function Ps1FilesIn($dir) {
        return @(Get-ChildItem -Path $dir -Recurse -Force -File |
            Where-Object { $_.Name.EndsWith('.ps1', [System.StringComparison]::Ordinal) })
    }
    function Ps1Files() { return @(Ps1FilesIn (Join-Path $ROOT 'tests')) }
    # READ BYTES, NOT LINES. ReadAllLines DECODES and strips a leading UTF-8 BOM, so a BOM -- which is
    # byte>127 itself, and which PowerShell 5.1's own default writers emit -- was invisible here while the
    # .sh twin caught it (measured: dash 139/1 vs pwsh 140/0 and PS 5.1 140/0, M42 review blocker 2).
    # Lines are split on LF over the raw bytes; CR is ignored, matching the twin's `tr -d '\r'`.
    # WIDTH IS byte>127 ON BOTH SIDES. The twin used to bite the complement of printable-ASCII-plus-tab,
    # which also caught control bytes (form feed, vertical tab) that this side does not -- same tree,
    # different verdict (M42 review recommendation 1: a form feed in a .ps1 went sh 144/1 vs 145/0 on
    # both PowerShell runtimes). The twin was narrowed to an octal byte-range class under LC_ALL=C.
    # CONSUME THROUGH A SERIALIZED LIST, exactly as the twin does. Iterating the discovery result directly
    # and then comparing that count against a fresh enumeration is an IDENTITY, not a control: it cannot
    # go red on any input (M42 review recommendation 3 -- this side was in that state). Round-tripping the
    # list through a file gives F6 a way to fail on this side for the same reason it can on the twin:
    # anything that loses a line between discovery and consumption splits the two numbers.
    function NonAsciiScan() {
        $list = Join-Path $sbx 'ps1files.txt'
        [System.IO.File]::WriteAllLines($list, @(Ps1Files | ForEach-Object { $_.FullName }),
            (New-Object System.Text.UTF8Encoding($false)))
        $checked = 0; $bad = 0
        foreach ($p in [System.IO.File]::ReadAllLines($list)) {
            if ([string]::IsNullOrEmpty($p)) { continue }
            if (-not (Test-Path -LiteralPath $p -PathType Leaf)) { continue }
            $checked++
            $high = $false
            foreach ($b in [System.IO.File]::ReadAllBytes($p)) {
                if ($b -eq 10) { if ($high) { $bad++ }; $high = $false; continue }
                if ($b -eq 13) { continue }
                if ($b -gt 127) { $high = $true }
            }
            if ($high) { $bad++ }
        }
        return @($checked, $bad)
    }
    if (PartOn 'F') {
    $ps1Scan = NonAsciiScan
    $ps1Found = (Ps1Files).Count
    Chk "F4: ps1 runner discovery positive control (>0)" $(if ($ps1Found -gt 0) { 'ok' } else { 'no' }) 'ok'
    Chk "F5: no non-ASCII line in tests/**/*.ps1" ([string]$ps1Scan[1]) '0'
    # (F6) COMPARE DISCOVERY WITH CONSUMPTION -- F4 only sees "discovery returned nothing", but the failure
    # that actually happened was "discovery returned everything and consumption dropped it all".
    Chk "F6: files checked == files discovered" ([string]$ps1Scan[0]) ([string]$ps1Found)
    }
    # (F7) BITE THE DISCOVERY SPEC WITH A FIXTURE. The three axes above (case, hidden, directories) cannot
    # be exercised by scanning the real tests/ tree -- no such file exists there, so that scan stays green
    # forever no matter how wrong the spec is. Build four files plus a decoy directory in the sandbox, run
    # the SAME function over them, and compare SORTED BASENAMES rather than a count: dropping the hidden
    # file (-1) while adding the uppercase one (+1) cancels out to the same count, and that is exactly the
    # pair of defects this side had. On Windows 'hidden' is an attribute, on POSIX it is a leading dot --
    # the fixture is dot-named on both and additionally attribute-hidden where that exists, so each runtime
    # meets its own notion. The .sh twin needs no such attribute: `find` has no concept of hidden at all,
    # which is precisely why this side is the one that had to move.
    function Ps1DiscFixture() {
        $d = Join-Path $sbx 'ps1disc'
        if (Test-Path $d) { Remove-Item $d -Recurse -Force }
        New-Item -ItemType Directory -Path (Join-Path $d 'sub') -Force | Out-Null
        New-Item -ItemType Directory -Path (Join-Path $d 'dir.ps1') -Force | Out-Null
        foreach ($n in 'a.ps1', 'b.PS1', '.hidden.ps1', 'sub\c.ps1') {
            [System.IO.File]::WriteAllText((Join-Path $d $n), '', (New-Object System.Text.UTF8Encoding($false)))
        }
        try { (Get-Item -LiteralPath (Join-Path $d '.hidden.ps1') -Force).Attributes = 'Hidden' } catch { }
        return $d
    }
    function DiscSpec($dir) {
        $names = @(Ps1FilesIn $dir | ForEach-Object { $_.Name })
        [Array]::Sort($names, [System.StringComparer]::Ordinal)
        return ($names -join '|')
    }
    if (PartOn 'F') {
    $discFix = Ps1DiscFixture
    Chk "F7: discovery spec -- case-sensitive, hidden included, directories excluded" `
        (DiscSpec $discFix) '.hidden.ps1|a.ps1|c.ps1'
    }
    # (F8) BITE F7's HIDDEN-AXIS PRECONDITION (M43 -- disposition of M42 review recommendation 1).
    # For F7 to prove "hidden files are discovered", the fixture's hidden file must ACTUALLY be hidden.
    # Setting the attribute lives in a try/catch here, and if that step fails quietly the hidden axis
    # disappears while the runner says nothing -- measured in the M42 review: disable only the attribute
    # step and a live -Force defect still leaves both PowerShell runtimes at 146/0 green. So assert the
    # precondition: an enumeration that does NOT include hidden entries must not see that file. The test
    # holds on both platforms through each one's own notion of hidden -- a leading dot on POSIX (globs
    # skip it), the Hidden attribute on Windows (-Force-less enumeration skips it). What this case bites
    # on THIS side is whether the attribute was really set; on the .sh side it is the dot-name convention,
    # since that shell has no attribute concept. Same invariant, each side's expression of it.
    function DiscVisibleCount($dir) {
        return [string]@(Get-ChildItem -Path $dir -File |
            Where-Object { $_.Name.EndsWith('.ps1', [System.StringComparison]::Ordinal) }).Count
    }
    if (PartOn 'F') {
    Chk "F8: hidden fixture stays hidden to a non-Force enumeration (F7 precondition)" `
        (DiscVisibleCount $discFix) '1'
    }

    # ONE SEAT FOR THE COMMENT PREDICATE (M49-T02). Part F (locale pinning), Part J (variable-name
    # boundary) and Part K (shared control tokens) all need "is this line a comment?". It used to be
    # written twice on this side -- and the two seats bit DIFFERENT WIDTHS: the Part F seat was an inline
    # `TrimStart().StartsWith('#')`, and the .NET argument-less TrimStart() strips EVERY Unicode space
    # (U+00A0, U+3000, ...) while this predicate and the twin's [[:blank:]] under LC_ALL=C strip ASCII
    # SPACE AND TAB ONLY. So a .sh source whose comment line began with U+00A0 SPLIT THE TWO COPIES
    # (M48 review issue 2 measured it; F17 below pins it as a fixture). The definition sits HERE, ahead
    # of Part F, for the same reason COMMENT_RE sits ahead of locale_scan_in in the twin.
    # The predicate: the first character that is not ASCII space or tab is '#'.
    function IsCommentLine([string]$l) { return ($l -match '^[ \t]*#') }

    # (F9-F12 -- M45) LOCALE PINNING discipline -- same layer as F5 (non-ASCII lines): it bites the
    # RUNNER SOURCE, not documents. Four cycles in a row a human caught this class: M41 (Sort-Object /
    # StartsWith, 6 seats), M42 (three surfaces audited + the omission in tests/lib/discover.sh), and the
    # M44 review's issue 4 (a missing LC_ALL=C that the implementation missed and the review caught).
    # This class has TWO precedents of splitting the two shells and failing only on BSD.
    #   What it bites (spec): (1) on the .sh side only COMMAND-POSITION `sort`/`uniq` -- after start of
    #         line, a pipe, `;`, `&`, `(` or `$(`. Function-name substrings (toposort) and comments are
    #         out of scope (M45-T01 measured: 46 raw lines -> 22 command-position sites). (2) on the .ps1
    #         side only BARE `Sort-Object` -- a keyed `Sort-Object { ... }` is culture-independent
    #         (2 measured seats) and the broad APIs (-eq / -match / IndexOf) explode with false positives.
    #   Counted as pinned: same-line `LC_ALL=C` (.sh) or an ordinal helper (.ps1).
    #   Exceptions are DECLARED: a same-line `locale-exempt: <reason>` comment. Three live exceptions,
    #         two reasons -- version-sort (two `sort -V` seats M40 decided to keep) and diagnostic-only
    #         (display order, never a verdict; M41 follow-up 11 recorded the same fact).
    #   Boundaries (the convention states them too): the verdict is PER LINE, so a second command after a
    #         pipe (`LC_ALL=C sort ... | uniq`) is not asked about; calls through variables, `eval`, and
    #         other locale-sensitive tools (join, comm) are out of scope; so are the broad .ps1 APIs.
    # (M45 rework 1) THE VERDICT IS TAKEN ON THE LINE ITSELF. The first draft joined sites into
    # "path:line:body" and split them back on colons -- and on this side the path carries a DRIVE COLON,
    # so the split slid and the comment exclusion died (review blocker 1: bash skipped, pwsh false-flagged
    # the same tree). Now each file is scanned in place and the raw line is judged; the path is prefixed
    # for REPORTING only. No colon parsing remains, so that class is structurally closed.
    # SITE TERMINATORS are part of the spec too (rework 1): a site ends at blank, `)`, `;`, `|`, `#` or
    # end of line. The first draft accepted only blank/end-of-line and therefore MISSED `$(cat x | sort)`
    # and `| Sort-Object  # comment` -- that miss, not the Ordinal hatch, was the real mechanism behind
    # review blocker 2 (the attack line ended in a trailing comment, so it was never even a site).
    # The blank-space class is pinned to ASCII space+tab on BOTH sides as well
    # (sh [[:blank:]] under LC_ALL=C <-> ps1 [ \t]) -- [[:space:]] vs \s bite different widths, which is
    # itself a seed of two-shell divergence (review return item 2).
    if (PartOn 'F') {
    $LOCALE_EXEMPT_TOK = 'locale-exempt:'
    $LOCALE_SITE_RE_SH = '(^|[|;&(]|\$\()[ \t]*(LC_ALL=C[ \t]+)?(sort|uniq)([ \t);|#]|$)'
    $LOCALE_SITE_RE_PS1 = 'Sort-Object[ \t]*(\||\)|#|$)'
    }
    # The `Ordinal` escape hatch is GONE (rework 1 -- review blocker 2). The first draft treated any line
    # containing the string 'Ordinal' as pinned while the docs said "via an ordinal-only helper", so the
    # implementation was WIDER than the documentation: one word in a comment let an unpinned sort through
    # (measured). A bare Sort-Object has no pinned form at all -- fold it into a helper and it stops being
    # a site, or keep it and DECLARE it. So the only escape hatch left is the .sh `LC_ALL=C`.
    function LocaleScanIn($path, $regex) {   # unpinned AND undeclared lines -> "path:line:body"
        if (-not (Test-Path -LiteralPath $path)) { return @() }
        $out = @(); $i = 0
        foreach ($l in [System.IO.File]::ReadAllLines($path)) {
            $i++
            if ($l -notmatch $regex) { continue }
            if ($l.Contains($LOCALE_EXEMPT_TOK)) { continue }        # declared exception
            if (IsCommentLine $l) { continue }                       # comment (ONE seat -- see above)
            if ($l.Contains('LC_ALL=C ')) { continue }               # the .sh pinned form
            $out += ("{0}:{1}:{2}" -f $path, $i, $l)
        }
        return $out
    }
    function LocaleSitesCountIn($path, $regex) {   # site count only (no filtering)
        if (-not (Test-Path -LiteralPath $path)) { return 0 }
        $n = 0
        foreach ($l in [System.IO.File]::ReadAllLines($path)) { if ($l -match $regex) { $n++ } }
        return $n
    }
    if (PartOn 'F') {
    $locUnfixed = @(); $nLocSh = 0; $nLocPs1 = 0
    foreach ($p in @(Get-ChildItem (Join-Path $root 'tests') -Directory | ForEach-Object { Join-Path $_.FullName 'run.sh' }) +
                   @(Get-ChildItem (Join-Path $root 'tests/lib') -Filter '*.sh' -File | ForEach-Object { $_.FullName })) {
        $locUnfixed += @(LocaleScanIn $p $LOCALE_SITE_RE_SH)
        $nLocSh += (LocaleSitesCountIn $p $LOCALE_SITE_RE_SH)
    }
    foreach ($p in @(Get-ChildItem (Join-Path $root 'tests') -Directory | ForEach-Object { Join-Path $_.FullName 'run.ps1' }) +
                   @(Get-ChildItem (Join-Path $root 'tests/lib') -Filter '*.ps1' -File | ForEach-Object { $_.FullName })) {
        $locUnfixed += @(LocaleScanIn $p $LOCALE_SITE_RE_PS1)
        $nLocPs1 += (LocaleSitesCountIn $p $LOCALE_SITE_RE_PS1)
    }
    foreach ($u in $locUnfixed) { Write-Host ("  -> locale not pinned and not declared: " + $u) }
    Chk "F9: no locale site left unpinned and undeclared" ([string]$locUnfixed.Count) '0'
    Chk "F10: sh-side site extraction positive control (>0)" $(if ($nLocSh -gt 0) { 'ok' } else { 'no' }) 'ok'
    # Counted PER FAMILY (rework 1) -- summing both families let one broken extractor stay green because
    # the other family's count remained (measured as R5 in the impl report).
    Chk "F11: ps1-side site extraction positive control (>0)" $(if ($nLocPs1 -gt 0) { 'ok' } else { 'no' }) 'ok'
    # Two fixture controls, one per family (rework 1: the first draft had only the .sh fixture, so the
    # ps1 detector had no in-harness control for its non-vacuity).
    $locFxSh = Join-Path $sbx 'locfx.sh'
    [System.IO.File]::WriteAllText($locFxSh, "x=`$(cat a b | sort -u)`n", (New-Object System.Text.UTF8Encoding($false)))
    Chk "F12: control -- an injected unpinned sh site is caught" ([string](@(LocaleScanIn $locFxSh $LOCALE_SITE_RE_SH)).Count) '1'
    $locFxPs1 = Join-Path $sbx 'locfx.ps1'
    [System.IO.File]::WriteAllText($locFxPs1, "`$s = @(1,2) | Sort-Object`n", (New-Object System.Text.UTF8Encoding($false)))
    Chk "F13: control -- an injected unpinned ps1 site is caught" ([string](@(LocaleScanIn $locFxPs1 $LOCALE_SITE_RE_PS1)).Count) '1'
    # (F17 -- M49-T02) The WIDTH of the comment predicate, pinned by fixture. This copy used to carry the
    # predicate TWICE and the two seats were not the same width: the Part F seat was an argument-less
    # TrimStart(), which strips EVERY Unicode space, while IsCommentLine and the twin's COMMENT_RE strip
    # ASCII space and tab only. A .sh source whose comment line began with U+00A0 therefore SPLIT THE TWO
    # COPIES (M48 review issue 2 measured it; no live input had that shape, so no case went red). The
    # narrow width is the correct one -- in a POSIX shell a '#' preceded by a byte that is not space or
    # tab does not start a comment. The fixture bytes must be identical on both sides: the twin writes
    # octal \302\240, this copy encodes the SAME codepoint (the ASCII-only rule of F5 forbids a literal).
    $locFxNb = Join-Path $sbx 'locfx_nb.sh'
    [System.IO.File]::WriteAllText($locFxNb, ([string][char]0x00A0) + "# x=`$(cat a b | sort -u)`n", (New-Object System.Text.UTF8Encoding($false)))
    Chk "F17: control -- '#' after a leading U+00A0 is NOT a comment (width = ASCII space+tab)" ([string](@(LocaleScanIn $locFxNb $LOCALE_SITE_RE_SH)).Count) '1'

    # (F1) LAST case -- own README declaration ('cases: N') vs actual case count (running total + this one).
    # === F14..F16 (M46) -- entry-point document line cap ==================
    # The conventions state a line cap for CLAUDE.md while also saying "machines do not check this".
    # M46-T05 measured that it CAN be closed: (1) the cap value now has a single declaration site in the
    # conventions (project-context also carried it, breaking declaration uniqueness) and (2) line
    # counting is fixed to be IDENTICAL in both runners.
    # HOW WE COUNT DECIDES THE VERDICT: `wc -l` counts NEWLINES, so a file whose last line lacks one
    # counts 1 short, while `grep -c ""` matches ReadAllLines here (measured: 3-line file with no
    # trailing newline -> wc=2, the other two =3). This copy uses ReadAllLines; the sh copy uses
    # `grep -c ""`. The declaration line is Korean prose, so the pattern is assembled from codepoints
    # (this runner is ASCII-only at source level).
    $CAP_LABEL = Uni 0xC0C1,0xD55C                    # sang-han = cap
    $CAP_UNIT  = [string][char]0xC904                 # jul      = line(s)
    $CAP_RE    = '^- \*\*' + $CAP_LABEL + '\*\*: \*\*[0-9]+' + $CAP_UNIT + '\*\*'
    $capLines  = @([IO.File]::ReadAllLines($CONV) | Where-Object { $_ -match $CAP_RE })
    $ENTRY_CAP = if ($capLines.Count -ge 1) { [int]([regex]::Match($capLines[0],'([0-9]+)' + $CAP_UNIT).Groups[1].Value) } else { 0 }
    $ENTRY_DOC = Join-Path $ROOT 'CLAUDE.md'
    }

    # THE VERDICT LIVES IN ONE FUNCTION -- F15 (real file) and F16 (fixture) both call it. This is what
    # rework 1 fixed: the first version had F16 re-implement the comparison inline, so it never invoked
    # F15's verdict at all, and replacing that verdict outright still scored 172/0 green in BOTH copies
    # (review attack A1 -- a tautological case). Now, if the verdict breaks, the fixture stops reporting
    # 'over' and F16 goes red.
    function EntryCapVerdict([string]$path, [int]$cap) {   # -> ok | over(n/cap) | nocap | nofile
        if ($cap -le 0) { return 'nocap' }
        if (-not (Test-Path $path)) { return 'nofile' }
        $n = ([IO.File]::ReadAllLines($path)).Count
        if ($n -le $cap) { return 'ok' } else { return "over($n/$cap)" }
    }

    # (F14) extraction positive-control + declaration uniqueness -- if the regex or the conventions
    # wording breaks, the cap becomes empty and the verdict below passes vacuously.
    if (PartOn 'F') {
    Chk "F14: cap declaration extraction positive-control (unique)" ([string]$capLines.Count) '1'
    # (F15) the actual verdict.
    Chk "F15: CLAUDE.md line count <= conventions cap" (EntryCapVerdict $ENTRY_DOC $ENTRY_CAP) 'ok'
    # (F16) fixture control -- feed an over-cap fixture to the SAME verdict function and require 'over'
    # (same shape as F12/F13 running `locale_scan_in` on a fixture). If this case is red, the verdict died.
    $overPath = Join-Path $SBX 'entryover.md'
    [IO.File]::WriteAllLines($overPath, @(1..($ENTRY_CAP + 1) | ForEach-Object { 'x' }))
    $entryFixR = if ((EntryCapVerdict $overPath $ENTRY_CAP) -like 'over*') { 'caught' } else { 'missed' }
    Chk "F16: control -- verdict function catches the over-cap fixture" $entryFixR 'caught'
    }

    # === F18-F20 (M64-T03) -- the part-selection argument, checked against itself ====
    # This enforces what the runner says ABOUT ITS OWN ARGUMENT (same layer as F1/F1b -- those bite the
    # case count, these bite the part labels). All three call THE SAME FUNCTIONS the runner really uses,
    # per the F16 lesson: a fixture control must ask "does the real verdict catch it?", never "does the
    # fixture satisfy the condition?". The labels come out of the README declaration LINE -- the same
    # one-line scope PartSum uses.
    function PartLabelsDeclared() {
        $raw = ReadUtf8 $DISC_README
        if ($null -eq $raw) { return '' }
        $line = ($raw -split "`r?`n" | Where-Object { $_.Contains('cases:') } | Select-Object -First 1)
        if ($null -eq $line) { return '' }
        $out = @()
        foreach ($m in [regex]::Matches($line, 'Part ([A-Z]) [0-9]+')) { $out += $m.Groups[1].Value }
        return ($out -join ' ')
    }
    # (F18) the runner's roster == the parts the README breakdown opens. An extraction of 0 leaves an
    # empty string and REDDENS (deleting the declaration outright cannot go green).
    if (PartOn 'F') {
    Chk "F18: README breakdown part labels == the runner roster" (PartLabelsDeclared) $PART_LABELS
    # (F19) control -- an unknown label is rejected. `ZZ` can never be a one-letter label, so this
    # control does not go stale when a part is added.
    Chk "F19: control -- an unknown part label is rejected" ((PartKnown 'A') + ',' + (PartKnown 'ZZ')) 'yes,no'
    # (F20) the partial result-line prefix DIFFERS from the full one. Were they the same, a partial
    # total copied into a report would read as a full one; this difference is the machine that stops it.
    $rpFull = ResultPrefix ''
    $rpPart = ResultPrefix 'ZZ'
    $f20r = if ($rpFull -eq '' -or $rpPart -eq '') { 'empty' }
            elseif ($rpPart.StartsWith($rpFull, [System.StringComparison]::Ordinal)) { 'same' }
            else { 'distinct' }
    Chk "F20: the partial result prefix differs from the full one" $f20r 'distinct'
    # (F21-F23, M84, rf-28) README part headings that end in an N-cases count must equal that part's number in the head `cases:`
    # line (headings without a count are the boundary). A heading naming a part missing from the cases line is also red.
    $PH_SUFFIX = ' ' + (Uni 0xCF00,0xC774,0xC2A4) + ')'
    function PartHeadLines([string]$readme = '') {
        if ($readme -eq '') { $readme = $DISC_README }
        $res = New-Object System.Collections.Generic.List[string]
        foreach ($l in [System.IO.File]::ReadAllLines($readme)) {
            if ([regex]::IsMatch($l, '^### Part [A-Z] ') -and $l.EndsWith($PH_SUFFIX, [System.StringComparison]::Ordinal) -and [regex]::IsMatch($l.Substring(0, $l.Length - $PH_SUFFIX.Length), '[0-9]+$')) { $res.Add($l) }
        }
        return $res.ToArray()
    }
    function PartHeadBad([string]$readme = '') {
        if ($readme -eq '') { $readme = $DISC_README }
        $m = New-Object 'System.Collections.Generic.Dictionary[string,string]' ([System.StringComparer]::Ordinal)
        foreach ($l in [System.IO.File]::ReadAllLines($readme)) {
            if ($l.Contains('cases:')) {
                foreach ($mt in [regex]::Matches($l, 'Part ([A-Z]) ([0-9]+)')) { $m[$mt.Groups[1].Value] = $mt.Groups[2].Value }
                break
            }
        }
        $b = 0
        foreach ($l in @(PartHeadLines $readme)) {
            $k = $l.Substring(9, 1)
            $v = [regex]::Match($l.Substring(0, $l.Length - $PH_SUFFIX.Length), '[0-9]+$').Value
            if (-not $m.ContainsKey($k) -or -not [string]::Equals($m[$k], $v, [System.StringComparison]::Ordinal)) { $b++ }
        }
        return [string]$b
    }
    function PartHeadFixture() {
        $f = Join-Path $sbx 'part-head.md'
        $out = New-Object System.Collections.ArrayList; $done = $false
        foreach ($l in [System.IO.File]::ReadAllLines($DISC_README)) {
            if (-not $done -and [regex]::IsMatch($l, '^### Part [A-Z] ') -and $l.EndsWith($PH_SUFFIX, [System.StringComparison]::Ordinal)) {
                $head = $l.Substring(0, $l.Length - $PH_SUFFIX.Length)
                $num = [regex]::Match($head, '[0-9]+$')
                if ($num.Success) { $l = $head.Substring(0, $num.Index) + ([string]([int]$num.Value + 1)) + $PH_SUFFIX; $done = $true }
            }
            [void]$out.Add($l)
        }
        [System.IO.File]::WriteAllLines($f, $out.ToArray(), (New-Object System.Text.UTF8Encoding($false)))
        return $f
    }
    Chk "F21: README part heading counts extract (positive-control)" $(if (@(PartHeadLines).Count -ge 1) { 'ok' } else { 'no' }) 'ok'
    Chk "F22: main check -- each README part heading count equals that part's number in the cases: line" (PartHeadBad) '0'
    Chk "F23: fixture control -- raising one heading count in a copy moves the check by one" ([string]([int](PartHeadBad (PartHeadFixture)) - [int](PartHeadBad))) '1'
    }


    if (PartOn 'F') {
    Chk "F29: cover row extraction and case-ID extraction from both runner sources positive-control (>0)" $(if (@(DeclReg | Where-Object { ($_ -split '\|', 6)[2] -ceq 'cover' }).Count -gt 0 -and @(SrcCaseIds $RUN_SH).Count -gt 0 -and @(SrcCaseIds $RUN_PS1).Count -gt 0) { 'ok' } else { 'no' }) 'ok'
    Chk "F30: main check -- every cover row carries case IDs and each ID exists in both runner sources" (CoverIdBad) '0'
    $cvb = [int](CoverIdBad)
    Chk "F31: control -- a row naming a missing ID, an ID present in one runner only and an empty ID field each add one" (([string]([int](CoverIdBad (CoverFixture 'noid')) - $cvb)) + '|' + ([string]([int](CoverIdBad (CoverFixture 'oneside') '' (CoverFixture 'oneside-src')) - $cvb)) + '|' + ([string]([int](CoverIdBad (CoverFixture 'empty')) - $cvb))) '1|1|1'
    Chk "F24: declaration-line discovery positive-control (>0) and registry key extraction (>0)" $(if (@(DeclDisc '' 'k').Count -gt 0 -and @(DeclRegKeys).Count -gt 0) { 'ok' } else { 'no' }) 'ok'
    Chk "F25: main check -- no key with two or more declaration lines in the conventions document set" (DeclDiscDup) '0'
    Chk "F26: main check -- no forbidden separator in any declaration tail of the conventions document set" (DeclDiscSeps) '0'
    Chk "F27: main check -- the discovered declaration key set and the registry key set have an empty symmetric difference" (DeclDiscUnreg) '0'
    $dfb27 = [int](DeclDiscUnreg); $dfb25 = [int](DeclDiscDup); $dfb26 = [int](DeclDiscSeps)
    Chk "F28: control -- in copies, an unregistered declaration added / a registered one dropped / a new fragment / a duplicated line / a TAB in a tail each add exactly one" ([string]([int](DeclDiscUnreg (DeclFixture 'add')) - $dfb27) + '|' + [string]([int](DeclDiscUnreg (DeclFixture 'drop')) - $dfb27) + '|' + [string]([int](DeclDiscUnreg (DeclFixture 'frag')) - $dfb27) + '|' + [string]([int](DeclDiscDup (DeclFixture 'dup')) - $dfb25) + '|' + [string]([int](DeclDiscSeps (DeclFixture 'sep')) - $dfb26)) '1|1|1|1|1'
    }
    # (F37-F51, M94 rf-118) NEW-CHECK CHECKLIST JUDGMENT NAMES AND THEIR CASES -- the "enforcement" item of the conventions section on what to
    # attach when building a new check names the judgments its items claim about their own declarations with nc-asks: / nc-ask-cases:.
    # Declaration hygiene (F37-F43) comes from registry rows, the mapping (F45-F47) calls the Ak* bodies. THIS AXIS IS NOT ONE PART'S AXIS --
    # the mapped cases are spread over Parts F / N / V and those parts also hold other sections' cases, so the "every case from the start
    # number is mapped" check (AkCaseUnmapped) of the other notice axes is not built. Only case existence goes through NcCaseMissing, which picks
    # the part from the first letter of the case ID and asks AkCaseIds (Ak* is unchanged -- other axes keep their values).
    # The controls (F48-F51) ask, as a DELTA, whether a verdict moves by one on a conventions / runner copy (control-reads-delta).
    $NCA_KEY = 'nc-asks:'
    $NCC_KEY = 'nc-ask-cases:'
    # -> the number of mapped cases missing, in the part named by the ID's first letter, from either runner (distinct cases). Each part is read once per runner.
    function NcCaseMissing([string]$cases, [string]$akConv = '', [string]$shRun = '', [string]$psRun = '') {
        if ($shRun -eq '') { $shRun = $RUN_SH }
        if ($psRun -eq '') { $psRun = $RUN_PS1 }
        $ids = OrdSet @(@(AkPairs $cases $akConv) | ForEach-Object { FlPairMark $_ })
        $shSets = @{}; $psSets = @{}; $n = 0
        foreach ($v in $ids) {
            $p = $v.Substring(0, 1)
            if (-not $shSets.ContainsKey($p)) { $shSets[$p] = OrdSet @(AkCaseIds $p $shRun); $psSets[$p] = OrdSet @(AkCaseIds $p $psRun) }
            if (-not ($shSets[$p].Contains($v) -and $psSets[$p].Contains($v))) { $n++ }
        }
        return [string]$n
    }
    # addname: one more judgment name / nocase: a pair naming a missing case / unknown: a pair naming an undeclared judgment.
    function NcFixture([string]$mode) {
        $f = Join-Path $sbx ('conv-nc-' + $mode + '.md')
        $bt = [string][char]0x60
        $ka = '- ' + $bt + $NCA_KEY + $bt; $kc = '- ' + $bt + $NCC_KEY + $bt
        $n1 = @(DnNames $NCA_KEY) | Select-Object -First 1
        $ws = [char[]]@([char]0x20, [char]0x09)
        $out = foreach ($l in [System.IO.File]::ReadAllLines($CONV)) {
            $t = $l.TrimStart($ws)
            if ($mode -eq 'addname' -and $t.StartsWith($ka, [System.StringComparison]::Ordinal)) { $l = $l + ' nc-zz-add' }
            if ($t.StartsWith($kc, [System.StringComparison]::Ordinal)) {
                if ($mode -eq 'nocase') { $l = $l + ' ' + $n1 + '=F999' }
                if ($mode -eq 'unknown') { $l = $l + ' nc-zz-unknown=F25' }
            }
            $l
        }
        [System.IO.File]::WriteAllLines($f, [string[]]@($out), (New-Object System.Text.UTF8Encoding($false)))
        return $f
    }
    # <ps1|sh> -> a copy of that runner with one mapped case line of another part (V32) dropped (control: case existence picks the part from
    # the ID and looks at each runner -- the M94 review recommendation 2 added the sh cell).
    function NcRunnerFixture([string]$which) {
        $f = Join-Path $sbx ('runner-nc-dropv-' + $which + '.txt')
        $src = $RUN_PS1; $pfx = 'Chk ' + [string][char]0x22 + 'V32:'
        if ($which -eq 'sh') { $src = $RUN_SH; $pfx = 'chk ' + [string][char]0x22 + 'V32:' }
        $ws = [char[]]@([char]0x20, [char]0x09)
        $ln = @([System.IO.File]::ReadAllLines($src) | Where-Object { -not $_.TrimStart($ws).StartsWith($pfx, [System.StringComparison]::Ordinal) })
        [System.IO.File]::WriteAllLines($f, [string[]]$ln, (New-Object System.Text.UTF8Encoding($false)))
        return $f
    }
    if (PartOn 'F') {
    Chk "F44: new-check checklist judgment name / mapping extraction positive control" $(if (@(DnNames $NCA_KEY).Count -ge 1 -and @(AkPairs $NCC_KEY).Count -ge 1) { 'ok' } else { 'no' }) 'ok'
    Chk "F45: main check - every new-check checklist judgment name has a mapped case" (AkAskNoCase $NCA_KEY $NCC_KEY) '0'
    Chk "F46: main check - every name in the mapping is in nc-asks" (AkAskUnknown $NCA_KEY $NCC_KEY) '0'
    Chk "F47: main check - every mapped case exists as a case of its ID's part in both runners" (NcCaseMissing $NCC_KEY) '0'
    Chk "F48: control - a conventions copy with one more judgment name adds one name without a case" ([string]([int](AkAskNoCase $NCA_KEY $NCC_KEY (NcFixture 'addname')) - [int](AkAskNoCase $NCA_KEY $NCC_KEY))) '1'
    Chk "F49: control - a conventions copy with a pair naming a missing case adds one missing case" ([string]([int](NcCaseMissing $NCC_KEY (NcFixture 'nocase')) - [int](NcCaseMissing $NCC_KEY))) '1'
    Chk "F50: control - a conventions copy with a pair naming an undeclared judgment adds one unknown name" ([string]([int](AkAskUnknown $NCA_KEY $NCC_KEY (NcFixture 'unknown')) - [int](AkAskUnknown $NCA_KEY $NCC_KEY))) '1'
    $ncb51 = [int](NcCaseMissing $NCC_KEY)
    Chk "F51: control - ps1 / sh runner copies with one mapped case line of another part (V) dropped each add one missing case" ([string]([int](NcCaseMissing $NCC_KEY '' '' (NcRunnerFixture 'ps1')) - $ncb51) + '|' + [string]([int](NcCaseMissing $NCC_KEY '' (NcRunnerFixture 'sh')) - $ncb51)) '1|1'
    # (F55 / M95 `rf-124`) control -- in a conventions copy whose declaration line carries a trailing tab, name extraction equals
    # the original. The shared extraction (`DnNames` / sh `dn_names`) trims tab off the tokens, so both runners emit the same
    # names -- the old version kept the tab on the last token (M94 `f39-tab`). The forbidden tail separator itself is reddened by
    # F26 on the raw tail -- this control asks only that extraction is the same (same shape as rf-109's `M15`).
    $kcTab = '- ' + [string][char]0x60 + $NCC_KEY + [string][char]0x60
    $tabWs = [char[]]@([char]0x20, [char]0x09)
    $tabLines = foreach ($l in [System.IO.File]::ReadAllLines($CONV)) { if ($l.TrimStart($tabWs).StartsWith($kcTab, [System.StringComparison]::Ordinal)) { $l + [string][char]0x09 } else { $l } }
    $convTab = Join-Path $sbx 'conv-nc-tailtab.md'
    [System.IO.File]::WriteAllLines($convTab, [string[]]$tabLines, (New-Object System.Text.UTF8Encoding($false)))
    $tabSame = ((@(DnNames $NCC_KEY $convTab) -join "`n") -ceq (@(DnNames $NCC_KEY) -join "`n")) -and -not ([string](DeclTailRaw $convTab $NCC_KEY) -ceq [string](DeclTailRaw $CONV $NCC_KEY))
    Chk "F55: control - name extraction from a copy with a trailing tab on the declaration line equals the original" $(if ($tabSame) { 'same' } else { 'differ' }) 'same'
    # (F60 / M96 `rf-125`) control -- in a conventions copy where one space at the HEAD of the tail (right after the key) or BETWEEN two
    # tokens is a tab, the shared tail reader (`DeclTail`) and name extraction equal the original and the raw tail (`DeclTailRaw`)
    # differs. The shared reader turns a blank run holding a tab into one space, so both runners' consumers get the same tokens -- the
    # old version trimmed only the end, and a tab between tokens split the two runners' red sets (M95 round 1 review, recommended 1).
    # The tab itself is reddened by F26 on the raw tail.
    function NcInnerTab([string]$m) {
        $w = [string][char]0x60 + $NCC_KEY + [string][char]0x60
        $lines = foreach ($l in [System.IO.File]::ReadAllLines($CONV)) {
            if ($l.TrimStart($tabWs).StartsWith($kcTab, [System.StringComparison]::Ordinal)) {
                $i = $l.IndexOf($w, [System.StringComparison]::Ordinal) + $w.Length
                $h = $l.Substring(0, $i); $r = $l.Substring($i)
                if ($m -eq 'head') { $r = [string][char]0x09 + $r.Substring(1) }
                else { $j = $r.IndexOf(' ', 1); if ($j -gt 0) { $r = $r.Substring(0, $j) + [string][char]0x09 + $r.Substring($j + 1) } }
                $h + $r
            } else { $l }
        }
        $fx = Join-Path $sbx ('conv-nc-' + $m + 'tab.md')
        [System.IO.File]::WriteAllLines($fx, [string[]]$lines, (New-Object System.Text.UTF8Encoding($false)))
        return $fx
    }
    function NcInnerSame([string]$m) {
        $f = NcInnerTab $m
        $ok = ([string](DeclTail $f $NCC_KEY) -ceq [string](DeclTail $CONV $NCC_KEY)) -and ((@(DnNames $NCC_KEY $f) -join "`n") -ceq (@(DnNames $NCC_KEY) -join "`n")) -and -not ([string](DeclTailRaw $f $NCC_KEY) -ceq [string](DeclTailRaw $CONV $NCC_KEY))
        if ($ok) { return 'same' } else { return 'differ' }
    }
    Chk "F60: control - in a copy with a tab at the head of the tail / between two tokens, the tail reader and name extraction equal the original (the raw tail differs)" ((NcInnerSame 'head') + '|' + (NcInnerSame 'mid')) 'same|same'
    # (F91~F100 / M98) READ ITEMS -- the places where skills read the plan are gathered under the read-item names of the tracker
    # contract (E5 cycle allocation "gather the read paths"). Declaration hygiene comes from the registry rows (F83~F90); here are
    # one extraction positive control, five main checks (table mapping, consumption both ways, baked-in paths, op membership) and
    # four controls. Controls ask a difference (`control-reads-delta`): one change in a fragment copy or a skills-root copy must
    # raise the verdict value by one.
    $rdPc = (@(DnNames $RDI_KEY $CONV_TRK).Count -ge 1) -and (@(RdRows).Count -ge 1) -and (@(RdTokens).Count -ge 1) -and (@(RdPathSkills).Count -ge 1) -and (@(DnNames $RDS_KEY $CONV_TRK).Count -ge 1) -and (@(DnNames $RDP_KEY $CONV_TRK).Count -ge 1) -and (@(DnNames $RDO_KEY $CONV_TRK).Count -ge 1)
    Chk "F91: read-item extraction positive control (names / table rows / consumer tokens / path skills / path declaration / phase tokens / op names each at least 1)" $(if ($rdPc) { 'ok' } else { 'no' }) 'ok'
    Chk "F92: main check - in every declared adapter table each read-item name has exactly one row, and there is no row of an undeclared name and no rd- row outside the tables" (RdTableBad) '0'
    Chk "F93: main check - every rd- token in the skill documents and the conventions body is a declared read item" (RdStray) '0'
    Chk "F94: main check - every read-item name has at least one consumer" (RdUnused) '0'
    Chk "F95: main check - the skills spelling a plan document path are the same set as the skills in tracker-path-sites and the classes are within the three" (RdSiteBad) '0'
    Chk "F96: main check - every op token of tracker-phase-writes is a tracker-ops name and every phase name is a skills directory name" (RdPhaseBad) '0'
    $rdB92 = [int](RdTableBad)
    Chk "F97: control - a fragment copy with one adapter table row dropped / with a row of an undeclared name added each add one mismatch" ([string]([int](RdTableBad (RdConvFixture 'droprow')) - $rdB92) + '|' + [string]([int](RdTableBad (RdConvFixture 'addrow')) - $rdB92)) '1|1'
    Chk "F98: control - a root copy with a skill document carrying an undeclared rd- token adds one stray, and a fragment copy with one more name adds one name without a consumer" ([string]([int](RdStray '' (RdRootFixture 'stray')) - [int](RdStray)) + '|' + [string]([int](RdUnused (RdConvFixture 'addname')) - [int](RdUnused))) '1|1'
    $rdB95 = [int](RdSiteBad)
    Chk "F99: control - a root copy with one plan document path line in an undeclared skill / a fragment copy with one skill dropped from the path declaration each add one mismatch" ([string]([int](RdSiteBad '' (RdRootFixture 'path')) - $rdB95) + '|' + [string]([int](RdSiteBad (RdConvFixture 'dropsite')) - $rdB95)) '1|1'
    Chk "F100: control - a fragment copy with one op of the phase-writes declaration renamed to an undeclared name / with one phase name renamed to a non-skill name each add one mismatch" ([string]([int](RdPhaseBad (RdConvFixture 'badop')) - [int](RdPhaseBad)) + '|' + [string]([int](RdPhaseBad (RdConvFixture 'badphase')) - [int](RdPhaseBad))) '1|1'
    Chk "F101: control - a fragment copy with a row of an undeclared name added in each of three other shapes (no space after the first pipe / leading spaces / no backticks) adds one mismatch each" ([string]([int](RdTableBad (RdConvFixture 'rowtight')) - $rdB92) + '|' + [string]([int](RdTableBad (RdConvFixture 'rowindent')) - $rdB92) + '|' + [string]([int](RdTableBad (RdConvFixture 'rowbare')) - $rdB92)) '1|1|1'
    # (F102-F136 / M99) DETECTION / ADAPTER TABLES / RESPONSE RECORDS -- with two adapter tables F92 asks per table (RdTableBad above).
    # Declaration hygiene comes from the registry rows (F102-F124); here are one extraction positive control, six main checks and
    # five controls. Controls ask a delta (control-reads-delta).
    $m99Dir = [string](@(DnNames $RCD_KEY $CONV_TRK) | Select-Object -First 1)
    $m99Pc = (@(DnNames $ADP_KEY $CONV_TRK).Count -ge 1) -and (@(AdMarks).Count -ge 1) -and (@(TbRows $TDT_MARK 'td-').Count -ge 1) -and (@(DtReasons).Count -ge 1) -and (@(DnNames $TDK_KEY $CONV_TRK).Count -ge 1) -and (@(SkWith $TDP_TOKEN).Count -ge 1) -and ($m99Dir -ne '') -and (@(RcFiles (Join-Path $ROOT $m99Dir)).Count -ge 1) -and (@(RcNames (Join-Path (Join-Path $ROOT $m99Dir) 'README.md')).Count -ge 1)
    Chk "F125: detection / adapter / record extraction positive control (adapter names / adapter markers / detection table rows / reason tokens of the table / detection skill declaration / skills holding the pointer / record directories / its record files / names in its README each at least 1)" $(if ($m99Pc) { 'ok' } else { 'no' }) 'ok'
    Chk "F126: main check - every declared adapter name has exactly one adapter marker and no marker carries an undeclared name" (AdMarkBad) '0'
    Chk "F127: main check - there is one detection table marker, every detection step name has exactly one row in that table and no row carries an undeclared step" (DtTableBad) '0'
    Chk "F128: main check - the tl- tokens of the detection table are the same set as the tracker-local-reasons names" (DtReasonBad) '0'
    Chk "F129: main check - the skills holding the detection pointer are the same set as the skills in tracker-detect-sites and every skill holding an rd- token is in it" (DsSiteBad) '0'
    Chk "F130: main check - every td- / tl- token in the skill documents is a declared detection step / local reason" (DxStray) '0'
    Chk "F131: main check - in every directory of tracker-record-dirs the record file names and the names its README carries are the same set" (RcReadmeBad) '0'
    $rdB126 = [int](AdMarkBad)
    Chk "F132: control - a copy with one row dropped from the second adapter table / with one row of the first table moved into the second adds 1 / 2 table mismatches, and a copy with the second marker dropped / with a marker of an undeclared name added adds one marker mismatch each" ([string]([int](RdTableBad (TkFixture 'ghdrop')) - $rdB92) + '|' + [string]([int](RdTableBad (TkFixture 'moverow')) - $rdB92) + '|' + [string]([int](AdMarkBad (TkFixture 'dropmark')) - $rdB126) + '|' + [string]([int](AdMarkBad (TkFixture 'addmark')) - $rdB126)) '1|2|1|1'
    Chk "F133: control - a copy with a row of an undeclared name added in each of three other shapes inside each of the two adapter tables adds one mismatch each" ([string]([int](RdTableBad (TkFixture 'in-first-tight')) - $rdB92) + '|' + [string]([int](RdTableBad (TkFixture 'in-first-indent')) - $rdB92) + '|' + [string]([int](RdTableBad (TkFixture 'in-first-bare')) - $rdB92) + '|' + [string]([int](RdTableBad (TkFixture 'in-second-tight')) - $rdB92) + '|' + [string]([int](RdTableBad (TkFixture 'in-second-indent')) - $rdB92) + '|' + [string]([int](RdTableBad (TkFixture 'in-second-bare')) - $rdB92)) '1|1|1|1|1|1'
    $dtB127 = [int](DtTableBad)
    $dtB128 = [int](DtReasonBad)
    Chk "F134: control - a copy with one detection table row dropped / with a row of an undeclared step added adds one mismatch each, and a copy with one reason token renamed to an undeclared name adds two to the reason symmetric difference" ([string]([int](DtTableBad (TkFixture 'dtdrop')) - $dtB127) + '|' + [string]([int](DtTableBad (TkFixture 'dtadd')) - $dtB127) + '|' + [string]([int](DtReasonBad (TkFixture 'dtreason')) - $dtB128)) '1|1|2'
    $dsB129 = [int](DsSiteBad)
    $dxB130 = [int](DxStray)
    Chk "F135: control - a skill root copy with the detection pointer removed / with an undeclared skill holding an rd- token / with an undeclared td- token adds one mismatch each" ([string]([int](DsSiteBad '' (RdRootFixture 'dropptr')) - $dsB129) + '|' + [string]([int](DsSiteBad '' (RdRootFixture 'rdnodetect')) - $dsB129) + '|' + [string]([int](DxStray '' (RdRootFixture 'tdstray')) - $dxB130)) '1|1|1'
    $rcB131 = [int](RcReadmeBad)
    Chk "F136: control - a record directory copy with a file the README does not name / with a name in the README that has no file adds one mismatch each" ([string]([int](RcReadmeBad (RcFixture 'addfile')) - $rcB131) + '|' + [string]([int](RcReadmeBad (RcFixture 'addtoken')) - $rcB131)) '1|1'
    # (F137-F164 / M100) WRITE ITEMS -- the places where skills write the plan point at the write-item names of the tracker
    # contract (writes and closing, from the back half of the third E5 cycle allocation). Declaration hygiene comes from the
    # registry rows (F137-F149); here are one extraction positive control, seven main checks, their four controls and three
    # controls for the four branches M99 left without a control. Controls ask a delta (control-reads-delta).
    $wrAd1 = [string](@(DnNames $ADP_KEY $CONV_TRK) | Select-Object -First 1)
    $wrPc = (@(DnNames $WRI_KEY $CONV_TRK).Count -ge 1) -and (@(MkNames $WR_MARK).Count -ge 1) -and (@(TbRows ($WR_MARK + $wrAd1 + ' -->') 'wr-').Count -ge 1) -and (@(DnNames $WRR_KEY $CONV_TRK).Count -ge 1) -and (@(WrPhaseRanges).Count -ge 1) -and (@(SkTokens 'wr-').Count -ge 1)
    Chk "F150: write-item extraction positive control (write-item names / write markers / rows of the first write table / range pairs / write ranges of the phase declaration / wr- tokens in skills each at least 1)" $(if ($wrPc) { 'ok' } else { 'no' }) 'ok'
    Chk "F151: main check - every declared adapter name has exactly one write marker and no write marker carries an undeclared name" (WrMarkBad) '0'
    Chk "F152: main check - in every declared adapter write table each write-item name has exactly one row, and there is no row of an undeclared name and no wr- row outside the tables" (WrTableBad) '0'
    Chk "F153: main check - every write item has exactly one range pair, pair names and ranges are declared, and the phase ranges without a write item are the same set as tracker-range-pending" (WrRangeBad) '0'
    Chk "F154: main check - every wr- token in the skill documents is a declared write item" (WrStray) '0'
    Chk "F155: main check - the range of a write item a skill holds is within that phase's ranges of tracker-phase-writes" (WrScopeBad) '0'
    Chk "F156: main check - every write-item name is held by at least one skill" (WrUnused) '0'
    Chk "F157: main check - every skill holding a wr- token is in tracker-detect-sites" (WrDetectBad) '0'
    $wrB152 = [int](WrTableBad)
    $wrB151 = [int](WrMarkBad)
    Chk "F158: control - a copy with one row dropped from the second write table / with one row of the first table moved into the second / with a row of an undeclared name added in three shapes inside the second table / with a wr- row added outside the tables adds 1 / 2 / 1 / 1 / 1 / 1 table mismatches" ([string]([int](WrTableBad (WtFixture 'wdrop')) - $wrB152) + '|' + [string]([int](WrTableBad (WtFixture 'wmove')) - $wrB152) + '|' + [string]([int](WrTableBad (WtFixture 'in-tight')) - $wrB152) + '|' + [string]([int](WrTableBad (WtFixture 'in-indent')) - $wrB152) + '|' + [string]([int](WrTableBad (WtFixture 'in-bare')) - $wrB152) + '|' + [string]([int](WrTableBad (WtFixture 'wout')) - $wrB152)) '1|2|1|1|1|1'
    Chk "F159: control - a copy with the second write marker dropped / with a write marker of an undeclared name added adds one marker mismatch each" ([string]([int](WrMarkBad (WtFixture 'wdropmark')) - $wrB151) + '|' + [string]([int](WrMarkBad (WtFixture 'waddmark')) - $wrB151)) '1|1'
    $wrB153 = [int](WrRangeBad)
    Chk "F160: control - a fragment copy with one change per branch of the range mapping (an item without a pair / an item with two pairs / a pair of an undeclared name / a token without an equals sign / a range the phase declaration does not have / a phase range without a write item / a pending range the phase declaration does not have) adds one mismatch each" ([string]([int](WrRangeBad (WrrFixture 'additem')) - $wrB153) + '|' + [string]([int](WrRangeBad (WrrFixture 'duppair')) - $wrB153) + '|' + [string]([int](WrRangeBad (WrrFixture 'badname')) - $wrB153) + '|' + [string]([int](WrRangeBad (WrrFixture 'nopair')) - $wrB153) + '|' + [string]([int](WrRangeBad (WrrFixture 'badrange')) - $wrB153) + '|' + [string]([int](WrRangeBad (WrrFixture 'addrange')) - $wrB153) + '|' + [string]([int](WrRangeBad (WrrFixture 'addpending')) - $wrB153)) '1|1|1|1|1|1|1'
    $wrB155 = [int](WrScopeBad)
    Chk "F161: control - a root copy with a skill holding an undeclared wr- token / with a write-item token in the skill of a phase without writes / with an out-of-range write-item token in the skill of a write phase / with one item's token unbackticked in every skill / with a write-item token in a skill outside the detection declaration adds one mismatch each" ([string]([int](WrStray '' (WrRootFixture 'stray')) - [int](WrStray)) + '|' + [string]([int](WrScopeBad '' (WrRootFixture 'noop')) - $wrB155) + '|' + [string]([int](WrScopeBad '' (WrRootFixture 'cross')) - $wrB155) + '|' + [string]([int](WrUnused '' (WrRootFixture 'unused')) - [int](WrUnused)) + '|' + [string]([int](WrDetectBad '' (WrRootFixture 'nodetect')) - [int](WrDetectBad))) '1|1|1|1|1'
    Chk "F162: control - a root copy with a skill holding an undeclared tl- token adds one stray, and a root copy with an undeclared skill holding the detection pointer adds one mismatch" ([string]([int](DxStray '' (RdRootFixture 'tlstray')) - $dxB130) + '|' + [string]([int](DsSiteBad '' (RdRootFixture 'ptrextra')) - $dsB129)) '1|1'
    Chk "F163: control - a fragment copy with the detection table marker written once more adds one mismatch" ([string]([int](DtTableBad (TkFixture 'dtmark2')) - $dtB127)) '1'
    Chk "F164: control - a record directory copy with its README removed adds one mismatch" ([string]([int](RcReadmeBad (RcFixture 'noreadme')) - $rcB131)) '1'
    # (F165~F170 / M101) intake writes -- the registry rows (F165~F167) give the declaration hygiene of tracker-intake-writes;
    # here are one extraction positive control, one main check and its control (control-reads-delta).
    Chk "F168: intake-write extraction positive control (pair tokens / intake verdict names each at least 1)" $(if ((@(DnNames $IWW_KEY $CONV_TRK).Count -ge 1) -and (@(DnNames $IWV_KEY $CONV_TRK).Count -ge 1)) { 'ok' } else { 'no' }) 'ok'
    Chk "F169: main check - every intake verdict has exactly one pair in tracker-intake-writes, every value is none or a declared write item of range intake, and every write item of range intake is a value" (IwBad) '0'
    $iwB169 = [int](IwBad)
    Chk "F170: control - a fragment copy with one change per branch (a verdict without a pair / a verdict with two pairs / a token without an equals sign / a pair of an undeclared verdict / a value that is not a declared write item / a value whose range is not intake / an intake write item no pair names) adds one mismatch each" ([string]([int](IwBad (IwFixture 'dropverdict')) - $iwB169) + '|' + [string]([int](IwBad (IwFixture 'dupverdict')) - $iwB169) + '|' + [string]([int](IwBad (IwFixture 'noeq')) - $iwB169) + '|' + [string]([int](IwBad (IwFixture 'badverdict')) - $iwB169) + '|' + [string]([int](IwBad (IwFixture 'badvalue')) - $iwB169) + '|' + [string]([int](IwBad (IwFixture 'wrongrange')) - $iwB169) + '|' + [string]([int](IwBad (IwFixture 'unusedintake')) - $iwB169)) '1|1|1|1|1|1|1'
    # (F171~F178 / M104) token env -- the registry rows (F171~F173) give the declaration hygiene of tracker-token-env; here are
    # one extraction positive control, the pair check and its control, the token-value scan and its control (control-reads-delta).
    $teA174 = ([string](@(DnNames $TKE_KEY $CONV_TRK) | Select-Object -First 1)).Split('=')[0]
    Chk "F174: token-env extraction positive control (pair tokens / rows of the first paired adapter's read table each at least 1)" $(if ((@(DnNames $TKE_KEY $CONV_TRK).Count -ge 1) -and (@(TbLines ($ADP_MARK + $teA174 + ' -->')).Count -ge 1)) { 'ok' } else { 'no' }) 'ok'
    Chk "F175: main check - every tracker-token-env token is {adapter}={NAME} with a declared adapter and an upper-case NAME, an adapter has one pair, and every row of that adapter's read table names NAME" (TeBad) '0'
    $teB175 = [int](TeBad)
    Chk "F176: control - a fragment copy with one change per branch (a token without an equals sign / a pair of an undeclared adapter / a NAME not upper case / a second pair of the same adapter / NAME removed from one read-table row) adds one mismatch each" ([string]([int](TeBad (TeFixture 'noeq')) - $teB175) + '|' + [string]([int](TeBad (TeFixture 'badadapter')) - $teB175) + '|' + [string]([int](TeBad (TeFixture 'badname')) - $teB175) + '|' + [string]([int](TeBad (TeFixture 'dupadapter')) - $teB175) + '|' + [string]([int](TeBad (TeFixture 'dropname')) - $teB175)) '1|1|1|1|1'
    Chk "F177: main check - no line of the tracker fragment or of a record file in tracker-record-dirs holds a GitLab personal access token shape" (TvBad) '0'
    $tvB177 = [int](TvBad)
    Chk "F178: control - a fragment copy with one synthetic token line / a record directory with one synthetic token file adds one line each, for the personal access token shape and the runner registration token shape" ([string]([int](TvBad (TvFixture 'frag')) - $tvB177) + '|' + [string]([int](TvBad '' (TvFixture 'rec')) - $tvB177) + '|' + [string]([int](TvBad (TvFixture 'fragr')) - $tvB177) + '|' + [string]([int](TvBad '' (TvFixture 'recr')) - $tvB177)) '1|1|1|1'
    # (F179~F180 / M105) token name in write tables -- every wr- row holding curl in a paired adapter's write table names NAME (control-reads-delta).
    Chk "F179: main check - in the write table of an adapter with a token-env pair every wr- row holding curl names that NAME" (TwBad) '0'
    $twB179 = [int](TwBad)
    Chk "F180: control - a fragment copy with NAME removed from one row of that write table / with curl added to a wr- row without it adds one mismatch each" ([string]([int](TwBad (TwFixture 'dropname')) - $twB179) + '|' + [string]([int](TwBad (TwFixture 'addcurl')) - $twB179)) '1|1'
    }
    # === Part G -- cross-reference integrity (M34; generalized to a FILE SET in M35) =====
    # (M34) Part F enforces what a document says ABOUT ITSELF; Part G enforces the REFERENCES BETWEEN
    # documents -- the layer that had no guard at all (two citations really did point at names that do
    # not exist as headings, and nothing caught it). Single source: conventions "cross-reference
    # integrity".
    # (M35) The conventions are no longer ONE file but a DOCUMENT SET (the body plus per-topic
    #      fragments). So this part (1) DISCOVERS the set with the glob 'docs/conventions*.md' (never a
    #      hardcoded list -- adding a fragment must not require editing this runner), (2) keys the
    #      anchors PER FILE, and (3) picks the anchor set to compare against from the conventions file
    #      name(s) that appear ON THE CITATION LINE. Move a section into a fragment without updating the
    #      citation and the guard bites. A line naming two of them passes if EITHER set has the name
    #      (safe side -- never manufacture a false positive). With no fragment present the set is just
    #      the body, so the verdict is identical to the pre-generalization one (regression freeze).
    # (G1) EXTRACT citations (quoted spans on lines that mention a conventions file name) from the
    #      living docs and assert every one exists in THAT FILE's heading set (## / ###, whitespace
    #      removed for comparison).
    # (G2) controls: zero extracted citations or anchors -> FAIL (empty-pass guard); a bogus name must be
    #      absent from the whole set; heading names must be unique ACROSS THE WHOLE SET after
    #      normalization (a split must not put the same name in two files).
    # Data-driven, so no Korean literal enters this source (ASCII-only rule preserved) -- same shape as F2.

    # living docs -- docs/milestones/* and docs/reports/* are historical records and NOT targets
    # (the docs/*.md glob does not descend into subdirectories, so they drop out naturally).
    # NOTE: skip dot-directories AND use -Force on the file listings. Get-ChildItem hides files with
    # the Windows Hidden/System attribute unless -Force is given, while a POSIX glob matches them; the
    # explicit dot-name filter then removes what the glob would NOT match. Both halves keep the two
    # shells scanning the same set.
    # skip dot-directories explicitly: A POSIX glob ('skills/*/*.md') never matches them, but
    # Get-ChildItem -Directory DOES list '.foo' on Windows (a leading dot is not the Hidden attribute),
    # so without this filter the two shells would scan different file sets and could disagree.
    function LivingDocs() {
        $out = @()
        foreach ($d in (Get-ChildItem (Join-Path $ROOT 'skills') -Directory -ErrorAction SilentlyContinue | Where-Object { -not $_.Name.StartsWith('.', [System.StringComparison]::Ordinal) })) {
            $out += @(Get-ChildItem $d.FullName -Filter '*.md' -File -Force -ErrorAction SilentlyContinue |
                    Where-Object { -not $_.Name.StartsWith('.', [System.StringComparison]::Ordinal) } | ForEach-Object { $_.FullName })
        }
        $out += @(Get-ChildItem (Join-Path $ROOT 'docs') -Filter '*.md' -File -Force -ErrorAction SilentlyContinue |
                    Where-Object { -not $_.Name.StartsWith('.', [System.StringComparison]::Ordinal) } | ForEach-Object { $_.FullName })
        $out += @($README)
        $out += @(Get-ChildItem (Join-Path $ROOT 'site\docs') -Filter '*.md' -File -Force -ErrorAction SilentlyContinue |
                    Where-Object { -not $_.Name.StartsWith('.', [System.StringComparison]::Ordinal) } | ForEach-Object { $_.FullName })
        foreach ($d in (Get-ChildItem (Join-Path $ROOT 'tests') -Directory -ErrorAction SilentlyContinue | Where-Object { -not $_.Name.StartsWith('.', [System.StringComparison]::Ordinal) })) {
            $r = Join-Path $d.FullName 'README.md'
            if (Test-Path $r) { $out += @($r) }
        }
        return @($out | Where-Object { Test-Path $_ })
    }

    # conventions DOCUMENT SET -- discovered with the glob 'docs/conventions*.md' (never hardcoded).
    # Match the POSIX glob exactly with ordinal Starts/EndsWith, and sort ORDINAL so this walks the set
    # in the same order as run.sh ('LC_ALL=C sort').
    function ConvFiles() {
        # -Force: without it Get-ChildItem skips files carrying the Windows Hidden/System attribute,
        # while the POSIX glob 'docs/conventions*.md' matches them -- the two shells would then scan
        # different sets. A leading-dot name still cannot pass StartsWith('conventions'), so -Force does
        # not over-match relative to the glob either.
        $fs = @(Get-ChildItem (Join-Path $ROOT 'docs') -File -Force -ErrorAction SilentlyContinue |
                Where-Object { $_.Name.StartsWith('conventions', [System.StringComparison]::Ordinal) -and
                               $_.Name.EndsWith('.md', [System.StringComparison]::Ordinal) } |
                ForEach-Object { $_.FullName })
        $lst = New-Object 'System.Collections.Generic.List[string]'
        foreach ($f in $fs) { [void]$lst.Add($f) }
        $lst.Sort([System.StringComparer]::Ordinal)
        return @($lst.ToArray())
    }

    # anchor set of ONE conventions file -- ## / ### headings only, spaces removed (so "A - B" and
    # "A-B" compare equal). CR is already gone because the split is on \r?\n.
    function AnchorSetOf($path) {
        $raw = ReadUtf8 $path
        if ($null -eq $raw) { return @() }
        $out = @()
        foreach ($line in ($raw -split "`r?`n")) {
            if ($line -match '^#{2,3} ') { $out += (($line -replace '^#+ ', '') -replace ' ', '') }
        }
        return $out
    }

    # ordinal (case-sensitive) sets so both shells judge identically -- PowerShell's -contains and
    # hashtable keys are case-INsensitive by default, which would diverge from grep -x.
    # $gAnchorSets is parallel to $gConvFiles (one HashSet per file); $gAnchors is the flat list over the
    # WHOLE set, used by the positive control and the set-wide duplicate check.
    if (PartOn 'G') {
    $gConvFiles  = @(ConvFiles)
    $gConvBases  = @($gConvFiles | ForEach-Object { Split-Path $_ -Leaf })
    $gAnchorSets = @()
    $gAnchors    = @()
    foreach ($p in $gConvFiles) {
        $s = New-Object 'System.Collections.Generic.HashSet[string]'
        foreach ($a in (AnchorSetOf $p)) { [void]$s.Add($a); $gAnchors += $a }
        $gAnchorSets += ,$s
    }

    # citation candidate lines -- lines naming ANY file of the set; each quoted span is remembered
    # together with the INDEXES of the files named on its line (its owners). Snippet-include directive
    # lines ('8<--') are not citations.
    $gLines      = @()
    $gCites      = @()
    $gCiteOwners = @()
    foreach ($f in (LivingDocs)) {
        $raw = ReadUtf8 $f
        if ($null -eq $raw) { continue }
        foreach ($line in ($raw -split "`r?`n")) {
            $owners = @()
            for ($i = 0; $i -lt $gConvBases.Count; $i++) {
                if ($line.Contains($gConvBases[$i])) { $owners += $i }
            }
            if ($owners.Count -eq 0) { continue }
            if ($line.Contains('8<--')) { continue }
            $gLines += $line
            foreach ($m in [regex]::Matches($line, '"([^"]*)"')) {
                $q = $m.Groups[1].Value
                if ($q -match '[{}]') { continue }        # skeleton placeholder, not a citation
                $q = ($q -replace ' ', '')
                if ($q.Length -eq 0) { continue }         # blank span -- the shell drops it as an empty line
                $gCites      += $q
                $gCiteOwners += ,$owners
            }
        }
    }
    # unterminated quote on a candidate line = the citation wrapped to the next line and would be
    # silently skipped by line-wise extraction (see G3).
    $gOdd = 0
    foreach ($line in $gLines) { if ((([regex]::Matches($line, '"')).Count % 2) -eq 1) { $gOdd++ } }

    # $aset = union over the whole set (bogus-name control); $dset = names appearing in more than one
    # place (uniqueness is a WHOLE-SET rule: a split must not put the same name in two files).
    # Comparison is ORDINAL here: HashSet[string]'s default comparer is ordinal, i.e. byte-exact.
    # The .sh twin must say the same thing with `LC_ALL=C` on both `sort` and `uniq` -- without it the
    # comparison becomes collation-based and the two shells stop meaning the same thing. That was a
    # real divergence: GNU platforms happened to agree anyway, and the BSD (macOS) leg reported 3
    # duplicates where every GNU environment reported 0 (M40, caught by this milestone's own new leg).
    $aset = New-Object 'System.Collections.Generic.HashSet[string]'
    $dset = New-Object 'System.Collections.Generic.HashSet[string]'
    foreach ($a in $gAnchors) { if (-not $aset.Add($a)) { [void]$dset.Add($a) } }
    }
    # a citation is OK when it resolves in the anchor set of ANY file named on its line (safe side).
    # (M54) THE VERDICT IS A FUNCTION so the same verdict can run against a fixture. M46's precedent
    # asks not "does the fixture meet the condition" but "does the REAL verdict run on it", and until
    # now G1 had no such control -- breaking the verdict reddened nothing (M50 review, 3 cycles carried).
    function CiteMissOf($cites, $owners) {
        $n = 0
        for ($i = 0; $i -lt $cites.Count; $i++) {
            $ok = $false
            foreach ($k in $owners[$i]) { if ($gAnchorSets[$k].Contains($cites[$i])) { $ok = $true } }
            if (-not $ok) { $n++ }
        }
        return $n
    }
    if (PartOn 'G') {
    $gMiss = CiteMissOf $gCites $gCiteOwners

    Chk "G1: every live citation resolves to a real anchor" ([string]$gMiss) '0'
    # (M54) Fixture control -- borrow a real owner index so the anchor set is genuinely opened, and
    # point at a name that is not in it.
    Chk "G28: fixture control -- a broken citation is actually caught" ([string](CiteMissOf @('zzz-bogus-anchor') @(, $gCiteOwners[0]))) '1'
    Chk "G2: citation extraction positive control (>0)" $(if ($gCites.Count -gt 0) { 'ok' } else { 'no' }) 'ok'
    Chk "G29: anchor extraction positive control (>0)"   $(if ($gAnchors.Count -gt 0) { 'ok' } else { 'no' }) 'ok'
    Chk "G30: control -- bogus anchor name (bogus-section) absent" $(if ($aset.Contains('bogus-section')) { 'yes' } else { 'no' }) 'no'
    # On failure, NAME the duplicates. A counting assertion goes red without saying why -- that is
    # exactly what stopped M40 from reproducing the BSD divergence locally, and the .sh twin prints
    # them for the same reason. (A missing/empty anchor file cannot pass vacuously here: the anchor
    # extraction positive control above fails first.)
    if ($dset.Count -ne 0) { Write-Host ("  -> duplicate anchors: " + (($dset | Sort-Object) -join ' ')) }   # locale-exempt: diagnostic-only (display order, never a verdict -- see M41 follow-up 11)
    Chk "G31: anchor names unique after normalization" ([string]$dset.Count) '0'
    Chk "G3: citation lines have balanced quotes (no wrapped citation)" ([string]$gOdd) '0'

    # (G4) SELF-references inside one file are enforced too (M41). M34 created cross-reference integrity
    # and left this layer outside the guard ("the skeleton carries no filename -- human review"), and it
    # stayed there for SIX cycles.
    # SCOPE IS LivingDocs, the same as G1. Looking only at the conventions set leaves the layer the
    # convention calls "closed" wide open in skills/, README.md and tests/*/README.md -- that is exactly
    # what got M41 round 1 blocked (measured: a broken self-reference planted outside conventions stayed
    # green).
    # Resolution is against THAT FILE'S OWN anchors -- a self-reference points at its own file by
    # definition, so comparing against the whole set would pass a reference aimed at another file (round
    # 1's safe-side choice turns into over-permission once the scope widens).
    # Four narrowing markers, all chosen from measurement (55 candidates across LivingDocs):
    #   (1) shaped '"<name>" <jeol>'. WITHOUT this marker it cannot be closed -- drop the trailing word
    #       and the conventions set alone goes 47 -> 165 candidates, 100+ of them ordinary quoted prose.
    #   (2) NO backticked file path -- that is a citation to another file, not a self-reference.
    #   (3) NO conventions filename on the line -- the markdown-link form is G1's job; without this
    #       marker those 4 lines are misread as self-references and all become false positives (measured).
    #   (4) NO conventions filename on the PREVIOUS line -- filename on one line, quoted span on the next
    #       (a WRAPPED citation) produces 3 more false positives (measured). That is precisely the blind
    #       spot G3 documents.
    # The window for (4) is ONE line. A filename two or more lines back is NOT seen, so this part treats
    # the span as a self-reference and resolves it against the file's OWN anchors -- a self-reference and
    # a WRAPPED citation are indistinguishable in principle (the filename that would tell them apart sits
    # on another line; that is exactly the blind spot G3 documents). The outcome therefore hinges on
    # whether the name happens to exist in that file too: if it does the check passes SILENTLY (measured:
    # site/docs/concepts.md carries anchors named like the convention's sections), if it does not it fails.
    # WIDENING THE WINDOW DOES NOT CLOSE THIS -- 1 -> 2 -> 3 all yield 46 candidates / 0 unresolved on the
    # live tree (measured), and with a window of N a filename N+1 lines back is still missed. The boundary
    # only moves, so the window stays at 1 and the limit is disclosed instead.
    # Four undetected classes: (1) no trailing-word marker, (2) a backticked path on the same line, (3)
    # citations to non-conventions files, (4) the wrapped-citation exception above. ALL are outside the
    # boundary, not violations, and the convention enumerates them on both sides.
    $JEOL = Uni 0xC808
    $srPathRe = '`[A-Za-z0-9_./-]+\.(md|sh|ps1|json|yml)`'
    $srRe = '"([^"]*)"[ \t]*' + $JEOL
    }
    function HasConvBase($s) {
        if ($null -eq $s) { return $false }
        foreach ($b in $gConvBases) { if ($s.Contains($b)) { return $true } }
        return $false
    }
    # (M54) THE SCAN IS A FUNCTION -- same reason as CiteMissOf above. The body is unchanged; only
    # "which files does it walk" moved into a parameter. Extracted spans go to $script:srSpans so the
    # live call can snapshot them for the positive control below.
    function SelfMissOf($paths) {
    $script:srSpans = @()
    $gSelfMiss = 0
    foreach ($p in $paths) {
        $raw = ReadUtf8 $p
        if ($null -eq $raw) { continue }
        $own = New-Object 'System.Collections.Generic.HashSet[string]'
        foreach ($a in (AnchorSetOf $p)) { [void]$own.Add($a) }
        $prev = ''
        foreach ($line in ($raw -split "`r?`n")) {
            $skip = ($line -match $srPathRe) -or (HasConvBase $line) -or (HasConvBase $prev)
            if (-not $skip) {
                foreach ($m in [regex]::Matches($line, $srRe)) {
                    $span = ($m.Groups[1].Value -replace ' ', '')
                    if ($span -ne '' -and $span -notmatch '[{}]') {
                        $script:srSpans += $span
                        # On failure, NAME the file and the span -- a counting assertion goes red without
                        # saying why (same reason the duplicate-anchor check prints names). The wording
                        # names BOTH causes on purpose: an unresolved self-reference, or a citation
                        # wrapped with its filename two or more lines back (see (4) above). A human tells
                        # them apart by reading that line and the ones before it; either way something
                        # needs fixing, and naming only one cause would misdiagnose the other.
                        if (-not $own.Contains($span)) {
                            $gSelfMiss++
                            Write-Host ("  -> unresolved self-reference or wrapped citation: " + (RelPath $p) + " -> " + $span)
                        }
                    }
                }
            }
            $prev = $line
        }
    }
    return $gSelfMiss
    }
    if (PartOn 'G') {
    $gSelfMiss = SelfMissOf (LivingDocs)
    $gSelf = $script:srSpans
    }
    function SelfRefFixture {
        $f = Join-Path $sbx 'selfref-fix.md'
        # BUILD THE LINE FIRST. Inside an array literal, ' str ' + $char + ' str ' does NOT fold into
        # one string -- PowerShell splits it into THREE elements (measured: the fixture came out as a
        # 5-line file and the self-reference vanished, so this control returned 0 while the .sh twin
        # returned 1). [string] on the char is what keeps the two copies meaning the same thing.
        $line = 'xx "zzz-missing" ' + [string]$JEOL + ' yy'
        [System.IO.File]::WriteAllLines($f, @('## zzz-real', '', $line),
            (New-Object System.Text.UTF8Encoding($false)))
        return $f
    }
    if (PartOn 'G') {
    $selfSet = New-Object 'System.Collections.Generic.HashSet[string]'
    foreach ($s in $gSelf) { [void]$selfSet.Add($s) }

    Chk "G4: every self-reference resolves to its own file's anchor" ([string]$gSelfMiss) '0'
    Chk "G32: self-reference extraction positive control (>0)" $(if ($gSelf.Count -gt 0) { 'ok' } else { 'no' }) 'ok'
    Chk "G33: control -- bogus name (bogus-section) is not a self-reference" $(if ($selfSet.Contains('bogus-section')) { 'yes' } else { 'no' }) 'no'
    # (M54) Fixture control -- the SAME scan against a copy whose self-reference names an anchor its
    # own file does not have. Same grounds and same return as G1's control above.
    Chk "G34: fixture control -- an unresolved self-reference is actually caught" ([string](SelfMissOf @((SelfRefFixture)))) '1'

    # (G5~G7 - M42) citations pointing OUTSIDE the conventions set. G1 compares only against anchors in
    # docs/conventions*.md, so a citation naming skills/*/SKILL.md or docs/*.md was seen by NO guard --
    # four cycles unaddressed (M35-impl follow-up 3), and three such citations were actually stale.
    # Generalization rationale: the skeleton NAMES the file, so resolve against THAT file's own anchors;
    # name UNIQUENESS stays scoped to the conventions set (widening it would explode on unrelated docs).
    # The skeleton particle after the path is REQUIRED -- without it a later quoted span on the same line
    # is not evidence about that path (measured false positive: a line naming a path and then pointing at
    # its OWN section, which is G4's business). A target that does not exist in the repo is NOT compared:
    # Part G asks about anchors, not about path existence.
    $UI = Uni 0xC758
    $extPathRe = '`([A-Za-z0-9_./-]+\.md)`'
    }
    function ExtCitesOf($path) {
        $out = @()
        $raw = ReadUtf8 $path
        if ($null -eq $raw) { return $out }
        foreach ($line in ($raw -split "`r?`n")) {
            foreach ($m in [regex]::Matches($line, $extPathRe)) {
                $p = $m.Groups[1].Value
                if (HasConvBase $p) { continue }
                $rest = $line.Substring($m.Index + $m.Length)
                if (-not $rest.StartsWith($UI, [System.StringComparison]::Ordinal)) { continue }
                $mm = [regex]::Match($rest, $srRe)
                if (-not $mm.Success) { continue }
                $a = ($mm.Groups[1].Value -replace ' ', '')
                if ($a -ne '' -and $a -notmatch '[{}]') { $out += ($p + "`t" + $a) }
            }
        }
        return $out
    }
    function ExtMissOf($records) {
        $miss = @()
        foreach ($rec in $records) {
            $parts = $rec -split "`t", 2
            if ($parts.Count -lt 2) { continue }
            $p = $parts[0]; $a = $parts[1]
            if ($a -eq '') { continue }
            $tgt = Join-Path $ROOT ($p.Replace('/', [string][char]92))
            if (-not (Test-Path $tgt)) { continue }
            $set = New-Object 'System.Collections.Generic.HashSet[string]'
            foreach ($x in (AnchorSetOf $tgt)) { [void]$set.Add($x) }
            if (-not $set.Contains($a)) { $miss += ($p + ' -> ' + $a) }
        }
        return $miss
    }
    if (PartOn 'G') {
    $gExtCites = @()
    foreach ($p in (LivingDocs)) { $gExtCites += @(ExtCitesOf $p) }
    $gExtMiss = @(ExtMissOf $gExtCites)
    foreach ($m in $gExtMiss) { Write-Host ("  -> broken cross-doc citation: " + $m) }
    Chk "G5: every cross-doc citation resolves to a real anchor" ([string]$gExtMiss.Count) '0'
    Chk "G6: cross-doc citation extraction positive control (>0)" $(if ($gExtCites.Count -gt 0) { 'ok' } else { 'no' }) 'ok'
    # Injection control -- a citation naming a real file but an anchor it does not carry must be caught.
    $extFx = Join-Path $sbx 'extfx.md'
    [System.IO.File]::WriteAllText($extFx, ('- `skills/impl/SKILL.md`' + $UI + ' "bogus-cross-anchor" ' + $JEOL + "`n"), (New-Object System.Text.UTF8Encoding($false)))
    Chk "G7: control -- injected broken cross-doc citation is caught" ([string](@(ExtMissOf (@(ExtCitesOf $extFx)))).Count) '1'

    # (G8 -- M44) Sub-items of a section are cited BY NAME, never by ordinal. Everything else in Part G
    # compares only as far as the SECTION ANCHOR, so a sub-index was seen by no case at all. M43 review
    # issue 5 is that class: the ledger cited an ordinal (U+2477) inside a named enumeration while that
    # ordinal was an item M40 had closed and removed -- produced by an edit that moved the item without
    # fixing its downstream pointers.
    # Single source: the cross-reference integrity section of docs/conventions.md.
    #   Rule: on a citation line (backticked `.md` path + a quote), an ordinal AFTER the section
    #         marker (U+C808) = violation.
    #   Set spec: U+2460..U+2487 (40 chars). BOTH runners assert the set themselves -- this copy asserts
    #   40 elements, run.sh asserts 40 lines / 160 bytes. Both BUILD the chars from codepoints (no literal),
    #   so the sets agree by construction; without the self-assertion one side could silently narrow.
    #   Why a PROHIBITION and not an extraction: live sites are 0, so an extraction-based case would trip
    #   the "extraction 0 = FAIL" rule and redden a clean tree. The injected fixture is what keeps this
    #   prohibition from being vacuous.
    #   Boundaries (the convention states the same three): an ordinal BEFORE the section marker is out of scope
    #   (1 live line is that shape and is legitimate) / whether a name-cited item really EXISTS is not
    #   compared (5 live sites, 0 observed defects) / a citation split across lines is missed.
    $ORD_SET = @(0x2460..0x2487 | ForEach-Object { [char]$_ })
    }
    function CiteLinesOf($path) {   # citation lines of one doc: backticked .md path AND a quote
        if (-not (Test-Path -LiteralPath $path)) { return @() }
        return @([System.IO.File]::ReadAllLines($path) |
            Where-Object { $_ -match '`[A-Za-z0-9_./-]*\.md`' -and $_.Contains('"') })
    }
    function OrdinalAfterJeol($lines) {   # lines carrying an ordinal AFTER the section marker (U+C808)
        $hits = @()
        foreach ($l in $lines) {
            $j = $l.IndexOf($JEOL)          # ordinal comparison (String.IndexOf(String) is ordinal)
            if ($j -lt 0) { continue }
            foreach ($c in $ORD_SET) {
                $k = $l.IndexOf($c)
                if ($k -gt $j) { $hits += $l; break }
            }
        }
        return $hits
    }
    if (PartOn 'G') {
    $g8Cites = @()
    foreach ($p in (LivingDocs)) { $g8Cites += @(CiteLinesOf $p) }
    $g8Hits = @(OrdinalAfterJeol $g8Cites)
    foreach ($h in $g8Hits) { Write-Host ("  -> ordinal sub-index citation: " + $h) }
    Chk "G8a: ordinal set is 40 chars (U+2460-U+2487)" ([string]$ORD_SET.Count) '40'
    # Extraction positive control -- a PROHIBITION is still vacuous if there is nothing to scan. If the
    # CiteLinesOf pattern or the LivingDocs range breaks, G8b passes as 0 == 0. Assert the corpus is
    # non-empty (checklist item 1 -- same shape as the G2/G6/G4 extraction controls). Added by the M44 review.
    Chk "G35: citation-line extraction positive control (>0)" $(if ($g8Cites.Count -gt 0) { 'ok' } else { 'no' }) 'ok'
    Chk "G36: no ordinal sub-index citation after the section marker" ([string]$g8Hits.Count) '0'
    # Fixture control -- inject one violation in M43 issue 5's actual shape (U+2477) and it must be caught.
    $g8Fx = @('- `docs/conventions.md`' + $UI + ' "bogus-anchor" ' + $JEOL + ' ' + [char]0x2477)
    Chk "G37: control -- injected ordinal sub-index citation is caught" ([string](@(OrdinalAfterJeol $g8Fx)).Count) '1'
    }

    # (G9-G27, M91 rf-116) CROSS-REFERENCE INTEGRITY JUDGMENT NAMES AND THEIR CASES -- the "enforcement" item of the conventions section on
    # cross-reference integrity is no longer prose but xr-asks: / xr-ask-cases: / xr-ask-from:. Declaration hygiene (G9-G16) comes from
    # registry rows, the mapping (G18-G21) calls the Ak* bodies with Part G. Part G is the axis of that one section, so there is no skip
    # declaration. This block used to sit after Part P because it had to follow the Ak* definitions; M93 hoisted Ak* into the shared-helper block at the top and moved it into the Part G block.
    # The controls (G22-G27) ask, as a DELTA, whether a verdict moves by one on a conventions copy / synthetic runner (control-reads-delta).
    $XRA_KEY = 'xr-asks:'
    $XRC_KEY = 'xr-ask-cases:'
    $XRF_KEY = 'xr-ask-from:'
    # addname / droppair / nocase / unknown as in CcFixture.
    function XrFixture([string]$mode) {
        $f = Join-Path $sbx ('conv-xr-' + $mode + '.md')
        $bt = [string][char]0x60
        $ka = '- ' + $bt + $XRA_KEY + $bt; $kc = '- ' + $bt + $XRC_KEY + $bt
        $ps = @(AkPairs $XRC_KEY); $cnt = @{}
        foreach ($x in $ps) { $k = FlPairMark $x; if ($cnt.ContainsKey($k)) { $cnt[$k]++ } else { $cnt[$k] = 1 } }
        $ids = OrdSet @(AkCaseIds 'G' $RUN_SH)
        $p1 = ' ' + (@($ps | Where-Object { $cnt[(FlPairMark $_)] -eq 1 -and $ids.Contains((FlPairMark $_)) }) | Select-Object -First 1); $n1 = @(DnNames $XRA_KEY) | Select-Object -First 1
        $ws = [char[]]@([char]0x20, [char]0x09)
        $out = foreach ($l in [System.IO.File]::ReadAllLines($CONV)) {
            $t = $l.TrimStart($ws)
            if ($mode -eq 'addname' -and $t.StartsWith($ka, [System.StringComparison]::Ordinal)) { $l = $l + ' xr-zz-add' }
            if ($t.StartsWith($kc, [System.StringComparison]::Ordinal)) {
                if ($mode -eq 'droppair') { $s = $l + ' '; $i = $s.IndexOf($p1 + ' ', [System.StringComparison]::Ordinal); if ($i -ge 0) { $s = $s.Substring(0, $i) + $s.Substring($i + $p1.Length) }; $l = $s.Substring(0, $s.Length - 1) }
                if ($mode -eq 'nocase') { $l = $l + ' ' + $n1 + '=G999' }
                if ($mode -eq 'unknown') { $l = $l + ' xr-zz-unknown=G3' }
            }
            $l
        }
        [System.IO.File]::WriteAllLines($f, [string[]]@($out), (New-Object System.Text.UTF8Encoding($false)))
        return $f
    }
    # in-sh / in-ps1: one in-range unmapped suffixed case / tail: a digit-tail ID, a comment line, another part's case and a plain ID.
    function XrRunnerFixture([string]$mode) {
        $f = Join-Path $sbx ('runner-xr-' + $mode + '.txt')
        $q = [string][char]0x22
        $ln = switch ($mode) {
            'in-sh' { @('chk ' + $q + 'G7b: suffixed' + $q) }
            'in-ps1' { @('    Chk ' + $q + 'G7b: suffixed' + $q) }
            'tail' { @(('chk ' + $q + 'G8b0: tail' + $q), ('# chk ' + $q + 'G97b1: comment' + $q), ('chk ' + $q + 'P8b0: other' + $q), ('    Chk ' + $q + 'G96: plain' + $q)) }
        }
        [System.IO.File]::WriteAllLines($f, [string[]]@($ln), (New-Object System.Text.UTF8Encoding($false)))
        return $f
    }
    if (PartOn 'G') {
    Chk "G17: cross-reference judgment name / mapping / start-case extraction positive control" $(if (@(DnNames $XRA_KEY).Count -ge 1 -and @(AkPairs $XRC_KEY).Count -ge 1 -and (AkFrom $XRF_KEY 'G') -ne '') { 'ok' } else { 'no' }) 'ok'
    Chk "G18: main check - every cross-reference judgment name has a mapped case" (AkAskNoCase $XRA_KEY $XRC_KEY) '0'
    Chk "G19: main check - every name in the mapping is in xr-asks" (AkAskUnknown $XRA_KEY $XRC_KEY) '0'
    Chk "G20: main check - every mapped case exists as a case in both runners" (AkCaseMissing $XRC_KEY 'G') '0'
    Chk "G21: main check - every case of this axis (xr-ask-from and above) is in the mapping" (AkCaseUnmapped $XRC_KEY $XRF_KEY 'G') '0'
    Chk "G22: control - a conventions copy with one more judgment name adds one name without a case" ([string]([int](AkAskNoCase $XRA_KEY $XRC_KEY (XrFixture 'addname')) - [int](AkAskNoCase $XRA_KEY $XRC_KEY))) '1'
    Chk "G23: control - a conventions copy with the first pair whose case appears once dropped adds one unmapped case" ([string]([int](AkCaseUnmapped $XRC_KEY $XRF_KEY 'G' (XrFixture 'droppair')) - [int](AkCaseUnmapped $XRC_KEY $XRF_KEY 'G'))) '1'
    Chk "G24: control - a conventions copy with a pair naming a missing case adds one missing case" ([string]([int](AkCaseMissing $XRC_KEY 'G' (XrFixture 'nocase')) - [int](AkCaseMissing $XRC_KEY 'G'))) '1'
    Chk "G25: control - a conventions copy with a pair naming an undeclared judgment adds one unknown name" ([string]([int](AkAskUnknown $XRA_KEY $XRC_KEY (XrFixture 'unknown')) - [int](AkAskUnknown $XRA_KEY $XRC_KEY))) '1'
    Chk "G26: control - two synthetic runners holding one in-range unmapped suffixed case give one unmapped" (AkCaseUnmapped $XRC_KEY $XRF_KEY 'G' '' (XrRunnerFixture 'in-sh') (XrRunnerFixture 'in-ps1')) '1'
    Chk "G27: control - the case-line reader takes a digit-tail ID (G8b0 form) and skips comment lines and other parts' cases" ((@(AkCaseIds 'G' (XrRunnerFixture 'tail')) | ForEach-Object { $_ + ',' }) -join '') 'G8b0,G96,'
    }

    # === Part H -- execution-environment axis declaration consistency (M38-T06) =====
    # The convention NAMES each axis of the execution environment (single source: the
    # execution-environment axis section of docs/conventions.md) and records what enforces it.
    # What this part bites is EXACTLY five things: (1) each declared axis name really occurs in a
    # ROW of the convention's table, (2) the axis-name SET matches the one declared in
    # tests/discover/README.md (same set-equality technique as Part C), (3) each `job:<name>` token in
    # the table really exists as a job key in .github/workflows/tests.yml, (4) that token sits in a
    # row carrying a DECLARED axis (an orphan token in an undeclared row FAILs), and (5) conversely,
    # every job that really EXISTS in the workflow is either REGISTERED by some axis row's `job:`
    # token or DECLARED EXEMPT (coverage -- registration is not opt-in).
    # (M39) The mapping's single source moved from the `env-axis-ci-jobs:` line to the table's
    # `job:<name>` tokens -- two declaration sites became one. That changed (4)'s meaning: it used to
    # ask "is the mapped job also in the table row" which, now that the table IS the source, would be
    # a TAUTOLOGY (a vacuous pass); it now asks "is the table's job token in a DECLARED axis row".
    # It does not claim more. THREE things are not asked by any machine: (a) whether an enforcement
    # cell that names NO CI job (the runner's own probe, "only a real push" + the `pr` finalize CI
    # lookup) is still true; (b) whether the REST of a job-naming cell's prose ("3 OS", "matrix")
    # matches reality; (c) PROSE in an enforcement cell claiming a job that does not exist (below).
    # That layer is the human review's; the convention's "what the machine does not ask" notice is
    # the single source.
    # (M40) The former fourth item -- an UNDECLARED table row -- is closed. The `axis:` notation
    # (H14..H16) plus DATA ROW COUNT == NOTATION COUNT (H17) lets axes be counted from the TABLE side
    # too, so the comparison is bidirectional. Before deleting the item, three attacks were measured
    # in both shells: an undeclared row WITH a notation (H15 fails), a pure-prose row with NO notation
    # (H17b fails), and a declared axis whose notation is removed (H2/H15/H17b fail). Shrinking the
    # notice on the strength of "the notation exists" alone would itself be the `vacuous-pass` class.
    # What `job:` closed AND did not close: enforcement cells used to be prose, so a NON-EXISTENT name
    # written as if it were a job never reached the check (no machine can tell whether an arbitrary
    # backticked token is a job reference -- the M38 review measured this with `nowhere`). The `job:`
    # prefix removes that ambiguity for references it MARKS, and (3) then bites their existence.
    # PROSE claims survive untouched -- measured by the M39 review in both shells: keeping the token
    # and appending "CI `nowhere` also enforces" stays green, and replacing a token-less axis cell with
    # "CI `nowhere` enforces" stays green. The DEFINITION of what counts as a job reference changed;
    # the misleading surface did not disappear. That is why (c) stays in the notice.
    # The M38 review measured the overclaim TWICE: before (3)/(4), deleting the `posix` job outright
    # and leaving the table untouched still scored 90/0 green; before (5), a DECLARED but unmapped
    # axis naming a real job escaped the check. That is why (3)(4)(5) exist.
    # Axis and job names are ASCII co-terms, so this is data-driven like Part F's role anchors --
    # no Korean literal in the source.
    function EnvAxes($file) {
        $raw = ReadUtf8 $file
        if ($null -eq $raw) { return '' }
        $line = ($raw -split "`r?`n" | Where-Object { $_.Contains('env-axes:') } | Select-Object -First 1)
        if ($null -eq $line) { return '' }
        $tail = $line.Substring($line.IndexOf('env-axes:') + 9)
        $cut = $tail.IndexOf('-->')
        if ($cut -ge 0) { $tail = $tail.Substring(0, $cut) }
        $names = @($tail -split '\s+' | Where-Object { $_ -match '^[a-z][a-z-]*$' })
        # (M42-T03) `Sort-Object -CaseSensitive` is CULTURE-aware, not ordinal -- the same thing M41
        # found in Part C. The .sh twin here is `LC_ALL=C sort` (no `-u`), so this is the
        # duplicate-preserving ordinal helper. This output is string-compared by H3/H15, so the sort
        # ORDER is part of the verdict.
        return ((OrdinalSort $names) -join ' ')
    }
    if (PartOn 'H') {
    $convAxes = EnvAxes $CONV
    $readAxes = EnvAxes $DISC_README
    $nAxes = @($convAxes -split ' ' | Where-Object { $_ -ne '' }).Count
    }

    # (H14..H16 / M40) `axis:<name>` -- the RESOLVABLE notation for axis names. Before it, every check
    # started from the `env-axes:` declaration, so a table row NOT in the declaration escaped all of
    # them (M38 measured it: an undeclared `ghost-axis` row naming a real job stayed green). Counting
    # axes from the TABLE side too makes the comparison BIDIRECTIONAL -- declared-but-unwritten and
    # written-but-undeclared both FAIL. Same shape as `job:`, so the extractor is the same shape too.
    function TableAxisTokens($file) {
        $raw = ReadUtf8 $file
        if ($null -eq $raw) { return '' }
        $rows = @(($raw -split "`r?`n") | Where-Object { $_.StartsWith('|', [System.StringComparison]::Ordinal) })
        $tok = @()
        foreach ($row in $rows) {
            foreach ($m in [regex]::Matches($row, 'axis:[a-z][a-z-]*')) { $tok += $m.Value.Substring(5) }
        }
        return ((OrdinalSortUnique $tok) -join ' ')   # .sh twin: `LC_ALL=C sort -u` (M42-T03)
    }
    if (PartOn 'H') {
    $convAxisTokens = TableAxisTokens $CONV
    $nAxisTok = @($convAxisTokens -split ' ' | Where-Object { $_ -ne '' }).Count
    }

    # (H17) Set equality alone cannot see a row carrying NO notation -- it contributes nothing to the
    # set and passes quietly (that is exactly the "prose inside the axis table" seat). So the DATA ROW
    # COUNT is compared with the NOTATION COUNT. The table's range is anchored on the `env-axes:`
    # declaration line (the first markdown table after it): anchoring on the Korean header would break
    # this file's ASCII-only source discipline, so an ASCII declaration line is the anchor instead.
    function AxisTableDataRows($file) {
        $raw = ReadUtf8 $file
        if ($null -eq $raw) { return @() }
        $out = @(); $f = 0
        foreach ($line in ($raw -split "`r?`n")) {
            $isRow = $line.StartsWith('|', [System.StringComparison]::Ordinal)
            if ($f -eq 0) { if ($line.Contains('env-axes:')) { $f = 1 }; continue }
            if ($f -eq 1) { if ($isRow) { $f = 2 }; continue }
            if ($f -eq 2) { if ($isRow) { $f = 3 }; continue }
            if ($f -eq 3) { if ($isRow) { $out += $line; continue } else { break } }
        }
        return $out
    }
    if (PartOn 'H') {
    $axisDataRows = @(AxisTableDataRows $CONV)
    $nAxisRows = $axisDataRows.Count
    $nAxisRowTok = @($axisDataRows | Where-Object { $_ -match 'axis:[a-z]' }).Count

    # (H2) every declared axis must occur in a TABLE ROW (line starting with '|') of the convention --
    # declaring an axis without wiring it into the table is the "claims enforcement it does not have"
    # class this milestone exists to remove.
    $axisRowMiss = 0
    $convLines = @((ReadUtf8 $CONV) -split "`r?`n")
    foreach ($a in @($convAxes -split ' ' | Where-Object { $_ -ne '' })) {
        $needle = '`axis:' + $a + '`'
        $hit = @($convLines | Where-Object { $_.StartsWith('|', [System.StringComparison]::Ordinal) -and $_.Contains($needle) }).Count
        if ($hit -eq 0) { $axisRowMiss++ }
    }
    }
    function HasAxis($set, $name) {
        if ((" $set " ).Contains(" $name ")) { return 'yes' } else { return 'no' }
    }

    # (H6..H9) Rows whose enforcement cell points at a CI JOB are pinned down to the job's existence.
    # (M39) The mapping's single source is the TABLE ROW's `job:<name>` tokens (no separate line); the
    # job NAMES are DISCOVERED from the workflow's `jobs:` block (no hardcoded roster). H8 checks the
    # token sits in a DECLARED axis row, closing the opposite drift (hiding a token in an undeclared row).
    if (PartOn 'H') {
    $axisRows = @($convLines | Where-Object { $_.StartsWith('|', [System.StringComparison]::Ordinal) })
    }
    function RowJobTokens($row) {
        return @([regex]::Matches($row, 'job:[a-z][a-z0-9-]*') | ForEach-Object { $_.Value.Substring(4) })
    }
    function RowAxisNames($row, $axes) {
        return @($axes | Where-Object { $row.Contains('`axis:' + $_ + '`') })
    }
    function EnvAxisJobs($rows, $axes) {
        $pairs = @()
        foreach ($row in $rows) {
            if (-not $row.Contains('job:')) { continue }
            foreach ($j in (RowJobTokens $row)) {
                foreach ($a in (RowAxisNames $row $axes)) { $pairs += ($a + '=' + $j) }
            }
        }
        return ((OrdinalSortUnique $pairs) -join ' ')   # .sh twin: `LC_ALL=C sort -u` (M42-T03)
    }
    function EnvExemptJobs($file) {
        # jobs deliberately declared NOT to be environment axes (e.g. the repo-consistency `pairing`
        # job). Exemption is a DECLARATION, not silence -- adding a CI job forces the axis/exempt call.
        $raw = ReadUtf8 $file
        if ($null -eq $raw) { return '' }
        $line = ($raw -split "`r?`n" | Where-Object { $_.Contains('env-axis-exempt-jobs:') } | Select-Object -First 1)
        if ($null -eq $line) { return '' }
        $tail = $line.Substring($line.IndexOf('env-axis-exempt-jobs:') + 21)
        $cut = $tail.IndexOf('-->')
        if ($cut -ge 0) { $tail = $tail.Substring(0, $cut) }
        $names = @($tail -split '\s+' | Where-Object { $_ -match '^[a-z][a-z0-9-]*$' })
        return ((OrdinalSort $names) -join ' ')   # .sh twin: `LC_ALL=C sort` (no -u) -- M42-T03
    }
    function CiJobNames($file) {
        # job keys = 2-space-indented keys INSIDE the `jobs:` block (so the keys under `on:` -- push,
        # pull_request, workflow_dispatch -- are not mistaken for jobs).
        $raw = ReadUtf8 $file
        if ($null -eq $raw) { return '' }
        $out = @(); $inJobs = $false
        foreach ($line in ($raw -split "`r?`n")) {
            if ($line -match '^jobs:') { $inJobs = $true; continue }
            if ($inJobs -and $line -match '^[A-Za-z]') { $inJobs = $false }
            if ($inJobs -and $line -match '^  ([a-z][a-z0-9-]*):[ \t]*$') { $out += $matches[1] }
        }
        return ((OrdinalSort $out) -join ' ')   # .sh twin: `LC_ALL=C sort` (no -u) -- M42-T03
    }
    if (PartOn 'H') {
    $WF = Join-Path $ROOT '.github\workflows\tests.yml'
    $axesList = @($convAxes -split ' ' | Where-Object { $_ -ne '' })
    $axisJobs = EnvAxisJobs $axisRows $axesList
    $ciJobs = CiJobNames $WF
    $exemptJobs = EnvExemptJobs $CONV
    $nAxisJobs = @($axisJobs -split ' ' | Where-Object { $_ -ne '' }).Count

    $axisJobMiss = 0
    foreach ($pair in @($axisJobs -split ' ' | Where-Object { $_ -ne '' })) {
        $j = $pair.Substring($pair.IndexOf('=') + 1)
        if ((HasAxis $ciJobs $j) -ne 'yes') { $axisJobMiss++ }
    }

    # (H8) orphan `job:` tokens -- a token written in a row that carries no DECLARED axis.
    $jobTokenOrphan = 0
    foreach ($row in $axisRows) {
        if (-not $row.Contains('job:')) { continue }
        if ((RowAxisNames $row $axesList).Count -eq 0) { $jobTokenOrphan++ }
    }

    # (H12) declared axes carrying NO `job:` token (non-CI enforcement / unenforced) -- absence of a
    # token is the honest notation for "no CI job enforces this", so that path must stay alive.
    $noJobAxes = 0
    foreach ($a in $axesList) {
        if (-not (" $axisJobs ").Contains(" $a=")) { $noJobAxes++ }
    }

    # (H13) a stale exemption (job deleted or renamed while the declaration lingers) must FAIL.
    $exemptJobMiss = 0
    foreach ($j in @($exemptJobs -split ' ' | Where-Object { $_ -ne '' })) {
        if ((HasAxis $ciJobs $j) -ne 'yes') { $exemptJobMiss++ }
    }

    Chk "H1: axis-name extraction positive control (>0)" $(if ($nAxes -gt 0) { 'ok' } else { 'no' }) 'ok'
    Chk "H2: every declared axis has a convention table row" ([string]$axisRowMiss) '0'
    # (M42-T03) ORDINAL equality, like Part C's SetsEqual -- culture `-eq` would call two axis-name sets
    # equal that the .sh twin's `[ "$a" = "$b" ]` calls different. The `-ne ''` guard (both-empty must
    # be 'no') is unchanged.
    Chk "H3: axis-name sets equal (conventions vs discover README)" $(if ($convAxes -ne '' -and [string]::Equals($convAxes, $readAxes, [System.StringComparison]::Ordinal)) { 'yes' } else { 'no' }) 'yes'
    Chk "H4: control -- bogus axis name (bogus-axis) absent in conventions" (HasAxis $convAxes 'bogus-axis') 'no'
    Chk "H5: control -- bogus axis name (bogus-axis) absent in README" (HasAxis $readAxes 'bogus-axis') 'no'
    # (H10/H11) COVERAGE -- registration is not opt-in. Every job DISCOVERED in the workflow must be
    # registered by some axis row's `job:` token, or declared exempt; otherwise simply staying out of
    # the table buys an exemption from H7/H8 (the side door the M38 review opened by measurement:
    # an unmapped axis naming a nonexistent job still scored 94/0). Nothing is hardcoded -- both the
    # job names and the axis names are discovered.
    $coverHits = 0
    $coverMiss = 0
    foreach ($j in @($ciJobs -split ' ' | Where-Object { $_ -ne '' })) {
        if ((" $axisJobs ").Contains("=$j ")) { $coverHits++; continue }
        if ((" $exemptJobs ").Contains(" $j ")) { continue }
        $coverMiss++
    }

    Chk "H6: table job: token extraction positive control (>0)" $(if ($nAxisJobs -gt 0) { 'ok' } else { 'no' }) 'ok'
    Chk "H7: every job named by the table exists in the workflow" ([string]$axisJobMiss) '0'
    Chk "H8: every job: token sits in a declared axis row (orphans 0)" ([string]$jobTokenOrphan) '0'
    Chk "H9: control -- bogus job name (bogus-job) absent in workflow" (HasAxis $ciJobs 'bogus-job') 'no'
    Chk "H10: coverage scan positive control (>0)" $(if ($coverHits -gt 0) { 'ok' } else { 'no' }) 'ok'
    Chk "H11: every workflow job is registered by an axis row or declared exempt" ([string]$coverMiss) '0'
    Chk "H12: declared axes without a job: token exist, positive control (>0)" $(if ($noJobAxes -gt 0) { 'ok' } else { 'no' }) 'ok'
    Chk "H13: every exempt-declared job exists in the workflow" ([string]$exemptJobMiss) '0'
    # (H14..H16 / M40) `axis:` notation -- extraction positive control + BIDIRECTIONAL set equality.
    # One direction alone is half the job: declared-but-missing-row is already H2's, but a token that
    # exists WITHOUT a declaration (an undeclared row) is caught here for the first time.
    Chk "H14: axis: notation extraction positive control (>0)" $(if ($nAxisTok -gt 0) { 'ok' } else { 'no' }) 'ok'
    Chk "H15: axis: token set == env-axes declaration set" $(if ($convAxisTokens -ne '' -and [string]::Equals($convAxisTokens, $convAxes, [System.StringComparison]::Ordinal)) { 'yes' } else { 'no' }) 'yes'
    Chk "H16: control -- bogus axis notation (bogus-axis) absent in table" (HasAxis $convAxisTokens 'bogus-axis') 'no'
    # (H17) A data row without a notation is prose inside the table. Row count must equal notation
    # count; the row-count positive control keeps 0==0 from passing vacuously.
    Chk "H17a: axis table data-row extraction positive control (>0)" $(if ($nAxisRows -gt 0) { 'ok' } else { 'no' }) 'ok'
    Chk "H18: axis table data-row count == axis: notation count" $(if ($nAxisRows -eq $nAxisRowTok) { 'yes' } else { 'no' }) 'yes'
    }

    # === Part I -- axis state-claim consistency (M42) ==============================
    # Bites the place where the TABLE says an axis is enforced and PROSE says the opposite. Counts are
    # bitten by B1/F1, rosters by C-3/C-4, citations by Part G -- but "two paragraphs assert opposite
    # facts" had no mechanism, and M41 produced THREE such defects in one cycle (two of them of the
    # axis-name class, both missed by two reviews). Single source for the rule, markers and boundary is
    # the axis state-claim consistency section of docs/conventions.md. In short:
    #   POS = the axis table's `axis:` token set (axes whose enforcement cell is alive) -- Part H's set.
    #   NEG = a live doc's BULLET BLOCK carrying both an axis name (inherited from the block head) and a
    #         `state-neg:` marker. Two exclusions: a QUOTED marker (that is the rule being stated, not a
    #         claim) and any line carrying a `state-past:` marker (history narration, not today's state).
    # The markers are DECLARED BY THE CONVENTION and only read here -- a data-driven check with no Korean
    # literal in this script, so the byte>127=0 rule holds (same shape as F2/G4/site-includes).
    # The SHAPE of a declaration line is the discriminator: a bullet, then IMMEDIATELY the key wrapped
    # in backticks (- `state-neg:` ...). A prose mention (- **rule**: ... `state-neg:` ...) does not put
    # the key at the head of the line. Those two lines are exactly what the convention calls the SOLE
    # declaration site, and both the extraction and the uniqueness check (I7..I9) read the SAME line.
    # Blank class is [ \t] -- space and tab, nothing else. The .sh twin reaches the same width by NOT
    # using a character class at all: its decl_lines is an awk LITERAL comparison (walk spaces/tabs, then
    # '-', then spaces/tabs, then the key). Two earlier revisions of this comment were wrong about that
    # twin -- first claiming a bare [[:blank:]] matched this "exactly" (it does not: under a UTF-8 locale
    # glibc's [[:blank:]] also eats U+1680 / U+2003 / U+205F / U+3000, so the same tree split 136/0 here
    # vs 135/1 there under C.UTF-8, the Ubuntu CI default), then claiming an LC_ALL=C pin on that grep
    # (the grep is gone). Describe the twin as it is, or do not describe it. (\s / [[:space:]] would
    # differ again, in both directions.)
    # `-cmatch`, NOT `-match`: PowerShell's `-match` is CASE-INSENSITIVE by default, so a case variant
    # of the key (`- ``State-Neg:`` ...`) counted as a declaration line here while the .sh twin's
    # case-sensitive grep did not -- same tree, 132/0 in sh vs 131/1 here (M42 review issue 4). Every
    # other comparison on this key is ordinal, so the case-sensitive answer is the correct one.
    if (PartOn 'I') {
    $negMarks = @(MarkersOf 'state-neg:')
    $pastMarks = @(MarkersOf 'state-past:')
    }
    # POS set = ONLY axes whose enforcement cell is alive. Using every `axis:` token would turn the
    # convention's own MANDATED honest notation (an axis with no enforcement is written with a
    # state-neg marker) into a contradiction, so that axis's own table row would FAIL (measured in
    # review). Keep the runner exactly as wide as the convention describes.
    function LiveAxes() {
        $out = @()
        $raw = ReadUtf8 $CONV
        if ($null -eq $raw) { return $out }
        foreach ($line in ($raw -split "`r?`n")) {
            if (-not $line.StartsWith('|', [System.StringComparison]::Ordinal)) { continue }
            $cols = $line -split '\|'
            if ($cols.Count -lt 5) { continue }
            $m = [regex]::Match($cols[1], 'axis:([a-z][a-z-]*)')
            if (-not $m.Success) { continue }
            $cell = $cols[3] -replace '[ \t\r]', ''
            if ($cell -eq '') { continue }
            $dead = $false
            foreach ($n in $negMarks) { if ($n -ne '' -and $cell.Contains($n)) { $dead = $true; break } }
            if (-not $dead) { $out += $m.Groups[1].Value }
        }
        return @(OrdinalSortUnique $out)   # sh twin is `LC_ALL=C sort -u`; culture sort would split them
    }
    if (PartOn 'I') {
    $axNames = @(LiveAxes)
    }
    function ContraOf($path) {
        $out = @()
        $raw = ReadUtf8 $path
        if ($null -eq $raw) { return $out }
        $cur = New-Object 'System.Collections.Generic.HashSet[string]'
        $n = 0
        foreach ($line in ($raw -split "`r?`n")) {
            $n++
            $flat = $line -replace '[ \t\r]', ''
            if ($line.StartsWith('- ', [System.StringComparison]::Ordinal) -or
                $line.StartsWith('#', [System.StringComparison]::Ordinal) -or
                $line.StartsWith('|', [System.StringComparison]::Ordinal)) { $cur.Clear() }
            foreach ($a in $axNames) { if ($a -ne '' -and $flat.Contains($a)) { [void]$cur.Add($a) } }
            if ($flat.Contains('state-neg:') -or $flat.Contains('state-past:')) { continue }
            $hit = ''
            foreach ($m in $negMarks) { if ($m -ne '' -and $flat.Contains($m)) { $hit = $m; break } }
            if ($hit -eq '') { continue }
            if ($flat.Contains('"' + $hit + '"')) { continue }
            $past = $false
            foreach ($m in $pastMarks) { if ($m -ne '' -and $flat.Contains($m)) { $past = $true; break } }
            if ($past) { continue }
            foreach ($a in $cur) { $out += ($a + ':' + $n) }
        }
        return $out
    }
    # (I1) if the markers cannot be read every assertion below passes 0==0 VACUOUSLY -- bite extraction first.
    if (PartOn 'I') {
    Chk "I1: state-neg marker extraction positive control (>0)" $(if ($negMarks.Count -gt 0) { 'ok' } else { 'no' }) 'ok'
    # (I1b) the POS set needs its own positive control: if the table layout shifts and the enforcement
    # cell stops being extracted, POS goes empty and I2 passes VACUOUSLY (0==0). H14 bites the `axis:`
    # token set, not this derived subset.
    Chk "I20: live-enforcement axis extraction positive control (>0)" $(if ($axNames.Count -gt 0) { 'ok' } else { 'no' }) 'ok'
    # (I2) the real check. On failure NAME the axis, file and line -- a count alone does not say where.
    $contra = @()
    foreach ($p in (LivingDocs)) {
        foreach ($h in (ContraOf $p)) { $contra += $h; Write-Host ("  -> axis-state contradiction: " + $h + " (" + (Split-Path $p -Leaf) + ")") }
    }
    Chk "I2: no axis state-claim contradiction in live docs" ([string]$contra.Count) '0'
    # (I3~I6) controls -- an injected contradiction is caught; the three deliberately excluded shapes are not.
    $iAx = if ($axNames.Count -gt 0) { $axNames[0] } else { '' }
    $iNeg = if ($negMarks.Count -gt 0) { $negMarks[0] } else { '' }
    $iPast = if ($pastMarks.Count -gt 0) { $pastMarks[0] } else { '' }
    $noBom = New-Object System.Text.UTF8Encoding($false)
    $fxIn = Join-Path $sbx 'contra-inject.md'
    $fxQt = Join-Path $sbx 'contra-quoted.md'
    $fxPa = Join-Path $sbx 'contra-past.md'
    $fxNt = Join-Path $sbx 'contra-notarget.md'
    [System.IO.File]::WriteAllText($fxIn, ('- **`' + $iAx + '` axis**: ' + $iNeg + "`n"), $noBom)
    [System.IO.File]::WriteAllText($fxQt, ('- **`' + $iAx + '` axis**: "' + $iNeg + '"' + "`n"), $noBom)
    [System.IO.File]::WriteAllText($fxPa, ('- **`' + $iAx + '` axis**: ' + $iNeg + $iPast + "`n"), $noBom)
    [System.IO.File]::WriteAllText($fxNt, ('- no axis name here: ' + $iNeg + "`n"), $noBom)
    Chk "I3: control -- injected axis state contradiction is caught" ([string](@(ContraOf $fxIn)).Count) '1'
    Chk "I4: control -- a QUOTED marker (the rule itself) is not a claim" ([string](@(ContraOf $fxQt)).Count) '0'
    Chk "I5: control -- history narration (past marker) is not a claim" ([string](@(ContraOf $fxPa)).Count) '0'
    Chk "I6: control -- a marker with no target axis is not a claim" ([string](@(ContraOf $fxNt)).Count) '0'

    # (I7~I9) DECLARATION-SITE UNIQUENESS -- the convention says "the two lines below are the sole
    # declaration site of the markers", but until now both runners simply took the FIRST line where the
    # key appeared, so nothing bit that sentence (M42 review minor 8). Zero lines means the declaration
    # is gone (extraction goes empty); two or more means the site has SPLIT and which line wins depends
    # on the runner implementation -- both FAIL. These bite WHICH LINE is read; I10..I13 below bite HOW
    # THAT LINE IS SPLIT. An earlier revision claimed here that "which edit is loud and which is silent
    # stops being luck" -- that was FALSE (a trailing tab and an NBSP were still silent, M42 review
    # blocker 1). What holds now: any character in the separator set below makes BOTH shells red. The
    # marker alphabet itself (which characters may form a marker) is still NOT bitten.
    # control -- a prose mention is not a declaration site. The fixture is ASCII-only and the .sh twin
    # writes the very same three lines, so it is immediately visible whether both shells count the same.
    $fxDc = Join-Path $sbx 'contra-decl.md'
    [System.IO.File]::WriteAllText($fxDc, (
        '- `state-neg:` alpha beta' + "`n" +
        '- **rule**: the `state-neg:` marker is declared above and only mentioned here' + "`n" +
        'a prose line mentioning `state-neg:` in the middle' + "`n"), $noBom)
    Chk "I9: control -- a prose mention is not a declaration site" (DeclCount $fxDc 'state-neg:') '1'

    # (I10~I13) THE SEPARATOR ON A DECLARATION LINE IS A SINGLE ASCII SPACE (M42 review blocker 1).
    # Matching the two split widths is not enough: a character outside BOTH widths kills a marker in
    # BOTH shells and I2 goes back to passing 0==0. So the width is matched (MarkersOf) AND every other
    # separator is forbidden here. I12/I13 prove the ban is not vacuous. The fixtures are written from
    # ASCII SOURCE ([char] escapes) and the .sh twin writes the very same bytes via printf octal.
    $fxTab = Join-Path $sbx 'contra-sep-tab.md'
    $fxNbsp = Join-Path $sbx 'contra-sep-nbsp.md'
    [System.IO.File]::WriteAllText($fxTab, ('- `state-neg:` alpha' + [char]0x0009 + 'beta' + "`n"), $noBom)
    [System.IO.File]::WriteAllText($fxNbsp, ('- `state-neg:` alpha' + [char]0x00A0 + 'beta' + "`n"), $noBom)
    Chk "I12: control -- a TAB separator is caught" (BadSeps $fxTab 'state-neg:') '1'
    Chk "I13: control -- an NBSP separator is caught" (BadSeps $fxNbsp 'state-neg:') '1'
    }

    # (I14~I15) READ THE SEPARATOR SET FROM THE CONVENTION AND CHECK THIS IMPLEMENTATION AGAINST IT
    # (M42 rework 3). The set lives in three media -- Korean names in the convention, octal bytes in the
    # .sh twin, \uXXXX here -- so no string comparison closes it, and "we read it and they matched" was
    # WRONG THREE ROUNDS RUNNING. Now the convention's `sep-cps:` line is the single source and each
    # runner builds its own fixture per code point. Crucially this runs the WHOLE extraction pipeline,
    # not just the pattern: M42 review blocker 1 was a character that sat in the set but was stripped
    # upstream, so a pattern-only comparison could not see it.
    function SepHits($cps) {
        $h = 0
        $f = Join-Path $sbx 'contra-sep-cp.md'
        foreach ($x in $cps) {
            $ch = [char]::ConvertFromUtf32([Convert]::ToInt32($x, 16))
            [System.IO.File]::WriteAllText($f, ('- `state-neg:` alpha' + $ch + 'beta' + "`n"), $noBom)
            $h += [int](BadSeps $f 'state-neg:')
        }
        return $h
    }
    if (PartOn 'I') {
    $sepCps = @(MarkersOf 'sep-cps:')
    $sepOkCps = @(MarkersOf 'sep-ok-cps:')
    # (I16~I19) THE SAME GUARDS THE OTHER DECLARATION KEYS ALREADY CARRY (M42 review blocker 1).
    # I14/I15 READ the declaration to check this implementation -- so if the declaration disappears the
    # set is empty and I14 passes 0 == 0. Measured: deleting the `sep-cps:` line left all four
    # environments green at 140/0. I1/I1b/G6/F4 all guard against exactly this, and I7/I8 additionally
    # pin declaration-line uniqueness for the other two keys. Extraction (>0) and uniqueness (exactly 1).
    Chk "I16: sep-cps extraction positive control (>0)" $(if ($sepCps.Count -gt 0) { 'ok' } else { 'no' }) 'ok'
    Chk "I17: sep-ok-cps extraction positive control (>0)" $(if ($sepOkCps.Count -gt 0) { 'ok' } else { 'no' }) 'ok'
    Chk "I14: every separator the convention declares is caught" ([string](SepHits $sepCps)) ([string]$sepCps.Count)
    Chk "I15: control -- an allowed character is not caught" ([string](SepHits $sepOkCps)) '0'
    }

    # === Part J (M48) -- variable-name boundary in runner sources =========
    # When a multi-byte character follows `$name` directly, SHELLS DISAGREE ON WHERE THE NAME ENDS.
    # bash 5.2 and dash on this machine stop the name there, but the bash 3.2 that macOS ships as `sh`
    # PULLS THE FOLLOWING BYTES INTO THE NAME and `set -u` kills the runner with "unbound variable".
    # On the v2.19.1 release PR only `posix (macos-latest)` went red -- all four local environments and
    # the ubuntu CI leg were green (the single source for those numbers is docs/reports/debug-2.md; they
    # are NOT copied here). A class that stays green locally forever has to be bitten by a machine, not
    # by a pair of eyes. There is exactly one fix: brace the name to make the boundary explicit.
    #
    # DISCOVERY SPEC -- THE ONE DEFINITION BOTH COPIES IMPLEMENT: every regular file at any depth under
    # $ROOT/tests and $ROOT/hooks whose name ends in '.sh' or '.ps1', where (1) the extension compares
    # CASE-SENSITIVELY ('.SH' / '.PS1' are NOT discovered), (2) HIDDEN items are included, (3)
    # directories are not counted. This is the SAME spec Ps1FilesIn already implements, widened to two
    # extensions -- this part does not invent a second spec. What F7 bites with a fixture is Ps1FilesIn,
    # NOT the RunnerSrcFilesIn this part uses; J6 closes that gap with its own fixture (M48 rework 1).
    #
    # VERDICT: (1) a line whose first non-blank character (ASCII space/tab only) is '#' is a COMMENT and
    # is not judged -- in the M48-T01 measurement ALL five raw matches were comments, and one of them is
    # the comment that EXPLAINS this very rule, so without the exclusion the place that writes the rule
    # down goes red for violating it. (2) on the remaining lines, '$' + name-start [A-Za-z_] + name-rest
    # [A-Za-z0-9_]* followed immediately by a byte > 127 is a violation. (3) the braced form cannot match
    # STRUCTURALLY, because the character after '$' is '{' -- that is the core property of this verdict
    # and J5 bites it. CR (byte 13) is ignored, matching the twin's `tr -d` seat.
    #
    # BOUNDARY (the convention states the same sentence): the verdict is STATIC, so commands assembled
    # through variables or `eval` are invisible to it. Comment lines never execute, so they are not a
    # defect and are excluded.
    #
    # THE VERDICT LIVES IN ONE FUNCTION -- the real scan (J3) and both fixture controls (J4, J5) call it.
    # M46's F16 re-implemented its verdict inline and became a tautology; the convention now requires
    # this shape.
    #
    # ASCII-ONLY SOURCE: the byte range is assembled from CODE POINTS, exactly as $CAP_UNIT and the Uni
    # helper do. Bytes are read raw and mapped 1:1 onto U+0000..U+00FF through ISO-8859-1, so the .NET
    # regex class [U+0080-U+00FF] is BYTE-EQUIVALENT to the twin's octal [\200-\377] under LC_ALL=C.
    # Matching is done with -cmatch (case-sensitive), which is what `grep -E` does on the other side.
    if (PartOn 'J') {
    $LATIN1 = [System.Text.Encoding]::GetEncoding(28591)
    $VARBOUND_RE = '\$[A-Za-z_][A-Za-z0-9_]*[' + [char]0x0080 + '-' + [char]0x00FF + ']'
    }
    function RunnerSrcFilesIn($dir) {
        if (-not (Test-Path $dir)) { return @() }
        return @(Get-ChildItem -Path $dir -Recurse -Force -File | Where-Object {
            $_.Name.EndsWith('.sh', [System.StringComparison]::Ordinal) -or
            $_.Name.EndsWith('.ps1', [System.StringComparison]::Ordinal) })
    }
    # THE SCAN ROOTS ARE DECLARED IN ONE PLACE below. What J6 bites is RunnerSrcFilesIn (the spec for a
    # single directory), so WHICH ROOTS GET WALKED is invisible to that case -- and that is exactly the
    # hole the M48 round-0 review measured (drop 'hooks' from the roots and both copies stayed green);
    # round 1's J6 did not close that axis either. So J1 asks the question PER ROOT: delete a root and
    # the composite loses a slot, which no longer equals the expected value.
    if (PartOn 'J') {
    $VARBOUND_ROOTS = @('tests', 'hooks')
    }
    function RunnerSrcFiles() {
        $acc = @()
        foreach ($vbRoot in $VARBOUND_ROOTS) { $acc += @(RunnerSrcFilesIn (Join-Path $ROOT $vbRoot)) }
        return $acc
    }
    function VarBoundRootProbe() {   # -> 'ok'/'no' per root, joined with '/'
        $acc = @()
        foreach ($vbRoot in $VARBOUND_ROOTS) {
            $acc += $(if ((@(RunnerSrcFilesIn (Join-Path $ROOT $vbRoot))).Count -gt 0) { 'ok' } else { 'no' })
        }
        return ($acc -join '/')
    }
    function VarBoundLines($path) {   # raw bytes -> Latin-1 chars -> lines, CR dropped
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { return @() }
        $text = $LATIN1.GetString([System.IO.File]::ReadAllBytes($path))
        return @($text.Replace([string][char]13, '') -split "`n")
    }
    function VarBoundScanIn($path) {  # violating lines -> "path:lineno"
        $out = @(); $i = 0
        foreach ($l in (VarBoundLines $path)) {
            $i++
            if (IsCommentLine $l) { continue }
            if ($l -cmatch $VARBOUND_RE) { $out += ("{0}:{1}" -f $path, $i) }
        }
        return $out
    }
    function VarBoundProbe($path) {   # "<raw matches>/<violations>" -- before AND after comment exclusion
        $raw = 0
        foreach ($l in (VarBoundLines $path)) { if ($l -cmatch $VARBOUND_RE) { $raw++ } }
        return ("{0}/{1}" -f $raw, (@(VarBoundScanIn $path)).Count)
    }
    # CONSUME THROUGH A SERIALIZED LIST, exactly as the twin does. Iterating the discovery result directly
    # and comparing that count with a fresh enumeration is an IDENTITY, not a control -- it cannot go red
    # on any input (F6 lived in that state once).
    function VarBoundScan() {         # -> @(checked, bad)
        $list = Join-Path $sbx 'runnersrc.txt'
        [System.IO.File]::WriteAllLines($list, @(RunnerSrcFiles | ForEach-Object { $_.FullName }),
            (New-Object System.Text.UTF8Encoding($false)))
        $checked = 0; $bad = 0
        foreach ($p in [System.IO.File]::ReadAllLines($list)) {
            if ([string]::IsNullOrEmpty($p)) { continue }
            if (-not (Test-Path -LiteralPath $p -PathType Leaf)) { continue }
            $checked++
            $bad += (@(VarBoundScanIn $p)).Count
        }
        return @($checked, $bad)
    }
    if (PartOn 'J') {
    $vbScan = VarBoundScan
    $vbFound = (@(RunnerSrcFiles)).Count
    if ([string]$vbScan[1] -ne '0') {
        foreach ($vbPath in [System.IO.File]::ReadAllLines((Join-Path $sbx 'runnersrc.txt'))) {
            foreach ($vbHit in (VarBoundScanIn $vbPath)) { Write-Host ("  -> variable name boundary, brace it: " + $vbHit) }
        }
    }
    # (J1) discovery positive control -- if discovery returns nothing, everything below passes 0 == 0.
    Chk "J1: runner source discovery positive control (>0 per root)" (VarBoundRootProbe) 'ok/ok'
    # (J2) discovery vs consumption -- the axis J1 cannot see ("discovery returned everything and
    # consumption dropped it all"). Consumption re-reads the SERIALIZED list; this compares it against a
    # FRESH enumeration, so anything that loses a path splits the two numbers (same shape as F6).
    Chk "J2: files scanned == files discovered" ([string]$vbScan[0]) ([string]$vbFound)
    # (J3) the prohibition itself -- live violations are 0 (measured in M48-T01), which is exactly why the
    # two fixture controls below exist.
    Chk "J3: no variable-name boundary violation in runner sources" ([string]$vbScan[1]) '0'
    # (J4/J5) fixture controls. THE FIXTURES ARE ASSEMBLED FROM BYTES IN THE SANDBOX: writing the
    # offending string as a literal in this source would make the check BITE ITSELF (M45's F12/F13 stepped
    # on that seat and had to declare an exemption; here it is closed by not putting those bytes in the
    # source at all). The fixtures must live under the sandbox and never under tests/ or hooks/, or they
    # join the discovery set and J3 goes red. The planted byte is U+AC74 (UTF-8 EA B1 B4) -- the SAME
    # bytes the .sh twin writes with octal escapes.
    $KOBYTES = [byte[]](0xEA, 0xB1, 0xB4)
    $LFBYTE = [byte[]](0x0A)
    }
    function AsciiBytes([string]$s) { return [System.Text.Encoding]::ASCII.GetBytes($s) }
    if (PartOn 'J') {
    $varFx1 = Join-Path $sbx 'varfx1.sh'
    [System.IO.File]::WriteAllBytes($varFx1,
        [byte[]]((AsciiBytes 'echo "x $NANN') + $KOBYTES + (AsciiBytes ' y"') + $LFBYTE))
    Chk "J4: control -- a planted boundary violation is caught" ([string](@(VarBoundScanIn $varFx1)).Count) '1'
    # (J5) two axes in one case -- in the expected '1/0' the first field is the RAW match count and the
    # second is the verdict. (1) the braced line cannot match structurally, so the only raw match is the
    # comment line (a leading 2 means the brace property broke) and (2) that one match disappears through
    # the comment exclusion (a trailing 1 means the comment exclusion died). The trailing field alone
    # would stay 0 even if the scan died outright, so the leading field is what keeps this non-vacuous.
    $varFx0 = Join-Path $sbx 'varfx0.sh'
    [System.IO.File]::WriteAllBytes($varFx0,
        [byte[]]((AsciiBytes 'echo "x ${NANN}') + $KOBYTES + (AsciiBytes ' y"') + $LFBYTE +
                 (AsciiBytes '#  note $NANN') + $KOBYTES + (AsciiBytes ' tail') + $LFBYTE))
    Chk "J5: control -- braced form and comment lines are not caught" (VarBoundProbe $varFx0) '1/0'
    }
    # (J6) BITE THE DISCOVERY SPEC WITH A FIXTURE (M48 rework 1 -- review recommendation 3). J2 measures
    # discovery and consumption with the SAME function, so nothing bit the spec itself.
    # WHAT J6 BITES IS THE SPEC FOR ONE DIRECTORY, NOT WHICH ROOTS GET WALKED -- the round-0 hole
    # (drop 'hooks' from the roots and it goes 24 -> 22 files with both copies green) is closed by J1
    # asking PER ROOT, not by this case. Run RunnerSrcFilesIn over a sandbox tree exactly as F7 runs
    # Ps1FilesIn
    # and compare SORTED BASENAMES rather than a count: dropping the hidden file (-1) while adding an
    # uppercase one (+1) cancels out to the same count, which is why F7 looks at names.
    # Hidden is expressed the way EACH PLATFORM expresses it, exactly as Ps1DiscFixture does: a leading
    # dot on POSIX, plus the Hidden attribute where that exists.
    function RunnerDiscFixture() {
        $d = Join-Path $sbx 'runnerdisc'
        if (Test-Path $d) { Remove-Item $d -Recurse -Force }
        New-Item -ItemType Directory -Path (Join-Path $d 'sub') -Force | Out-Null
        New-Item -ItemType Directory -Path (Join-Path $d 'dir.ps1') -Force | Out-Null   # a DIRECTORY
        New-Item -ItemType Directory -Path (Join-Path $d 'dir.sh') -Force | Out-Null    # a DIRECTORY
        foreach ($rdName in 'a.sh', 'b.SH', 'c.PS1', '.hidden.ps1', 'sub\d.ps1') {
            [System.IO.File]::WriteAllText((Join-Path $d $rdName), '',
                (New-Object System.Text.UTF8Encoding($false)))
        }
        try { (Get-Item -LiteralPath (Join-Path $d '.hidden.ps1') -Force).Attributes = 'Hidden' } catch { }
        return $d
    }
    function RunnerDiscSpec($dir) {
        $names = @(RunnerSrcFilesIn $dir | ForEach-Object { $_.Name })
        [Array]::Sort($names, [System.StringComparer]::Ordinal)
        return ($names -join '|')
    }
    if (PartOn 'J') {
    Chk "J6: control -- the discovery spec bitten by a fixture (case, hidden, directories)" `
        (RunnerDiscSpec (RunnerDiscFixture)) '.hidden.ps1|a.sh|d.ps1'
    }

    # === Part K (M48) -- shared harness controls, checked against a list ===
    # A NEW HARNESS DROPS A CONTROL THE EXISTING ONES ALL HAVE -- all three M47 returns were of that
    # class, and a human did that comparison by hand every round. The single source is the conventions
    # section on the shared controls a new harness must carry; this part only READS its declaration block.
    #
    # DECLARATION EXTRACTION SPEC: a line that starts with '<!-- harness-control: ' and ends with ' -->'.
    # Fields are separated by ' :: ' (blank, colon colon, blank) in the order <name>, <sh token>,
    # <ps1 token>, <comma-separated exemptions>. TOKENS ARE COMPARED AS FIXED STRINGS, never as regexes --
    # the values contain '$', '{' and a quote, which a regex would read as syntax. '-' means "not required
    # in that shell" and 'none' means "no exemption". A declaration line must carry ALL FOUR FIELDS with
    # NONE OF THEM EMPTY (K2's trailing field) -- an empty fourth field cannot tell "no exemption" from
    # "forgot to write it", which leaves the convention's "never leave it blank" unenforced.
    #
    # TOKENS ARE COMPARED ONLY AGAINST NON-COMMENT LINES (M48 rework 1 -- review blocker 2). The predicate
    # is the SAME one Part J uses (IsCommentLine). Counting comments made 'cases:' present in EVERY ONE of
    # the seven harnesses through a copy-pasted comment, so a harness could LOSE ITS ACTUAL COMPARISON
    # CODE and still be judged as carrying the control -- which is why this part failed to stop the very
    # first of the three M47 returns it cites as its reason to exist. After the exclusion the exemption
    # set is UNCHANGED and all seven still carry every control; the single source for those numbers is
    # docs/reports/M48-impl.md.
    #
    # HARNESS DISCOVERY SPEC: a directory DIRECTLY under $ROOT/tests (depth 1) that has BOTH run.sh and
    # run.ps1. A directory with no runner (tests/lib) is not a harness. Dot-named directories are skipped
    # so this matches the POSIX glob on the twin (Get-ChildItem -Directory would otherwise include them --
    # the same divergence Part B's skills/*/SKILL.md glob already had to pin), while -Force keeps
    # attribute-hidden directories IN, which is what the twin's glob does. Order is ordinal on both
    # sides. AS HARNESSES GROW THE TARGET SET GROWS -- that is why the list is never hardcoded.
    #
    # WHY READ A DECLARATION INSTEAD OF CROSS-COMPARING HARNESSES: cross-comparison GOES STALE WITH ITS
    # REFERENCE and cannot tell "all seven dropped it" from "all seven have it". Reading a declaration
    # needs declaration-line uniqueness instead (K2), whose precedents are F14, I18 and I19.
    #
    # SELF-REFERENCE: tests/discover is itself in the target set. It carries all four controls, so there
    # is no paradox and NO SELF-EXCLUSION IS ADDED -- excluding itself would make the check vacuous
    # exactly where it lives.
    #
    # BOUNDARY (the convention states the same sentence): this bites THE PRESENCE OF A TOKEN, not whether
    # the control actually works. Leave the token in place and make it unreachable and this part stays
    # green -- that layer is covered by tests/mutation and by the per-case revert measurement (a human)
    # that the convention requires.
    $HC_DECL_PREFIX = '<!-- harness-control: '
    $HC_DECL_SUFFIX = ' -->'
    function HcLines() {
        return @([System.IO.File]::ReadAllLines($CONV) | Where-Object {
            $_.Length -ge ($HC_DECL_PREFIX.Length + $HC_DECL_SUFFIX.Length) -and
            $_.StartsWith($HC_DECL_PREFIX, [System.StringComparison]::Ordinal) -and
            $_.EndsWith($HC_DECL_SUFFIX, [System.StringComparison]::Ordinal) })
    }
    function HcField([string]$line, [int]$n) {
        $body = $line.Substring($HC_DECL_PREFIX.Length,
            $line.Length - $HC_DECL_PREFIX.Length - $HC_DECL_SUFFIX.Length)
        $f = @($body -split ' :: ')
        if ($n -ge 1 -and $n -le $f.Count) { return $f[$n - 1] } else { return '' }
    }
    # -Force PLUS THE DOT-NAME FILTER IS EXACTLY THE POSIX GLOB on the twin. `for _d in "$1"/*` skips
    # dot-named entries but has NO CONCEPT OF A HIDDEN ATTRIBUTE, so it still sees an attribute-hidden
    # directory; a -Force-less Get-ChildItem here would not, and the two copies would enumerate different
    # sets (containment is always sh > ps1, so a split is fail-loud -- but it is still a split, and the
    # sibling RunnerSrcFilesIn / Ps1FilesIn already carry -Force for the same reason). M48 review issue 7.
    function HarnessDirsIn($dir) {
        if (-not (Test-Path $dir)) { return @() }
        $out = @(Get-ChildItem -Path $dir -Directory -Force | Where-Object {
            -not $_.Name.StartsWith('.', [System.StringComparison]::Ordinal) -and
            (Test-Path -LiteralPath (Join-Path $_.FullName 'run.sh') -PathType Leaf) -and
            (Test-Path -LiteralPath (Join-Path $_.FullName 'run.ps1') -PathType Leaf) } |
            ForEach-Object { $_.FullName })
        [Array]::Sort($out, [System.StringComparer]::Ordinal)
        return $out
    }
    function FileHasToken([string]$path, [string]$tok) {   # FIXED STRING, ordinal, COMMENT LINES SKIPPED
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { return $false }
        foreach ($l in [System.IO.File]::ReadAllLines($path)) {
            if (IsCommentLine $l) { continue }
            if ($l.IndexOf($tok, [System.StringComparison]::Ordinal) -ge 0) { return $true }
        }
        return $false
    }
    # THE VERDICT TAKES THE HARNESS LIST AS A PARAMETER so the real set (K4) and the fixture (K5) run the
    # SAME code (the shape F7's Ps1FilesIn and F16's EntryCapVerdict already use). Measuring a fixture
    # with different code than the code under test proves nothing.
    function HcMissing([string[]]$dirs) {                  # -> "<harness>:<shell>:<control>"
        $out = @()
        foreach ($hd in $dirs) {
            if ([string]::IsNullOrEmpty($hd)) { continue }
            $hn = Split-Path $hd -Leaf
            foreach ($l in (HcLines)) {
                $cn = HcField $l 1; $tsh = HcField $l 2; $tps = HcField $l 3; $tex = HcField $l 4
                if ((',' + $tex + ',').Contains(',' + $hn + ',')) { continue }   # declared exemption
                if ($tsh -ne '-' -and -not (FileHasToken (Join-Path $hd 'run.sh') $tsh)) {
                    $out += ("{0}:sh:{1}" -f $hn, $cn)
                }
                if ($tps -ne '-' -and -not (FileHasToken (Join-Path $hd 'run.ps1') $tps)) {
                    $out += ("{0}:ps1:{1}" -f $hn, $cn)
                }
            }
        }
        return $out
    }
    function HcOrphanExempt([string[]]$dirs) {             # exemptions naming a harness that does not exist
        $names = @($dirs | ForEach-Object { Split-Path $_ -Leaf })
        $out = @()
        foreach ($l in (HcLines)) {
            $tex = HcField $l 4
            if ($tex -eq 'none') { continue }
            foreach ($e in @($tex -split ',')) {
                if ([string]::IsNullOrEmpty($e)) { continue }
                $hit = $false
                foreach ($n in $names) {
                    if ([string]::Equals($n, $e, [System.StringComparison]::Ordinal)) { $hit = $true }
                }
                if (-not $hit) { $out += $e }
            }
        }
        return $out
    }
    function HcWellFormed([string]$line) {   # exactly four fields, none of them empty
        $body = $line.Substring($HC_DECL_PREFIX.Length,
            $line.Length - $HC_DECL_PREFIX.Length - $HC_DECL_SUFFIX.Length)
        $fields = @($body -split ' :: ')
        if ($fields.Count -ne 4) { return $false }
        foreach ($hcFld in $fields) { if ([string]::IsNullOrEmpty($hcFld)) { return $false } }
        return $true
    }
    if (PartOn 'K') {
    $hcDecls = @(HcLines)
    $harnessList = @(HarnessDirsIn (Join-Path $ROOT 'tests'))
    # ordinal dedup of the control names (a bare Sort-Object is banned and its uniqueness would be
    # culture-sensitive anyway; this sorts with an ordinal comparer and counts the runs).
    $hcNames = @($hcDecls | ForEach-Object { HcField $_ 1 })
    [Array]::Sort($hcNames, [System.StringComparer]::Ordinal)
    # NOTE: never bind a script-scope loop variable named $n here -- PowerShell variable names are
    # case-insensitive, so $n and the command-skill count $N are the SAME variable (measured: the result
    # line printed a control name instead of the count).
    $hcUniq = 0; $hcPrev = $null
    foreach ($hcNm in $hcNames) {
        if ($null -eq $hcPrev -or -not [string]::Equals([string]$hcNm, [string]$hcPrev, [System.StringComparison]::Ordinal)) { $hcUniq++ }
        $hcPrev = $hcNm
    }
    $hcWell = 0
    foreach ($hcDl in $hcDecls) { if (HcWellFormed $hcDl) { $hcWell++ } }
    $hcMiss = @(HcMissing $harnessList)
    foreach ($hcMissLine in $hcMiss) { Write-Host ("  -> harness control token missing: " + $hcMissLine) }
    # (K1) declaration extraction positive control -- if the block disappears the loop below never runs
    # and everything passes 0 == 0.
    Chk "K1: harness-control declaration extraction positive control (>0)" $(if ($hcDecls.Count -gt 0) { 'ok' } else { 'no' }) 'ok'
    # (K2) declaration NAME UNIQUENESS plus DECLARATION SHAPE (checklist item 2). A COMPOUND EXPECTATION:
    # the leading field is the unique-name count (two rows with one name and a single line of prose
    # rewrites the whole list) and the trailing field is the number of lines that carry all four fields
    # with none of them empty. Without the trailing field an EMPTY fourth field behaves EXACTLY like
    # 'none', leaving the convention's "never leave it blank" unenforced (M48 review issue 8).
    Chk "K2: control name uniqueness + declaration line shape (four fields, none empty)" `
        ("{0}/{1}" -f $hcUniq, $hcWell) ("{0}/{1}" -f $hcDecls.Count, $hcDecls.Count)
    # (K3) harness discovery positive control -- if discovery returns nothing K4 passes vacuously.
    Chk "K3: harness discovery positive control (>0)" $(if ($harnessList.Count -gt 0) { 'ok' } else { 'no' }) 'ok'
    # (K4) the check itself -- every (harness x shell) pair that is not exempt carries its token.
    Chk "K4: no missing control token across harness x shell (exemptions aside)" ([string]$hcMiss.Count) '0'
    }
    # (K5) fixture control -- live misses are 0, so this is what keeps K4 from being vacuous. In the
    # expected '1/caught' the first field bites the DISCOVERY SPEC (a decoy directory with only one runner
    # is not a harness) and the second bites the VERDICT. The fixture harness carries EVERY DECLARED TOKEN
    # BUT ONLY INSIDE COMMENTS, so this case now bites "token missing" AND "token in a comment only" --
    # revert the comment exclusion and the trailing field flips to 'missed'. The comment lines are DERIVED
    # FROM THE DECLARATION BLOCK rather than written as literals: a literal here would put those tokens on
    # a CODE line of this very runner and loosen its own self-check (the same discipline that keeps J4/J5
    # from putting their bytes in the source).
    function HcFixture() {
        $d = Join-Path $sbx 'hcfix'
        if (Test-Path $d) { Remove-Item $d -Recurse -Force }
        New-Item -ItemType Directory -Path (Join-Path $d 'zz-fake') -Force | Out-Null
        New-Item -ItemType Directory -Path (Join-Path $d 'zz-decoy') -Force | Out-Null
        $enc = New-Object System.Text.UTF8Encoding($false)
        $fkSh = @(); $fkPs = @()
        foreach ($hcFl in (HcLines)) {
            $fkTsh = HcField $hcFl 2; $fkTps = HcField $hcFl 3
            if ($fkTsh -ne '-') { $fkSh += ('# ' + $fkTsh + ' in a comment only') }
            if ($fkTps -ne '-') { $fkPs += ('# ' + $fkTps + ' in a comment only') }
        }
        $fkSh += 'echo hello'
        $fkPs += 'Write-Host hello'
        [System.IO.File]::WriteAllText((Join-Path $d 'zz-fake/run.sh'),
            (($fkSh -join "`n") + "`n"), $enc)
        [System.IO.File]::WriteAllText((Join-Path $d 'zz-fake/run.ps1'),
            (($fkPs -join "`n") + "`n"), $enc)
        [System.IO.File]::WriteAllText((Join-Path $d 'zz-decoy/run.sh'), "echo hello`n", $enc)   # no run.ps1
        return $d
    }
    if (PartOn 'K') {
    $hcFixDirs = @(HarnessDirsIn (HcFixture))
    $hcFixR = if ((@(HcMissing $hcFixDirs)).Count -gt 0) { 'caught' } else { 'missed' }
    Chk "K5: control -- a comment-only-token fixture harness is caught by the same function" `
        ("{0}/{1}" -f $hcFixDirs.Count, $hcFixR) '1/caught'
    # (K6) exemption freshness -- a name in the exemption list must be a REAL harness. Rename or drop a
    # harness and the exemption is orphaned, quietly loosening that control (same layer as Part H's
    # exemption-freshness case).
    Chk "K6: every exempted name is a real harness (orphans 0)" ([string](@(HcOrphanExempt $harnessList)).Count) '0'
    }

    # (K7-K25, M88 rf-112) COMMON-CONTROL JUDGMENT NAMES AND THEIR CASES -- the "enforcement" item of the conventions section on the
    # common controls a new harness must carry is no longer a prose list but hc-asks: / hc-ask-cases: / hc-ask-from:. Declaration hygiene
    # (K7-K9, K11-K15) comes from registry rows, the mapping (K16-K19) calls the Ak* bodies above with Part K, and the controls
    # (K20-K25) ask, as a DELTA, whether a verdict moves by one on a conventions copy / synthetic runner (control-reads-delta). The block
    # used to sit apart from the other Part K cases because it had to follow the Ak* definitions; M93 hoisted Ak* into the shared-helper block and moved it into the Part K block.
    $HCA_KEY = 'hc-asks:'
    $HCC_KEY = 'hc-ask-cases:'
    $HCF_KEY = 'hc-ask-from:'
    # addname: one more judgment name / droppair: the first pair removed from the mapping / nocase: a pair naming a missing case /
    # unknown: a pair naming an undeclared judgment. (droppair: see the selection note below.)
    function HcFixture([string]$mode) {
        $f = Join-Path $sbx ('conv-hc-' + $mode + '.md')
        $bt = [string][char]0x60
        $ka = '- ' + $bt + $HCA_KEY + $bt; $kc = '- ' + $bt + $HCC_KEY + $bt
        # droppair removes the FIRST PAIR WHOSE CASE APPEARS ONCE in the mapping -- removing the front pair does not move the control when
        # that case is also on another pair (M88 reversal measurement).
        $ps = @(AkPairs $HCC_KEY); $cnt = @{}
        foreach ($x in $ps) { $k = FlPairMark $x; if ($cnt.ContainsKey($k)) { $cnt[$k]++ } else { $cnt[$k] = 1 } }
        # ...and that case must exist in the sh runner -- dropping a pair naming a missing case does not move the unmapped count.
        $ids = OrdSet @(AkCaseIds 'K' $RUN_SH)
        $p1 = ' ' + (@($ps | Where-Object { $cnt[(FlPairMark $_)] -eq 1 -and $ids.Contains((FlPairMark $_)) }) | Select-Object -First 1); $n1 = @(DnNames $HCA_KEY) | Select-Object -First 1
        $ws = [char[]]@([char]0x20, [char]0x09)
        $out = foreach ($l in [System.IO.File]::ReadAllLines($CONV)) {
            $t = $l.TrimStart($ws)
            if ($mode -eq 'addname' -and $t.StartsWith($ka, [System.StringComparison]::Ordinal)) { $l = $l + ' hc-zz-add' }
            if ($t.StartsWith($kc, [System.StringComparison]::Ordinal)) {
                if ($mode -eq 'droppair') { $s = $l + ' '; $i = $s.IndexOf($p1 + ' ', [System.StringComparison]::Ordinal); if ($i -ge 0) { $s = $s.Substring(0, $i) + $s.Substring($i + $p1.Length) }; $l = $s.Substring(0, $s.Length - 1) }
                if ($mode -eq 'nocase') { $l = $l + ' ' + $n1 + '=K999' }
                if ($mode -eq 'unknown') { $l = $l + ' hc-zz-unknown=K1' }
            }
            $l
        }
        [System.IO.File]::WriteAllLines($f, [string[]]@($out), (New-Object System.Text.UTF8Encoding($false)))
        return $f
    }
    # ids: one commented, one indented, one other-part and one suffixed case / suffix-sh, suffix-ps1: one unmapped suffixed case only.
    function HcRunnerFixture([string]$mode) {
        $f = Join-Path $sbx ('runner-hc-' + $mode + '.txt')
        $q = [string][char]0x22
        if ($mode -eq 'ids') { $lines = @(('# chk ' + $q + 'K30: commented' + $q), ('    chk ' + $q + 'K99: indented' + $q), ('chk ' + $q + 'N1: other part' + $q), ('    # Chk ' + $q + 'K31: commented' + $q), ('chk ' + $q + 'K98b: suffixed' + $q), 'K|K97|count|CONV|zz:|registry row', 'N|N96|count|CONV|zz:|other-part registry row') }
        elseif ($mode -eq 'suffix-ps1') { $lines = @('    Chk ' + $q + 'K98b: suffixed' + $q) }
        else { $lines = @('chk ' + $q + 'K98b: suffixed' + $q) }
        [System.IO.File]::WriteAllLines($f, [string[]]$lines, (New-Object System.Text.UTF8Encoding($false)))
        return $f
    }
    if (PartOn 'K') {
    Chk "K10: common-control judgment name / mapping / start-case extraction positive control" $(if (@(DnNames $HCA_KEY).Count -ge 1 -and @(AkPairs $HCC_KEY).Count -ge 1 -and (AkFrom $HCF_KEY 'K') -ne '') { 'ok' } else { 'no' }) 'ok'
    Chk "K16: main check - every common-control judgment name has a mapped case" (AkAskNoCase $HCA_KEY $HCC_KEY) '0'
    Chk "K17: main check - every name in the mapping is in hc-asks" (AkAskUnknown $HCA_KEY $HCC_KEY) '0'
    Chk "K18: main check - every mapped case exists as a case line in both runners" (AkCaseMissing $HCC_KEY 'K') '0'
    Chk "K19: main check - every case of this axis (hc-ask-from and above) is in the mapping" (AkCaseUnmapped $HCC_KEY $HCF_KEY 'K') '0'
    Chk "K20: control - a conventions copy with one more judgment name adds one name without a case" ([string]([int](AkAskNoCase $HCA_KEY $HCC_KEY (HcFixture 'addname')) - [int](AkAskNoCase $HCA_KEY $HCC_KEY))) '1'
    Chk "K21: control - a conventions copy with the first pair whose case appears once dropped adds one unmapped case" ([string]([int](AkCaseUnmapped $HCC_KEY $HCF_KEY 'K' (HcFixture 'droppair')) - [int](AkCaseUnmapped $HCC_KEY $HCF_KEY 'K'))) '1'
    Chk "K22: control - a conventions copy with a pair naming a missing case adds one missing case" ([string]([int](AkCaseMissing $HCC_KEY 'K' (HcFixture 'nocase')) - [int](AkCaseMissing $HCC_KEY 'K'))) '1'
    Chk "K23: control - two synthetic runners holding one unmapped suffixed case give one unmapped" (AkCaseUnmapped $HCC_KEY $HCF_KEY 'K' '' (HcRunnerFixture 'suffix-sh') (HcRunnerFixture 'suffix-ps1')) '1'
    Chk "K24: control - a conventions copy with a pair naming an undeclared judgment adds one unknown name" ([string]([int](AkAskUnknown $HCA_KEY $HCC_KEY (HcFixture 'unknown')) - [int](AkAskUnknown $HCA_KEY $HCC_KEY))) '1'
    Chk "K25: control - the case-line verdict skips comment lines and cases outside Part K (registry rows included) and reads suffixed IDs and Part K registry rows" ((@(AkCaseIds 'K' (HcRunnerFixture 'ids')) | ForEach-Object { $_ + ',' }) -join '') 'K99,K98b,K97,'
    }
    # === Part L (M49) -- declared count vs enumerated item count ===========
    # A document that STATES A COUNT and then ENUMERATES must not disagree with its own enumeration.
    # The trigger was M48 round 0's blocker 1, which was NOT a logic defect but an EDITING ACCIDENT: one
    # line overwrote another, an item of an honesty notice vanished, and the lead-in still declared three.
    # Seven harnesses across four execution environments were ALL GREEN and no guard looked at that seat.
    # Single source: the "declared count vs enumerated items" section of docs/conventions.md.
    #   The MARKERS ARE DECLARED BY THE CONVENTION and this runner only reads them (same mechanism as
    #   `state-neg:` and `harness-control:`) -- that is how this copy runs the SAME verdict with no
    #   Korean literal in its source (the ASCII-only rule of F5).
    #   THE WINDOW IS THE CIRCLED ENUMERATOR AND NOTHING ELSE. Taking the following bullet block as the
    #   window disagrees on every live site, and taking a middle-dot inline list disagrees on most of
    #   them (in this repo the middle dot is a general separator, not an enumerator). Numbers: see
    #   docs/reports/M49-impl.md.
    #   Boundary: if an item's BODY names a sibling number that has not appeared yet, the run inflates
    #   (a false positive). Zero live sites have that shape today; the convention records the same bound.
    if (PartOn 'L') {
    $cntWords = @(MarkersOf 'count-word:')
    $cntCops = @(MarkersOf 'count-copula:')
    $lWord = @(); $lVal = @()
    foreach ($t in $cntWords) {
        $p = $t.IndexOf('=', [System.StringComparison]::Ordinal)
        if ($p -gt 0) { $lWord += $t.Substring(0, $p); $lVal += [int]$t.Substring($p + 1) }
    }
    # Two SEPARATE series -- merging them in one window fuses two different enumerations into one.
    $ENUM_S1 = @(0x2460..0x2473 | ForEach-Object { [char]$_ })
    $ENUM_S2 = @(0x2474..0x2487 | ForEach-Object { [char]$_ })
    }
    # BLANK and LIST-ITEM tests are pinned to ASCII space+tab, the same width as the twin's awk under
    # LC_ALL=C. Trim()/\s here would strip every Unicode space and split the two copies -- that is
    # exactly the class F17 above was built for, so it is not repeated here.
    function LLead([string]$s) {
        $i = 0
        while ($i -lt $s.Length -and ($s[$i] -eq ' ' -or $s[$i] -eq "`t")) { $i++ }
        return $i
    }
    function LIsList([string]$s) { return ($s -match '^[ \t]*([-*]|[0-9]+\.)[ \t]') }
    function LIsBlank([string]$s) { return ($s -notmatch '[^ \t]') }
    function LIsEnumItem([string]$s) {
        if (-not (LIsList $s)) { return $false }
        $t = $s -replace '^[ \t]*([-*]|[0-9]+\.)[ \t]*', ''
        foreach ($c in $ENUM_S1) { if ($t.StartsWith([string]$c, [System.StringComparison]::Ordinal)) { return $true } }
        foreach ($c in $ENUM_S2) { if ($t.StartsWith([string]$c, [System.StringComparison]::Ordinal)) { return $true } }
        return $false
    }
    # MARKER LEFT BOUNDARY (M49 rework 1). Searching for the marker with no word boundary means a
    # numeral sitting INSIDE ANOTHER WORD is read as a declaration -- a normal Korean word ending in the
    # syllable for ten made a correct document go red (measured, M49 review blocker 1). The rule: the
    # character right before the marker must be the LINE START or ASCII. That verdict is identical in
    # both copies: the twin runs under LC_ALL=C and looks at the preceding BYTE while this copy looks at
    # the preceding CHAR, and a non-ASCII character always ends in a byte >= 0x80 -- so "ASCII char" and
    # "ASCII byte" agree on every input.
    function LTokPos([string]$s, [string]$t) {   # first position satisfying the boundary, else -1
        $off = 0
        while ($true) {
            $p = $s.IndexOf($t, $off, [System.StringComparison]::Ordinal)
            if ($p -lt 0) { return -1 }
            if ($p -eq 0) { return $p }
            $c = [int][char]$s[$p - 1]
            if ($c -eq 9 -or ($c -ge 32 -and $c -le 126)) { return $p }
            $off = $p + 1
        }
    }
    function LMaxRun([string]$w) {   # longest run starting at 1; the two series are counted separately
        $a = 0
        while ($a -lt $ENUM_S1.Count -and $w.Contains([string]$ENUM_S1[$a])) { $a++ }
        $b = 0
        while ($b -lt $ENUM_S2.Count -and $w.Contains([string]$ENUM_S2[$b])) { $b++ }
        if ($a -gt $b) { return $a } else { return $b }
    }
    function EnumScanIn($path) {   # 'CAND' per candidate, 'BAD path:line:declared/actual' per mismatch
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { return @() }
        $lines = [System.IO.File]::ReadAllLines($path)
        $out = @()
        for ($i = 0; $i -lt $lines.Count; $i++) {
            $line = $lines[$i]
            # The marker DECLARATION LINES themselves are not subjects (same guard as Part I).
            if ($line.Contains('count-word:') -or $line.Contains('count-copula:')) { continue }
            $base = LLead $line
            for ($w = 0; $w -lt $lWord.Count; $w++) {
                foreach ($cop in $cntCops) {
                    $tok = [string]$lWord[$w] + [string]$cop
                    $pos = LTokPos $line $tok
                    if ($pos -lt 0) { continue }
                    $win = $line.Substring($pos + $tok.Length)
                    for ($j = $i + 1; $j -lt $lines.Count; $j++) {
                        $nl = $lines[$j]
                        if (LIsBlank $nl) { break }
                        if ((LIsList $nl) -and ((LLead $nl) -le $base) -and -not (LIsEnumItem $nl)) { break }
                        $win = $win + "`n" + $nl
                    }
                    $k = LMaxRun $win
                    if ($k -eq 0) { continue }
                    $out += 'CAND'
                    if ($k -ne $lVal[$w]) { $out += ("BAD {0}:{1}:{2}:{3}/{4}" -f $path, ($i + 1), $tok, $lVal[$w], $k) }
                }
            }
        }
        return $out
    }
    if (PartOn 'L') {
    $lScan = @()
    $lLiving = @(LivingDocs)
    foreach ($p in $lLiving) { $lScan += @(EnumScanIn $p) }
    $lCand = @($lScan | Where-Object { $_ -eq 'CAND' }).Count
    $lBad = @($lScan | Where-Object { $_.StartsWith('BAD ', [System.StringComparison]::Ordinal) })
    foreach ($b in $lBad) { Write-Host ("  -> declared count vs enumerated items: " + $b.Substring(4)) }
    Chk "L3: marker extraction positive control (numerals>0, copulas>0)" `
        $(if ($lWord.Count -gt 0 -and $cntCops.Count -gt 0) { 'ok' } else { 'no' }) 'ok'
    Chk "L4: 20 enumerators in each series (each copy self-asserts)" ("{0}/{1}" -f $ENUM_S1.Count, $ENUM_S2.Count) '20/20'
    }
    # (L5) ASK PER ROOT. "extraction is not zero" cannot see ONE ROOT DISAPPEARING -- the other roots
    # still yield documents, the count stays above zero, and the scanned range quietly shrinks. The M48
    # review returned exactly that shape (J1), so the same mistake is not repeated here. The classes are
    # derived FROM WHAT THE DISCOVERY FUNCTION RETURNED (no re-discovery -- measuring a fixture with code
    # other than the code under test proves nothing).
    function LivingRootClasses($paths) {
        $c = @{}
        foreach ($p in $paths) {
            $rel = [string]$p
            if ($rel.StartsWith($ROOT, [System.StringComparison]::Ordinal)) { $rel = $rel.Substring($ROOT.Length) }
            $rel = $rel.Replace('\', '/').TrimStart('/')
            if ($rel.StartsWith('skills/', [System.StringComparison]::Ordinal)) { $c['skills'] = 1 }
            elseif ($rel.StartsWith('site/docs/', [System.StringComparison]::Ordinal)) { $c['site'] = 1 }
            elseif ($rel.StartsWith('docs/', [System.StringComparison]::Ordinal)) { $c['docs'] = 1 }
            elseif ($rel.StartsWith('tests/', [System.StringComparison]::Ordinal)) { $c['tests'] = 1 }
            elseif ($rel -eq 'README.md') { $c['readme'] = 1 }
        }
        return $c.Count
    }
    if (PartOn 'L') {
    Chk "L5: all five living-doc root classes appear (per root, not just >0)" `
        ("{0}/{1}" -f (LivingRootClasses $lLiving), $(if ($lLiving.Count -gt 0) { 'ok' } else { 'no' })) '5/ok'
    # (L6) With zero candidates L7 would pass as 0 == 0 -- ask about the extraction itself first.
    Chk "L6: declaration+enumeration candidate extraction positive control (>0)" `
        $(if ($lCand -gt 0) { 'ok' } else { 'no' }) 'ok'
    Chk "L7: no declared-count vs enumerated-item mismatch in living docs" ([string]$lBad.Count) '0'
    # Two fixture controls that RUN THE REAL VERDICT on the fixture (not "does the fixture satisfy the
    # condition" -- the fourth precedent, M46 review blocker 1). Fixture strings are DERIVED FROM THE
    # MARKERS: writing the numeral and copula as literals would break the ASCII-only rule on this side.
    $lw3 = ''
    for ($x = 0; $x -lt $lVal.Count; $x++) { if ($lVal[$x] -eq 3) { $lw3 = [string]$lWord[$x]; break } }
    $lcop = if ($cntCops.Count -gt 0) { [string]$cntCops[0] } else { '' }
    $u8 = New-Object System.Text.UTF8Encoding($false)
    $lfa = Join-Path $sbx 'lfa.md'
    [System.IO.File]::WriteAllText($lfa, ($lw3 + $lcop + ': ' + $ENUM_S2[0] + ' a ' + $ENUM_S2[1] + " b`n"), $u8)
    $lfb = Join-Path $sbx 'lfb.md'
    [System.IO.File]::WriteAllText($lfb, ($lw3 + $lcop + ': ' + $ENUM_S2[0] + ' a ' + $ENUM_S2[1] + ' b ' +
        $ENUM_S2[2] + ' c ' + $ENUM_S2[3] + " d`n"), $u8)
    $lfc = Join-Path $sbx 'lfc.md'
    [System.IO.File]::WriteAllText($lfc, ($lw3 + $lcop + ": a b c`n"), $u8)
    $lfd = Join-Path $sbx 'lfd.md'
    [System.IO.File]::WriteAllText($lfd, ($lw3 + ' ' + $lcop + ': ' + $ENUM_S2[0] + ' a ' + $ENUM_S2[1] + ' b ' +
        $ENUM_S2[2] + " c`n"), $u8)
    }
    function LBadCount($p) { return [string](@(EnumScanIn $p | Where-Object { $_.StartsWith('BAD ', [System.StringComparison]::Ordinal) })).Count }
    function LCandCount($p) { return [string](@(EnumScanIn $p | Where-Object { $_ -eq 'CAND' })).Count }
    if (PartOn 'L') {
    Chk "L8: control -- a declaration that LOST an item is caught by the real verdict" (LBadCount $lfa) '1'
    Chk "L9: control -- a declaration that GAINED an item is caught by the real verdict" (LBadCount $lfb) '1'
    # (L10) Two negative controls -- without circled enumerators there is no candidate (the window is
    # that and nothing else), and a numeral NOT IMMEDIATELY followed by a declared copula is not a
    # declaration. That adjacency is what keeps the narrative form ("reduced from four to three", whose
    # particle is not in `count-copula:`) out of the candidate set.
    Chk "L10: negative controls -- no enumerator, and numeral detached from copula" `
        ("{0}/{1}" -f (LCandCount $lfc), (LCandCount $lfd)) '0/0'
    # (L11) THE WIDTH OF THE BLANK-LINE TEST. The window ends at a blank line, so "what counts as blank"
    # IS the window boundary, and if that width differs between the copies the same tree yields different
    # counts. The width is ASCII SPACE AND TAB only -- a line holding just U+00A0 is NOT blank. The
    # fixture puts two items after the declaration and a THIRD after a U+00A0 line: at the correct width
    # the window does not end there, it counts three, and reports NO mismatch; widen the width to every
    # Unicode space (which is exactly what .NET \s does) and the window ends there, counts two, and
    # reports ONE. The expectation is the compound <candidates>/<mismatches> so that a scan that died
    # altogether goes RED instead of passing as 0/0. Same layer as F17.
    $lfe = Join-Path $sbx 'lfe.md'
    [System.IO.File]::WriteAllText($lfe, ($lw3 + $lcop + ': ' + $ENUM_S2[0] + ' a ' + $ENUM_S2[1] +
        " b`n" + [string][char]0x00A0 + "`n" + $ENUM_S2[2] + " c`n"), $u8)
    Chk "L11: control -- a line holding only U+00A0 is NOT blank (window boundary width)" `
        ("{0}/{1}" -f (LCandCount $lfe), (LBadCount $lfe)) '1/0'
    # (L12) FALSE-POSITIVE-DIRECTION NEGATIVE CONTROL (M49 rework 1). Every case up to here asks "does
    # the check DIE"; not one asked "does the check OVER-BITE" -- and review blocker 1 came out of that
    # empty seat. This case is BIDIRECTIONAL: the first half asks that a numeral INSIDE A WORD is not a
    # marker (delete the boundary and it becomes 1, going red), the second that a numeral AFTER AN ASCII
    # SPACE still is one (narrow the boundary too far and it becomes 0, going red). The leading word is
    # DERIVED FROM THE MARKERS too -- no Korean literal enters this source.
    $lw4 = ''
    for ($x = 0; $x -lt $lVal.Count; $x++) { if ($lVal[$x] -eq 4) { $lw4 = [string]$lWord[$x]; break } }
    $lff = Join-Path $sbx 'lff.md'
    [System.IO.File]::WriteAllText($lff, ($lw4 + $lw3 + $lcop + ': ' + $ENUM_S2[0] + ' a ' + $ENUM_S2[1] + " b`n"), $u8)
    $lfg = Join-Path $sbx 'lfg.md'
    [System.IO.File]::WriteAllText($lfg, (' ' + $lw3 + $lcop + ': ' + $ENUM_S2[0] + ' a ' + $ENUM_S2[1] + ' b ' +
        $ENUM_S2[2] + " c`n"), $u8)
    Chk "L12: negative control -- numeral inside a word is not a marker / after a space it is" `
        ("{0}/{1}" -f (LCandCount $lff), (LCandCount $lfg)) '0/1'
    # (L13) A mismatch diagnostic NAMES THE MARKER IT MATCHED. A bare count assertion says nothing about
    # WHY it went red -- that is why M40 could not reproduce its mechanism locally (and why G2 prints the
    # duplicate anchor NAMES), and reproducing review blocker 1 showed the same gap. Not a third time.
    $lTokMark = ':' + $lw3 + $lcop + ':'
    Chk "L13: the mismatch diagnostic carries the marker it matched" `
        ([string](@(EnumScanIn $lfa | Where-Object { $_.StartsWith('BAD ', [System.StringComparison]::Ordinal) -and $_.Contains($lTokMark) })).Count) '1'
    }

    # === Part M (M51) -- epic (direction) reference integrity =================
    # The direction of a cycle must come from a DECLARED TRUNK, not from whatever the previous
    # cycle left in its follow-up notes. A milestone names its trunk with one `epic:` line and this
    # part asks for the reference's PRESENCE, EXISTENCE and TWO-WAY AGREEMENT. Single source: the
    # "epic (direction) layer" section of docs/conventions.md.
    #   The values are DECLARED BY THE CONVENTION and this runner only reads them (same mechanism as
    #   `state-neg:` and `count-word:`): `epic-status:` (the open/done value set) and `epic-since:`
    #   (the milestone number from which enforcement starts).
    #   The reverse direction is matched on a line starting with `- M{N}` -- no section-heading match,
    #   so this source needs no non-ASCII byte and the twin uses the SAME predicate.
    #   NOT ASKED: whether a milestone really belongs to that trunk. That is a semantic judgement and
    #   cannot be asked statically (same class as M49's "head position" and M50's "while-read loop").
    #   A false reference is a VISIBLE STATEMENT in the document, so it belongs to review.
    if (PartOn 'M') {
    $epicStatuses = @(MarkersOf 'epic-status:')
    }
    # `[string](@() | Select-Object -First 1)` is **$null**, not '' -- and `$null -ne ''` is TRUE,
    # so an emptiness guard written as `-ne ''` reads a MISSING declaration as present. The twin's
    # `[ -n "$x" ]` catches it exactly. Force a real string here and keep the two copies identical.
    # (Found by M51's reversal measurement: `m2-key` / `m3-empty` reddened M3 on the sh side only.)
    function EpicFirstMarker([string]$key) {
        $a = @(MarkersOf $key)
        if ($a.Count -gt 0) { return [string]$a[0] }
        return ''
    }
    # (M87, retro rf-109) The `epic-since:` value is split on EVERY whitespace kind (space, tab, VT, FF, CR) -- the same split as
    # the .sh twin's epic_since_of. While the twin split on a single space, a tab-separated tail reddened M9/M12/M14 on the sh side
    # only (M86 reversal `tab-epic-since`). A tab tail itself is still reddened by F26 -- this only makes both copies answer alike.
    # Control: M15.
    function EpicSinceOf([string]$esFile = '') {
        if ($esFile -eq '') { $esFile = $CONV }
        $t = DeclTail $esFile 'epic-since:'
        if ($null -eq $t) { return '' }
        $a = @(($t -replace '[`*]', '') -split '[ \t\v\f\r]+' | Where-Object { $_ -ne '' })
        if ($a.Count -gt 0) { return [string]$a[0] }
        return ''
    }
    if (PartOn 'M') {
    $epicSince = EpicSinceOf
    $epicMemberMark = EpicFirstMarker 'epic-members:'
    $epicSinceNum = 0
    if ($epicSince -ne '') { $epicSinceNum = [int](($epicSince -replace '[^0-9]', '')) }
    }
    function EpicNumOf([string]$t) {
        $d = $t -replace '[^0-9]', ''
        if ($d -eq '') { return 0 }
        return [int]$d
    }
    # (M116) the argument is a PLAN DIRECTORY (holding `epics/` and `milestones/`), not a tree root -- the real tree passes the
    # plan input root `$PLAN_DIR`, a fixture passes its copy's `docs`. Same as the sh twin `epic_list_into`.
    function EpicFilesIn($dir) {
        $d = Join-Path $dir 'epics'
        if (-not (Test-Path -LiteralPath $d -PathType Container)) { return @() }
        return @(Get-ChildItem $d -Filter 'E*.md' -File -Force -ErrorAction SilentlyContinue |
                 Sort-Object -Property Name | ForEach-Object { $_.FullName })
    }
    function MilestoneFilesIn($dir) {
        $d = Join-Path $dir 'milestones'
        if (-not (Test-Path -LiteralPath $d -PathType Container)) { return @() }
        return @(Get-ChildItem $d -Filter 'M*.md' -File -Force -ErrorAction SilentlyContinue |
                 Sort-Object -Property Name | ForEach-Object { $_.FullName })
    }
    # Returns the same record stream as the twin: 'OPEN n' / 'MREF m e' / 'EREF e m' / 'BAD why what'
    function EpicScan($epicFiles, $msFiles) {
        $out = @()
        $epics = @{}
        $back = @{}
        $backList = @()
        $nopen = 0
        $blkStart = '<!-- ' + $epicMemberMark + ':start -->'
        $blkEnd = '<!-- ' + $epicMemberMark + ':end -->'
        foreach ($ef in $epicFiles) {
            $eid = [System.IO.Path]::GetFileNameWithoutExtension($ef)
            $epics[$eid] = 1
            $inblk = $false
            foreach ($l in [System.IO.File]::ReadAllLines($ef)) {
                if ($l.StartsWith('- status:', [System.StringComparison]::Ordinal)) {
                    $st = ($l.Substring(9) -replace '[ \t\r]', '')
                    if ($st -eq 'open') { $nopen++ }
                }
                # ONLY INSIDE THE MARKER BLOCK counts as membership. Matching a bare leading `- M{N}`
                # makes ordinary prose list items in the epic body read as entries (a form that breaks
                # on whitespace yields exactly `M{N}` and collides with a real milestone -- M51 review's
                # recommendation 2). The marker is ASCII, so this source keeps byte>127 = 0 while the
                # window is cut exactly.
                if ($l.Contains($blkStart)) { $inblk = $true; continue }
                if ($l.Contains($blkEnd)) { $inblk = $false; continue }
                if ($inblk -and $l -match '^- M[0-9]') {
                    $m = $l.Substring(2)
                    $sp = $m.IndexOfAny([char[]](' ', "`t"))
                    if ($sp -ge 0) { $m = $m.Substring(0, $sp) }
                    $m = $m -replace '\r', ''
                    $back[$eid + [char]0x1F + $m] = 1
                    $backList += ($eid + [char]0x1F + $m)
                    $out += ('EREF {0} {1}' -f $eid, $m)
                }
            }
        }
        $out += ('OPEN {0}' -f $nopen)
        $msSeen = @{}
        $msRef = @{}
        foreach ($mf in $msFiles) {
            $mid = [System.IO.Path]::GetFileNameWithoutExtension($mf)
            $ref = ''
            foreach ($l in [System.IO.File]::ReadAllLines($mf)) {
                if ($l.StartsWith('- epic:', [System.StringComparison]::Ordinal)) {
                    $ref = ($l.Substring(7) -replace '[ \t\r]', '')
                    break
                }
            }
            $msSeen[$mid] = 1                       # existence record (the epic-side pass reads it)
            $msRef[$mid] = $ref
            if ((EpicNumOf $mid) -lt $epicSinceNum) { continue }
            if ($ref -eq '') {
                if ($nopen -gt 0) { $out += ('BAD noref {0}' -f $mid) }
                continue
            }
            $out += ('MREF {0} {1}' -f $mid, $ref)
            if (-not $epics.ContainsKey($ref)) { $out += ('BAD dangling {0}>{1}' -f $mid, $ref); continue }
            if (-not $back.ContainsKey($ref + [char]0x1F + $mid)) { $out += ('BAD oneway {0}>{1}' -f $mid, $ref) }
        }
        # EPIC-SIDE PASS (the "and the reverse" half of rule 3). The milestone-side pass alone cannot see
        # an epic CLAIMING a milestone that denies it (M51 review blocker 1).
        #   (1) an entry naming a milestone that does not exist -> FAIL (orphan)
        #   (2) an entry naming a milestone that points at a DIFFERENT epic -> FAIL
        #   (3) an entry below `epic-since:` -> NORMAL. That milestone predates the epic layer, so having
        #       no reference is correct; treating it as a denial would retro-apply the rule to the past.
        foreach ($k in $backList) {
            $parts = $k -split ([char]0x1F)
            $e = $parts[0]; $m = $parts[1]
            if (-not $msSeen.ContainsKey($m)) { $out += ('BAD ghost {0}>{1}' -f $e, $m); continue }
            if ((EpicNumOf $m) -lt $epicSinceNum) { continue }
            if ($msRef[$m] -ne $e) { $out += ('BAD claim {0}>{1}' -f $e, $m) }
        }
        return $out
    }
    if (PartOn 'M') {
    $epicScan = @(EpicScan (EpicFilesIn $PLAN_DIR) (MilestoneFilesIn $PLAN_DIR))
    $nMsDoc = (@(MilestoneFilesIn $PLAN_DIR)).Count
    $nEpicOpen = @($epicScan | Where-Object { $_ -match '^OPEN [1-9]' }).Count
    $nEpicRef = @($epicScan | Where-Object { $_.StartsWith('MREF ', [System.StringComparison]::Ordinal) }).Count
    $epicBadLines = @($epicScan | Where-Object { $_.StartsWith('BAD ', [System.StringComparison]::Ordinal) })
    if ($epicBadLines.Count -gt 0) {
        foreach ($b in $epicBadLines) { Write-Host ("  -> epic reference: " + $b.Substring(4)) }
    }
    # (M3) If the markers are empty the whole verdict below is vacuous -- ask about extraction first.
    # (M3) COMPOUND. The first half is the positive control (the live markers must extract). The second
    # runs the SAME extraction path with a key that does not exist and demands it read as EMPTY --
    # that is where the two copies diverged, so this half pins it as a standing case rather than
    # leaving it to a reversal table.
    Chk "M3: marker extraction positive control / an absent key reads as empty" `
        ("{0}/{1}" -f `
            $(if ($epicStatuses.Count -gt 0 -and $epicSince -ne '') { 'ok' } else { 'no' }), `
            $(if ((EpicFirstMarker 'epic-since-absent:') -ne '') { 'ok' } else { 'no' })) 'ok/no'
    # (M4) Ask about EACH discovery list -- a sum lets one of them vanish while the other keeps it green.
    Chk "M4: milestone document discovery positive control (>0)" `
        $(if ($nMsDoc -gt 0) { 'ok' } else { 'no' }) 'ok'
    Chk "M5: the real check -- zero epic reference mismatches" ([string]$epicBadLines.Count) '0'
    # Three fixture controls that RUN THE REAL VERDICT on the fixture (M46 review blocker 1's precedent).
    # The lists are passed in, so a fixture never overwrites the living lists.
    $epicSn = $epicSince -replace '[^0-9]', ''
    }
    function EpicFixture([string]$mode) {
        $d = Join-Path $sbx ("epicfix-" + $mode)
        if (Test-Path -LiteralPath $d) { Remove-Item -Recurse -Force $d }
        New-Item -ItemType Directory -Force (Join-Path $d 'docs/milestones') | Out-Null
        $u8 = New-Object System.Text.UTF8Encoding($false)
        $bs = '<!-- ' + $epicMemberMark + ':start -->'
        $be = '<!-- ' + $epicMemberMark + ':end -->'
        if ($mode -ne 'noepic') {
            New-Item -ItemType Directory -Force (Join-Path $d 'docs/epics') | Out-Null
            $ep = Join-Path $d 'docs/epics/E1.md'
            $entry = "- M" + $epicSn + " x`n"
            # `oneway` / `dangling` / `noref` EMPTY THE BLOCK so only the milestone-side violation remains.
            # Leaving `M{since}` listed would make the epic-side pass emit a `claim` too and the control
            # would count two.
            if ($mode -eq 'oneway' -or $mode -eq 'dangling' -or $mode -eq 'noref') {
                [System.IO.File]::WriteAllText($ep, ("- status: open`n" + $bs + "`n" + $be + "`n"), $u8)
            }
            # `ghost` is the mirror: keep the forward direction satisfied and add ONE non-existent entry.
            elseif ($mode -eq 'ghost') {
                [System.IO.File]::WriteAllText($ep, ("- status: open`n" + $bs + "`n" + $entry + "- M999 x`n" + $be + "`n"), $u8)
            }
            # `claim`: E1 lists it correctly, E2 ALSO claims it -- the milestone points at E1, so only
            # E2's claim is wrong.
            elseif ($mode -eq 'claim') {
                [System.IO.File]::WriteAllText($ep, ("- status: open`n" + $bs + "`n" + $entry + $be + "`n"), $u8)
                [System.IO.File]::WriteAllText((Join-Path $d 'docs/epics/E2.md'),
                    ("- status: open`n" + $bs + "`n" + $entry + $be + "`n"), $u8)
            }
            # `prose` is `claim` with THE LINE MOVED OUTSIDE THE BLOCK. With the window alive it does
            # not count (0); delete the window and it becomes E2's claim. The named milestone must be AT
            # OR ABOVE `epic-since:` -- naming an older one lets the past exception swallow it even with
            # the window gone, and the control would pin that exception instead of the window (round 1
            # measured exactly this: with M9 there, `m-block-off` came back green).
            elseif ($mode -eq 'prose') {
                [System.IO.File]::WriteAllText($ep, ("- status: open`n" + $bs + "`n" + $entry + $be + "`n"), $u8)
                [System.IO.File]::WriteAllText((Join-Path $d 'docs/epics/E2.md'),
                    ("- status: open`n" + $entry + $bs + "`n" + $be + "`n"), $u8)
            }
            # `past`: an entry below `epic-since:` is NORMAL (the past is not retro-applied).
            elseif ($mode -eq 'past') {
                [System.IO.File]::WriteAllText($ep, ("- status: open`n" + $bs + "`n- M9 x`n" + $entry + $be + "`n"), $u8)
            }
            else { [System.IO.File]::WriteAllText($ep, ("- status: open`n" + $bs + "`n" + $entry + $be + "`n"), $u8) }
        }
        $mp = Join-Path $d ('docs/milestones/M' + $epicSn + '.md')
        # `noref` is "an open epic exists but the reference is missing"; `noepic` is "no epics at all",
        # and that repo's milestones carry no reference either -- that is the backward-compatible path.
        if ($mode -eq 'dangling') { [System.IO.File]::WriteAllText($mp, "- epic: E9`n", $u8) }
        elseif ($mode -eq 'noref' -or $mode -eq 'noepic') { [System.IO.File]::WriteAllText($mp, "- x`n", $u8) }
        else { [System.IO.File]::WriteAllText($mp, "- epic: E1`n", $u8) }
        # `past` needs the past milestone (M9) to exist for the verdict to mean anything.
        if ($mode -eq 'past') {
            [System.IO.File]::WriteAllText((Join-Path $d 'docs/milestones/M9.md'), "- x`n", $u8)
        }
        return $d
    }
    function EpicBadIn($root) {
        return [string](@(EpicScan (EpicFilesIn (Join-Path $root 'docs')) (MilestoneFilesIn (Join-Path $root 'docs')) |
            Where-Object { $_.StartsWith('BAD ', [System.StringComparison]::Ordinal) })).Count
    }
    if (PartOn 'M') {
    Chk "M6: control -- a reference to a non-existent epic is caught by the real verdict" `
        (EpicBadIn (EpicFixture 'dangling')) '1'
    Chk "M7: control -- a broken reverse direction is caught by the real verdict" `
        (EpicBadIn (EpicFixture 'oneway')) '1'
    Chk "M8: control -- a missing reference while an epic is open is caught" `
        (EpicBadIn (EpicFixture 'noref')) '1'
    # (M9) FALSE-POSITIVE-DIRECTION NEGATIVE CONTROL, bidirectional. The first half asks that a correct
    # reference does NOT go red; the second that a tree with NO epics at all does not either (backward
    # compatibility -- tide is bolted onto other people's repos, so that is the contract). Delete the
    # boundary and the first half breaks; narrow it too far and the second does.
    Chk "M9: negative control -- correct reference / tree with no epics stay green" `
        ("{0}/{1}" -f (EpicBadIn (EpicFixture 'clean')), (EpicBadIn (EpicFixture 'noepic'))) '0/0'
    # (M10) Is the device actually standing IN THIS repo -- an open epic and a milestone reference both
    # exist. A repo that does not use epics has both at zero and then M5 never fires (M9's second half).
    Chk "M10: this repo has an open epic and a milestone reference" `
        ("{0}/{1}" -f $nEpicOpen, $(if ($nEpicRef -gt 0) { 'ok' } else { 'no' })) '1/ok'
    # Two fixture controls for the EPIC-SIDE pass (the "and the reverse" half of rule 3). M51's review
    # blocker 1 was exactly this axis missing, and THE REVERSAL MEASUREMENT COULD NOT SEE IT -- you
    # cannot break an axis that was never implemented.
    Chk "M12: control -- an epic listing a non-existent milestone is caught" `
        (EpicBadIn (EpicFixture 'ghost')) '1'
    Chk "M13: control -- an epic claiming another epic's milestone is caught" `
        (EpicBadIn (EpicFixture 'claim')) '1'
    # (M14) FALSE-POSITIVE-DIRECTION NEGATIVE CONTROL, bidirectional. The first half asks that an
    # entry-looking line OUTSIDE the block is not counted (E2 names another epic's milestone in prose --
    # with no window that turns into a `claim`); the second that an entry below `epic-since:`
    # does not go red (the past is not retro-applied). Delete the window and the first breaks; delete
    # the past exception and the second does.
    Chk "M14: negative control -- prose outside the block / a past milestone entry stay green" `
        ("{0}/{1}" -f (EpicBadIn (EpicFixture 'prose')), (EpicBadIn (EpicFixture 'past'))) '0/0'
    # (M15, M87, rf-109) SPLIT-WIDTH CONTROL -- a copy with a tab after the key and a copy with a tab after the value read the
    # same value as the real file. The .sh twin answers the same two copies alike (reversal table -- both runners' Part M).
    $esLines = [System.IO.File]::ReadAllLines($CONV)
    $esKey = '`epic-since:` '
    $esSep = New-Object System.Collections.Generic.List[string]; $esEnd = New-Object System.Collections.Generic.List[string]
    foreach ($l in $esLines) {
        $i = $l.IndexOf($esKey, [System.StringComparison]::Ordinal)
        if ($i -ge 0) { $esSep.Add($l.Substring(0, $i + $esKey.Length - 1) + "`t" + $l.Substring($i + $esKey.Length)) } else { $esSep.Add($l) }
        if ($l.TrimStart([char[]]@([char]0x20, [char]0x09)).StartsWith('- `epic-since:`', [System.StringComparison]::Ordinal)) { $esEnd.Add($l + "`t") } else { $esEnd.Add($l) }
    }
    $esFxSep = Join-Path $sbx 'conv-es-sep.md'; $esFxEnd = Join-Path $sbx 'conv-es-end.md'
    [System.IO.File]::WriteAllLines($esFxSep, $esSep.ToArray(), (New-Object System.Text.UTF8Encoding($false)))
    [System.IO.File]::WriteAllLines($esFxEnd, $esEnd.ToArray(), (New-Object System.Text.UTF8Encoding($false)))
    Chk "M15: split-width control -- a tab after the key and a tab after the value still read the epic-since value of the real file" `
        ((@($(if ($epicSince -ne '') { 'ok' } else { 'no' }), (EpicSinceOf $esFxSep), (EpicSinceOf $esFxEnd))) -join '|') ('ok|' + $epicSince + '|' + $epicSince)
    }

    # --- (M90) trunk emergence: test / novelty check / no fit / epic promotion =================
    # The conventions sub-section on trunk emergence (inside the epic layer section) declares `epic-flow:` (names) and `epic-flow-sites:`
    # (one restatement site per name). Declaration hygiene (M16-M22) comes from registry rows; here: extraction, site co-presence, stray
    # names and their controls (M23-M28). Whether a trunk answer is right, whether the check was really done, whether a promotion is sound,
    # whether the user really approved -- not asked (the same sub-section's "not asked" item). This block used to sit apart from the other
    # Part M cases because it had to follow the Dn* definitions; M93 hoisted Dn* into the shared-helper block and moved it into the Part M block.
    $EFL_KEY = 'epic-flow:'
    $EFS_KEY = 'epic-flow-sites:'
    function EfFixture([string]$mode) {
        $fx = Join-Path $sbx ('conv-ef-' + $mode + '.md')
        $bt = [string][char]0x60
        $names = @(DnNames $EFL_KEY)
        $nl = $names -join ' '
        $pl = @(DnPairs $EFS_KEY | ForEach-Object { $bt + $_ + $bt })
        $ex = ''
        switch ($mode) {
            'dup' { $nl = $nl + ' ' + $names[0] }
            'nosite' { $pl = @($pl | Select-Object -Skip 1) }
            'stray' { $ex = '  - see ' + $bt + 'ef-gone' + $bt }
        }
        $defs = @($names)
        if ($mode -eq 'nodef') { $defs = @($names | Select-Object -Skip 1) }
        if ($mode -eq 'swap' -and $names.Count -ge 2) { $defs = @($names[1], $names[0]) + @($names | Select-Object -Skip 2) }
        $lines = @('## fixture', '', ('  - ' + $bt + $EFL_KEY + $bt + ' ' + $nl), ('  - ' + $bt + $EFS_KEY + $bt + ' ' + ($pl -join ' ')), '')
        foreach ($d in $defs) { $lines += ('  - **' + $bt + $d + $bt + '** - x') }
        if ($ex -ne '') { $lines += $ex }
        [System.IO.File]::WriteAllLines($fx, [string[]]$lines, (New-Object System.Text.UTF8Encoding($false)))
        return $fx
    }
    function EfSkillsFixture([string]$mode) {
        # -> the root of a copy of the retro / milestone skills and templates (drop: the first declared name's backtick token is removed from its site's template).
        $r = Join-Path $sbx ('efsk-' + $mode)
        foreach ($s in @('retro', 'milestone')) {
            $d = Join-Path $r ('skills/' + $s)
            [void](New-Item -ItemType Directory -Force -Path $d)
            foreach ($x in @('SKILL.md', 'template.md')) { Copy-Item -LiteralPath (Join-Path $ROOT ('skills/' + $s + '/' + $x)) -Destination (Join-Path $d $x) -Force }
        }
        if ($mode -eq 'drop') {
            $bt = [string][char]0x60
            $n = @(DnNames $EFL_KEY)[0]
            $site = ''
            foreach ($pp in @(DnPairs $EFS_KEY)) { if ((FlPairName $pp) -ceq $n) { $site = FlPairMark $pp; break } }
            # no declaration (no name / no site) -> nothing to drop; the copy equals clean and the second slot of M25 turns red with 0 (same value in both runners)
            if (-not ($site -ceq 'retro' -or $site -ceq 'milestone')) { return $r }
            $p = Join-Path $r ('skills/' + $site + '/template.md')
            $txt = [System.IO.File]::ReadAllText((Join-Path $ROOT ('skills/' + $site + '/template.md')))
            [System.IO.File]::WriteAllText($p, $txt.Replace($bt + $n + $bt, 'zz-gone'), (New-Object System.Text.UTF8Encoding($false)))
        }
        return $r
    }
    if (PartOn 'M') {
    Chk "M23: extraction positive-control - at least one epic-flow name and at least one epic-flow-sites pair are read" `
        ((@($(if (@(DnNames $EFL_KEY).Count -gt 0) { 'ok' } else { 'no' }), $(if (@(DnPairs $EFS_KEY).Count -gt 0) { 'ok' } else { 'no' }))) -join '|') 'ok|ok'
    Chk "M24: main check - every declared name has exactly one site pair and that site's skill and template carry the backticked name" (FlowSiteBad $EFL_KEY $EFS_KEY) '0'
    Chk "M25: transform control - a synthetic conventions file without one site pair and a copy whose site template lost the name each add one" (([string]([int](FlowSiteBad $EFL_KEY $EFS_KEY (EfFixture 'nosite')) - [int](FlowSiteBad $EFL_KEY $EFS_KEY (EfFixture 'base')))) + '|' + ([string]([int](FlowSiteBad $EFL_KEY $EFS_KEY '' (EfSkillsFixture 'drop')) - [int](FlowSiteBad $EFL_KEY $EFS_KEY '' (EfSkillsFixture 'clean'))))) '1|1'
    Chk "M26: main check - every backtick ef- token in the conventions set and the retro / milestone skills and templates is a declared name" (FlowStray $EFL_KEY 'ef-') '0'
    Chk "M27: transform control - one undeclared ef- token is counted" ([string]([int](FlowStray $EFL_KEY 'ef-' (EfFixture 'stray')) - [int](FlowStray $EFL_KEY 'ef-' (EfFixture 'base')))) '1'
    Chk "M28: transform control - in a synthetic conventions file a duplicated name, a removed definition and the first two definitions swapped each add one" (([string]([int](DnDup $EFL_KEY (EfFixture 'dup')) - [int](DnDup $EFL_KEY (EfFixture 'base')))) + '|' + ([string]([int](DnDefBad $EFL_KEY (EfFixture 'nodef')) - [int](DnDefBad $EFL_KEY (EfFixture 'base')))) + '|' + ([string]([int](DnDefOrder $EFL_KEY (EfFixture 'swap')) - [int](DnDefOrder $EFL_KEY (EfFixture 'base'))))) '1|1|1'
    }
    # === Part N (M52) -- status-item declaration consistency ==================
    # The convention declares the check-item list ONCE and /tide:status + /tide:fleet only READ it.
    # The defect this closes: the declaration and a copy drifted -- fleet had six pinned while status
    # grew to eight, so fleet's decision rules could not fire for lack of data (M52-T01 measurement).
    # Consumer checks use ASCII tokens ONLY (`status-items:`, `M{N}-impl.md`) so this copy keeps
    # byte>127 = 0 while both twins use LITERALLY THE SAME predicate.
    if (PartOn 'N') {
    $nSiAbsent = @(MarkersOf 'status-items-absent:').Count
    $nSi = @(MarkersOf 'status-items:').Count
    }
    function SiRowsIn([string]$path) {
        $win = $false; $n = 0
        foreach ($l in [System.IO.File]::ReadAllLines($path)) {
            if ($l.Contains('status-items:')) { $win = $true; continue }
            if ($win -and $l.StartsWith('#', [System.StringComparison]::Ordinal)) { $win = $false }
            if ($win -and $l.StartsWith('  | `', [System.StringComparison]::Ordinal)) { $n++ }
        }
        return $n
    }
    function SiMismatch([string]$path) {
        $t = DeclTail $path 'status-items:'
        $d = 0
        if ($null -ne $t) { $d = @(($t -replace '[`*]', '') -split ' ' | Where-Object { $_ -ne '' }).Count }
        if ($d -eq (SiRowsIn $path)) { return '0' }
        return '1'
    }
    function SiFixture([string]$mode) {
        $f = Join-Path $sbx ("si-" + $mode + ".md")
        $out = New-Object System.Collections.ArrayList
        $dropped = $false
        foreach ($l in [System.IO.File]::ReadAllLines($CONV)) {
            $x = $l
            if ($mode -eq 'norow' -and -not $dropped -and `
                $x.StartsWith('  | `open-epic`', [System.StringComparison]::Ordinal)) { $dropped = $true; continue }
            if ($mode -eq 'notoken' -and $x.Contains('`status-items:`')) { $x = $x.Replace(' open-epic', '') }
            [void]$out.Add($x)
        }
        [System.IO.File]::WriteAllLines($f, $out.ToArray(), (New-Object System.Text.UTF8Encoding($false)))
        return $f
    }
    if (PartOn 'N') {
    Chk "N1: status-items declaration line is exactly 1" (DeclCount $CONV 'status-items:') '1'
    Chk "N2: autonomy-level declaration line is exactly 1" (DeclCount $CONV 'autonomy-level:') '1'
    # (N3) COMPOUND expectation. The first half is the extraction positive-control; the second re-runs
    # the SAME extraction path with an ABSENT key and asks that it reads as empty. Deciding absence by
    # COUNT (not by string) is M51's lesson -- PowerShell's null-passthrough made `-ne ''` true and the
    # two copies diverged.
    Chk "N3: marker extraction positive-control / an absent key reads as empty" `
        ("{0}/{1}" -f $(if ($nSi -gt 0) { 'ok' } else { 'no' }), $(if ($nSiAbsent -gt 0) { 'ok' } else { 'no' })) 'ok/no'
    # (N4) THE MAIN CHECK. Declaration token count vs table row count.
    Chk "N4: main check -- declared token count == table row count" (SiMismatch $CONV) '0'
    # Two fixture controls -- the REAL verdict is run against the fixture (M46 precedent), breaking
    # EACH DIRECTION separately.
    Chk "N5: control -- a row missing from the table is caught" (SiMismatch (SiFixture 'norow')) '1'
    Chk "N6: control -- a token missing from the declaration is caught" (SiMismatch (SiFixture 'notoken')) '1'
    Chk "N7: negative control -- an untouched copy stays green" (SiMismatch (SiFixture 'clean')) '0'
    # (N8)(N9) CONSUMER CHECK -- copies 0, references 2. Only one of the two holding means either
    # "points at nothing" or "a copy survived", so BOTH are asked.
    $siRefS = @(Select-String -Path (Join-Path $ROOT 'skills/status/SKILL.md') -SimpleMatch 'status-items:').Count
    $siRefF = @(Select-String -Path (Join-Path $ROOT 'skills/fleet/SKILL.md') -SimpleMatch 'status-items:').Count
    $siOldS = @(Select-String -Path (Join-Path $ROOT 'skills/status/SKILL.md') -SimpleMatch 'M{N}-impl.md').Count
    $siOldF = @(Select-String -Path (Join-Path $ROOT 'skills/fleet/SKILL.md') -SimpleMatch 'M{N}-impl.md').Count
    Chk "N8: both consumers point at the declaration (status/fleet)" `
        ("{0}/{1}" -f $(if ($siRefS -gt 0) { 'ok' } else { 'no' }), $(if ($siRefF -gt 0) { 'ok' } else { 'no' })) 'ok/ok'
    Chk "N9: no trace of the old enumeration in the consumers (status/fleet)" `
        ("{0}/{1}" -f $siOldS, $siOldF) '0/0'

    # --- autonomy wiring declaration consistency (M52 review blocker 1) -------
    # The safety-floor LIST itself is bitten by the floor name axis below (the `floor-items:` declaration --
    # before M78 it was a prose enumeration whose count alone Part L bit), but an edit that makes a floor gate
    # autonomy-conditional IN THE SKILL leaves that list untouched -- the M52 review measured it
    # on a tree copy (one sentence added to the PR-CI gate, list untouched: 221/0 green). So the
    # convention now declares WHERE autonomy may attach (`autonomy-lines:`) and this compares it with
    # the measured tree. Changing the scope requires editing the declaration, and that edit being
    # visible to review is the defense here -- the convention states that limit alongside.
    $autLines = ((OrdinalSort @(MarkersOf 'autonomy-lines:')) -join ' ')
    $autDef = @(MarkersOf 'autonomy-default:')[0]
    }
    function AutonScan([string]$root) {
        $out = New-Object System.Collections.Generic.List[string]
        foreach ($d in ([System.IO.Directory]::GetDirectories($root))) {
            $f = Join-Path $d 'SKILL.md'
            if (-not [System.IO.File]::Exists($f)) { continue }
            $c = @([System.IO.File]::ReadAllLines($f) | Where-Object { $_.Contains('autonomy') }).Count
            if ($c -gt 0) { [void]$out.Add((Split-Path $d -Leaf) + '=' + $c) }
        }
        return ((OrdinalSort $out.ToArray()) -join ' ')
    }
    function AutonMismatch([string]$root, [string]$decl) {
        if ((AutonScan $root) -eq $decl) { return '0' }
        return '1'
    }
    function AutonFixture([string]$mode) {
        $f = Join-Path $sbx ('auton-' + $mode)
        if (Test-Path $f) { Remove-Item $f -Recurse -Force }
        [void][System.IO.Directory]::CreateDirectory($f)
        $done = $false
        foreach ($t in ($autLines -split ' ')) {
            if ($t -eq '') { continue }
            $name = $t.Substring(0, $t.IndexOf('='))
            $k = [int]$t.Substring($t.IndexOf('=') + 1)
            if ($mode -eq 'more' -and -not $done) { $k = $k + 1; $done = $true }
            $d = Join-Path $f $name
            [void][System.IO.Directory]::CreateDirectory($d)
            $lines = New-Object System.Collections.Generic.List[string]
            for ($i = 0; $i -lt $k; $i++) { [void]$lines.Add('autonomy') }
            [System.IO.File]::WriteAllLines((Join-Path $d 'SKILL.md'), $lines.ToArray(), (New-Object System.Text.UTF8Encoding($false)))
        }
        if ($mode -eq 'extra') {
            $d = Join-Path $f 'zzz-outside'
            [void][System.IO.Directory]::CreateDirectory($d)
            [System.IO.File]::WriteAllLines((Join-Path $d 'SKILL.md'), @('autonomy'), (New-Object System.Text.UTF8Encoding($false)))
        }
        return $f
    }
    function AutonDefaultOk() {
        # An EMPTY default is pinned to 'no': an empty pattern always matches in `grep -F` (the .sh
        # twin), while `Contains($null)` here yields 0 -- so a lost marker would SPLIT THE TWO COPIES.
        # Reversal `n10-key` measured exactly that split (sh 228/1 vs ps1 227/2). Pin the verdict here.
        if ([string]::IsNullOrEmpty($autDef)) { return 'no' }
        $r = 'ok'
        foreach ($t in ($autLines -split ' ')) {
            if ($t -eq '') { continue }
            $name = $t.Substring(0, $t.IndexOf('='))
            $p = Join-Path $ROOT ('skills/' + $name + '/SKILL.md')
            if (-not [System.IO.File]::Exists($p)) { return 'no' }
            if (@([System.IO.File]::ReadAllLines($p) | Where-Object { $_.Contains($autDef) }).Count -eq 0) { $r = 'no' }
        }
        return $r
    }
    # (N10) COMPOUND -- one declaration fixes the meaning of absence, and its value must be a member of
    # the value set. A default outside the set leaves "what does a missing file mean" undecided.
    if (PartOn 'N') {
    Chk "N10: autonomy-default declared once / value is in the value set" `
        ("{0}/{1}" -f (DeclCount $CONV 'autonomy-default:'), @(@(MarkersOf 'autonomy-level:') | Where-Object { $_ -eq $autDef }).Count) '1/1'
    Chk "N11: autonomy-lines declaration line is exactly 1" (DeclCount $CONV 'autonomy-lines:') '1'
    # (N12) THE MAIN CHECK. Measured autonomy wiring vs the declaration.
    Chk "N12: main check -- measured autonomy wiring == autonomy-lines declaration" (AutonMismatch (Join-Path $ROOT 'skills') $autLines) '0'
    # Two fixture controls -- the REAL verdict runs against the fixture (M46 precedent), each direction.
    Chk "N13: control -- a skill outside the declaration carrying the token is caught" (AutonMismatch (AutonFixture 'extra') $autLines) '1'
    Chk "N14: control -- a declared skill growing an autonomy line is caught" (AutonMismatch (AutonFixture 'more') $autLines) '1'
    Chk "N15: negative control -- a copy matching the declaration stays green" (AutonMismatch (AutonFixture 'clean') $autLines) '0'
    # (N16) The backward-compatibility contract: absence means CURRENT behaviour, stated in both sites.
    Chk "N16: default contract -- every declared skill carries the default token" (AutonDefaultOk) 'ok'
    # (N17) fleet-cycle start-point copy -- reference 1, enumeration 0 IN THAT WHOLE PARAGRAPH.
    # The first version opened the window at the marker line and closed it at the next blank line;
    # reversal `n17-copy` revived the enumeration ABOVE the marker and sailed through green (229/0).
    # A window that opens in one direction only lets the copy live on the other side. Now the paragraph
    # is collected whole (blank-line delimited) and bullets are counted whenever it carries the marker.
    $fcPath = Join-Path $ROOT 'skills/fleet-cycle/SKILL.md'
    $fcRef = @([System.IO.File]::ReadAllLines($fcPath) | Where-Object { $_.Contains('status-items:') }).Count
    $fcBul = 0
    $fcBuf = New-Object System.Collections.Generic.List[string]
    $fcHas = $false
    }
    function FcFlush() {
        if ($script:fcHas) {
            foreach ($b in $script:fcBuf) {
                if ($b.StartsWith('- ', [System.StringComparison]::Ordinal) -or $b.StartsWith('  -', [System.StringComparison]::Ordinal)) { $script:fcBul++ }
            }
        }
        $script:fcHas = $false
        $script:fcBuf.Clear()
    }
    if (PartOn 'N') {
    foreach ($l in [System.IO.File]::ReadAllLines($fcPath)) {
        if ($l -eq '') { FcFlush; continue }
        [void]$fcBuf.Add($l)
        if ($l.Contains('status-items:')) { $fcHas = $true }
    }
    FcFlush
    Chk "N17: fleet-cycle start point -- reference 1 / enumeration 0 in that paragraph" `
        ("{0}/{1}" -f $(if ($fcRef -gt 0) { 'ok' } else { 'no' }), $fcBul) 'ok/0'
    }

    # --- floor-mark co-existence ban (M52 review round 1, blocker 1) ----------
    # `autonomy-lines:` counts MENTIONS, not conditions, so MOVING a condition from one gate to another
    # preserved the count and stayed green (review measured: preflight-3's condition moved onto the
    # PR-CI gate -> 229/0). So this asks the question directly: is autonomy attached TO A FLOOR GATE?
    # A declared `floor-marks:` token in the SAME ITEM WINDOW as an autonomy token is a hit. Windows
    # break at list items (and blank lines).
    # Accepts an optional conventions file (M78 -- the floor name helpers pass theirs through; empty means $CONV).
    function FloorMarks([string]$flConv = '') {
        if ($flConv -eq '') { $flConv = $CONV }
        $t = DeclTail $flConv 'floor-marks:'
        $out = New-Object System.Collections.Generic.List[string]
        if ($null -eq $t) { return @() }
        $parts = $t.Split([char]0x60)
        for ($i = 1; $i -lt $parts.Count; $i += 2) {
            if ($parts[$i] -ne '') { [void]$out.Add($parts[$i]) }
        }
        return @($out)
    }
    if (PartOn 'N') {
    $floorMarks = @(FloorMarks)
    }
    function IndOf([string]$s) {
        $n = 0
        while ($n -lt $s.Length -and $s[$n] -eq ' ') { $n++ }
        return $n
    }
    function IsItemLine([string]$s) {
        $t = $s.Substring((IndOf $s))
        if ($t.StartsWith('- ', [System.StringComparison]::Ordinal)) { return $true }
        return ($t -match '^[0-9]+\. ')
    }
    # THE WINDOW KNOWS INDENTATION (rework 3). The first version opened a new window at ANY item line,
    # so a NESTED bullet escaped its parent's window: attaching the condition right under a floor-gate
    # item left mark and condition in different windows and the tree stayed green (review round 2
    # measured 234/0). A deeper item now stays inside the parent window -- what closes is the item's
    # SUBTREE, not one edit shape. Windows break at (1) an item at the same or shallower indent and
    # (2) an indent-0 non-item line following a blank line. Indent counts SPACES only (no tabs here).
    function FloorHitsIn([string]$path) {
        $wins = New-Object System.Collections.Generic.List[string]
        $cur = New-Object System.Text.StringBuilder
        $curInd = -1
        $pb = $true
        foreach ($l in [System.IO.File]::ReadAllLines($path)) {
            if ($l -eq '') { $pb = $true; [void]$cur.Append([string][char]10 + $l); continue }
            if (IsItemLine $l) {
                $i = IndOf $l
                if ($curInd -lt 0 -or $i -le $curInd) {
                    [void]$wins.Add($cur.ToString()); [void]$cur.Clear(); $curInd = $i
                }
            } elseif ((IndOf $l) -eq 0 -and $pb) {
                [void]$wins.Add($cur.ToString()); [void]$cur.Clear(); $curInd = -1
            }
            $pb = $false
            [void]$cur.Append([string][char]10 + $l)
        }
        [void]$wins.Add($cur.ToString())
        $hits = 0
        foreach ($w in $wins) {
            if (-not $w.Contains('autonomy')) { continue }
            foreach ($m in $floorMarks) { if ($m -ne '' -and $w.Contains($m)) { $hits++; break } }
        }
        return $hits
    }
    function FloorHits([string]$root) {
        $h = 0
        foreach ($d in ([System.IO.Directory]::GetDirectories($root))) {
            $f = Join-Path $d 'SKILL.md'
            if (-not [System.IO.File]::Exists($f)) { continue }
            $h += (FloorHitsIn $f)
        }
        return $h
    }
    function FloorFixture([string]$mode) {
        $f = Join-Path $sbx ('floor-' + $mode)
        if (Test-Path $f) { Remove-Item $f -Recurse -Force }
        [void][System.IO.Directory]::CreateDirectory((Join-Path $f 'rel'))
        $ln = New-Object System.Collections.Generic.List[string]
        [void]$ln.Add('- publish branch -- finish a merged PR.')
        [void]$ln.Add('  PR CI check (`gh pr checks`): on failure, proceed after user confirmation.')
        if ($mode -eq 'attach') { [void]$ln.Add('  unless `.tide/autonomy` is `continuous`, in which case proceed without asking.') }
        if ($mode -eq 'nest') { [void]$ln.Add('  - if `.tide/autonomy` is `continuous`, proceed without the confirmation above.') }
        [void]$ln.Add('')
        [void]$ln.Add('- preflight 3 -- unrelated changes. If `.tide/autonomy` is `continuous`, proceed without asking.')
        [System.IO.File]::WriteAllLines((Join-Path $f 'rel/SKILL.md'), $ln.ToArray(), (New-Object System.Text.UTF8Encoding($false)))
        return $f
    }
    # Order control fixture -- SYNTHETIC (same reason as DnOrderFixture); 'swap' reverses only the first two definitions.
    function FlOrderFixture([string]$mode) {
        $f = Join-Path $sbx ('conv-flo-' + $mode + '.md')
        if ($mode -eq 'swap') { $d1 = 'zz-fb'; $d2 = 'zz-fa' } else { $d1 = 'zz-fa'; $d2 = 'zz-fb' }
        $bt = [string][char]0x60
        $lines = @('## fixture', '', ('  - ' + $bt + $FLI_KEY + $bt + ' zz-fa zz-fb zz-fc'), '',
            ('  - **' + $bt + $d1 + $bt + '** - x'), ('  - **' + $bt + $d2 + $bt + '** - x'), ('  - **' + $bt + 'zz-fc' + $bt + '** - x'))
        [System.IO.File]::WriteAllLines($f, [string[]]$lines, (New-Object System.Text.UTF8Encoding($false)))
        return $f
    }
    # Wiring control -- a conventions copy with ONLY the first `floor-items:` name renamed; slot and definition outputs must follow.
    function FlWireFixture {
        $f = Join-Path $sbx 'conv-flw.md'
        $first = @(DnNames $FLI_KEY) | Select-Object -First 1
        $w = '`' + $FLI_KEY + '`'
        $lines = New-Object System.Collections.ArrayList
        foreach ($l in [System.IO.File]::ReadAllLines($CONV)) {
            $i = $l.IndexOf($w, [System.StringComparison]::Ordinal)
            if ($null -ne $first -and $i -ge 0) {
                $head = $l.Substring(0, $i + $w.Length); $t = $l.Substring($i + $w.Length)
                $j = $t.IndexOf(' ' + $first, [System.StringComparison]::Ordinal)
                if ($j -ge 0) { $l = $head + $t.Substring(0, $j + 1) + 'zzz-wired' + $t.Substring($j + 1 + $first.Length) }
            }
            [void]$lines.Add($l)
        }
        [System.IO.File]::WriteAllLines($f, $lines.ToArray(), (New-Object System.Text.UTF8Encoding($false)))
        return $f
    }
    # Wiring control -- a conventions copy with the first `floor-items:` name appended once more to its declaration line;
    # the uniqueness check must follow.
    function FlDupFixture {
        $f = Join-Path $sbx 'conv-fld.md'
        $first = @(DnNames $FLI_KEY) | Select-Object -First 1
        $k = '- `' + $FLI_KEY + '`'
        $ws = [char[]]@([char]0x20, [char]0x09)
        $lines = New-Object System.Collections.ArrayList
        foreach ($l in [System.IO.File]::ReadAllLines($CONV)) {
            if ($null -ne $first -and $l.TrimStart($ws).StartsWith($k, [System.StringComparison]::Ordinal)) { $l = $l + ' ' + $first }
            [void]$lines.Add($l)
        }
        [System.IO.File]::WriteAllLines($f, $lines.ToArray(), (New-Object System.Text.UTF8Encoding($false)))
        return $f
    }
    # (N18)(N19) Declaration uniqueness and the EXTRACTION positive-control -- if extraction comes back
    # empty the main check below is vacuously 0, and a broken backtick-span parse is exactly that path.
    if (PartOn 'N') {
    Chk "N18: floor-marks declaration line is exactly 1" (DeclCount $CONV 'floor-marks:') '1'
    Chk "N19: floor-mark extraction positive-control (>0)" $(if ($floorMarks.Count -gt 0) { 'ok' } else { 'no' }) 'ok'
    # (N20) THE MAIN CHECK. An autonomy token sharing an item window with a floor mark is a hit.
    Chk "N20: main check -- autonomy token in a floor-mark window: 0" ([string](FloorHits (Join-Path $ROOT 'skills'))) '0'
    # Fixture controls -- the REAL verdict runs against the fixture (M46). `attach` is the shape of the
    # MOVE edit the review measured.
    Chk "N21: control -- autonomy attached to a floor gate is caught" ([string](FloorHits (FloorFixture 'attach'))) '1'
    Chk "N22: negative control -- an unattached copy stays green" ([string](FloorHits (FloorFixture 'clean'))) '0'
    # (N23) THE NESTED-BULLET SHAPE -- what review round 2 measured. If the window ignores indentation
    # this copy reads green.
    Chk "N23: control -- attaching via a nested bullet is caught too" ([string](FloorHits (FloorFixture 'nest'))) '1'

    # --- reversal-axis declaration consistency (M53-T02) ----------------------
    # The convention's `mutation-axes:` line declares the reversal directions and this asks
    # whether each declared axis is actually DESCRIBED in that item window. A declaration without a
    # description leaves "there are axes" and nothing telling you what to do -- M53-T01 measured it:
    # of 25 blockers born from 17 rework rounds, the `adversarial` direction opened 15 and `broken`
    # opened 0. When the question points one way, the rest is deferred wholesale to a later stage.
    $mAxes = @((DeclTail $CONV 'mutation-axes:') -split ([string][char]0x60) | ForEach-Object -Begin { $i = 0 } -Process {
        $i++
        if (($i % 2) -eq 0 -and $_ -ne '') { $_ }
    })
    }
    # THE WINDOW IS THAT ITEM -- from the declaration line to the next top-level checklist item.
    # Scanning the whole file lets an edit that MOVES the description to another section (rather than
    # deleting it) sail through green: same damage, different shape. M53-T03's adversarial mutation
    # `adv-move` measured exactly that (240/0 green in both copies). This repo has been burned at a
    # window boundary three times (M52 review rounds 1-3), so this one is closed inside impl.
    # (M94 review blocker 1) THE WINDOW OPENS ONLY AT THE DECLARATION LINE. It used to open at ANY line containing mutation-axes:, so another
    # section that mentions the key (the axis-column item of the reversal-table section) reopened it up to the next heading -- moving the
    # description there left N26 / N29 green in both runners. The head match now also carries the closing backtick, as in run.sh.
    function AxisDescIn([string]$path, [string]$ax) {
        $n = 0
        $win = $false
        $bt = [string][char]0x60
        # The declaration-line shape is the one DeclLines uses -- '-' then one or more spaces/tabs, then the backticked key (M94 review round 1 minor 3).
        $k = '^-[ \t]+' + [regex]::Escape($bt + 'mutation-axes:' + $bt)
        $ws = [char[]]@([char]0x20, [char]0x09)
        foreach ($l in [System.IO.File]::ReadAllLines($path)) {
            if ($l.TrimStart($ws) -cmatch $k) { $win = $true; continue }
            if ($win -and ($l -match '^[0-9]+\. ')) { $win = $false }
            if ($win -and $l.StartsWith('#', [System.StringComparison]::Ordinal)) { $win = $false }
            if ($win -and $l.Contains('- **' + $bt + $ax + $bt)) { $n++ }
        }
        return $n
    }
    function AxisMissing([string]$path) {
        $m = 0
        foreach ($ax in $mAxes) {
            if ((AxisDescIn $path $ax) -eq 0) { $m++ }
        }
        return $m
    }
    function AxisFixture([string]$mode) {
        $f = Join-Path $sbx ('axis-' + $mode + '.md')
        $out = New-Object System.Collections.ArrayList
        $held = ''
        foreach ($l in [System.IO.File]::ReadAllLines($CONV)) {
            $x = $l
            $isDesc = ($x.Contains('- **' + [string][char]0x60 + 'adversarial') -and (-not $x.Contains('mutation-axes:')))
            if ($mode -eq 'nodesc' -and $isDesc) { $x = $x.Replace('adversarial', 'zzz-gone') }
            if ($mode -eq 'moved' -and $isDesc) { $held = $x; continue }
            [void]$out.Add($x)
        }
        if ($mode -eq 'moved' -and $held -ne '') {
            [void]$out.Add('')
            [void]$out.Add('## zzz-appendix')
            [void]$out.Add('')
            [void]$out.Add($held)
        }
        [System.IO.File]::WriteAllLines($f, $out.ToArray(), (New-Object System.Text.UTF8Encoding($false)))
        return $f
    }
    # (M94 review blocker 1) movedsec: the description head moved to just after the LAST line mentioning the key (another section) -- the
    # shape that stayed green while the window reopened at every mention.
    function AxisFixtureMovedSec() {
        $f = Join-Path $sbx 'axis-movedsec.md'
        $lines = [System.IO.File]::ReadAllLines($CONV)
        $last = -1
        for ($i = 0; $i -lt $lines.Count; $i++) { if ($lines[$i].Contains('mutation-axes:')) { $last = $i } }
        $out = New-Object System.Collections.ArrayList
        $held = ''
        for ($i = 0; $i -lt $lines.Count; $i++) {
            $x = $lines[$i]
            if ($i -lt $last -and $x.Contains('- **' + [string][char]0x60 + 'adversarial') -and (-not $x.Contains('mutation-axes:'))) { $held = $x; continue }
            [void]$out.Add($x)
            if ($i -eq $last -and $held -ne '') { [void]$out.Add($held) }
        }
        [System.IO.File]::WriteAllLines($f, $out.ToArray(), (New-Object System.Text.UTF8Encoding($false)))
        return $f
    }
    if (PartOn 'N') {
    Chk "N24: mutation-axes declaration line is exactly 1" (DeclCount $CONV 'mutation-axes:') '1'
    # (N25) Extraction positive-control -- a broken backtick-span parse makes the check below vacuous.
    Chk "N25: reversal-axis extraction positive-control (>0)" $(if (@($mAxes).Count -gt 0) { 'ok' } else { 'no' }) 'ok'
    # (N26) THE MAIN CHECK. Every declared axis must be described in the item window.
    Chk "N26: main check -- declared axes with no description: 0" ([string](AxisMissing $CONV)) '0'
    # Fixture control -- the REAL verdict runs against the fixture (M46 precedent).
    Chk "N27: control -- an axis losing its description is caught" ([string](AxisMissing (AxisFixture 'nodesc'))) '1'
    Chk "N28: negative control -- an untouched copy stays green" ([string](AxisMissing (AxisFixture 'clean'))) '0'
    # (N29) PROMOTING THE ADVERSARIAL MUTATION (M53). Moving the description to another section rather
    # than deleting it -- the shape the adversarial mutation walked through green, closed by narrowing
    # the window to the item (the M94 review made it open only at the declaration line). Without this case, REVERTING that narrowing reddens nothing (measured:
    # 240/0 green). The convention's "a landed adversarial mutation is promoted to a fixture" points here.
    # (M94 review blocker 1) The second cell is a copy with the description moved after ANOTHER section that mentions the key -- it was 0 while the window reopened at every mention.
    Chk "N29: adversarial control -- moving the description out of the item window (appendix / another section mentioning the key) is caught" ([string](AxisMissing (AxisFixture 'moved')) + '|' + [string](AxisMissing (AxisFixtureMovedSec))) '1|1'
    # (N30~N45, M78) THE SAFETY FLOOR NAME DECLARATION -- the floor list moved from a prose enumeration (Part L only counted it)
    # to declarations. Dropping a name reddens the definition / slot checks, dropping it from a slot reddens the slot check, and
    # dropping a mark from the map reddens the mark check. Editing every floor declaration, definition and `floor-marks:`
    # together stays green (item (b)). Extraction of `floor-unmarked:` / `floor-excluded:` has no positive-control of its own:
    # emptying either leaves names with no slot, which N41 reddens.
    Chk "N30: floor-items declaration line is exactly 1" (DeclCount $CONV $FLI_KEY) '1'
    Chk "N31: floor-mark-map declaration line is exactly 1" (DeclCount $CONV $FLM_KEY) '1'
    Chk "N32: floor-unmarked declaration line is exactly 1" (DeclCount $CONV $FLU_KEY) '1'
    Chk "N33: floor-excluded declaration line is exactly 1" (DeclCount $CONV $FLX_KEY) '1'
    Chk "N34: floor names and map extract (positive-control, >=1)" $(if (@(DnNames $FLI_KEY).Count -ge 1 -and @(DnPairs $FLM_KEY).Count -ge 1) { 'ok' } else { 'no' }) 'ok'
    Chk "N35: no forbidden separator in the four floor declaration tails" ((BadSeps $CONV $FLI_KEY) + (BadSeps $CONV $FLM_KEY) + (BadSeps $CONV $FLU_KEY) + (BadSeps $CONV $FLX_KEY)) '0000'
    Chk "N36: main check -- floor-items names are unique" (DnDup $FLI_KEY) '0'
    Chk "N37: main check -- each floor name has exactly one definition item" (DnDefBad $FLI_KEY) '0'
    Chk "N38: main check -- each floor definition item has a declared name (no orphan)" (DnDefOrphan $FLI_KEY) '0'
    Chk "N39: main check -- floor definition item order equals declaration name order" (DnDefOrder $FLI_KEY) '0'
    Chk "N40: control -- a synthetic conventions file with only its first two definitions swapped adds exactly one order violation" ([string]([int](DnDefOrder $FLI_KEY (FlOrderFixture 'swap')) - [int](DnDefOrder $FLI_KEY (FlOrderFixture 'in')))) '1'
    Chk "N41: main check -- each floor name sits in exactly one slot" (FlClassBad) '0'
    Chk "N42: main check -- every name in a slot declaration is in floor-items" (FlStray) '0'
    Chk "N43: main check -- every floor-marks mark is in the map" (FlMarkMissing) '0'
    Chk "N44: main check -- every map mark is in floor-marks" (FlMarkExtra) '0'
    Chk "N45: control -- renaming a floor-items name changes the output" ([string](@(FlClass (FlWireFixture) | Where-Object { $_.StartsWith('zzz-wired=', [System.StringComparison]::Ordinal) }).Count - @(FlClass | Where-Object { $_.StartsWith('zzz-wired=', [System.StringComparison]::Ordinal) }).Count)) '1'
    # (N46~N62, M79) NOTICE JUDGMENTS AND THEIR CASES -- the conventions item "what the machine asks" is no longer a prose list but
    # `floor-asks:` / `floor-ask-cases:` / `floor-ask-from:`. Writing one more judgment name without a case, deleting a mapped case from
    # one runner, or adding an unmapped case to this axis reddens. How wide a case bites is not asked (the conventions item / the
    # reversal measurement's place). N59~N61 are the wiring controls of N36~N38 (rf-85).
    Chk "N46: floor-asks declaration line is exactly 1" (DeclCount $CONV $FAS_KEY) '1'
    Chk "N47: floor-ask-cases declaration line is exactly 1" (DeclCount $CONV $FAC_KEY) '1'
    Chk "N48: floor-ask-from declaration line is exactly 1" (DeclCount $CONV $FAF_KEY) '1'
    Chk "N49: notice names, mapping and first case extract (positive-control)" $(if (@(DnNames $FAS_KEY).Count -ge 1 -and @(FaPairs).Count -ge 1 -and (FaFrom) -ne '') { 'ok' } else { 'no' }) 'ok'
    Chk "N50: no forbidden separator in the three notice declaration tails" ((BadSeps $CONV $FAS_KEY) + (BadSeps $CONV $FAC_KEY) + (BadSeps $CONV $FAF_KEY)) '000'
    Chk "N51: main check -- floor-asks names are unique" (DnDup $FAS_KEY) '0'
    Chk "N52: main check -- each notice name has exactly one definition item" (DnDefBad $FAS_KEY) '0'
    Chk "N53: main check -- each notice definition item has a declared name (no orphan)" (DnDefOrphan $FAS_KEY) '0'
    Chk "N54: main check -- notice definition item order equals declaration name order" (DnDefOrder $FAS_KEY) '0'
    Chk "N55: main check -- each notice name has a mapped case" (FaAskNoCase) '0'
    Chk "N56: main check -- every mapped name is in floor-asks" (FaAskUnknown) '0'
    Chk "N57: main check -- every mapped case is a case line in both runners" (FaCaseMissing) '0'
    Chk "N58: main check -- every case of this axis (floor-ask-from and up) is mapped" (FaCaseUnmapped) '0'
    Chk "N59: control -- duplicating a floor-items name changes the uniqueness output" ([string]([int](DnDup $FLI_KEY (FlDupFixture)) - [int](DnDup $FLI_KEY))) '1'
    Chk "N60: control -- renaming a floor-items name changes the declaration-to-definition output" ([string]([int](DnDefBad $FLI_KEY (FlWireFixture)) - [int](DnDefBad $FLI_KEY))) '1'
    Chk "N61: control -- renaming a floor-items name changes the orphan output" ([string]([int](DnDefOrphan $FLI_KEY (FlWireFixture)) - [int](DnDefOrphan $FLI_KEY))) '1'
    Chk "N62: control -- the case-line check skips comment lines and cases outside Part N and reads suffixed IDs" ((@(CaseIds (FaRunnerFixture)) | ForEach-Object { $_ + ',' }) -join '') 'N99,N98b,'
    # (N63 / M82 rf-87) BOUNDARY-FILTER CONTROL -- N58 compares a suffixed ID's number part with `floor-ask-from:`. Changing
    # BOTH runners' filters to "suffixed ID -> 0" lets an unmapped suffixed case slip past (M79 review round 1 refutation);
    # this synthetic runner pair catches that transform.
    Chk "N63: control -- two synthetic runners holding one unmapped suffixed case give 1 unmapped" (FaCaseUnmapped '' (FaSuffixFixture 'sh') (FaSuffixFixture 'ps1')) '1'
    }

    # === Part O -- consuming the retro follow-up ledger (M54) ===============
    # Asks whether what the retro wrote reaches the next cycle. What is bitten is the declaration's
    # uniqueness, the status values' set membership and the consumer's wiring -- whether a disposition
    # is *sound* is the review's layer (the convention writes the same boundary).
    # `ScopeTok` is called by BOTH Part O (M69) and Part W (M66-M68), so its definition is hoisted
    # here to keep ONE verdict per copy (two copies of it would let one part drift from the other).
    function ScopeTok($file, [string]$alias) { return (HasToken $file ('`' + $alias + '`')) }

    if (PartOn 'O') {
    $RETRO = Join-Path $ROOT 'docs/reports/retro.md'
    # NORMALIZE THE TAIL -- leaving the leading space in place makes " " + "" + " " match the
    # declaration line's own leading blank, so an EMPTY status cell slips through silently
    # (measured: O6 came back got 0 / want 1).
    $rStat = (((DeclTail $CONV 'retro-status:') -split '\s+') | Where-Object { $_ -ne '' }) -join ' '
    $rStatSet = @($rStat -split ' ' | Where-Object { $_ -ne '' })
    $rBlk = @(((DeclTail $CONV 'retro-block:') -split '\s+') | Where-Object { $_ -ne '' })[0]
    if ($null -eq $rBlk) { $rBlk = '' }
    $rFirst = if ($rStatSet.Count -gt 0) { $rStatSet[0] } else { '' }
    # (O15-O59 / M69-M70) RETRO CADENCE AND THE "CLAIMED ROW" DECLARATION -- where O1-O14 ask about the
    # table's STATUS SET and the uniqueness of the WINDOW, these ask whether that window is STALE and
    # whether a milestone's claim is still TRACKED. The backstop value is the top release-note version
    # in `CHANGELOG.md`: the version file differs per project so its path cannot be pinned here (the
    # same grounds that made `bk-version-file` an abstract token), while CHANGELOG is `bk-changelog`.
    $RCAD = @(((DeclTail $CONV 'retro-cadence:') -split '\s+') | Where-Object { $_ -ne '' })[0]
    if ($null -eq $RCAD -or $RCAD -eq '') { $RCAD = 'zzz-retro-cadence-unset' }
    $RPICK = @(((DeclTail $CONV 'retro-pick:') -split '\s+') | Where-Object { $_ -ne '' })[0]
    if ($null -eq $RPICK -or $RPICK -eq '') { $RPICK = 'zzz-retro-pick-unset' }
    $CHLOG = Join-Path $ROOT 'CHANGELOG.md'
    # THE STATUS VALUE IS PICKED BY POSITION, not spelled out -- this copy cannot carry non-ASCII, so
    # the value itself is unwritable here. The SECOND declared token is "nobody has taken it yet"; the
    # single source for that order is the convention's `retro-status:` line (same shape as `$rFirst`).
    $rUndone = if ($rStatSet.Count -gt 1) { $rStatSet[1] } else { '' }
    }
    $MDIR = Join-Path $PLAN_DIR 'milestones'   # (M116) through the plan input root -- every real-tree plan read is this or `$PLAN_DIR`
    function NthVer([string]$path, [string]$pfx, [int]$nth) {
        # -> the digits-and-dots token after `(v` or `[v` on the NTH line starting with $pfx.
        # No Korean word is matched (the .sh twin cannot differ): the shape alone carries the verdict.
        if (-not (Test-Path -LiteralPath $path)) { return '' }
        $c = 0
        foreach ($l in [System.IO.File]::ReadAllLines($path)) {
            if (-not $l.StartsWith($pfx, [System.StringComparison]::Ordinal)) { continue }
            $c++
            if ($c -ne $nth) { continue }
            $i = $l.IndexOf('(v', [System.StringComparison]::Ordinal)
            if ($i -lt 0) { $i = $l.IndexOf('[v', [System.StringComparison]::Ordinal) }
            if ($i -lt 0) { return '' }
            $t = $l.Substring($i + 2); $v = ''
            foreach ($c in $t.ToCharArray()) {
                if (($c -ge '0' -and $c -le '9') -or $c -eq '.') { $v += $c } else { break }
            }
            return $v
        }
        return ''
    }
    function FirstVer([string]$path, [string]$pfx) { return (NthVer $path $pfx 1) }
    # (M82) THE ORDER VERDICT'S BRANCHES ARE DECLARED -- `retro-order-branches:` carries the branch names and
    # `retro-order-verdict:` carries "name=value". The order of the conditions below IS the declaration's name order
    # (first condition -> first name). Names and values are never spelled here -- if they were, editing the
    # declaration would not move the verdict and the declaration checks would go vacuous (rf-88: one control per
    # transform the verdict reads -- O75 name position, O76 value read, O77 pair parsing).
    $ROB_KEY = 'retro-order-branches:'
    $ROV_KEY = 'retro-order-verdict:'
    # THE RUNNER'S CONDITION COUNT LIVES HERE, IN ONE PLACE (M82 review round 0 blocking 1) -- RoBranch's last branch uses it. When
    # the declaration's name count differs from it, O84 goes red. The position-based branch pins (O70-O74) stay trivially true when
    # a name is inserted into the declaration, so they cannot stand in for this count.
    $RO_CONDS = 4
    function RoBranch([string]$rv, [string]$c1, [string]$c2, [string]$base, [string]$roConv = '') {
        # THE RELEASE COMMIT IS NORMAL (M69 review round 1 blocking 1, round 2 blocking 1): release bumps
        # CHANGELOG and commits, the auto retro runs only AFTER the tag, so a release commit always carries
        # "retro == CHANGELOG second". Equality with the SECOND is accepted UNLESS the highest-numbered
        # milestone stands ON the CHANGELOG first -- then a milestone was set up after that release while
        # the retro never saw it, i.e. THE RETRO WAS SKIPPED. Round 2 asked "does the highest number have a
        # review" and went red on release commits made without one (debug release after a drafted
        # milestone, a forced release); the base version does not depend on reviews. An empty base does
        # not block.
        $o = [System.StringComparison]::Ordinal
        if ($rv -ne '' -and [string]::Equals($rv, $c1, $o)) { $k = 1 }
        elseif ($rv -ne '' -and [string]::Equals($rv, $c2, $o) -and -not [string]::Equals($base, $c1, $o)) { $k = 2 }
        elseif ($rv -ne '' -and [string]::Equals($rv, $c2, $o)) { $k = 3 }
        else { $k = $RO_CONDS }
        $names = @(DnNames $ROB_KEY $roConv)
        if ($names.Count -lt $k) { return '' }
        return [string]$names[$k - 1]
    }
    # "name=value" tokens of `retro-order-verdict:` only (a token whose `=` is first, last or missing is dropped).
    function RoPairs([string]$roConv = '') {
        return @(@(DnNames $ROV_KEY $roConv) | Where-Object { $j = $_.IndexOf('=', [System.StringComparison]::Ordinal); $j -gt 0 -and $j -lt ($_.Length - 1) })
    }
    function RoValue([string]$name, [string]$roConv = '') {
        if ($name -eq '') { return '' }
        foreach ($p in @(RoPairs $roConv)) {
            if ([string]::Equals((FlPairName $p), $name, [System.StringComparison]::Ordinal)) { return (FlPairMark $p) }
        }
        return ''
    }
    # ok only when the branch's value is `ok` -- an empty name (declaration empty / too few names), a missing value or a
    # value outside `ok` falls to no (it fails toward red).
    function BackstopVerdict([string]$rv, [string]$c1, [string]$c2, [string]$base, [string]$roConv = '') {
        if ([string]::Equals((RoValue (RoBranch $rv $c1 $c2 $base $roConv) $roConv), 'ok', [System.StringComparison]::Ordinal)) { return 'ok' }
        return 'no'
    }
    # Branch names without exactly one value pair + distinct pair names that are not branch names.
    function RoPairMismatch([string]$roConv = '') {
        $names = @(DnNames $ROB_KEY $roConv)
        $pn = @(@(RoPairs $roConv) | ForEach-Object { FlPairName $_ })
        $bad = 0
        foreach ($nm in $names) { if (@($pn | Where-Object { [string]::Equals($_, $nm, [System.StringComparison]::Ordinal) }).Count -ne 1) { $bad++ } }
        $ns = OrdSet $names
        foreach ($x in (OrdSet $pn)) { if (-not $ns.Contains($x)) { $bad++ } }
        return [string]$bad
    }
    function RoValueBad([string]$roConv = '') {
        return [string]@(@(RoPairs $roConv) | Where-Object { $v = FlPairMark $_; -not ([string]::Equals($v, 'ok', [System.StringComparison]::Ordinal) -or [string]::Equals($v, 'no', [System.StringComparison]::Ordinal)) }).Count
    }
    # 1 when the declared branch name count differs from the runner's condition count ($RO_CONDS), else 0.
    function RoCountBad([string]$roConv = '') {
        if (@(DnNames $ROB_KEY $roConv).Count -eq $RO_CONDS) { return '0' }
        return '1'
    }
    # Distinct backtick `ro-...` tokens in the conventions file that are not declared branch names (a rename that leaves the old
    # name behind in prose or a table).
    function RoStray([string]$roConv = '') {
        if ($roConv -eq '') { $roConv = $CONV }
        $names = OrdSet @(DnNames $ROB_KEY $roConv)
        $bt = [string][char]0x60
        $seen = New-Object System.Collections.Generic.HashSet[string]([System.StringComparer]::Ordinal)
        foreach ($ln in [System.IO.File]::ReadAllLines($roConv)) {
            $s = $ln
            while (($i = $s.IndexOf($bt + 'ro-', [System.StringComparison]::Ordinal)) -ge 0) {
                $s = $s.Substring($i + 1)
                $j = $s.IndexOf($bt, [System.StringComparison]::Ordinal)
                if ($j -lt 0) { break }
                [void]$seen.Add($s.Substring(0, $j))
                $s = $s.Substring($j + 1)
            }
        }
        return [string]@($seen | Where-Object { $_ -ne '' -and -not $names.Contains($_) }).Count
    }
    # A SYNTHETIC conventions file with only the two branch declarations and their definitions (the real file is never touched).
    function RoFixture([string]$mode) {
        $f = Join-Path $sbx ('conv-ro-' + $mode + '.md')
        $rob = 'zz-a zz-b zz-c zz-d'; $rov = 'zz-a=ok zz-b=ok zz-c=no zz-d=no'; $d1 = 'zz-a'; $d2 = 'zz-b'; $ex = ''
        $bt0 = [string][char]0x60
        switch ($mode) {
            'add' { $rob = 'zz-a zz-b zz-c zz-d zz-e'; $rov = 'zz-a=ok zz-b=ok zz-c=no zz-d=no zz-e=no'; $ex = '  - **' + $bt0 + 'zz-e' + $bt0 + '** - x' }
            'stray' { $ex = '  - see ' + $bt0 + 'ro-gone' + $bt0 }
            'dup' { $rob = 'zz-a zz-b zz-c zz-d zz-a' }
            'rename' { $rob = 'zz-q zz-b zz-c zz-d' }
            'flip' { $rov = 'zz-a=no zz-b=ok zz-c=no zz-d=no' }
            'swap' { $d1 = 'zz-b'; $d2 = 'zz-a' }
            'odd' { $rov = 'zz-a=ok =no zz-b= zz-c zz-d=no' }
            'badval' { $rov = 'zz-a=ok zz-b=ok zz-c=maybe zz-d=no' }
        }
        $bt = [string][char]0x60
        $lines = @('## fixture', '', ('  - ' + $bt + $ROB_KEY + $bt + ' ' + $rob), ('  - ' + $bt + $ROV_KEY + $bt + ' ' + $rov), '',
            ('  - **' + $bt + $d1 + $bt + '** - x'), ('  - **' + $bt + $d2 + $bt + '** - x'), ('  - **' + $bt + 'zz-c' + $bt + '** - x'), ('  - **' + $bt + 'zz-d' + $bt + '** - x'))
        if ($ex -ne '') { $lines += $ex }
        [System.IO.File]::WriteAllLines($f, [string[]]$lines, (New-Object System.Text.UTF8Encoding($false)))
        return $f
    }
    # The metadata key of `skills/milestone/template.md` ("- " + base-version in Korean + ":"), built
    # from code points because this copy carries no non-ASCII (tests/discover F5).
    $BASE_KEY = '- ' + (Uni 0xAE30, 0xBC18, 0x20, 0xBC84, 0xC804) + ':'
    function DocBase([string]$f) {
        # -> the digits-and-dots token after `v` in that doc's base-version line ('' when absent).
        if (-not (Test-Path -LiteralPath $f)) { return '' }
        foreach ($l in [System.IO.File]::ReadAllLines($f)) {
            if (-not $l.StartsWith($BASE_KEY, [System.StringComparison]::Ordinal)) { continue }
            $t = $l.Substring($BASE_KEY.Length).TrimStart([char[]]@(32, 9))
            if (-not $t.StartsWith('v', [System.StringComparison]::Ordinal)) { return '' }
            $v = ''
            foreach ($c in $t.Substring(1).ToCharArray()) {
                if (($c -ge '0' -and $c -le '9') -or $c -eq '.') { $v += $c } else { break }
            }
            return $v
        }
        return ''
    }
    function BaseVer([string]$mdir = $MDIR) {
        # -> the base version of the highest-numbered milestone doc.
        $bm = MstMax $mdir
        if ($bm -eq '') { return '' }
        return (DocBase (Join-Path $mdir ('M' + $bm + '.md')))
    }
    function VerRank([string]$chlog, [string]$ver) {
        # -> the 1-based position of the `### [` header carrying $ver (1 = newest; '' when absent).
        # POSITIONS ARE COMPARED, NOT VERSION NUMBERS (same grounds as the backstop).
        if ($ver -eq '' -or -not (Test-Path -LiteralPath $chlog)) { return '' }
        $n = 0
        foreach ($l in [System.IO.File]::ReadAllLines($chlog)) {
            if (-not $l.StartsWith('### [', [System.StringComparison]::Ordinal)) { continue }
            $n++
            $i = $l.IndexOf('[v', [System.StringComparison]::Ordinal)
            if ($i -lt 0) { continue }
            $v = ''
            foreach ($c in $l.Substring($i + 2).ToCharArray()) {
                if (($c -ge '0' -and $c -le '9') -or $c -eq '.') { $v += $c } else { break }
            }
            if ([string]::Equals($v, $ver, [System.StringComparison]::Ordinal)) { return [string]$n }
        }
        return ''
    }
    function DocClaims([string]$f) {
        # -> the keys on that doc's first `- retro-rows:` line.
        $out = New-Object System.Collections.ArrayList
        foreach ($l in [System.IO.File]::ReadAllLines($f)) {
            if (-not $l.StartsWith('- retro-rows:', [System.StringComparison]::Ordinal)) { continue }
            $tail = $l.Substring('- retro-rows:'.Length).Replace([string][char]13, '')
            foreach ($k in ($tail -split '[ \t]')) { if ($k -ne '') { [void]$out.Add($k) } }
            break
        }
        return $out.ToArray()
    }
    function ChlogFixture {
        # A SYNTHETIC CHANGELOG with three release headers (v3.0.0, v2.0.0, v1.0.0). It does not lean on
        # the real CHANGELOG, so the controls answer the same even on a release-commit tree.
        $f = Join-Path $sbx 'chlog-fixture.md'
        $lines = @('# Changelog', '<!-- [start:notes] ### [v9.9.9] distractor -->', '', '### [v3.0.0]', '', '- c', '', '### [v2.0.0]', '', '- b', '', '### [v1.0.0]', '', '- a')
        [System.IO.File]::WriteAllLines($f, [string[]]$lines, (New-Object System.Text.UTF8Encoding($false)))
        return $f
    }
    function BaseFixture {
        # -> a dir with two milestones (M9 base v1.0.0, M10 base v2.0.0). Numbers 9/10: a string sort
        # would pick M9 as the highest and yield v1.0.0 (bites a numeric-order regression).
        $d = Join-Path $sbx 'base-milestones'
        New-Item -ItemType Directory -Force -Path $d | Out-Null
        $enc = New-Object System.Text.UTF8Encoding($false)
        [System.IO.File]::WriteAllLines((Join-Path $d 'M9.md'), [string[]]@('# M9', ($BASE_KEY + ' v1.0.0')), $enc)
        [System.IO.File]::WriteAllLines((Join-Path $d 'M10.md'), [string[]]@('# M10', ($BASE_KEY + ' v2.0.0 (note)')), $enc)
        return $d
    }
    function RetroPairs([string]$path) {
        # -> "<row key> <status>" per data row inside the marker window. The row key is the FIRST
        # BACKTICK SEGMENT at the head of the item cell (same shape as the `absent-job-anchor:`
        # extraction); the title text is not a key because the retro rewrites titles.
        $out = New-Object System.Collections.ArrayList
        if ($rBlk -eq '' -or -not (Test-Path -LiteralPath $path)) { return $out.ToArray() }
        $inb = $false; $sep = $false
        foreach ($l in [System.IO.File]::ReadAllLines($path)) {
            if ($l.Contains('<!-- ' + $rBlk + ':start -->')) { $inb = $true; $sep = $false; continue }
            if ($l.Contains('<!-- ' + $rBlk + ':end -->')) { $inb = $false; continue }
            if ($inb -and (-not $sep)) { if ($l.Contains('---')) { $sep = $true }; continue }
            if ($inb -and $l.StartsWith('|', [System.StringComparison]::Ordinal)) {
                $f = $l -split '\|'
                if ($f.Count -lt 5) { continue }
                $a = $f[1].Split([char]96)
                if ($a.Count -lt 3 -or $a[1] -eq '') { continue }
                $v = $f[3].Replace([string][char]13, '').Replace('*', '').Replace(' ', '')
                $pp = $v.IndexOf('(', [System.StringComparison]::Ordinal)
                if ($pp -ge 0) { $v = $v.Substring(0, $pp) }
                [void]$out.Add($a[1] + ' ' + $v)
            }
        }
        return $out.ToArray()
    }
    function RetroKeys([string]$path) { return @(RetroPairs $path | ForEach-Object { $_.Split(' ')[0] }) }
    function DocReleased([string]$f) {
        # -> the digits-and-dots token after `v` on the doc's first `- released:` line (the release mark).
        if (-not (Test-Path -LiteralPath $f)) { return '' }
        foreach ($l in [System.IO.File]::ReadAllLines($f)) {
            if (-not $l.StartsWith('- released:', [System.StringComparison]::Ordinal)) { continue }
            $t = $l.Substring('- released:'.Length).TrimStart([char[]]@(32, 9))
            if (-not $t.StartsWith('v', [System.StringComparison]::Ordinal)) { return '' }
            $v = ''
            foreach ($c in $t.Substring(1).ToCharArray()) {
                if (($c -ge '0' -and $c -le '9') -or $c -eq '.') { $v += $c } else { break }
            }
            return $v
        }
        return ''
    }
    function MstNum([string]$name) {
        # -> the number when the name is exactly `M{digits}.md` (CASE-SENSITIVE, like the .sh glob/case), else ''.
        if ($name -cmatch '^M([0-9]+)\.md$') { return $Matches[1] }
        return ''
    }
    function TargetClaims([string]$mdir, [string]$rver, [string]$chlog, [int]$since) {
        # -> claimed keys of STALE TARGETS, ordinal-sorted. Number >= $since: picked by the RELEASE MARK -- a
        # target when the mark's header is at or below the retro's header. No mark -> not a target (in progress,
        # or only a debug release shipped: M70 review round 0 blocker). Number < $since: picked by the BASE
        # VERSION -- a target when its header is below the retro's header (milestones released before the mark
        # existed). The highest number is not a signal. Either position missing -> not a target (O41).
        $out = New-Object 'System.Collections.Generic.List[string]'
        $rr = VerRank $chlog $rver
        if ($rr -eq '') { return @() }
        foreach ($f in Get-ChildItem -LiteralPath $mdir -Filter 'M*.md' -ErrorAction SilentlyContinue) {
            $num = MstNum $f.Name
            if ($num -eq '') { continue }
            if ([int]$num -ge $since) {
                $rb = VerRank $chlog (DocReleased $f.FullName)
                if ($rb -eq '') { continue }
                if ([int]$rr -le [int]$rb) { foreach ($k in @(DocClaims $f.FullName)) { $out.Add($k) } }
            } else {
                $rb = VerRank $chlog (DocBase $f.FullName)
                if ($rb -eq '') { continue }
                if ([int]$rr -lt [int]$rb) { foreach ($k in @(DocClaims $f.FullName)) { $out.Add($k) } }
            }
        }
        $arr = $out.ToArray()
        [Array]::Sort($arr, [System.StringComparer]::Ordinal)
        return $arr
    }
    function ClaimBaseMissing([string]$mdir, [string]$chlog, [int]$since) {
        # -> declaring docs whose judged value has no CHANGELOG header. Judged value: the mark (only when a
        # mark line exists) for numbers >= $since, the base version below. Same name filter as TargetClaims
        # (M70 review round 0, minor 2).
        $n = 0
        foreach ($f in Get-ChildItem -LiteralPath $mdir -Filter 'M*.md' -ErrorAction SilentlyContinue) {
            $num = MstNum $f.Name
            if ($num -eq '') { continue }
            $lines = [System.IO.File]::ReadAllLines($f.FullName)
            $hasRows = $false; $hasMark = $false
            foreach ($l in $lines) {
                if ($l.StartsWith('- retro-rows:', [System.StringComparison]::Ordinal)) { $hasRows = $true }
                if ($l.StartsWith('- released:', [System.StringComparison]::Ordinal)) { $hasMark = $true }
            }
            if (-not $hasRows) { continue }
            if ([int]$num -ge $since) {
                if (-not $hasMark) { continue }
                $v = DocReleased $f.FullName
            } else {
                $v = DocBase $f.FullName
            }
            if ((VerRank $chlog $v) -eq '') { $n++ }
        }
        return $n
    }
    function MarkDup([string]$mdir) {
        # -> docs carrying more than one `- released:` line.
        $n = 0
        foreach ($f in Get-ChildItem -LiteralPath $mdir -Filter 'M*.md' -ErrorAction SilentlyContinue) {
            if ((MstNum $f.Name) -eq '') { continue }
            $c = 0
            foreach ($l in [System.IO.File]::ReadAllLines($f.FullName)) {
                if ($l.StartsWith('- released:', [System.StringComparison]::Ordinal)) { $c++ }
            }
            if ($c -gt 1) { $n++ }
        }
        return $n
    }
    function TargetFixture {
        # -> seven synthetic milestones, read with mark-since 5. M1-M4 by base version: M1 v1.0.0 k1, M2 v2.0.0 k2,
        # M3 v3.0.0 k3, M4 v9.9.9 k4 (no header). M5-M7 by mark (base v2.0.0 for all): M5 no mark k5 (in
        # progress, only a debug release shipped), M6 mark v3.0.0 k6, M7 mark v8.8.8 k7 (no header). An UNMARKED
        # doc AT the since-number (M5) tells `-ge` from `-gt` -- with `-gt` M5 falls to the base rule and becomes a
        # target at retro v3.0.0 (M70 review round 3, recommendation 3).
        $d = Join-Path $sbx 'target-milestones'
        New-Item -ItemType Directory -Force -Path $d | Out-Null
        $enc = New-Object System.Text.UTF8Encoding($false)
        foreach ($pair in @(@('1', '1.0.0'), @('2', '2.0.0'), @('3', '3.0.0'), @('4', '9.9.9'), @('5', '2.0.0'), @('6', '2.0.0'), @('7', '2.0.0'))) {
            $lines = New-Object System.Collections.ArrayList
            [void]$lines.Add('# M' + $pair[0]); [void]$lines.Add($BASE_KEY + ' v' + $pair[1]); [void]$lines.Add('- retro-rows: k' + $pair[0])
            if ($pair[0] -eq '6') { [void]$lines.Add('- released: v3.0.0') }
            if ($pair[0] -eq '7') { [void]$lines.Add('- released: v8.8.8') }
            [System.IO.File]::WriteAllLines((Join-Path $d ('M' + $pair[0] + '.md')), [string[]]$lines.ToArray(), $enc)
        }
        return $d
    }
    function MarkdupFixture {
        # -> a dir holding one doc with two mark lines.
        $d = Join-Path $sbx 'markdup-milestones'
        New-Item -ItemType Directory -Force -Path $d | Out-Null
        [System.IO.File]::WriteAllLines((Join-Path $d 'M1.md'), [string[]]@('# M1', '- released: v1.0.0', '- released: v2.0.0'), (New-Object System.Text.UTF8Encoding($false)))
        return $d
    }
    function HasMark([string]$f) {
        # -> $true when the doc has a `- released:` line (the same line prefix MarkDup counts).
        foreach ($l in [System.IO.File]::ReadAllLines($f)) {
            if ($l.StartsWith('- released:', [System.StringComparison]::Ordinal)) { return $true }
        }
        return $false
    }
    function MarkGap([string]$mdir, [string]$rdir, [int]$since) {
        # -> MISSING MARKS BELOW A MARKED MILESTONE (M70 review round 1 blocker, path a). The mark goes on EVERY
        # milestone shipped by the tag (number >= since, impl report present, no mark yet), so a doc numbered below
        # a marked milestone that meets those conditions should have been marked by that release -- ONE release
        # marked some and skipped a lower one. Nothing ABOVE the highest marked number is asked. A release that
        # omits the mark ENTIRELY never reaches here: the next marking release fills it with its own version (the
        # convention's boundary -- M70 review round 2 blocker).
        $top = 0
        foreach ($f in Get-ChildItem -LiteralPath $mdir -Filter 'M*.md' -ErrorAction SilentlyContinue) {
            $n = MstNum $f.Name
            if ($n -eq '') { continue }
            if (-not (HasMark $f.FullName)) { continue }
            if ([int]$n -gt $top) { $top = [int]$n }
        }
        $c = 0
        foreach ($f in Get-ChildItem -LiteralPath $mdir -Filter 'M*.md' -ErrorAction SilentlyContinue) {
            $n = MstNum $f.Name
            if ($n -eq '') { continue }
            if ([int]$n -lt $since) { continue }
            if ([int]$n -ge $top) { continue }
            if (-not (Test-Path -LiteralPath (Join-Path $rdir ('M' + $n + '-impl.md')))) { continue }
            if (HasMark $f.FullName) { continue }
            $c++
        }
        return $c
    }
    function GapFixture([string]$kind) {
        # -> seven milestones plus impl reports, read with mark-since 5. M4 impl, no mark (below since); M5 impl,
        # no mark (gap) / v1.0.0 (clean); M6 impl, mark v1.0.0; M7 impl, no mark (gap) / v2.0.0 (clean); M8 draft
        # (no impl, no mark); M9 impl, mark v2.0.0; M10 impl, no mark (above the highest mark -- in progress).
        # With gap the misses are M5 and M7.
        # - Two or more marks (M6, M9) tell the HIGHEST mark from the LOWEST one (M70 review round 2,
        #   recommendation 3 -- with the lowest mark M6, M7 sits above it and the count is 1).
        # - An impl-reported UNMARKED doc AT the since-number (M5) tells `-lt` from `-le` (M70 review round 3,
        #   recommendation 3 -- with `-le` M5 drops out and the count is 1).
        $d = Join-Path $sbx ('gap-' + $kind)
        $md = Join-Path $d 'm'; $rd = Join-Path $d 'r'
        New-Item -ItemType Directory -Force -Path $md | Out-Null
        New-Item -ItemType Directory -Force -Path $rd | Out-Null
        $enc = New-Object System.Text.UTF8Encoding($false)
        foreach ($n in @('4', '5', '6', '7', '8', '9', '10')) {
            $lines = New-Object System.Collections.ArrayList
            [void]$lines.Add('# M' + $n)
            if ($n -eq '6' -or ($n -eq '5' -and $kind -eq 'clean')) { [void]$lines.Add('- released: v1.0.0') }
            if ($n -eq '9' -or ($n -eq '7' -and $kind -eq 'clean')) { [void]$lines.Add('- released: v2.0.0') }
            [System.IO.File]::WriteAllLines((Join-Path $md ('M' + $n + '.md')), [string[]]$lines.ToArray(), $enc)
            if ($n -ne '8') { [System.IO.File]::WriteAllLines((Join-Path $rd ('M' + $n + '-impl.md')), [string[]]@('# M' + $n + ' impl'), $enc) }
        }
        return $d
    }
    function MarkSince([string]$mdir) {
        # -> the LOWEST number among marked milestones ('' when none). THE TARGET REPO'S DERIVED SINCE-NUMBER
        # (`mark-since-derived` -- M70 review round 3 blocker): a repo without the declaration uses this value. In
        # this repo it must equal the declaration (a retroactive mark below the since-number turns red here). The
        # mark test is the same line prefix MarkDup counts.
        $m = -1
        foreach ($f in Get-ChildItem -LiteralPath $mdir -Filter 'M*.md' -ErrorAction SilentlyContinue) {
            $n = MstNum $f.Name
            if ($n -eq '') { continue }
            if (-not (HasMark $f.FullName)) { continue }
            if ($m -lt 0 -or [int]$n -lt $m) { $m = [int]$n }
        }
        if ($m -lt 0) { return '' }
        return [string]$m
    }
    function MstMax([string]$mdir = $MDIR) {
        # -> the highest number AS WRITTEN in the file name ('' when none) -- BaseVer builds the doc
        # path from that string, the same shape as the .sh twin.
        $n = -1; $s = ''
        foreach ($f in Get-ChildItem -LiteralPath $mdir -Filter 'M*.md' -ErrorAction SilentlyContinue) {
            if ($f.Name -cmatch '^M([0-9]+)\.md$') { $v = [int]$Matches[1]; if ($v -gt $n) { $n = $v; $s = $Matches[1] } }
        }
        return $s
    }
    function MstClaims([string]$mdir = $MDIR) {
        # -> every declared key across all `M{number}.md` docs. Target selection lives in TargetClaims (M70).
        $out = New-Object System.Collections.ArrayList
        foreach ($f in Get-ChildItem -LiteralPath $mdir -Filter 'M*.md' -ErrorAction SilentlyContinue) {
            if (-not ($f.Name -cmatch '^M([0-9]+)\.md$')) { continue }
            foreach ($k in @(DocClaims $f.FullName)) { [void]$out.Add($k) }
        }
        return $out.ToArray()
    }
    function MstClaimDocs([string]$mdir = $MDIR) {
        # -> how many milestone docs CARRY a `- retro-rows:` line. This is the positive-control for the
        # claim-side extraction. An unconditional "extraction > 0" would COLLIDE WITH THE SILENCE-ZERO
        # CONTRACT (a repo that writes no claims would go red on a clean tree), so the question is
        # CONDITIONAL: if any doc carries the line, the extraction must not be 0 (M69 review rec. 6).
        $n = 0
        foreach ($f in Get-ChildItem -LiteralPath $mdir -Filter 'M*.md' -ErrorAction SilentlyContinue) {
            foreach ($l in [System.IO.File]::ReadAllLines($f.FullName)) {
                if ($l.StartsWith('- retro-rows:', [System.StringComparison]::Ordinal)) { $n++; break }
            }
        }
        return $n
    }
    function ClaimExtractOk([string]$mdir) {
        # O31's verdict as a function -- O35 feeds a declaration-free copy to this SAME function.
        if ((MstClaimDocs $mdir) -eq 0 -or (@(MstClaims $mdir)).Count -gt 0) { return 'ok' }
        return 'no'
    }
    function SilenceFixture {
        # -> a dir holding two real milestone docs (M1 and the highest) with `- retro-rows:` lines removed.
        $d = Join-Path $sbx 'silence-milestones'
        New-Item -ItemType Directory -Force -Path $d | Out-Null
        foreach ($n in @('1', (MstMax))) {
            $src = Join-Path $MDIR ('M' + $n + '.md')
            if (-not (Test-Path -LiteralPath $src)) { continue }
            $keep = @([System.IO.File]::ReadAllLines($src) | Where-Object { -not $_.StartsWith('- retro-rows:', [System.StringComparison]::Ordinal) })
            [System.IO.File]::WriteAllLines((Join-Path $d ('M' + $n + '.md')), [string[]]$keep, (New-Object System.Text.UTF8Encoding($false)))
        }
        return $d
    }
    function MstClaimDup {
        # -> how many milestone docs carry MORE THAN ONE `- retro-rows:` line. Both copies read only the
        # first and drop the rest, so a second line is a silent loss.
        $n = 0
        foreach ($f in Get-ChildItem -LiteralPath (Join-Path $PLAN_DIR 'milestones') -Filter 'M*.md' -ErrorAction SilentlyContinue) {
            $c = 0
            foreach ($l in [System.IO.File]::ReadAllLines($f.FullName)) {
                if ($l.StartsWith('- retro-rows:', [System.StringComparison]::Ordinal)) { $c++ }
            }
            if ($c -gt 1) { $n++ }
        }
        return $n
    }
    function MstClaimEmpty {
        # -> how many docs carry the line with an EMPTY value. The convention, the milestone skill and its
        # template all forbid it in three places; nothing bit it until now.
        $n = 0
        foreach ($f in Get-ChildItem -LiteralPath (Join-Path $PLAN_DIR 'milestones') -Filter 'M*.md' -ErrorAction SilentlyContinue) {
            foreach ($l in [System.IO.File]::ReadAllLines($f.FullName)) {
                if (-not $l.StartsWith('- retro-rows:', [System.StringComparison]::Ordinal)) { continue }
                $t = $l.Substring('- retro-rows:'.Length).Trim([char[]]@(32, 9, 13))
                if ($t -eq '') { $n++ }
                break
            }
        }
        return $n
    }
    function RetroKeyDup([string]$path) {
        # -> how many row keys occur more than once. ClaimStale reads the FIRST match only.
        $seen = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
        $dup = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
        foreach ($k in @(RetroKeys $path)) { if (-not $seen.Add($k)) { [void]$dup.Add($k) } }
        return $dup.Count
    }
    function ClaimMissing([string]$path, $keys) {
        # The key list is an ARGUMENT for the sake of the CONTROL: when the only milestone that declares
        # is the highest-numbered one the target set is empty, the verdict is always 0 and the control
        # asks nothing. The fixture feeds keys to the SAME function.
        # ORDINAL, NOT -notcontains/-eq -- PowerShell's default comparison IGNORES CASE while the
        # .sh twin greps case-sensitively, so `RF-02` would be green here and red there. Part G closed
        # the same trap with an ordinal HashSet; this is that shape (M69 review blocking 2).
        $have = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
        foreach ($h in @(RetroKeys $path)) { [void]$have.Add($h) }
        $n = 0
        foreach ($k in @($keys)) { if (-not [string]::IsNullOrEmpty($k) -and (-not $have.Contains($k))) { $n++ } }
        return $n
    }
    function ClaimStale([string]$path, $keys) {
        $pairs = @(RetroPairs $path)
        $n = 0
        foreach ($k in @($keys)) {
            if ([string]::IsNullOrEmpty($k)) { continue }
            foreach ($p in $pairs) {
                $q = $p.Split(' ')
                if ([string]::Equals($q[0], $k, [System.StringComparison]::Ordinal)) { if ([string]::Equals($q[1], $rUndone, [System.StringComparison]::Ordinal)) { $n++ }; break }
            }
        }
        return $n
    }
    function KeyWithStat([string]$path, [string]$stat) {
        foreach ($p in (RetroPairs $path)) { $q = $p.Split(' '); if ([string]::Equals($q[1], $stat, [System.StringComparison]::Ordinal)) { return $q[0] } }
        return ''
    }
    function RtOpenFixture([string]$src = '') {
        if ($src -eq '') { $src = $RETRO }
        $fx = Join-Path $sbx 'retro-open.md'
        $row = '| `rf-00` **synthetic open row** | - | **' + $rUndone + '** | - |'
        $s = 0; $added = $false; $top = $false
        $out = New-Object System.Collections.Generic.List[string]
        foreach ($l in [System.IO.File]::ReadAllLines($src)) {
            if ($l.StartsWith('## ', [System.StringComparison]::Ordinal)) { $s++; if ($s -eq 3 -and -not $added) { $out.Add($row); $added = $true } }
            if ($l.Contains('<!-- ' + $rBlk + ':end -->') -and -not $top) { $out.Add($row); $top = $true }
            $out.Add($l)
        }
        if ($s -eq 2 -and -not $added) { $out.Add($row) }
        [System.IO.File]::WriteAllLines($fx, [string[]]@($out), (New-Object System.Text.UTF8Encoding($false)))
        return $fx
    }
    function RtOpenClaim([string]$path = '') {
        # O24's control value -- the first open key of the top table fed to ClaimStale, or the synthetic open row of a copy
        if ($path -eq '') { $path = $RETRO }
        $k = KeyWithStat $path $rUndone
        if ($k -ne '') { return [string](ClaimStale $path @($k)) }
        return [string](ClaimStale (RtOpenFixture $path) @('rf-00'))
    }
    function RetroOutFixture {
        # A copy with ONE keyed row appended OUTSIDE the marker window. This is what bites a helper
        # that widens the window past the topmost section: the older section tables carry NO row keys,
        # so widening alone leaves the key set unchanged (measured green during implementation).
        $f = Join-Path $sbx 'retro-outside.md'
        $out = New-Object System.Collections.ArrayList
        foreach ($l in [System.IO.File]::ReadAllLines($RETRO)) { [void]$out.Add($l) }
        [void]$out.Add('| ' + [char]96 + 'zzz-outside' + [char]96 + ' **zzz** | zzz | **' + $rUndone + '** | zzz |')
        [System.IO.File]::WriteAllLines($f, $out.ToArray(), (New-Object System.Text.UTF8Encoding($false)))
        return $f
    }
    function RetroVerFixture([string]$mode) {
        # badver: changes ONLY the base version in the TOPMOST section heading.
        $f = Join-Path $sbx ('retro-' + $mode + '.md')
        $out = New-Object System.Collections.ArrayList
        $done = $false
        foreach ($l in [System.IO.File]::ReadAllLines($RETRO)) {
            if ((-not $done) -and $l.StartsWith('## ', [System.StringComparison]::Ordinal)) {
                $done = $true
                if ($mode -eq 'badver') { [void]$out.Add([regex]::Replace($l, '\(v[0-9.]*', '(v0.0.0')); continue }
            }
            [void]$out.Add($l)
        }
        [System.IO.File]::WriteAllLines($f, $out.ToArray(), (New-Object System.Text.UTF8Encoding($false)))
        return $f
    }
    function RetroVals([string]$path) {
        # THE WINDOW IS AN ASCII MARKER BLOCK -- matching a (Korean) section heading would silently
        # lose the window when the heading changes, and this copy cannot carry it under the
        # byte>127 = 0 rule (same grounds as the epic block). Skipping the header row is structural
        # too: inside the window only rows AFTER the separator (`---`) are data.
        $out = New-Object System.Collections.ArrayList
        if ($rBlk -eq '' -or -not (Test-Path $path)) { return $out.ToArray() }
        $inb = $false
        $sep = $false
        foreach ($l in [System.IO.File]::ReadAllLines($path)) {
            if ($l.Contains('<!-- ' + $rBlk + ':start -->')) { $inb = $true; $sep = $false; continue }
            if ($l.Contains('<!-- ' + $rBlk + ':end -->')) { $inb = $false; continue }
            if ($inb -and (-not $sep)) { if ($l.Contains('---')) { $sep = $true }; continue }
            if ($inb -and $l.StartsWith('|', [System.StringComparison]::Ordinal)) {
                $f = $l -split '\|'
                if ($f.Count -lt 5) { continue }
                $v = $f[3]
                $v = $v.Replace([string][char]13, '').Replace('*', '').Replace(' ', '')
                $pp = $v.IndexOf('(', [System.StringComparison]::Ordinal)
                if ($pp -ge 0) { $v = $v.Substring(0, $pp) }
                [void]$out.Add($v)
            }
        }
        return $out.ToArray()
    }
    function RetroRows([string]$path) { return @(RetroVals $path).Count }
    function RetroBad([string]$path) {
        # AN EMPTY VALUE COUNTS AS OUTSIDE THE SET -- blanking a cell is a quieter path than
        # deleting it, so letting it pass would make this check vacuous right there.
        $n = 0
        foreach ($v in (RetroVals $path)) {
            if ($rStatSet -notcontains $v) { $n++ }
        }
        return $n
    }
    function RetroFixture([string]$mode) {
        # Touches ONLY THE FIRST DATA ROW -- the point is whether the verdict turns on that one row.
        # WITH NO RETRO DOCUMENT this writes an EMPTY copy instead of throwing. The .sh twin already
        # behaves that way (awk on a missing file yields an empty output), and a copy that DIES is not
        # the same verdict as a copy that goes RED -- the two copies must say the same thing.
        $f = Join-Path $sbx ('retro-' + $mode + '.md')
        $out = New-Object System.Collections.ArrayList
        if (-not (Test-Path $RETRO)) {
            [System.IO.File]::WriteAllLines($f, @(), (New-Object System.Text.UTF8Encoding($false)))
            return $f
        }
        $inb = $false
        $sep = $false
        $done = $false
        foreach ($l in [System.IO.File]::ReadAllLines($RETRO)) {
            if ($l.Contains('<!-- ' + $rBlk + ':start -->')) { $inb = $true; $sep = $false; [void]$out.Add($l); continue }
            if ($l.Contains('<!-- ' + $rBlk + ':end -->')) { $inb = $false; [void]$out.Add($l); continue }
            if ($inb -and (-not $sep)) { if ($l.Contains('---')) { $sep = $true }; [void]$out.Add($l); continue }
            if ($inb -and (-not $done) -and $l.StartsWith('|', [System.StringComparison]::Ordinal)) {
                $f2 = $l -split '\|'
                if ($f2.Count -ge 5 -and $mode -ne 'clean') {
                    $done = $true
                    if ($mode -eq 'outset') { $f2[3] = ' zzz-gone ' }
                    elseif ($mode -eq 'blank') { $f2[3] = '  ' }
                    elseif ($mode -eq 'paren') { $f2[3] = ' **' + $rFirst + '(zzz-note)** ' }
                    [void]$out.Add(($f2 -join '|'))
                    continue
                }
            }
            [void]$out.Add($l)
        }
        if ($mode -eq 'dup') {
            [void]$out.Add('')
            [void]$out.Add('<!-- ' + $rBlk + ':start -->')
            [void]$out.Add('')
            [void]$out.Add('| item | source | status | where |')
            [void]$out.Add('|---|---|---|---|')
            [void]$out.Add('| zzz-dup | zzz | ' + $rFirst + ' | zzz |')
            [void]$out.Add('<!-- ' + $rBlk + ':end -->')
        }
        [System.IO.File]::WriteAllLines($f, $out.ToArray(), (New-Object System.Text.UTF8Encoding($false)))
        return $f
    }
    function RetroBlocks([string]$path) {
        # -> how many marker windows the document has. The window MUST be unique: the
        # convention says "the read range is the topmost section table only", but RetroVals
        # above reads EVERY marker block in the file. Leave the previous section marker in
        # place when stamping a new one and already-disposed rows come back to life while
        # O4 stays GREEN (every value is still in the declared set). Opened by measurement
        # during the 2026-08-31 retro run.
        if (-not (Test-Path $path)) { return 0 }
        $n = 0
        foreach ($l in [System.IO.File]::ReadAllLines($path)) {
            if ($l.Contains('<!-- ' + $rBlk + ':start -->')) { $n++ }
        }
        return $n
    }
    function MstHits {
        # How many DISTINCT declared status values appear in the milestone skill.
        $n = 0
        $txt = [System.IO.File]::ReadAllText((Join-Path $ROOT 'skills/milestone/SKILL.md'))
        foreach ($v in $rStatSet) {
            if ($txt.Contains($v)) { $n++ }
        }
        return $n
    }
    if (PartOn 'O') {
    # (O3) Extraction positive-control -- a broken marker/table parse makes the main check vacuous.
    Chk "O3: follow-up row extraction positive-control (>0)" $(if ((RetroRows $RETRO) -gt 0) { 'ok' } else { 'no' }) 'ok'
    # (O4) THE MAIN CHECK. Every status value in the table must be inside the declared set.
    Chk "O4: main check -- status values outside the declared set: 0" ([string](RetroBad $RETRO)) '0'
    # Fixture controls -- the REAL verdict runs against the fixture (M46 precedent), both directions.
    Chk "O5: control -- a value outside the set is caught" ([string](RetroBad (RetroFixture 'outset'))) '1'
    Chk "O6: control -- a blanked status cell is caught too" ([string](RetroBad (RetroFixture 'blank'))) '1'
    Chk "O7: negative control -- an untouched copy stays green" ([string](RetroBad (RetroFixture 'clean'))) '0'
    # (O8) Absence control -- with no retro document this part stays SILENT (the noise-0 contract).
    Chk "O8: absence control -- no retro document means 0 rows" ([string](RetroRows (Join-Path $sbx 'zzz-no-retro.md'))) '0'
    # (O9) FALSE-POSITIVE DIRECTION. An in-set value carrying a parenthetical note is normal prose;
    # if normalization breaks, this reddens (M49's blocker came from this direction being empty).
    Chk "O9: false-positive direction -- in-set value with a parenthetical passes" ([string](RetroBad (RetroFixture 'paren'))) '0'
    # (O10/O11) The consumer's wiring. It must say it reads, and must NOT re-enumerate the rules.
    Chk "O10: the milestone skill points at the retro document" $(if ([System.IO.File]::ReadAllText((Join-Path $ROOT 'skills/milestone/SKILL.md')).Contains('docs/reports/retro.md')) { 'ok' } else { 'no' }) 'ok'
    Chk "O11: no duplication -- the skill does not enumerate the status set" $(if ((MstHits) -le 1) { 'ok' } else { 'no' }) 'ok'
    # (O12-O14 / M58) UNIQUENESS OF THE CONSUMER WINDOW. RetroVals reads every block, so a second
    # window makes the cross-history read the convention forbids succeed silently. Redden it here.
    Chk "O12: main check -- exactly one marker window" ([string](RetroBlocks $RETRO)) '1'
    # Fixture control -- the REAL verdict runs on the copy (M46 precedent): a second window is caught.
    Chk "O13: control -- two windows are caught" ([string](RetroBlocks (RetroFixture 'dup'))) '2'
    # False-positive direction -- an untouched copy still has exactly one.
    Chk "O14: false-positive direction -- untouched copy has one window" ([string](RetroBlocks (RetroFixture 'clean'))) '1'
    # (O15-O59 / M69-M70) The three main checks are (1) did the retro run after the release (the backstop),
    # (2) is each declared row key still tracked, (3) does a released milestone claim a row that is
    # still untaken. Controls feed keys and copies to the SAME functions (the M46/M47 precedent).
    Chk "O17: retro base-version extraction positive-control" $(if ((FirstVer $RETRO '## ') -ne '') { 'ok' } else { 'no' }) 'ok'
    $RBASE = BaseVer $MDIR
    $RVER = FirstVer $RETRO '## '
    $RMARK = @(((DeclTail $CONV 'retro-release-mark:') -split '\s+') | Where-Object { $_ -ne '' })[0]
    if ($null -eq $RMARK -or $RMARK -eq '') { $RMARK = 'zzz-retro-release-mark-unset' }
    $RDERIVE = @(((DeclTail $CONV 'retro-mark-derive:') -split '\s+') | Where-Object { $_ -ne '' })[0]
    if ($null -eq $RDERIVE -or $RDERIVE -eq '') { $RDERIVE = 'zzz-retro-mark-derive-unset' }
    $rSinceTok = @(((DeclTail $CONV 'retro-mark-since:') -split '\s+') | Where-Object { $_ -ne '' })[0]
    $RSINCE = ''
    if ($null -ne $rSinceTok -and $rSinceTok -cmatch '^M([0-9]+)$') { $RSINCE = $Matches[1] }
    $RSINCE_N = if ($RSINCE -eq '') { 0 } else { [int]$RSINCE }
    Chk "O18: main check -- the topmost retro base version matches CHANGELOG (the second header too on a release commit)" (BackstopVerdict (FirstVer $RETRO '## ') (NthVer $CHLOG '### [' 1) (NthVer $CHLOG '### [' 2) $RBASE) 'ok'
    Chk "O19: control -- a copy whose base version lags is caught" (BackstopVerdict (FirstVer (RetroVerFixture 'badver') '## ') (NthVer $CHLOG '### [' 1) (NthVer $CHLOG '### [' 2) $RBASE) 'no'
    Chk "O20: row-key extraction positive-control (>0)" $(if ((@(RetroKeys $RETRO)).Count -gt 0) { 'ok' } else { 'no' }) 'ok'
    Chk "O21: main check -- every declared row key exists in the topmost table" ([string](ClaimMissing $RETRO (MstClaims))) '0'
    Chk "O22: control -- a key absent from the table is caught" ([string](ClaimMissing $RETRO @('zzz-key-gone'))) '1'
    Chk "O23: main check -- no claim of a milestone above a release the retro saw is still untaken" ([string](ClaimStale $RETRO (TargetClaims $MDIR $RVER $CHLOG $RSINCE_N))) '0'
    Chk "O24: control -- the key of an untaken row is caught (a synthetic open row when the top table has none, M101 rf-128)" (RtOpenClaim) '1'
    Chk "O25: negative control -- the key of a taken row is not counted" ([string](ClaimStale $RETRO @((KeyWithStat $RETRO $rFirst)))) '0'
    Chk "O28: the cadence co-term is present at both restatement sites" ((ScopeTok (Join-Path $ROOT 'skills/release/SKILL.md') $RCAD) + (ScopeTok (Join-Path $ROOT 'docs/commands.md') $RCAD)) 'yesyes'
    Chk "O29: the claimed-row co-term is present at both restatement sites" ((ScopeTok (Join-Path $ROOT 'skills/milestone/SKILL.md') $RPICK) + (ScopeTok (Join-Path $ROOT 'skills/milestone/template.md') $RPICK)) 'yesyes'
    Chk "O30: window control -- a keyed row outside the marker window is not seen" ([string](ClaimStale (RetroOutFixture) @('zzz-outside'))) '0'
    # (O31-O35 / M69 review round 1) Closing the four blanks the review opened: the claim-side
    # extraction gets a CONDITIONAL positive-control (`O31`), the three declaration-shape rules get cases
    # (`O32`-`O34`), and the silence-zero negative control finally exists (`O35`).
    Chk "O31: claim extraction conditional positive-control" (ClaimExtractOk $MDIR) 'ok'
    Chk "O32: no milestone doc carries two retro-rows lines" ([string](MstClaimDup)) '0'
    Chk "O33: no milestone doc carries an empty retro-rows value" ([string](MstClaimEmpty)) '0'
    Chk "O34: no duplicate row key in the retro table" ([string](RetroKeyDup $RETRO)) '0'
    # (O35) SILENCE-ZERO NEGATIVE CONTROL -- with no declaration in play the verdict must stay 0. A repo
    # that does not write claims IS this state, and its clean tree going red would break the contract.
    # A LITERAL EMPTY KEY LIST IS NOT FED -- the loops would run zero times and the answer would be 0 by
    # construction (round 1, recommendation 3). A declaration-free COPY goes through extraction, the
    # conditional control and both main checks -- the SAME functions.
    $SILM = SilenceFixture
    Chk "O35: negative control -- a declaration-free doc set keeps the extraction control and verdicts quiet" ((ClaimExtractOk $SILM) + [string](ClaimMissing $RETRO (MstClaims $SILM)) + [string](ClaimStale $RETRO (TargetClaims $SILM $RVER $CHLOG $RSINCE_N))) 'ok00'
    # (O36-O40 / M69 review rounds 2-3) THE BACKSTOP'S RELEASE-COMMIT BRANCH -- closing the blocker where O18
    # went red on release commits, with a control per direction. Verdict values come from SYNTHETIC fixtures.
    $CHFX = ChlogFixture
    Chk "O36: control -- a base older than the first header accepts the second header (release commit)" (BackstopVerdict '2.0.0' (NthVer $CHFX '### [' 1) (NthVer $CHFX '### [' 2) '2.0.0') 'ok'
    Chk "O37: control -- a base equal to the first header refuses the second header (retro skipped)" (BackstopVerdict '2.0.0' (NthVer $CHFX '### [' 1) (NthVer $CHFX '### [' 2) '3.0.0') 'no'
    Chk "O38: control -- two releases behind is caught" (BackstopVerdict '1.0.0' (NthVer $CHFX '### [' 1) (NthVer $CHFX '### [' 2) '1.0.0') 'no'
    Chk "O39: base-version extraction positive-control (real highest-numbered doc)" $(if ($RBASE -ne '') { 'ok' } else { 'no' }) 'ok'
    Chk "O40: base-version extraction control -- reads the numerically highest doc and drops the trailing note" (BaseVer (BaseFixture)) '2.0.0'
    # (O41-O45 / M70) STALE TARGETS ARE PICKED BY BASE-VERSION POSITION -- replacing "skip the highest number".
    # Controls feed synthetic milestones and the synthetic CHANGELOG to the SAME functions, one per direction
    # (all-in, all-out, old highest-number rule, equal/below boundary, base with no header).
    Chk "O41: every declaring milestone's base version has a CHANGELOG header" ([string](ClaimBaseMissing $MDIR $CHLOG $RSINCE_N)) '0'
    $TGFX = TargetFixture
    Chk "O42: target control -- with retro v2.0.0 only M1 (base rule) is a target (mark v3.0.0 is still above the retro)" ((@(TargetClaims $TGFX '2.0.0' $CHFX 5)) -join ' ') 'k1'
    Chk "O43: target control -- with retro v3.0.0 M1, M2 and the equal-mark M6 are targets (unmarked M5 at the since-number is not)" ((@(TargetClaims $TGFX '3.0.0' $CHFX 5)) -join ' ') 'k1 k2 k6'
    Chk "O44: control -- claims whose judged value has no header (base M4, mark M7) are counted separately" ([string](ClaimBaseMissing $TGFX $CHFX 5)) '2'
    Chk "O45: the ordering-rule alias is present in the milestone skill" (ScopeTok (Join-Path $ROOT 'skills/milestone/SKILL.md') $RCAD) 'yes'
    # (O46-O52 / M70 review round 0 blocker) THE RELEASE MARK -- a debug release made the base-version rule
    # false, so milestones at or above the since-number are picked by the `- released:` mark the release leaves.
    # Whether a release omitted the mark ENTIRELY is not asked (the convention's boundary -- the next marking
    # release fills it with a later version). A release that marked some and skipped a lower one is bitten by O53.
    Chk "O48: mark since-number extraction positive-control (M{digits})" $(if ($RSINCE -ne '') { 'ok' } else { 'no' }) 'ok'
    Chk "O49: the release-mark co-term is present at both restatement sites" ((ScopeTok (Join-Path $ROOT 'skills/release/SKILL.md') $RMARK) + (ScopeTok (Join-Path $ROOT 'docs/commands.md') $RMARK)) 'yesyes'
    Chk "O50: main check -- milestone docs carrying more than one mark line: 0" ([string](MarkDup $MDIR)) '0'
    Chk "O51: control -- a doc with two mark lines is counted" ([string](MarkDup (MarkdupFixture))) '1'
    # (O53-O55 / M70 review round 1 blocker) MISSING MARKS -- the mark goes on every milestone the tag ships, so
    # below a marked milestone an impl-reported doc without a mark is a miss (it turns path a's vacuous pass red).
    # The controls feed two synthetic fixtures (miss / no miss) to the SAME function, with a below-since doc, a
    # draft, a doc above the highest mark and TWO marks present in both. What turns red is a PARTIAL omission by one
    # release; an entire omission is filled by the next release with a later version and never reaches here.
    Chk "O53: main check -- missing marks below a marked milestone: 0" ([string](MarkGap $MDIR (Join-Path $ROOT 'docs/reports') $RSINCE_N)) '0'
    $GPFX = GapFixture 'gap'
    Chk "O54: control -- below the highest mark M9 the impl-reported unmarked M5 (at the since-number) and M7 count (M4 below since, M8 draft, M10 above the highest mark do not)" ([string](MarkGap (Join-Path $GPFX 'm') (Join-Path $GPFX 'r') 5)) '2'
    $GPCL = GapFixture 'clean'
    Chk "O55: negative control -- with M5 and M7 marked too the count is 0" ([string](MarkGap (Join-Path $GPCL 'm') (Join-Path $GPCL 'r') 5)) '0'
    # (O56-O59 / M70 review round 3 blocker) THE SINCE-NUMBER DOES NOT FALL BACK TO TARGET REPOS (`mark-since-derived`)
    # -- a repo without the declaration uses the lowest marked number. In this repo that derived value must equal
    # the declaration (with no mark it is the declaration itself). The control feeds clean (marks M5, M6, M7, M9),
    # gap (marks M6, M9) and a mark-free dir to the SAME function -- the highest mark gives 9 and 9, a dead
    # extraction gives empty values. Whether the derivation really runs in a target repo is not asked (the
    # harness never runs there).
    $RSMIN = MarkSince $MDIR
    $rsEff = if ($RSMIN -eq '') { $RSINCE } else { $RSMIN }
    Chk "O56: main check (ms-min-mark) -- when a mark exists the lowest marked number equals the declared since-number" $(if ($RSINCE -ne '' -and $rsEff -eq $RSINCE) { 'ok' } else { 'no' }) 'ok'
    $nomk = Join-Path $sbx 'nomark-milestones'
    New-Item -ItemType Directory -Force -Path $nomk | Out-Null
    [System.IO.File]::WriteAllLines((Join-Path $nomk 'M1.md'), [string[]]@('# M1'), (New-Object System.Text.UTF8Encoding($false)))
    Chk "O57: control (ms-min-mark) -- lowest marked number (clean 5, gap 6, no mark empty)" ((MarkSince (Join-Path $GPCL 'm')) + '|' + (MarkSince (Join-Path $GPFX 'm')) + '|' + (MarkSince $nomk)) '5|6|'
    Chk "O59: the since-derivation co-term is present at all three restatement sites" ((ScopeTok (Join-Path $ROOT 'skills/release/SKILL.md') $RDERIVE) + (ScopeTok (Join-Path $ROOT 'skills/retro/SKILL.md') $RDERIVE) + (ScopeTok (Join-Path $ROOT 'docs/commands.md') $RDERIVE)) 'yesyesyes'
    # (O60-O83 / M82) THE ORDER VERDICT'S BRANCH NAMES ARE DECLARED -- the old prose list is `retro-order-branches:` +
    # `retro-order-verdict:` + one definition item per name. O60-O69 are the same declaration checks as the M78/M79 floor
    # and notice declarations. O70-O74 PIN each branch: a synthetic input that falls in that branch must yield the name at
    # that position (reordering the runner's conditions goes red here). O75-O83 are TRANSFORM CONTROLS -- each place the
    # verdict reads the declaration gets a synthetic conventions file and the output must follow (rf-88). Whether a
    # definition's meaning matches the runner's condition is not asked (the convention's "what the machine asks").
    Chk "O62: branch name and value pair extraction positive-control (>=1)" $(if (@(DnNames $ROB_KEY).Count -ge 1 -and @(RoPairs).Count -ge 1) { 'ok' } else { 'no' }) 'ok'
    Chk "O68: main check -- the value declaration's name set equals the branch name set" (RoPairMismatch) '0'
    Chk "O69: main check -- every branch value is ok or no" (RoValueBad) '0'
    function RoPin([int]$pos, [string]$rv, [string]$c1, [string]$c2, [string]$base) {
        $names = @(DnNames $ROB_KEY)
        if ($names.Count -lt $pos) { return 'no' }
        $want = [string]$names[$pos - 1]; $got = RoBranch $rv $c1 $c2 $base
        if ($want -ne '' -and [string]::Equals($want, $got, [System.StringComparison]::Ordinal)) { return 'yes' }
        return 'no'
    }
    Chk "O70: branch pin -- equal to the first header gives the first branch" (RoPin 1 '2.0.0' '2.0.0' '1.0.0' '1.0.0') 'yes'
    Chk "O71: branch pin -- equal to the second with a base unlike the first gives the second branch" (RoPin 2 '1.0.0' '2.0.0' '1.0.0' '1.0.0') 'yes'
    Chk "O72: branch pin -- equal to the second with a base equal to the first gives the third branch" (RoPin 3 '1.0.0' '2.0.0' '1.0.0' '2.0.0') 'yes'
    Chk "O73: branch pin -- two releases behind gives the fourth branch" (RoPin 4 '0.9.0' '2.0.0' '1.0.0' '1.0.0') 'yes'
    Chk "O74: branch pin -- an empty retro base version gives the fourth branch (even with empty first and second)" (RoPin 4 '' '' '' '1.0.0') 'yes'
    Chk "O75: transform control -- renaming the first branch in a synthetic conventions file yields the renamed name" ((RoBranch '2.0.0' '2.0.0' '1.0.0' '1.0.0' (RoFixture 'base')) + '|' + (RoBranch '2.0.0' '2.0.0' '1.0.0' '1.0.0' (RoFixture 'rename'))) 'zz-a|zz-q'
    Chk "O76: transform control -- flipping the first branch's value in a synthetic conventions file flips the verdict" ((BackstopVerdict '2.0.0' '2.0.0' '1.0.0' '1.0.0' (RoFixture 'base')) + (BackstopVerdict '2.0.0' '2.0.0' '1.0.0' '1.0.0' (RoFixture 'flip'))) 'okno'
    Chk "O77: transform control -- pair parsing drops tokens whose = is first, last or missing" ((@(RoPairs (RoFixture 'odd')) | ForEach-Object { $_ + ',' }) -join '') 'zz-a=ok,zz-d=no,'
    $rc1 = NthVer $CHLOG '### [' 1; $rc2 = NthVer $CHLOG '### [' 2
    Chk "O78: CHANGELOG first and second header extraction positive-control (real CHANGELOG -- both non-empty and different)" $(if ($rc1 -ne '' -and $rc2 -ne '' -and -not [string]::Equals($rc1, $rc2, [System.StringComparison]::Ordinal)) { 'ok' } else { 'no' }) 'ok'
    Chk "O79: transform control -- duplicating a branch name raises the uniqueness output by one" ([string]([int](DnDup $ROB_KEY (RoFixture 'dup')) - [int](DnDup $ROB_KEY (RoFixture 'base')))) '1'
    Chk "O80: transform control -- renaming a branch raises the declaration-to-definition and orphan outputs by one each" (([string]([int](DnDefBad $ROB_KEY (RoFixture 'rename')) - [int](DnDefBad $ROB_KEY (RoFixture 'base')))) + ([string]([int](DnDefOrphan $ROB_KEY (RoFixture 'rename')) - [int](DnDefOrphan $ROB_KEY (RoFixture 'base'))))) '11'
    Chk "O81: transform control -- swapping the first two definitions raises the order violations by one" ([string]([int](DnDefOrder $ROB_KEY (RoFixture 'swap')) - [int](DnDefOrder $ROB_KEY (RoFixture 'base')))) '1'
    Chk "O82: transform control -- renaming a branch turns the value cross-check red (one name without a pair + one pair without a name)" ((RoPairMismatch (RoFixture 'base')) + '|' + (RoPairMismatch (RoFixture 'rename'))) '0|2'
    Chk "O83: transform control -- values outside ok and no are counted" ((RoValueBad (RoFixture 'base')) + '|' + (RoValueBad (RoFixture 'badval'))) '0|1'
    # (O84-O87 / M82 review round 0 blocking 1, recommended 2) BRANCH COUNT AND NAME LEFTOVERS -- the position-based pins stay true
    # when a name is inserted, so the name COUNT is compared with the runner's condition count ($RO_CONDS -- one place) in O84. A rename
    # that leaves the old name in prose or a table is caught by O86.
    Chk "O84: main check -- the branch name count equals the runner's condition count" (RoCountBad) '0'
    Chk "O85: transform control -- a synthetic conventions file with one extra branch turns the count check red" ((RoCountBad (RoFixture 'base')) + '|' + (RoCountBad (RoFixture 'add'))) '0|1'
    Chk "O86: main check -- every backtick ro- token in the conventions file is a declared branch name" (RoStray) '0'
    Chk "O87: transform control -- one undeclared ro- token is counted" ((RoStray (RoFixture 'base')) + '|' + (RoStray (RoFixture 'stray'))) '0|1'
    # (O88-O99 / M85) THE WAYS INTO AND OUT OF THE TABLE -- the convention's `retro-flow:` name declaration, the `retro-flow-sites:`
    # site pairs, the `retro-gate-since:` and `retro-review-after:` values and their shapes. Not a time-based gate -- whether a
    # review mark was put on IN TIME or whether a next action is RIGHT is not asked. Key numbers are compared AS NUMBERS (`rf-99`
    # comes before `rf-105`; a string comparison flips them -- the below shape of O97 is that control. The wide shape, ten times the
    # start key, is at or above it both as a number and as a string; it checks that a large key is counted, not the comparison kind).
    $RFL_KEY = 'retro-flow:'
    $RFS_KEY = 'retro-flow-sites:'
    $RGS_KEY = 'retro-gate-since:'
    $RRA_KEY = 'retro-review-after:'
    $rPend = if ($rStatSet.Count -gt 2) { $rStatSet[2] } else { '' }
    $rDisp = if ($rStatSet.Count -gt 3) { $rStatSet[3] } else { '' }   # (M89) the fourth status value -- used by the review-mark control (O122)
    function RtDecl([string]$f = '') {
        if ($f -eq '') { $f = $CONV }
        return ((DeclCount $f $RFL_KEY) + (DeclCount $f $RFS_KEY) + (DeclCount $f $RGS_KEY) + (DeclCount $f $RRA_KEY) + '|' +
            (DnDup $RFL_KEY $f) + '|' + (DnDefBad $RFL_KEY $f) + '|' + (DnDefOrphan $RFL_KEY $f) + '|' + (DnDefOrder $RFL_KEY $f))
    }
    function RtSiteBad([string]$f = '', [string]$skRoot = '') {
        # -> names without exactly one site pair + pair names not declared + unknown sites + site files (of the two) not carrying the backticked name.
        return (FlowSiteBad $RFL_KEY $RFS_KEY $f $skRoot)   # (M90) the body is shared with Part M
    }
    function RtStray([string]$f = '', [string]$skRoot = '') {
        # -> backtick `rt-...` tokens (the part before `=` for site pairs) in the conventions (the whole conventions set when no argument)
        #    and the retro / milestone skills and templates that are not declared names (distinct tokens).
        return (FlowStray $RFL_KEY 'rt-' $f $skRoot)   # (M90) the body is shared with Part M
    }
    function RtSinceNum([string]$f = '') {
        # -> the number when `retro-gate-since:` is ONE token of `rf-` + digits ('' otherwise).
        if ($f -eq '') { $f = $CONV }
        $t = DeclTail $f $RGS_KEY
        if ($null -eq $t) { return '' }
        $tok = @($t -split '\s+' | Where-Object { $_ -ne '' })
        if ($tok.Count -eq 1 -and $tok[0] -cmatch '^rf-[0-9]+$') { return $tok[0].Substring(3) }
        return ''
    }
    function RtValuesBad([string]$f = '') {
        if ($f -eq '') { $f = $CONV }
        $c = 0
        if ((RtSinceNum $f) -eq '') { $c++ }
        $t = DeclTail $f $RRA_KEY
        $tok = @(if ($null -ne $t) { $t -split '\s+' | Where-Object { $_ -ne '' } })
        if (-not ($tok.Count -eq 1 -and $tok[0] -cmatch '^[0-9]+$' -and [long]$tok[0] -gt 0)) { $c++ }
        return [string]$c
    }
    function RtRows([string]$path) {
        # -> one object per data row inside the marker window: key, normalized status, the where-cell, the raw line.
        $out = New-Object System.Collections.ArrayList
        if ($rBlk -eq '' -or -not (Test-Path -LiteralPath $path)) { return $out.ToArray() }
        $inb = $false; $sep = $false
        foreach ($l in [System.IO.File]::ReadAllLines($path)) {
            if ($l.Contains('<!-- ' + $rBlk + ':start -->')) { $inb = $true; $sep = $false; continue }
            if ($l.Contains('<!-- ' + $rBlk + ':end -->')) { $inb = $false; continue }
            if ($inb -and (-not $sep)) { if ($l.Contains('---')) { $sep = $true }; continue }
            if ($inb -and $l.StartsWith('|', [System.StringComparison]::Ordinal)) {
                $fl = $l -split '\|'
                if ($fl.Count -lt 5) { continue }
                $a = $fl[1].Split([char]96)
                if ($a.Count -lt 3 -or $a[1] -eq '') { continue }
                $v = $fl[3].Replace([string][char]13, '').Replace('*', '').Replace(' ', '')
                $pp = $v.IndexOf('(', [System.StringComparison]::Ordinal)
                if ($pp -ge 0) { $v = $v.Substring(0, $pp) }
                $w = if ($fl.Count -ge 6) { $fl[4] } else { $null }
                [void]$out.Add([pscustomobject]@{ Key = $a[1]; Stat = $v; Where = $w; Line = $l })
            }
        }
        return $out.ToArray()
    }
    function RtGateBad([string]$path = '', [string]$f = '') {
        if ($path -eq '') { $path = $RETRO }
        $since = RtSinceNum $f
        if ($since -eq '') { return '0' }
        $c = 0
        foreach ($r in @(RtRows $path)) {
            if ($null -eq $r.Where -or -not ($r.Key -cmatch '^rf-[0-9]+$')) { continue }
            if (-not ($r.Stat -ceq $rUndone) -or [long]($r.Key.Substring(3)) -lt [long]$since) { continue }
            if (-not $r.Where.Contains('next:')) { $c++ }
            if (-not $r.Where.Contains('kin:')) { $c++ }
        }
        return [string]$c
    }
    function RtReviewBad([string]$path = '') {
        if ($path -eq '') { $path = $RETRO }
        $c = 0
        # The mark is a BARE token in the where cell -- a `review-due` right after a backtick is a prose mention, not a mark.
        # Looking at the whole line read a done row's prose as a mark (M85 review; the quoted / item cells of O99 are the control).
        $bt = [char]0x60
        foreach ($r in @(RtRows $path)) {
            if ($null -eq $r.Where) { continue }
            $hit = $false; $from = 0
            while (($i = $r.Where.IndexOf('review-due', $from, [System.StringComparison]::Ordinal)) -ge 0) {
                if ($i -eq 0 -or $r.Where[$i - 1] -ne $bt) { $hit = $true; break }
                $from = $i + 10
            }
            if (-not $hit) { continue }
            if (-not ($r.Stat -ceq $rUndone -or $r.Stat -ceq $rPend)) { $c++ }
        }
        return [string]$c
    }
    # A SYNTHETIC conventions file built from the real declaration's names and sites (the real file is never touched).
    function RtFixture([string]$mode) {
        $fx = Join-Path $sbx ('conv-rt-' + $mode + '.md')
        $bt = [string][char]0x60
        $names = @(DnNames $RFL_KEY)
        $nl = $names -join ' '
        $pl = @(DnPairs $RFS_KEY | ForEach-Object { $bt + $_ + $bt })
        $since = 'rf-105'; $after = '5'; $ex = ''
        switch ($mode) {
            'dup' { $nl = $nl + ' ' + $names[0] }
            'nosite' { $pl = @($pl | Select-Object -Skip 1) }
            'stray' { $ex = '  - see ' + $bt + 'rt-gone' + $bt }
            'badsince' { $since = 'M85' }
            'badafter' { $after = '0' }
        }
        $defs = @($names)
        if ($mode -eq 'nodef') { $defs = @($names | Select-Object -Skip 1) }
        if ($mode -eq 'swap' -and $names.Count -ge 2) { $defs = @($names[1], $names[0]) + @($names | Select-Object -Skip 2) }
        $raLine = if ($mode -eq 'noafter') { '  - zz' } else { '  - ' + $bt + $RRA_KEY + $bt + ' ' + $after }
        # (M89) nosince: the start-key declaration line removed
        $gsLine = if ($mode -eq 'nosince') { '  - zz' } else { '  - ' + $bt + $RGS_KEY + $bt + ' ' + $since }
        $lines = @('## fixture', '', ('  - ' + $bt + $RFL_KEY + $bt + ' ' + $nl), ('  - ' + $bt + $RFS_KEY + $bt + ' ' + ($pl -join ' ')),
            $gsLine, $raLine, '')
        foreach ($d in $defs) { $lines += ('  - **' + $bt + $d + $bt + '** - x') }
        if ($ex -ne '') { $lines += $ex }
        [System.IO.File]::WriteAllLines($fx, [string[]]$lines, (New-Object System.Text.UTF8Encoding($false)))
        return $fx
    }
    function RtSkillsFixture([string]$mode) {
        # -> the root of a copy of the retro / milestone skills and templates (drop: the first declared name's backtick token is removed from the retro template).
        $r = Join-Path $sbx ('rtsk-' + $mode)
        foreach ($s in @('retro', 'milestone')) {
            $d = Join-Path $r ('skills/' + $s)
            [void](New-Item -ItemType Directory -Force -Path $d)
            foreach ($x in @('SKILL.md', 'template.md')) { Copy-Item -LiteralPath (Join-Path $ROOT ('skills/' + $s + '/' + $x)) -Destination (Join-Path $d $x) -Force }
        }
        if ($mode -eq 'drop') {
            $bt = [string][char]0x60
            $n = @(DnNames $RFL_KEY)[0]
            $p = Join-Path $r 'skills/retro/template.md'
            $txt = [System.IO.File]::ReadAllText((Join-Path $ROOT 'skills/retro/template.md'))
            [System.IO.File]::WriteAllText($p, $txt.Replace($bt + $n + $bt, 'zz-gone'), (New-Object System.Text.UTF8Encoding($false)))
        }
        return $r
    }
    function RtRetroFixture([string]$mode) {
        # -> a copy of the retro with one synthetic row added at the end of the top window.
        $fx = Join-Path $sbx ('retro-rt-' + $mode + '.md')
        $bt = [string][char]0x60
        $s = RtSinceNum
        $below = if ($s.Length -gt 1) { '9' * ($s.Length - 1) } else { [string]([long]$s - 1) }
        $row = switch ($mode) {
            'base' { '| ' + $bt + 'rf-' + $s + $bt + ' **zz** | zz | **' + $rUndone + '** | next: zz kin: zz |' }
            'nonext' { '| ' + $bt + 'rf-' + $s + $bt + ' **zz** | zz | **' + $rUndone + '** | zz kin: zz |' }
            'nokin' { '| ' + $bt + 'rf-' + $s + $bt + ' **zz** | zz | **' + $rUndone + '** | next: zz |' }
            'below' { '| ' + $bt + 'rf-' + $below + $bt + ' **zz** | zz | **' + $rUndone + '** | zz |' }
            'wide' { '| ' + $bt + 'rf-' + $s + '0' + $bt + ' **zz** | zz | **' + $rUndone + '** | zz |' }
            'revdone' { '| ' + $bt + 'rf-0' + $bt + ' **zz** | zz | **' + $rFirst + '** | zz review-due |' }
            'revopen' { '| ' + $bt + 'rf-0' + $bt + ' **zz** | zz | **' + $rUndone + '** | zz review-due |' }
            'revquoted' { '| ' + $bt + 'rf-0' + $bt + ' **zz** | zz | **' + $rFirst + '** | zz ' + $bt + 'review-due' + $bt + ' zz |' }
            'revitem' { '| ' + $bt + 'rf-0' + $bt + ' **zz review-due** | zz | **' + $rFirst + '** | zz |' }
            # (M89) the gate applies to open rows only; the review mark accepts pending rows and refuses disposed rows
            'donegate' { '| ' + $bt + 'rf-' + $s + $bt + ' **zz** | zz | **' + $rFirst + '** | zz |' }
            'pendgate' { '| ' + $bt + 'rf-' + $s + $bt + ' **zz** | zz | **' + $rPend + '** | zz |' }
            'revpend' { '| ' + $bt + 'rf-0' + $bt + ' **zz** | zz | **' + $rPend + '** | zz review-due |' }
            'revdisp' { '| ' + $bt + 'rf-0' + $bt + ' **zz** | zz | **' + $rDisp + '** | zz review-due |' }
        }
        $src = [System.IO.File]::ReadAllLines($RETRO)
        $out = New-Object System.Collections.Generic.List[string]
        $on = $false; $done = $false; $buf = New-Object System.Collections.Generic.List[string]
        foreach ($l in $src) {
            if (-not $done -and $l.Contains('<!-- ' + $rBlk + ':end -->')) {
                $k = $buf.Count
                while ($k -gt 0 -and $buf[$k - 1].Trim() -eq '') { $k-- }
                for ($i = 0; $i -lt $k; $i++) { [void]$out.Add($buf[$i]) }
                [void]$out.Add($row)
                for ($i = $k; $i -lt $buf.Count; $i++) { [void]$out.Add($buf[$i]) }
                $buf.Clear(); $done = $true; [void]$out.Add($l); continue
            }
            if (-not $done -and $l.Contains('<!-- ' + $rBlk + ':start -->')) { $on = $true; [void]$out.Add($l); continue }
            if ($on -and -not $done) { [void]$buf.Add($l); continue }
            [void]$out.Add($l)
        }
        [System.IO.File]::WriteAllLines($fx, [string[]]$out, (New-Object System.Text.UTF8Encoding($false)))
        return $fx
    }
    Chk "O88: main check -- the four retro-flow declarations are one line each, names unique, one definition item per name, no orphan, declaration order" (RtDecl) '1111|0|0|0|0'
    Chk "O89: transform control -- in a synthetic conventions file a duplicated name, a removed definition and the first two definitions swapped each add one" (([string]([int](DnDup $RFL_KEY (RtFixture 'dup')) - [int](DnDup $RFL_KEY (RtFixture 'base')))) + '|' + ([string]([int](DnDefBad $RFL_KEY (RtFixture 'nodef')) - [int](DnDefBad $RFL_KEY (RtFixture 'base')))) + '|' + ([string]([int](DnDefOrder $RFL_KEY (RtFixture 'swap')) - [int](DnDefOrder $RFL_KEY (RtFixture 'base'))))) '1|1|1'
    Chk "O90: main check -- each declared name has one site pair and that site's skill and template carry the backticked name" (RtSiteBad) '0'
    Chk "O91: transform control -- a synthetic conventions file without one site pair and a copy whose restatement file lost the name each add one" (([string]([int](RtSiteBad (RtFixture 'nosite')) - [int](RtSiteBad (RtFixture 'base')))) + '|' + ([string]([int](RtSiteBad '' (RtSkillsFixture 'drop')) - [int](RtSiteBad '' (RtSkillsFixture 'clean'))))) '1|1'
    Chk "O92: main check -- every backtick rt- token in the conventions set and the retro / milestone skills and templates is a declared name" (RtStray) '0'
    Chk "O93: transform control -- one undeclared rt- token is counted" ([string]([int](RtStray (RtFixture 'stray')) - [int](RtStray (RtFixture 'base')))) '1'
    Chk "O94: main check -- the start key is one rf-{NN} token and the review threshold is a positive integer" (RtValuesBad) '0'
    Chk "O95: transform control -- a start key that is not a key shape, a review threshold of 0 and a removed threshold declaration line each add one" (([string]([int](RtValuesBad (RtFixture 'badsince')) - [int](RtValuesBad (RtFixture 'base')))) + '|' + ([string]([int](RtValuesBad (RtFixture 'badafter')) - [int](RtValuesBad (RtFixture 'base')))) + '|' + ([string]([int](RtValuesBad (RtFixture 'noafter')) - [int](RtValuesBad (RtFixture 'base'))))) '1|1|1'
    Chk "O96: main check -- every open row at or above the start key carries next: and kin: in its where cell" (RtGateBad) '0'
    $rtg0 = [int](RtGateBad)
    Chk "O97: transform control -- full marks 0, no next: 1, no kin: 1, below the start key (short nines) 0, ten times the start key (both missing) 2" (([string]([int](RtGateBad (RtRetroFixture 'base')) - $rtg0)) + '|' + ([string]([int](RtGateBad (RtRetroFixture 'nonext')) - $rtg0)) + '|' + ([string]([int](RtGateBad (RtRetroFixture 'nokin')) - $rtg0)) + '|' + ([string]([int](RtGateBad (RtRetroFixture 'below')) - $rtg0)) + '|' + ([string]([int](RtGateBad (RtRetroFixture 'wide')) - $rtg0))) '0|1|1|0|2'
    Chk "O98: main check -- every row carrying a bare review-due in its where cell is open or pending" (RtReviewBad) '0'
    $rtv0 = [int](RtReviewBad)
    Chk "O99: transform control -- a bare review-due on a done row adds one; on an open row, backticked, or in the item cell adds none" (([string]([int](RtReviewBad (RtRetroFixture 'revdone')) - $rtv0)) + '|' + ([string]([int](RtReviewBad (RtRetroFixture 'revopen')) - $rtv0)) + '|' + ([string]([int](RtReviewBad (RtRetroFixture 'revquoted')) - $rtv0)) + '|' + ([string]([int](RtReviewBad (RtRetroFixture 'revitem')) - $rtv0))) '1|0|0|0'
    # (O100-O117, M87, retro rf-107) SINCE-DERIVATION STEP NAMES -- the conventions' `mark-since-steps:` name declaration and its per-name
    # definition items. Declaration hygiene (O100-O105) comes from registry rows. The three restatement sites (release / retro skills and
    # the command catalog) point at the steps BY NAME; per site the window runs from just after the FIRST occurrence of the backticked
    # co-term token mark-since-derived to just before the first following occurrence of the backticked declaration-key token
    # mark-since-steps: . Anchors are a main check first -- present, one, in order (O107, conventions checklist item on controlling the window inside/before/after). Only tokens
    # wrapped in ONE backtick pair of the shape ms-[a-z0-9-]+ count. The step this runner implements is named by the O56 / O57 labels
    # (ms-min-mark today) and O116 asks that every ms- name in either runner's case labels is declared. Not asked: what a definition
    # sentence means, and whether the steps the runner does not implement really run in target repos. Same functions as the .sh twin.
    $MSS_KEY = 'mark-since-steps:'
    $MSS_A = '`mark-since-derived`'
    $MSS_B = '`mark-since-steps:`'
    $MS_TOK_RE = '`(ms-[a-z0-9-]+)`'
    $MS_O = [System.StringComparison]::Ordinal
    function MsToksOfLines($lines) {
        $out = New-Object System.Collections.Generic.List[string]
        foreach ($l in @($lines)) { foreach ($m in [regex]::Matches([string]$l, $MS_TOK_RE)) { $out.Add($m.Groups[1].Value) } }
        return @($out)
    }
    # The text both the window and the anchor verdicts read -- lines joined with LF (the .sh twin strips one trailing CR per line).
    function MsText([string]$f) {
        if (-not (Test-Path -LiteralPath $f)) { return '' }
        $ls = [System.IO.File]::ReadAllLines($f)
        if ($ls.Count -eq 0) { return '' }
        return ([string]::Join("`n", $ls) + "`n")
    }
    function MsWindow([string]$f, [string]$a = '', [string]$b = '') {
        if ($a -eq '') { $a = $MSS_A }
        if ($b -eq '') { $b = $MSS_B }
        $t = MsText $f
        $i = $t.IndexOf($a, $MS_O); if ($i -lt 0) { return '' }
        $r = $t.Substring($i + $a.Length)
        $j = $r.IndexOf($b, $MS_O); if ($j -lt 0) { return '' }
        return $r.Substring(0, $j)
    }
    function MsCountOf([string]$s, [string]$x) {
        $n = 0; $i = 0
        while ($i -le $s.Length) { $k = $s.IndexOf($x, $i, $MS_O); if ($k -lt 0) { break }; $n++; $i = $k + $x.Length }
        return $n
    }
    # "start-anchor count, end-anchor count, order" (order: both present and the first start precedes the first end -> 1).
    function MsAnchor([string]$f) {
        $t = MsText $f
        $ia = $t.IndexOf($MSS_A, $MS_O); $ib = $t.IndexOf($MSS_B, $MS_O)
        $ord = if ($ia -ge 0 -and $ib -ge 0 -and $ia -lt $ib) { 1 } else { 0 }
        return ([string](MsCountOf $t $MSS_A) + ' ' + [string](MsCountOf $t $MSS_B) + ' ' + [string]$ord)
    }
    # Symmetric difference of the window's ms- name set and the declared name set, plus the number of names appearing twice or more (normal 0).
    function MsCoverBad([string]$f, [string]$msConv = '') {
        $decl = OrdSet @(DnNames $MSS_KEY $msConv)
        $win = @(MsToksOfLines @((MsWindow $f) -split "`n"))
        $seen = New-Object System.Collections.Generic.HashSet[string]([System.StringComparer]::Ordinal)
        $dup = New-Object System.Collections.Generic.HashSet[string]([System.StringComparer]::Ordinal)
        foreach ($w in $win) { if (-not $seen.Add($w)) { [void]$dup.Add($w) } }
        $n = 0
        foreach ($d in $decl) { if (-not $seen.Contains($d)) { $n++ } }
        foreach ($w in $seen) { if (-not $decl.Contains($w)) { $n++ } }
        return [string]($n + $dup.Count)
    }
    function MsSites([string]$msRoot = '') {
        if ($msRoot -eq '') { $msRoot = $ROOT }
        return @((Join-Path $msRoot 'skills/release/SKILL.md'), (Join-Path $msRoot 'skills/retro/SKILL.md'), (Join-Path $msRoot 'docs/commands.md'))
    }
    function MsCoverEach([string]$msRoot = '', [string]$msConv = '') { return ((@(MsSites $msRoot) | ForEach-Object { MsCoverBad $_ $msConv }) -join '|') }
    function MsAnchorEach([string]$msRoot = '') { return ((@(MsSites $msRoot) | ForEach-Object { MsAnchor $_ }) -join '|') }
    # Backticked ms- tokens in the given conventions file (the whole conventions set when none) and the three sites that are not declared names.
    # (M88) $convRoot: the root whose docs/conventions*.md set is globbed when no single file is given (the fragment discovery control O120).
    function MsStray([string]$convFile = '', [string]$msRoot = '', [string]$msConv = '', [string]$convRoot = '') {
        $decl = OrdSet @(DnNames $MSS_KEY $msConv)
        if ($convRoot -eq '') { $convRoot = $ROOT }
        $files = New-Object System.Collections.Generic.List[string]
        if ($convFile -ne '') { [void]$files.Add($convFile) } else {
            $cf = @(Get-ChildItem (Join-Path $convRoot 'docs') -File -Force -ErrorAction SilentlyContinue |
                Where-Object { $_.Name.StartsWith('conventions', $MS_O) -and $_.Name.EndsWith('.md', $MS_O) } | ForEach-Object { $_.FullName })
            foreach ($c in $cf) { [void]$files.Add($c) }
        }
        foreach ($s in (MsSites $msRoot)) { [void]$files.Add($s) }
        $toks = New-Object System.Collections.Generic.HashSet[string]([System.StringComparer]::Ordinal)
        foreach ($f in $files) { if (Test-Path -LiteralPath $f) { foreach ($k in (MsToksOfLines ([System.IO.File]::ReadAllLines($f)))) { [void]$toks.Add($k) } } }
        $n = 0
        foreach ($k in $toks) { if (-not $decl.Contains($k)) { $n++ } }
        return [string]$n
    }
    # ms- names appearing AS WORDS in the first quoted span of case lines (space/tab-stripped text starts with chk " / Chk "; comments excluded).
    function MsLabelToks([string]$src) {
        $q = [string][char]0x22
        $out = New-Object System.Collections.Generic.List[string]
        foreach ($ln in [System.IO.File]::ReadAllLines($src)) {
            $t = $ln.TrimStart([char[]]@([char]0x20, [char]0x09))
            if (-not ($t.StartsWith('chk ' + $q, $MS_O) -or $t.StartsWith('Chk ' + $q, $MS_O))) { continue }
            $r = $t.Substring(5); $j = $r.IndexOf($q, $MS_O); if ($j -ge 0) { $r = $r.Substring(0, $j) }
            foreach ($m in [regex]::Matches($r, '(?<![a-z0-9-])ms-[a-z0-9-]+')) { $out.Add($m.Value) }
        }
        return @($out)
    }
    # "sh source|ps1 source": per source, label ms- names not in the declaration (distinct names).
    function MsLabelBad([string]$shSrc = '', [string]$psSrc = '', [string]$msConv = '') {
        if ($shSrc -eq '') { $shSrc = $RUN_SH }
        if ($psSrc -eq '') { $psSrc = $RUN_PS1 }
        $decl = OrdSet @(DnNames $MSS_KEY $msConv)
        $parts = New-Object System.Collections.Generic.List[string]
        foreach ($s in @($shSrc, $psSrc)) {
            $u = OrdSet @(MsLabelToks $s); $n = 0
            foreach ($k in $u) { if (-not $decl.Contains($k)) { $n++ } }
            $parts.Add([string]$n)
        }
        return ($parts -join '|')
    }
    # addname: a conventions copy whose declaration tail gains one name ms-zz-add; stray: a copy with an undeclared backticked token at the end.
    function MsFixture([string]$mode) {
        $f = Join-Path $sbx ('conv-ms-' + $mode + '.md')
        $k = '`' + $MSS_KEY + '`'
        $out = New-Object System.Collections.Generic.List[string]
        foreach ($l in [System.IO.File]::ReadAllLines($CONV)) { if ($mode -eq 'addname' -and $l.IndexOf($k, $MS_O) -ge 0) { $out.Add($l + ' ms-zz-add') } else { $out.Add($l) } }
        if ($mode -eq 'stray') { $out.Add(''); $out.Add('  - see `ms-zz-stray`') }
        [System.IO.File]::WriteAllLines($f, $out.ToArray(), (New-Object System.Text.UTF8Encoding($false)))
        return $f
    }
    # A root holding copies of the three sites; only the first site (the release skill) is changed, per mode.
    function MsSiteFixture([string]$mode) {
        $r = Join-Path $sbx ('mssk-' + $mode)
        foreach ($d in @('skills/release', 'skills/retro', 'docs')) { [void](New-Item -ItemType Directory -Force -Path (Join-Path $r $d)) }
        Copy-Item -LiteralPath (Join-Path $ROOT 'skills/retro/SKILL.md') -Destination (Join-Path $r 'skills/retro/SKILL.md') -Force
        Copy-Item -LiteralPath (Join-Path $ROOT 'docs/commands.md') -Destination (Join-Path $r 'docs/commands.md') -Force
        $n1 = @(DnNames $MSS_KEY) | Select-Object -First 1
        $tk = '`' + $n1 + '`'; $z = '`ms-zz-plant`'
        $out = New-Object System.Collections.Generic.List[string]
        $dn = $false; $pa = $false; $pin = $false; $pb = $false
        foreach ($l in [System.IO.File]::ReadAllLines((Join-Path $ROOT 'skills/release/SKILL.md'))) {
            if (($mode -eq 'drop' -or $mode -eq 'out-before' -or $mode -eq 'out-after') -and -not $dn) { $i = $l.IndexOf($tk, $MS_O); if ($i -ge 0) { $l = $l.Substring(0, $i) + 'zz' + $l.Substring($i + $tk.Length); $dn = $true } }
            if (($mode -eq 'before' -or $mode -eq 'out-before') -and -not $pa -and $l.IndexOf($MSS_A, $MS_O) -ge 0) { $out.Add('  ' + $(if ($mode -eq 'before') { $z } else { $tk })); $pa = $true }
            if ($mode -eq 'in' -and -not $pin) { $i = $l.IndexOf($MSS_A, $MS_O); if ($i -ge 0) { $l = $l.Substring(0, $i + $MSS_A.Length) + ' ' + $z + $l.Substring($i + $MSS_A.Length); $pin = $true } }
            if ($mode -eq 'bare' -and -not $pin) { $i = $l.IndexOf($MSS_A, $MS_O); if ($i -ge 0) { $l = $l.Substring(0, $i + $MSS_A.Length) + ' ms-zz-plant' + $l.Substring($i + $MSS_A.Length); $pin = $true } }
            $out.Add($l)
            if (($mode -eq 'after' -or $mode -eq 'out-after') -and -not $pb -and $l.IndexOf($MSS_B, $MS_O) -ge 0) { $out.Add('  ' + $(if ($mode -eq 'after') { $z } else { $tk })); $pb = $true }
        }
        [System.IO.File]::WriteAllLines((Join-Path $r 'skills/release/SKILL.md'), $out.ToArray(), (New-Object System.Text.UTF8Encoding($false)))
        return $r
    }
    # A synthetic copy of the SH runner source (the same copy the twin builds): relabel -- one more case line whose label names an
    # undeclared step; comment -- an undeclared token on a comment line; inword -- ms- inside a word. Lines are ADDED, real lines are not
    # changed -- a real label going off does not leak into the control.
    function MsRunnerFixture([string]$mode) {
        $f = Join-Path $sbx ('runner-ms-' + $mode + '.sh')
        $out = New-Object System.Collections.Generic.List[string]
        foreach ($l in [System.IO.File]::ReadAllLines($RUN_SH)) {
            $out.Add($l)
        }
        if ($mode -eq 'relabel') { $out.Add('chk "Z1: (ms-zz-relabel) x" "x" "x"') }
        if ($mode -eq 'comment') { $out.Add('# chk "Z1: ms-zz-comment"') }
        if ($mode -eq 'inword') { $out.Add('chk "Z1: forms-zz-inword" "x" "x"') }
        [System.IO.File]::WriteAllLines($f, $out.ToArray(), (New-Object System.Text.UTF8Encoding($false)))
        return $f
    }
    $nmsd = @(DnNames $MSS_KEY).Count
    $msRel = Join-Path $ROOT 'skills/release/SKILL.md'
    Chk "O106: step-name extraction and site-window token extraction positive-control (>0)" $(if ($nmsd -gt 0 -and @(MsToksOfLines @((MsWindow $msRel) -split "`n")).Count -gt 0) { 'ok' } else { 'no' }) 'ok'
    Chk "O107: main check -- every one of the three sites has its window anchors present, one each, in order (start count, end count, order)" (MsAnchorEach) '1 1 1|1 1 1|1 1 1'
    Chk "O108: main check -- per site the window's ms- name set equals the declared set and each name appears once" (MsCoverEach) '0|0|0'
    $ms0 = [int](MsCoverBad $msRel)
    function MsRelOf([string]$mode) { return (Join-Path (MsSiteFixture $mode) 'skills/release/SKILL.md') }
    # Per site, "value with the copy as the declaration minus the real value" (a baseline already off does not leak into the control).
    function MsCoverDelta([string]$fx) { return ((@(MsSites) | ForEach-Object { [string]([int](MsCoverBad $_ $fx) - [int](MsCoverBad $_)) }) -join '|') }
    Chk "O109: transform control -- a conventions copy with one more declared name adds one per site" (MsCoverDelta (MsFixture 'addname')) '1|1|1'
    Chk "O110: transform control -- the first site with one name deleted, moved before the window and moved after it each add one" (([string]([int](MsCoverBad (MsRelOf 'drop')) - $ms0)) + '|' + ([string]([int](MsCoverBad (MsRelOf 'out-before')) - $ms0)) + '|' + ([string]([int](MsCoverBad (MsRelOf 'out-after')) - $ms0))) '1|1|1'
    Chk "O111: window control -- an undeclared token planted inside the window adds one; before, after and a bare word without backticks add none" (([string]([int](MsCoverBad (MsRelOf 'in')) - $ms0)) + '|' + ([string]([int](MsCoverBad (MsRelOf 'before')) - $ms0)) + '|' + ([string]([int](MsCoverBad (MsRelOf 'after')) - $ms0)) + '|' + ([string]([int](MsCoverBad (MsRelOf 'bare')) - $ms0))) '1|0|0|0'
    # A synthetic file holding only the two anchors and one name (only the fixture is read, so the baseline is constant by construction
    # -- a real site going off does not leak into the control).
    function MsAnchorFixture([string]$mode) {
        $f = Join-Path $sbx ('ms-anchor-' + $mode + '.md')
        $l2 = 'pre `mark-since-derived` mid'; $l3 = '`ms-zz` tail `mark-since-steps:` end'
        if ($mode -eq 'a-off') { $l2 = 'pre `mark-since-derivedx` mid' }
        if ($mode -eq 'b-off') { $l3 = '`ms-zz` tail `mark-since-stepz:` end' }
        if ($mode -eq 'a-dup') { $l3 = '`ms-zz` tail `mark-since-steps:` end `mark-since-derived`' }
        if ($mode -eq 'swap') { $l2 = 'pre `mark-since-steps:` `mark-since-derived` mid' }
        [System.IO.File]::WriteAllLines($f, [string[]]@('head', $l2, $l3), (New-Object System.Text.UTF8Encoding($false)))
        return $f
    }
    Chk "O112: anchor control -- on a synthetic file: normal, start phrase changed, end phrase changed, start anchor doubled, end placed before start" ((MsAnchor (MsAnchorFixture 'base')) + '|' + (MsAnchor (MsAnchorFixture 'a-off')) + '|' + (MsAnchor (MsAnchorFixture 'b-off')) + '|' + (MsAnchor (MsAnchorFixture 'a-dup')) + '|' + (MsAnchor (MsAnchorFixture 'swap'))) '1 1 1|0 1 0|1 0 0|2 1 1|1 2 0'
    Chk "O113: main check -- every backticked ms- token in the conventions set and the three sites is a declared name" (MsStray) '0'
    Chk "O114: transform control -- an undeclared backticked ms- token planted in a conventions copy and in a site copy is counted" (([string]([int](MsStray (MsFixture 'stray')) - [int](MsStray $CONV))) + '|' + ([string]([int](MsStray '' (MsSiteFixture 'in')) - [int](MsStray)))) '1|1'
    Chk "O115: runner-label positive-control -- at least one ms- name is read from the case labels of both runner sources" $(if (@(MsLabelToks $RUN_SH).Count -gt 0 -and @(MsLabelToks $RUN_PS1).Count -gt 0) { 'ok' } else { 'no' }) 'ok'
    Chk "O116: main check -- every ms- name in the case labels of both runner sources is declared (no runner claims an undeclared step)" (MsLabelBad) '0|0'
    $msl0 = [int](((MsLabelBad) -split '\|')[0])
    Chk "O117: transform control -- a synthetic runner with a case label naming an undeclared step adds one; a comment-line token and ms- inside a word add none" (([string]([int]((MsLabelBad (MsRunnerFixture 'relabel')) -split '\|')[0] - $msl0)) + '|' + ([string]([int]((MsLabelBad (MsRunnerFixture 'comment')) -split '\|')[0] - $msl0)) + '|' + ([string]([int]((MsLabelBad (MsRunnerFixture 'inword')) -split '\|')[0] - $msl0))) '1|0|0'
    # (O118-O120, M88 rf-113) ORDER inside the window -- the declared order is the application order, so the order in which ms- names
    # FIRST appear in each site window must equal the declared order (pf_order_bad shape -- only names on both sides are compared; set
    # difference is O108's job, the verdicts stay apart). Whether a token planted in a conventions FRAGMENT is caught is measured by
    # globbing a conventions-directory copy with one fragment added.
    function MsOrderBad([string]$f, [string]$msConv = '') {
        $decl = @(DnNames $MSS_KEY $msConv)
        $seen = New-Object System.Collections.Generic.HashSet[string]([System.StringComparer]::Ordinal)
        $win = New-Object System.Collections.Generic.List[string]
        foreach ($w in @(MsToksOfLines @((MsWindow $f) -split "`n"))) { if ($seen.Add($w)) { $win.Add($w) } }
        $ds = OrdSet $decl
        $a = @($decl | Where-Object { $_ -ne '' -and $seen.Contains($_) }) -join ' '
        $b = @($win | Where-Object { $ds.Contains($_) }) -join ' '
        if ([string]::Equals($a, $b, $MS_O)) { return '0' } else { return '1' }
    }
    function MsOrderEach([string]$msRoot = '', [string]$msConv = '') { return ((@(MsSites $msRoot) | ForEach-Object { MsOrderBad $_ $msConv }) -join '|') }
    # site: a root whose first site (release skill) has the first two names swapped / decl: a conventions copy with only the declaration
    # line's first two names swapped / syn-in, syn-rev: synthetic files holding the two anchors and the declared names in / against order.
    function MsOrderFixture([string]$mode) {
        $nm = @(DnNames $MSS_KEY); $x = '`' + $nm[0] + '`'; $y = '`' + $nm[1] + '`'
        $enc = New-Object System.Text.UTF8Encoding($false)
        if ($mode -eq 'site') {
            $r = Join-Path $sbx 'msord-site'
            foreach ($d in @('skills/release', 'skills/retro', 'docs')) { [void](New-Item -ItemType Directory -Force -Path (Join-Path $r $d)) }
            Copy-Item -LiteralPath (Join-Path $ROOT 'skills/retro/SKILL.md') -Destination (Join-Path $r 'skills/retro/SKILL.md') -Force
            Copy-Item -LiteralPath (Join-Path $ROOT 'docs/commands.md') -Destination (Join-Path $r 'docs/commands.md') -Force
            $out = foreach ($l in [System.IO.File]::ReadAllLines((Join-Path $ROOT 'skills/release/SKILL.md'))) { $l.Replace($x, '`ms-zz-swap`').Replace($y, $x).Replace('`ms-zz-swap`', $y) }
            [System.IO.File]::WriteAllLines((Join-Path $r 'skills/release/SKILL.md'), [string[]]@($out), $enc)
            return $r
        }
        if ($mode -eq 'decl') {
            $f = Join-Path $sbx 'conv-msord-decl.md'; $k = '- `' + $MSS_KEY + '`'
            $out = foreach ($l in [System.IO.File]::ReadAllLines($CONV)) {
                if ($l.TrimStart([char[]]@([char]0x20, [char]0x09)).StartsWith($k, $MS_O)) {
                    $s = $l + ' '; $s = $s.Replace(' ' + $nm[0] + ' ', ' ms-zz-swap ').Replace(' ' + $nm[1] + ' ', ' ' + $nm[0] + ' ').Replace(' ms-zz-swap ', ' ' + $nm[1] + ' ')
                    $s.Substring(0, $s.Length - 1)
                } else { $l }
            }
            [System.IO.File]::WriteAllLines($f, [string[]]@($out), $enc)
            return $f
        }
        $f = Join-Path $sbx ('msord-' + $mode + '.md')
        $names = if ($mode -eq 'syn-in') { $nm } else { $r2 = @($nm); [array]::Reverse($r2); $r2 }
        $lines = @('x ' + $MSS_A) + @($names | ForEach-Object { '- `' + $_ + '`' }) + @('y ' + $MSS_B)
        [System.IO.File]::WriteAllLines($f, [string[]]$lines, $enc)
        return $f
    }
    function MsFragRoot {
        $r = Join-Path $sbx 'msfrag'; $d = Join-Path $r 'docs'
        [void](New-Item -ItemType Directory -Force -Path $d)
        Get-ChildItem (Join-Path $ROOT 'docs') -File -Force -ErrorAction SilentlyContinue |
            Where-Object { $_.Name.StartsWith('conventions', $MS_O) -and $_.Name.EndsWith('.md', $MS_O) } |
            ForEach-Object { Copy-Item -LiteralPath $_.FullName -Destination (Join-Path $d $_.Name) -Force }
        [System.IO.File]::WriteAllLines((Join-Path $d 'conventions-zz-frag.md'), [string[]]@('# fragment', '', '- see `ms-zz-frag`'), (New-Object System.Text.UTF8Encoding($false)))
        return $r
    }
    Chk "O118: main check -- per site the order in which ms- names first appear in the window equals the declared order" (MsOrderEach) '0|0|0'
    # The second cell (conventions copy with only the declaration swapped) is applied to the IN-ORDER SYNTHETIC WINDOW, not the real sites -- read
    # on the real sites the control moves with the main check on a tree whose real order is off, and O118 loses its solo row (M88 reversal
    # row order-swap-site).
    Chk "O119: order control -- first site with two names swapped / in-order synthetic window read with a declaration-swapped conventions copy / synthetic window in order / synthetic window reversed" ((MsOrderBad (Join-Path (MsOrderFixture 'site') 'skills/release/SKILL.md')) + '|' + (MsOrderBad (MsOrderFixture 'syn-in') (MsOrderFixture 'decl')) + '|' + (MsOrderBad (MsOrderFixture 'syn-in')) + '|' + (MsOrderBad (MsOrderFixture 'syn-rev'))) '1|1|0|1'
    Chk "O120: discovery control -- globbing a conventions directory with one more fragment adds the undeclared token planted only in that fragment" ([string]([int](MsStray '' '' '' (MsFragRoot)) - [int](MsStray))) '1'
    # (O121-O123, M89 rf-105) THE MISSING CONTROLS OF THE M85 RETRO VERDICTS -- the gate applies to open rows only (a done or pending
    # row without marks adds nothing), the review mark accepts pending rows and refuses disposed rows, and the value verdict goes red
    # without the start-key declaration line. A copy with that line doubled is caught by the registry's declaration-count row.
    Chk "O121: gate control -- a done row and a pending row without marks add nothing to the gate verdict" (([string]([int](RtGateBad (RtRetroFixture 'donegate')) - $rtg0)) + '|' + ([string]([int](RtGateBad (RtRetroFixture 'pendgate')) - $rtg0))) '0|0'
    Chk "O122: review control -- a bare review-due on a pending row adds none; on a disposed row adds one" (([string]([int](RtReviewBad (RtRetroFixture 'revpend')) - $rtv0)) + '|' + ([string]([int](RtReviewBad (RtRetroFixture 'revdisp')) - $rtv0))) '0|1'
    Chk "O123: start-key control -- a synthetic conventions file without the start-key declaration line adds one to the value verdict" ([string]([int](RtValuesBad (RtFixture 'nosince')) - [int](RtValuesBad (RtFixture 'base')))) '1'
    # (O124-O126, M89 rf-105) AN OPEN ROW OF THE PREVIOUS SECTION DOES NOT VANISH FROM THE TOP TABLE -- collect the row keys whose
    # status is open or pending in the follow-up table of the section right below the top one ("## " heading two up to three), and ask
    # that the top table (marker window) has them all. Moving a row to disposed is not vanishing (the row stays). The previous table is
    # outside the markers, so a row is told by its key shape (the first backtick span at the head of the item cell is rf- + digits).
    function RtPrevRows([string]$path = '') {
        if ($path -eq '') { $path = $RETRO }
        $out = New-Object System.Collections.Generic.List[string]
        $s = 0
        foreach ($l in [System.IO.File]::ReadAllLines($path)) {
            if ($l.StartsWith('## ', [System.StringComparison]::Ordinal)) { $s++; continue }
            if ($s -ne 2 -or -not $l.StartsWith('|', [System.StringComparison]::Ordinal)) { continue }
            $fl = $l -split '\|'
            if ($fl.Count -lt 5) { continue }
            $a = $fl[1].Split([char]96)
            if ($a.Count -lt 3 -or -not ($a[1] -cmatch '^rf-[0-9]+$')) { continue }
            $v = $fl[3].Replace([string][char]13, '').Replace('*', '').Replace(' ', '')
            $pp = $v.IndexOf('(', [System.StringComparison]::Ordinal)
            if ($pp -ge 0) { $v = $v.Substring(0, $pp) }
            $out.Add($a[1] + ' ' + $v)
        }
        return $out
    }
    function RtPrevOpen([string]$path = '') {
        return @(@(RtPrevRows $path) | Where-Object { $v = $_.Split(' ')[1]; $v -ceq $rUndone -or $v -ceq $rPend } | ForEach-Object { $_.Split(' ')[0] })
    }
    function RtOpenLost([string]$path = '') {
        if ($path -eq '') { $path = $RETRO }
        $top = OrdSet @(RetroKeys $path)
        return [string]@((OrdSet @(RtPrevOpen $path)) | Where-Object { -not $top.Contains($_) }).Count
    }
    # drop: the top row of the first open key of the previous section removed / dispose: that row moved to disposed /
    # dropdone: the top row of the first key that was done in the previous section removed.
    function RtLostFixture([string]$mode, [string]$src = '', [string]$key = '') {
        if ($src -eq '') { $src = $RETRO }
        $fx = Join-Path $sbx ('retro-lost-' + $mode + '.md')
        $k = if ($mode -eq 'dropdone') { RtDoneKey $src } else { @(RtPrevOpen $src) | Select-Object -First 1 }
        if ($key -ne '') { $k = $key }   # (M96 review) a third argument names the key whose top row is handled (O128 fourth column)
        if ($k -eq '') { $k = $null }
        $inb = $false
        $out = foreach ($l in [System.IO.File]::ReadAllLines($src)) {
            if ($l.Contains('<!-- ' + $rBlk + ':start -->')) { $inb = $true; $l; continue }
            if ($l.Contains('<!-- ' + $rBlk + ':end -->')) { $inb = $false; $l; continue }
            if ($inb -and $null -ne $k -and $l.StartsWith('|', [System.StringComparison]::Ordinal)) {
                $fl = $l -split '\|'
                $a = $fl[1].Split([char]96)
                if ($a.Count -ge 3 -and $a[1] -ceq $k) {
                    if ($mode -ne 'dispose') { continue }
                    $fl[3] = ' **' + $rDisp + '** '
                    $fl -join '|'
                    continue
                }
            }
            $l
        }
        [System.IO.File]::WriteAllLines($fx, [string[]]@($out), (New-Object System.Text.UTF8Encoding($false)))
        return $fx
    }
    # (M91 rf-117) NO PREVIOUS SECTION MEANS NOTHING TO CHECK -- splitting past sections off into retro-archive.md (the retro skill allows
    # it) leaves one section in the retro document, and a red extraction positive-control there would block an allowed edit. "Nothing to
    # check" is decided by the SECTION COUNT ONLY -- two or more sections with an empty extraction stay red (deciding it by the extraction
    # result would pass silently when the extraction breaks).
    function RtSecCount([string]$path = '') {
        if ($path -eq '') { $path = $RETRO }
        return @([System.IO.File]::ReadAllLines($path) | Where-Object { $_.StartsWith('## ', [System.StringComparison]::Ordinal) }).Count
    }
    # (M103 rf-132) A PREVIOUS SECTION WITH ROWS BUT NO OPEN ROW IS A NORMAL STATE -- a retro stacked on a section whose open rows were all
    # closed (2026-12-01, the v2.65.0 retro on the v2.64.0 manual one) has nothing to extract there. Then the extraction is asked again on
    # the synthetic open-row copy (RtOpenFixture adds rf-00 to the previous table and the top table, as rf-128 did for the controls). A
    # previous section without any keyed row stays red -- not finding the table differs from finding no open row (control O127, the
    # notable copy), and a broken status read misreads the synthetic row too, so it stays red as well. Control O130.
    function RtPrevVerdict([string]$path = '') {
        if ($path -eq '') { $path = $RETRO }
        if ((RtSecCount $path) -lt 2) { return 'ok' }
        if (@(RtPrevOpen $path).Count -gt 0) { return 'ok' }
        if (@(RtPrevRows $path).Count -eq 0) { return 'no' }
        if (@(RtPrevOpen (RtOpenFixture $path)).Count -gt 0) { return 'ok' }
        return 'no'
    }
    # one: only the top section kept / noopen: after the top section, one previous section holding the top table's rows all moved to done.
    # prev: after the top section, one previous section holding the top table's rows unchanged.
    function RtSecFixture([string]$mode, [string]$src = '') {
        if ($src -eq '') { $src = $RETRO }
        $fx = Join-Path $sbx ('retro-sec-' + $mode + '.md')
        $s = 0; $inb = $false
        $out = New-Object System.Collections.Generic.List[string]
        $rows = New-Object System.Collections.Generic.List[string]
        foreach ($l in [System.IO.File]::ReadAllLines($src)) {
            if ($l.StartsWith('## ', [System.StringComparison]::Ordinal)) { $s++; if ($s -ge 2) { break } }
            $out.Add($l)
            if ($l.Contains('<!-- ' + $rBlk + ':start -->')) { $inb = $true; continue }
            if ($l.Contains('<!-- ' + $rBlk + ':end -->')) { $inb = $false; continue }
            if ($inb -and $l.StartsWith('|', [System.StringComparison]::Ordinal)) {
                $fl = $l -split '\|'
                if ($fl.Count -ge 5) { $a = $fl[1].Split([char]96); if ($a.Count -ge 3 -and $a[1] -cmatch '^rf-[0-9]+$') { if ($mode -eq 'prev') { $rows.Add($l); continue }; if ($mode -eq 'nodone') { if (-not ($fl[3].Replace('*', '').Replace(' ', '') -ceq $rFirst)) { $rows.Add($l) }; continue }; $fl[3] = ' **' + $rFirst + '** '; $rows.Add($fl -join '|') } }
            }
        }
        if ($mode -eq 'noopen' -or $mode -eq 'prev' -or $mode -eq 'nodone') { $out.Add('## zz-prev'); $out.Add(''); foreach ($r in $rows) { $out.Add($r) } }
        if ($mode -eq 'notable') { $out.Add('## zz-prev'); $out.Add('') }   # (M103) a previous section without any keyed row
        [System.IO.File]::WriteAllLines($fx, [string[]]@($out), (New-Object System.Text.UTF8Encoding($false)))
        return $fx
    }
    # (M91 rf-117) THE VANISH CONTROL'S BASE -- the document itself with two or more sections, otherwise a copy with one previous section
    # holding the top table's rows unchanged (RtSecFixture prev), so a document whose past sections were split off still has an open row
    # and a done row for the control to remove. With two or more sections the output is the same as before this branch.
    # (M96 rf-119) THE THIRD COLUMN MEANS SOMETHING ONLY WITH A DONE ROW TO REMOVE -- without a key that is done in the previous section
    # and also in the top table, the third column removed nothing, gave 0 and matched the expected 0 (M91 review, recommended 4). A target
    # repo that has just started writing retros normally has no done row in the previous table, so that state is not reddened: the base
    # becomes a copy with ONE SYNTHETIC DONE ROW added to both the previous table and the top table (the way M91 added a section to a
    # one-section document). If a key is still not found the third column gives `none` instead of 0, so it differs from the expected
    # value -- a control with nothing to remove cannot hide as green again (control O128). The .sh twin does the same.
    function RtDoneKey([string]$path = '') {
        if ($path -eq '') { $path = $RETRO }
        $top = OrdSet @(RetroKeys $path)
        foreach ($p in @(RtPrevRows $path)) {
            $q = $p.Split(' ')
            if ($q[1] -ceq $rFirst -and $top.Contains($q[0])) { return $q[0] }
        }
        return ''
    }
    function RtDoneFixture([string]$src = '') {
        if ($src -eq '') { $src = $RETRO }
        $fx = Join-Path $sbx 'retro-done.md'
        $row = '| `rf-0` **synthetic done row** | - | **' + $rFirst + '** | - |'
        $s = 0; $added = $false; $top = $false
        $out = New-Object System.Collections.Generic.List[string]
        foreach ($l in [System.IO.File]::ReadAllLines($src)) {
            if ($l.StartsWith('## ', [System.StringComparison]::Ordinal)) { $s++; if ($s -eq 3 -and -not $added) { $out.Add($row); $added = $true } }
            if ($l.Contains('<!-- ' + $rBlk + ':end -->') -and -not $top) { $out.Add($row); $top = $true }
            $out.Add($l)
        }
        if ($s -eq 2 -and -not $added) { $out.Add($row) }
        [System.IO.File]::WriteAllLines($fx, [string[]]@($out), (New-Object System.Text.UTF8Encoding($false)))
        return $fx
    }
    # (M101 rf-128) THE CONTROLS MEAN SOMETHING ONLY WITH AN OPEN ROW TO REMOVE -- O24 fed the first open key of the real top
    # table to ClaimStale and the vanish control removed the previous section's first open key. A follow-up table whose rows are
    # all done or disposed is a normal state (it happened on 2026-11-30 when the last open row was promoted), and there the
    # controls had nothing to bite and went red. Without an open row the base becomes a copy with ONE SYNTHETIC OPEN ROW (`rf-00`)
    # added to the top table (and to the previous table for the vanish control) -- the way rf-119 added a synthetic done row.
    # With an open row the input is the same as before this branch. Control O129. The .sh twin does the same.
    function RtZeroOpenFixture([string]$src = '') {
        # a copy whose top table (marker window) has every open or pending row moved to disposed
        if ($src -eq '') { $src = $RETRO }
        $fx = Join-Path $sbx 'retro-zero-open.md'
        $inb = $false
        $out = New-Object System.Collections.Generic.List[string]
        foreach ($l in [System.IO.File]::ReadAllLines($src)) {
            if ($l.Contains('<!-- ' + $rBlk + ':start -->')) { $inb = $true; $out.Add($l); continue }
            if ($l.Contains('<!-- ' + $rBlk + ':end -->')) { $inb = $false; $out.Add($l); continue }
            if ($inb -and $l.StartsWith('|', [System.StringComparison]::Ordinal)) {
                $fl = $l -split '\|'
                if ($fl.Count -ge 5) {
                    $v = $fl[3].Replace('*', '').Replace(' ', '')
                    if ($v -ceq $rUndone -or $v -ceq $rPend) { $fl[3] = ' **' + $rDisp + '** '; $out.Add($fl -join '|'); continue }
                }
            }
            $out.Add($l)
        }
        [System.IO.File]::WriteAllLines($fx, [string[]]@($out), (New-Object System.Text.UTF8Encoding($false)))
        return $fx
    }
    function RtLostBase([string]$path = '') {
        if ($path -eq '') { $path = $RETRO }
        $b = if ((RtSecCount $path) -lt 2) { RtSecFixture 'prev' $path } else { $path }
        if ((RtDoneKey $b) -eq '') { $b = RtDoneFixture $b }
        if (@(RtPrevOpen $b).Count -eq 0) { $b = RtOpenFixture $b }
        return $b
    }
    function RtLostCtlOn([string]$b) {
        $z = [int](RtOpenLost $b)
        $c3 = if ((RtDoneKey $b) -eq '') { 'none' } else { [string]([int](RtOpenLost (RtLostFixture 'dropdone' $b)) - $z) }
        return ([string]([int](RtOpenLost (RtLostFixture 'drop' $b)) - $z) + '|' + [string]([int](RtOpenLost (RtLostFixture 'dispose' $b)) - $z) + '|' + $c3)
    }
    function RtLostCtl([string]$path = '') { return (RtLostCtlOn (RtLostBase $path)) }
    Chk "O124: previous-section open-row extraction positive-control (>0; nothing to check when there is only one section)" (RtPrevVerdict) 'ok'
    Chk "O125: main check -- no open row of the previous section vanished from the top table" (RtOpenLost) '0'
    Chk "O126: vanish control -- an open row removed 1 / that row moved to disposed 0 / a row that was done before removed 0" (RtLostCtl) '1|0|0'
    Chk "O127: section-count control -- a one-section copy has nothing to check for O124, vanishes 0 for O125 and still holds the O126 control; a two-section copy whose previous section has no keyed row reddens O124" ((RtPrevVerdict (RtSecFixture 'one')) + '|' + (RtOpenLost (RtSecFixture 'one')) + '|' + (RtLostCtl (RtSecFixture 'one')) + '|' + (RtPrevVerdict (RtSecFixture 'notable')) + '|' + [string](RtSecCount (RtSecFixture 'notable'))) 'ok|0|1|0|0|no|2'
    # (M103 rf-132) O130 -- on a two-section copy whose previous table holds rows but none open (noopen), the real extraction is empty and
    # O124 still reads ok through the synthetic open-row copy. Without that branch the second column stays 0 and the first reads no.
    $rtNo = RtSecFixture 'noopen'
    Chk "O130: zero-open previous-section control -- a two-section copy whose previous table has rows but no open row has an empty real extraction and O124 reads ok through the synthetic open-row copy" ([string]@(RtPrevOpen $rtNo).Count + '|' + $(if (@(RtPrevRows $rtNo).Count -gt 0) { 'rows' } else { 'none' }) + '|' + (RtPrevVerdict $rtNo)) '0|rows|ok'
    # (M96 review, recommended) fourth column -- on a copy where the top row of the previous section's FIRST done key (in the top table
    # or not) is removed, the key RtDoneKey picks is in the top table (intop). Without the "also in the top table" condition it picks the
    # removed key, the third column removes nothing and gives 0, so this reads gone and is red. No such key reads nokey.
    $rtGb = RtLostBase
    $rtGk = @(@(RtPrevRows $rtGb) | Where-Object { $_.Split(' ')[1] -ceq $rFirst } | ForEach-Object { $_.Split(' ')[0] }) | Select-Object -First 1
    $rtGv = if ([string]::IsNullOrEmpty($rtGk)) { 'nokey' } else {
        $rtGf = RtLostFixture 'drop' $rtGb $rtGk; $rtGc = RtDoneKey $rtGf
        if ($rtGc -eq '' -or (OrdSet @(RetroKeys $rtGf)).Contains($rtGc)) { 'intop' } else { 'gone' } }
    $rtNoDone = RtSecFixture 'nodone'
    Chk "O128: done-row control -- on a two-section copy whose previous table has no done row, O126 fills the third column with a synthetic done row; taking that copy itself as the base, the third column is none (not a vacuous 0); on a copy with the previous first done key removed from the top, the picked key is in the top" ((RtLostCtl $rtNoDone) + '|' + (RtLostCtlOn $rtNoDone).Split('|')[2] + '|' + [string]@(@(RtPrevRows $rtNoDone) | Where-Object { $_.Split(' ')[1] -ceq $rFirst }).Count + '|' + $rtGv) '1|0|0|none|0|intop'
    # (O129, M101 rf-128) ZERO-OPEN CONTROL -- on a copy whose top table has every open or pending row moved to disposed, the O24 value,
    # the O126 control, the vanish control of the one-section copy (O127) and of the no-done copy (O128) are the same as on a table with
    # an open row. Without the synthetic open row branch the copy gives 0 for them.
    $rtZ = RtZeroOpenFixture
    Chk "O129: zero-open control -- on a copy whose top table has no open row, the O24 value / the O126 control / the one-section and no-done vanish controls are 1 / 1|0|0 / 1|0|0 / 1|0|0" ((RtOpenClaim $rtZ) + '/' + (RtLostCtl $rtZ) + '/' + (RtLostCtl (RtSecFixture 'one' $rtZ)) + '/' + (RtLostCtl (RtSecFixture 'nodone' $rtZ))) '1/1|0|0/1|0|0/1|0|0'
    }

    # === Part P -- completion-criteria cross-check (M55) ====================
    # Did impl walk its own milestone's criteria BY NUMBER? What is bitten is omissions and ghosts;
    # whether a "met" is TRUE is the review's layer (the convention writes the same boundary).
    # The two Korean headings are assembled from code points -- this copy stays byte>127 = 0.
    if (PartOn 'P') {
    $CRIT_H  = '## ' + (Uni 0xC644,0xB8CC) + ' ' + (Uni 0xAE30,0xC900)          # wan-ryo gi-jun
    $CRIT_HD = $CRIT_H + ' ' + (Uni 0xB300,0xC870)                             # + dae-jo
    # PIN THE EMPTY-DECLARATION DEFAULT ON THE DECLARATION ITSELF. Left alone, '' makes the .sh
    # twin's `grep -cF -- ""` match EVERY line while IndexOf('') here walks off the end and ABORTS
    # the run -- same tree, one copy counts and the other never reaches its result line (measured
    # by disturbance (1) of completion criterion 6: sh 263/6 vs ps1 aborted). A missing declaration
    # is now a token that appears NOWHERE on either side, and P1 is what reddens to say so.
    # M56 (M55 review return (2)) MOVED THE PIN ONTO THE RAW DECLARATION. Pinned only on the
    # DERIVED tokens, the set-membership test still read the raw declaration, so a blanked verdict
    # cell counted as INSIDE the set in the .sh twin (`case "  " in *"  "*` matches) and OUTSIDE
    # here (`@() -notcontains ''`) -- same tree, two numbers (measured: drop the declaration and
    # blank one cell and P9 counts sh 10 vs ps1 11). Pinning the declaration makes the derived
    # tokens fall out of it, so there is exactly ONE place; a second fallback below would be a
    # second declaration site.
    $critUnset = 'zzz-criteria-verdict-unset'
    $critV = (((DeclTail $CONV 'criteria-verdict:') -split '\s+') | Where-Object { $_ -ne '' }) -join ' '
    if ($critV -eq '') { $critV = $critUnset }
    $critSet = @($critV -split ' ' | Where-Object { $_ -ne '' })
    }
    $critSinceTok = @(((DeclTail $CONV 'criteria-since:') -split '\s+') | Where-Object { $_ -ne '' })[0]
    if (PartOn 'P') {
    if ($null -eq $critSinceTok) { $critSinceTok = '' }
    }
    # PIN THE DEFAULT IN BOTH COPIES. Left alone, [int]'' is 0 here (every milestone becomes a
    # target) while the .sh twin's `[ n -ge "" ]` dies and NO milestone does -- same tree, two
    # verdicts (measured by reversal p2-key: sh 263/6 vs ps1 262/7). A malformed token now means
    # NO targets on both sides, so the extraction positive-control reddens either way.
    $critN = if ($critSinceTok -match '^M[0-9]+$') { $critSinceTok.Substring(1) } else { '999999' }
    # The derived tokens fall out of the PINNED declaration above -- no fallback of their own.
    if (PartOn 'P') {
    $critOk = $critSet[0]
    # M56 -- the value that CONTAINS another declared value, derived from the set itself (no
    # positions, no words baked in). The .sh twin derives the same token the same way.
    # M56 -- the PAIR in a containment relation, derived from the set itself. Both members are
    # needed: the file-wide re-enumeration window counts exactly this pair (see CritReenum).
    # Empty when the declared set has no containment -- the verdict is then always 'no' and P17
    # reddens, so the control never goes quietly vacuous.
    $critSup = ''
    $critSub = ''
    foreach ($a in $critSet) {
        foreach ($b in $critSet) {
            if ($critSup -eq '' -and (-not [string]::Equals($a, $b, [System.StringComparison]::Ordinal)) -and $a.IndexOf($b, [System.StringComparison]::Ordinal) -ge 0) { $critSup = $a; $critSub = $b }
        }
    }
    $critPair = @(@($critSup, $critSub) | Where-Object { $_ -ne '' })
    if ($critSup -eq '') { $critSup = $critOk }
    if ($critSub -eq '') { $critSub = $critOk }
    $critAlt = $critSet[$critSet.Count - 1]
    }
    function CritSortJoin($nums) {
        # No bare Sort-Object anywhere: cast to int and use Array::Sort so the order is fixed,
        # matching the .sh twin's `LC_ALL=C sort -n`.
        $a = @($nums | ForEach-Object { [int]$_ })
        [array]::Sort($a)
        return (($a | ForEach-Object { [string]$_ }) -join ' ')
    }
    function CritNums([string]$path) {
        # The window is THAT ONE SECTION -- scanning the whole file would mix in other numbered lists.
        $out = New-Object System.Collections.ArrayList
        if (-not (Test-Path $path)) { return $out.ToArray() }
        $w = $false
        foreach ($l in [System.IO.File]::ReadAllLines($path)) {
            if ([string]::Equals($l, $CRIT_H, [System.StringComparison]::Ordinal)) { $w = $true; continue }
            if ($w -and $l.StartsWith('## ', [System.StringComparison]::Ordinal)) { $w = $false }
            if ($w -and ($l -match '^([0-9]+)\. ')) { [void]$out.Add($matches[1]) }
        }
        return $out.ToArray()
    }
    function CritRows([string]$path) {
        # Skipping the header row is structural too: inside the window only rows AFTER the
        # separator (`---`) are data. Column 1 is the number, column 2 the verdict.
        $out = New-Object System.Collections.ArrayList
        if (-not (Test-Path $path)) { return $out.ToArray() }
        $w = $false
        $sep = $false
        foreach ($l in [System.IO.File]::ReadAllLines($path)) {
            if ([string]::Equals($l, $CRIT_HD, [System.StringComparison]::Ordinal)) { $w = $true; $sep = $false; continue }
            if ($w -and $l.StartsWith('## ', [System.StringComparison]::Ordinal)) { $w = $false }
            if ($w -and (-not $sep)) { if ($l.Contains('---')) { $sep = $true }; continue }
            if ($w -and $l.StartsWith('|', [System.StringComparison]::Ordinal)) {
                $f = $l -split '\|'
                if ($f.Count -lt 5) { continue }
                $a = $f[1].Replace([string][char]13, '').Replace('*', '').Replace(' ', '')
                $b = $f[2].Replace([string][char]13, '').Replace('*', '').Replace(' ', '')
                [void]$out.Add($a + '|' + $b)
            }
        }
        return $out.ToArray()
    }
    function CritTargets([int]$since) {
        $out = New-Object System.Collections.ArrayList
        foreach ($f in (Get-ChildItem -LiteralPath (Join-Path $PLAN_DIR 'milestones') -Filter 'M*.md' -File -Force)) {
            $n = $f.BaseName -replace '^M', ''
            if ($n -notmatch '^[0-9]+$') { continue }
            if ([int]$n -lt $since) { continue }
            if (-not (Test-Path (Join-Path $ROOT ('docs/reports/M' + $n + '-impl.md')))) { continue }
            [void]$out.Add($n)
        }
        return $out.ToArray()
    }
    function CritRep([string]$n, [string]$alt) {
        if ($alt -ne '' -and $n -eq $critN) { return $alt }
        return (Join-Path $ROOT ('docs/reports/M' + $n + '-impl.md'))
    }
    function CritMismatch([int]$since, [string]$alt) {
        $m = 0
        foreach ($n in (CritTargets $since)) {
            $rep = CritRep $n $alt
            $want = CritSortJoin (CritNums (Join-Path $PLAN_DIR ('milestones/M' + $n + '.md')))
            $have = CritSortJoin (@(CritRows $rep | ForEach-Object { ($_ -split '\|')[0] }))
            if ($want -ne $have) { $m++ }
        }
        return $m
    }
    function CritBad([string]$alt) {
        # AN EMPTY VERDICT COUNTS AS OUTSIDE THE SET -- blanking a cell is the quieter path.
        $b = 0
        foreach ($n in (CritTargets ([int]$critN))) {
            $rep = CritRep $n $alt
            foreach ($r in (CritRows $rep)) {
                $v = ($r -split '\|')[1]
                if ($critSet -notcontains $v) { $b++ }
            }
        }
        return $b
    }
    function CritSeen([int]$since) {
        $c = 0
        foreach ($n in (CritTargets $since)) {
            $c += @(CritNums (Join-Path $PLAN_DIR ('milestones/M' + $n + '.md'))).Count
        }
        return $c
    }
    function CritFixture([string]$mode) {
        # Touches ONLY THE FIRST DATA ROW -- the point is whether the verdict turns on that one row.
        $f = Join-Path $sbx ('crit-' + $mode + '.md')
        $src = Join-Path $ROOT ('docs/reports/M' + $critN + '-impl.md')
        $out = New-Object System.Collections.ArrayList
        if (-not (Test-Path $src)) {
            [System.IO.File]::WriteAllLines($f, @(), (New-Object System.Text.UTF8Encoding($false)))
            return $f
        }
        $w = $false
        $sep = $false
        $done = $false
        foreach ($l in [System.IO.File]::ReadAllLines($src)) {
            if ([string]::Equals($l, $CRIT_HD, [System.StringComparison]::Ordinal)) { $w = $true; $sep = $false; [void]$out.Add($l); continue }
            if ($w -and $l.StartsWith('## ', [System.StringComparison]::Ordinal)) { $w = $false }
            if ($w -and (-not $sep)) { if ($l.Contains('---')) { $sep = $true }; [void]$out.Add($l); continue }
            if ($w -and (-not $done) -and $l.StartsWith('|', [System.StringComparison]::Ordinal)) {
                $f2 = $l -split '\|'
                if ($f2.Count -ge 5 -and $mode -ne 'clean') {
                    $done = $true
                    if ($mode -eq 'drop') { continue }
                    if ($mode -eq 'ghost') {
                        [void]$out.Add($l)
                        [void]$out.Add('| 999 | ' + $critOk + ' | zzz |')
                        continue
                    }
                    if ($mode -eq 'outset') { $f2[2] = ' zzz-gone ' }
                    elseif ($mode -eq 'blank') { $f2[2] = '  ' }
                    elseif ($mode -eq 'swap') { $f2[2] = ' ' + $critAlt + ' ' }
                    [void]$out.Add(($f2 -join '|'))
                    continue
                }
            }
            [void]$out.Add($l)
        }
        [System.IO.File]::WriteAllLines($f, $out.ToArray(), (New-Object System.Text.UTF8Encoding($false)))
        return $f
    }
    function CritFileHits([string]$rel, [string]$needle) {
        $t = [System.IO.File]::ReadAllText((Join-Path $ROOT $rel))
        $c = 0
        $i = $t.IndexOf($needle, [System.StringComparison]::Ordinal)
        while ($i -ge 0) { $c++; $i = $t.IndexOf($needle, $i + 1, [System.StringComparison]::Ordinal) }
        return $c
    }
    # M57: the four comparisons that match REPOSITORY CONTENT against the section heading are
    # pinned to ORDINAL. `-eq` is a CULTURE comparison while the .sh twin's awk `==` is byte-exact
    # -- measured on an ASCII-heading fixture: sh counted 1/0 for "## Completion Check" vs
    # "## completion check", ps1 `-eq` counted 1/1 (DIVERGED), ps1 Ordinal counts 1/0 (agrees).
    # Today's heading is Korean-only so it cannot fire; the fix removes the axis, not the symptom.
    function CritHeadLines([string]$rel) {
        # -> lines EQUAL to the section heading. Opened by the `p14-template` measurement (M56):
        # the earlier form was a SUBSTRING hit count, so lengthening the heading to
        # "## <heading>-plus" still matched and stayed GREEN (measured 273/0) -- while the window
        # opener (CritRows) uses WHOLE-LINE equality, so reports made from that template never open
        # a window. The guard was green while the guarded thing broke. Same shape as the window now.
        $n = 0
        foreach ($l in [System.IO.File]::ReadAllLines((Join-Path $ROOT $rel))) { if ([string]::Equals($l, $CRIT_HD, [System.StringComparison]::Ordinal)) { $n++ } }
        return $n
    }
    function CritEol([string]$eol) {
        # THE CR-TOLERANCE FIXTURE (M56 -- M55 review return (3)). Rewrite the same milestone body
        # once with LF and once with CRLF endings, whatever the source uses. No verdict is made
        # here: CritEolSame below runs THE REAL verdict function (CritNums) over both and compares,
        # so the question is "does the verdict catch the fixture", not "does the fixture qualify".
        $f = Join-Path $sbx ('crit-eol-' + $eol + '.md')
        $src = Join-Path $PLAN_DIR ('milestones/M' + $critN + '.md')
        $lines = @()
        if (Test-Path $src) { $lines = @([System.IO.File]::ReadAllLines($src)) }
        $sep = if ($eol -eq 'crlf') { "`r`n" } else { "`n" }
        $text = ''
        if ($lines.Count -gt 0) { $text = ($lines -join $sep) + $sep }
        [System.IO.File]::WriteAllText($f, $text, (New-Object System.Text.UTF8Encoding($false)))
        return $f
    }
    function CritEolSame() {
        $lf = CritEol 'lf'
        $cr = CritEol 'crlf'
        # FIXTURE POSITIVE-CONTROL -- the crlf copy must really carry CR bytes and the lf copy
        # must carry none. Without this the two copies can be made identical and "same numbers"
        # holds VACUOUSLY: break the fixture writer so both come out LF and this still returns ok
        # (the M46 precedent's tautology exactly). Counted as BYTES, not lines.
        $crN = @([System.IO.File]::ReadAllBytes($cr) | Where-Object { $_ -eq 13 }).Count
        $lfN = @([System.IO.File]::ReadAllBytes($lf) | Where-Object { $_ -eq 13 }).Count
        if ($crN -le 0 -or $lfN -ne 0) { return 'no' }
        $a = @(CritNums $lf) -join ' '
        $b = @(CritNums $cr) -join ' '
        if ($a -ne '' -and $a -eq $b) { return 'ok' }
        return 'no'
    }
    # M56 (M55 review return (1) + adversarial axis `adv-enum-split`) -- THE WINDOW IS THE FILE.
    # The earliest form grepped the FIRST declared value alone. That value is a SUBSTRING of the
    # second one, so the skill reddened for writing the second value ONCE in prose -- and that is
    # the very sentence the milestone required the TEMPLATE to carry (over-biting). The next form
    # counted DISTINCT values PER LINE, and the adversarial axis went through it: split the values
    # over TWO lines and no single line carries two, so it passed GREEN (`adv-enum-split`).
    # So the window is now the WHOLE FILE. Widened naively that would over-bite, because the third
    # declared value is a common Korean word already present in this skill with other meanings.
    # Hence only the PAIR IN A CONTAINMENT RELATION is counted, and that pair is DERIVED from the
    # declared set. The runner knows no positions and no words. No pair -> always 'no', P17 reddens.
    function CritCount([string]$s, [string]$t) {
        if ($t -eq '') { return 0 }
        $n = 0
        $i = $s.IndexOf($t, [System.StringComparison]::Ordinal)
        while ($i -ge 0) { $n++; $i = $s.IndexOf($t, $i + $t.Length, [System.StringComparison]::Ordinal) }
        return $n
    }
    function CritReenum([string]$path) {
        # -> 'yes' when BOTH members of the containment pair appear anywhere in the file.
        if (-not (Test-Path $path)) { return 'no' }
        $seen = @{}
        foreach ($l in [System.IO.File]::ReadAllLines($path)) {
            foreach ($a in $critPair) {
                $c = CritCount $l $a
                foreach ($b in $critPair) {
                    if ((-not [string]::Equals($a, $b, [System.StringComparison]::Ordinal)) -and $b.IndexOf($a, [System.StringComparison]::Ordinal) -ge 0) { $c -= (CritCount $l $b) }
                }
                if ($c -gt 0) { $seen[$a] = 1 }
            }
        }
        if ($seen.Count -ge 2) { return 'yes' }
        return 'no'
    }
    function CritSkillFixture([string]$mode) {
        # enum: append ONE line carrying every declared value. one: ONE line with a single value.
        # split: the pair spread over TWO lines -- the adversarial mutation PROMOTED to a fixture.
        # THE BASE IS STRIPPED OF THE PAIR (M56 -- opened by adversarial axis `adv-enum-third`).
        # Building on the live file means that the moment it carries ONE pair value, the 'one'
        # fixture adds the other and P18 reddens -- the exact over-bite this family contracts
        # against. Stripped, P17/P18/P19 measure the VERDICT alone; the live file is P15's job.
        $f = Join-Path $sbx ('crit-skill-' + $mode + '.md')
        $out = New-Object System.Collections.ArrayList
        foreach ($l in [System.IO.File]::ReadAllLines((Join-Path $ROOT 'skills/impl/SKILL.md'))) {
            $skip = $false
            foreach ($a in $critPair) { if ($l.IndexOf($a, [System.StringComparison]::Ordinal) -ge 0) { $skip = $true } }
            if (-not $skip) { [void]$out.Add($l) }
        }
        if ($mode -eq 'enum') { [void]$out.Add(($critSet -join ' ')) }
        elseif ($mode -eq 'split') { [void]$out.Add($critSup); [void]$out.Add($critSub) }
        else { [void]$out.Add($critSup) }
        [System.IO.File]::WriteAllLines($f, $out.ToArray(), (New-Object System.Text.UTF8Encoding($false)))
        return $f
    }
    if (PartOn 'P') {
    # (P3) Extraction positive-control -- a broken parse makes "the sets match" vacuous (0 == 0).
    Chk "P3: criteria-number extraction positive-control (>0)" $(if ((CritSeen ([int]$critN)) -gt 0) { 'ok' } else { 'no' }) 'ok'
    # (P4/P5) THE TWO MAIN CHECKS: number-set equality (no omissions, no ghosts) and set membership.
    Chk "P4: main check -- milestones whose number sets differ: 0" ([string](CritMismatch ([int]$critN) '')) '0'
    Chk "P5: main check -- verdicts outside the declared set: 0" ([string](CritBad '')) '0'
    # Fixture controls -- the REAL verdict runs against the fixture (M46 precedent), four directions.
    # ASKED AS A DELTA (M61 -- the convention's `control-reads-delta:`). The earlier shape asked for
    # absolute values (1 / 0) and thereby ASSUMED A ZERO BASELINE. The baseline need not be zero (it
    # is not while a cross-checked report actually diverges), and then the control MEASURES THE
    # BASELINE instead of the reaction it claims to measure -- observed as P6/P7 `got 2, want 1` and
    # P10 `got 1, want 0` (M60 refutation (1), reproduced by this cycle). P8/P9/P12 were measured to
    # be the same class. Neutering the verdict function drives the delta to 0, so these still redden.
    Chk "P6: control -- a dropped row is caught" ([string]((CritMismatch ([int]$critN) (CritFixture 'drop')) - (CritMismatch ([int]$critN) ''))) '1'
    Chk "P7: control -- a ghost number is caught" ([string]((CritMismatch ([int]$critN) (CritFixture 'ghost')) - (CritMismatch ([int]$critN) ''))) '1'
    Chk "P8: control -- a verdict outside the set is caught" ([string]((CritBad (CritFixture 'outset')) - (CritBad ''))) '1'
    Chk "P9: control -- a blanked verdict cell is caught too" ([string]((CritBad (CritFixture 'blank')) - (CritBad ''))) '1'
    Chk "P10: negative control -- an untouched copy stays green" ([string]((CritMismatch ([int]$critN) (CritFixture 'clean')) - (CritMismatch ([int]$critN) ''))) '0'
    # (P11) DOES THE NON-RETROACTIVE BOUNDARY ACTUALLY FILTER? Lower the start number to 1 and the
    # reports written before this section existed come into scope and diverge.
    Chk "P11: boundary control -- lowering the start number to 1 diverges (>0)" $(if ((CritMismatch 1 '') -gt 0) { 'ok' } else { 'no' }) 'ok'
    # (P12) FALSE-POSITIVE DIRECTION. Swapping to another in-set value is normal prose.
    # A delta here too -- with a non-zero baseline an absolute value cannot judge this direction.
    Chk "P12: false-positive direction -- another in-set verdict passes" ([string]((CritBad (CritFixture 'swap')) - (CritBad ''))) '0'
    # (P13-P15) The consumer's wiring: point at the rule, do NOT re-enumerate it.
    Chk "P13: the impl skill points at the convention section" $(if ((CritFileHits 'skills/impl/SKILL.md' ($CRIT_HD.Substring(3) + ' (impl)')) -ge 1) { 'ok' } else { 'no' }) 'ok'
    Chk "P14: the impl template carries that section (whole-line, exactly 1)" ([string](CritHeadLines 'skills/impl/template.md')) '1'
    Chk "P15: no duplication -- the skill does not re-enumerate the pair" (CritReenum (Join-Path $ROOT 'skills/impl/SKILL.md')) 'no'
    # (P16) CR-TOLERANCE CONTROL (M56 -- M55 review return (3)). With window opening done by
    # whole-line equality only, an awk that leaves the CR on the record never opens the window.
    # This copy needs NO FIX -- ReadAllLines already strips CRLF -- but it carries the SAME case,
    # so the two copies stay isomorphic and a future switch to a raw-text split would redden here.
    Chk "P16: CR tolerance -- the window opens on a CRLF fixture too" (CritEolSame) 'ok'
    # (P17) control -- the REAL verdict runs on the fixture. Enumerating on one line must be caught.
    # This is also the anti-vacuity seat: with no containment pair derived, it reddens.
    Chk "P17: control -- values enumerated on one line are caught" (CritReenum (CritSkillFixture 'enum')) 'yes'
    # (P18) FALSE-POSITIVE DIRECTION (M55 review return (1)). Writing ONE value in prose is not an
    # enumeration -- reddening here would be over-biting, and that sentence lives in the template.
    Chk "P18: false-positive direction -- a line with a single value passes" (CritReenum (CritSkillFixture 'one')) 'no'
    # (P19) control -- the ADVERSARIAL MUTATION PROMOTED (M56). Values split over TWO lines are
    # still a re-enumeration. Under the per-line window this shape passed green; narrowing the
    # window back to a line reddens here. It bites ALWAYS, not only under reversal.
    Chk "P19: control -- an enumeration split over two lines is caught" (CritReenum (CritSkillFixture 'split')) 'yes'
    # (P20-P23, M84, rf-44) THE VALUES OF A REVIEW REPORT'S METRICS LINE ARE NOT EMPTY -- every review report at or above
    # `metrics-filled-since:` has exactly one metrics line, no braces left, and as many digit runs as the `{n}` slots of the fixed
    # form line in the conventions (read from there -- no hand-kept constant, rf-97).
    $MFS_KEY = 'metrics-filled-since:'
    $MEAS_HEAD = (Uni 0xACC4,0xCE21,0x003A)
    $mfsRaw = [string](DeclTail $CONV $MFS_KEY)
    $MFSINCE = ''
    $mfsM = [regex]::Match($mfsRaw.Trim(), '^M?([0-9]+)')
    if ($mfsM.Success) { $MFSINCE = $mfsM.Groups[1].Value }
    function MeasSlots() {
        $bt = [string][char]0x60
        foreach ($l in [System.IO.File]::ReadAllLines($CONV)) {
            if ($l.Contains($bt + $MEAS_HEAD + ' in-review')) {
                $n = 0; $s = $l
                while (($i = $s.IndexOf('{n}', [System.StringComparison]::Ordinal)) -ge 0) { $n++; $s = $s.Substring($i + 3) }
                return [string]$n
            }
        }
        return '0'
    }
    function MeasLineBad([string]$path) {
        $want = [int](MeasSlots)
        $hits = @([System.IO.File]::ReadAllLines($path) | Where-Object { $_.StartsWith($MEAS_HEAD, [System.StringComparison]::Ordinal) })
        if ($hits.Count -ne 1) { return '1' }
        $l = [string]$hits[0]
        $k = [regex]::Matches($l, '[0-9]+').Count
        if ($l.Contains('{') -or $l.Contains('}') -or $k -ne $want) { return '1' }
        return '0'
    }
    function MeasReports() {
        $res = New-Object System.Collections.Generic.List[string]
        if ($MFSINCE -eq '') { return $res.ToArray() }
        foreach ($f in @(Get-ChildItem -Path (Join-Path $ROOT 'docs\reports') -Filter 'M*-review.md' -File)) {
            $mm = [regex]::Match($f.Name, '^M([0-9]+)-review\.md$')
            if ($mm.Success -and [int]$mm.Groups[1].Value -ge [int]$MFSINCE) { $res.Add($f.FullName) }
        }
        return $res.ToArray()
    }
    function MeasBadTotal() {
        $t = 0
        foreach ($f in @(MeasReports)) { $t += [int](MeasLineBad $f) }
        return [string]$t
    }
    function MeasFixture([string]$mode) {
        $f = Join-Path $sbx ('meas-' + $mode + '.md')
        $best = $null; $bestN = -1
        foreach ($p in @(MeasReports)) {
            $n = [int]([regex]::Match([System.IO.Path]::GetFileName($p), '^M([0-9]+)').Groups[1].Value)
            if ($n -gt $bestN) { $bestN = $n; $best = $p }
        }
        $out = New-Object System.Collections.ArrayList
        foreach ($l in [System.IO.File]::ReadAllLines($best)) {
            if ($mode -eq 'blank' -and $l.StartsWith($MEAS_HEAD, [System.StringComparison]::Ordinal)) { $l = [regex]::Replace($l, '\(rework\) [0-9]+', '(rework) ') }
            [void]$out.Add($l)
        }
        [System.IO.File]::WriteAllLines($f, $out.ToArray(), (New-Object System.Text.UTF8Encoding($false)))
        return $f
    }
    Chk "P21: metrics slots and target reports extract (positive-control)" $(if ([int](MeasSlots) -ge 1 -and @(MeasReports).Count -ge 1) { 'ok' } else { 'no' }) 'ok'
    Chk "P22: main check -- the metrics line values of review reports at or above the declared number are not empty" (MeasBadTotal) '0'
    Chk "P23: fixture control -- blanking one metrics value in a copy moves the check by one" ([string]([int](MeasLineBad (MeasFixture 'blank')) - [int](MeasLineBad (MeasFixture 'intact')))) '1'
    # (P24-P46, M89 rf-114) COMPLETION-CRITERIA JUDGMENT NAMES AND THEIR CASES -- the "what the machine checks" item of the conventions
    # section on completion-criteria matching is no longer prose but cc-asks: / cc-ask-cases: / cc-ask-from: / cc-ask-skip:. Declaration
    # hygiene (P24-P32) comes from registry rows, the mapping (P34-P38) calls the Ak* bodies with Part P. The skip declaration holds the
    # cases of the same part that belong to the metrics section (P20-P23). The controls (P39-P46) ask, as a DELTA, whether a verdict moves
    # by one on a conventions copy / synthetic runner (control-reads-delta).
    $CCA_KEY = 'cc-asks:'
    $CCC_KEY = 'cc-ask-cases:'
    $CCF_KEY = 'cc-ask-from:'
    $CCS_KEY = 'cc-ask-skip:'
    # addname / droppair / nocase / unknown as in HcFixture; noskip: the skip declaration line removed; ghostskip: one case not in either runner added to the skip.
    # dropskip (M91 rf-117): only the first case of the skip declaration removed.
    function CcFixture([string]$mode) {
        $f = Join-Path $sbx ('conv-cc-' + $mode + '.md')
        $bt = [string][char]0x60
        $ka = '- ' + $bt + $CCA_KEY + $bt; $kc = '- ' + $bt + $CCC_KEY + $bt; $ks = '- ' + $bt + $CCS_KEY + $bt
        $ps = @(AkPairs $CCC_KEY); $cnt = @{}
        foreach ($x in $ps) { $k = FlPairMark $x; if ($cnt.ContainsKey($k)) { $cnt[$k]++ } else { $cnt[$k] = 1 } }
        $ids = OrdSet @(AkCaseIds 'P' $RUN_SH)
        $p1 = ' ' + (@($ps | Where-Object { $cnt[(FlPairMark $_)] -eq 1 -and $ids.Contains((FlPairMark $_)) }) | Select-Object -First 1); $n1 = @(DnNames $CCA_KEY) | Select-Object -First 1
        $ws = [char[]]@([char]0x20, [char]0x09)
        $out = foreach ($l in [System.IO.File]::ReadAllLines($CONV)) {
            $t = $l.TrimStart($ws)
            if ($mode -eq 'addname' -and $t.StartsWith($ka, [System.StringComparison]::Ordinal)) { $l = $l + ' cc-zz-add' }
            if ($t.StartsWith($ks, [System.StringComparison]::Ordinal)) { if ($mode -eq 'noskip') { continue }; if ($mode -eq 'ghostskip') { $l = $l + ' P999' }; if ($mode -eq 'dropskip') { $l = ([regex]($bt + ' [A-Z][0-9]+[a-z0-9]*')).Replace($l, $bt, 1) } }
            if ($t.StartsWith($kc, [System.StringComparison]::Ordinal)) {
                if ($mode -eq 'droppair') { $s = $l + ' '; $i = $s.IndexOf($p1 + ' ', [System.StringComparison]::Ordinal); if ($i -ge 0) { $s = $s.Substring(0, $i) + $s.Substring($i + $p1.Length) }; $l = $s.Substring(0, $s.Length - 1) }
                if ($mode -eq 'nocase') { $l = $l + ' ' + $n1 + '=P999' }
                if ($mode -eq 'unknown') { $l = $l + ' cc-zz-unknown=P3' }
            }
            $l
        }
        [System.IO.File]::WriteAllLines($f, [string[]]@($out), (New-Object System.Text.UTF8Encoding($false)))
        return $f
    }
    # in-sh / in-ps1: one in-range unmapped suffixed case / skip-sh / skip-ps1: the first case of the skip declaration.
    function CcRunnerFixture([string]$mode) {
        $f = Join-Path $sbx ('runner-cc-' + $mode + '.txt')
        $q = [string][char]0x22
        $sk = @(DnNames $CCS_KEY) | Select-Object -First 1
        $ln = switch ($mode) {
            'in-sh' { 'chk ' + $q + 'P7b: suffixed' + $q }
            'in-ps1' { '    Chk ' + $q + 'P7b: suffixed' + $q }
            'skip-sh' { 'chk ' + $q + $sk + ': skipped' + $q }
            'skip-ps1' { '    Chk ' + $q + $sk + ': skipped' + $q }
        }
        [System.IO.File]::WriteAllLines($f, [string[]]@($ln), (New-Object System.Text.UTF8Encoding($false)))
        return $f
    }
    Chk "P33: completion-criteria judgment name / mapping / start-case / skip extraction positive control" $(if (@(DnNames $CCA_KEY).Count -ge 1 -and @(AkPairs $CCC_KEY).Count -ge 1 -and (AkFrom $CCF_KEY 'P') -ne '' -and @(DnNames $CCS_KEY).Count -ge 1) { 'ok' } else { 'no' }) 'ok'
    Chk "P34: main check - every completion-criteria judgment name has a mapped case" (AkAskNoCase $CCA_KEY $CCC_KEY) '0'
    Chk "P35: main check - every name in the mapping is in cc-asks" (AkAskUnknown $CCA_KEY $CCC_KEY) '0'
    Chk "P36: main check - every mapped case exists as a case in both runners" (AkCaseMissing $CCC_KEY 'P') '0'
    Chk "P37: main check - every case of this axis (cc-ask-from and above, outside cc-ask-skip) is in the mapping" (AkCaseUnmappedX $CCC_KEY $CCF_KEY $CCS_KEY 'P') '0'
    Chk "P38: main check - every case in the skip declaration exists as a case in both runners" (AkSkipMissing $CCS_KEY 'P') '0'
    Chk "P39: control - a conventions copy with one more judgment name adds one name without a case" ([string]([int](AkAskNoCase $CCA_KEY $CCC_KEY (CcFixture 'addname')) - [int](AkAskNoCase $CCA_KEY $CCC_KEY))) '1'
    Chk "P40: control - a conventions copy with the first pair whose case appears once dropped adds one unmapped case" ([string]([int](AkCaseUnmappedX $CCC_KEY $CCF_KEY $CCS_KEY 'P' (CcFixture 'droppair')) - [int](AkCaseUnmappedX $CCC_KEY $CCF_KEY $CCS_KEY 'P'))) '1'
    Chk "P41: control - a conventions copy with a pair naming a missing case adds one missing case" ([string]([int](AkCaseMissing $CCC_KEY 'P' (CcFixture 'nocase')) - [int](AkCaseMissing $CCC_KEY 'P'))) '1'
    Chk "P42: control - a conventions copy with a pair naming an undeclared judgment adds one unknown name" ([string]([int](AkAskUnknown $CCA_KEY $CCC_KEY (CcFixture 'unknown')) - [int](AkAskUnknown $CCA_KEY $CCC_KEY))) '1'
    Chk "P43: control - two synthetic runners holding one in-range unmapped suffixed case give one unmapped" (AkCaseUnmappedX $CCC_KEY $CCF_KEY $CCS_KEY 'P' '' (CcRunnerFixture 'in-sh') (CcRunnerFixture 'in-ps1')) '1'
    Chk "P44: control - two synthetic runners holding one skipped case give zero unmapped" (AkCaseUnmappedX $CCC_KEY $CCF_KEY $CCS_KEY 'P' '' (CcRunnerFixture 'skip-sh') (CcRunnerFixture 'skip-ps1')) '0'
    Chk "P45: control - a conventions copy without the skip declaration line adds unmapped cases (>0)" $(if (([int](AkCaseUnmappedX $CCC_KEY $CCF_KEY $CCS_KEY 'P' (CcFixture 'noskip')) - [int](AkCaseUnmappedX $CCC_KEY $CCF_KEY $CCS_KEY 'P')) -gt 0) { 'ok' } else { 'no' }) 'ok'
    Chk "P46: control - a conventions copy adding a case to the skip that no runner has adds one missing skip" ([string]([int](AkSkipMissing $CCS_KEY 'P' (CcFixture 'ghostskip')) - [int](AkSkipMissing $CCS_KEY 'P'))) '1'
    Chk "P47: control - a conventions copy with only one case removed from the skip declaration adds exactly one unmapped case" ([string]([int](AkCaseUnmappedX $CCC_KEY $CCF_KEY $CCS_KEY 'P' (CcFixture 'dropskip')) - [int](AkCaseUnmappedX $CCC_KEY $CCF_KEY $CCS_KEY 'P'))) '1'
    }

    # === Part Q -- the verdict comparison is pinned to Ordinal (M57) ========
    # M42-T03 pinned the verdict comparison saying "every assertion in this file flows through
    # here". That prescription reached FIVE of the seven runners; tests/mutation stayed on `-eq`
    # -- and nothing reddened. "Enforced by sharing it out" hid "enforced in only some places",
    # which is exactly the class this cycle bites. A machine bites it now.
    #
    # What is bitten is the SHAPE at each verdict site: the line carrying `$script:pass++`, or
    # one of the two lines above it, must hold an Ordinal comparison or a declared
    # `verdict-exempt: <reason>`. Three lines because the verdict is written both as a one-liner
    # and as `if (...) {` + body. Exemption is DECLARED, never silent (same idiom as locale-exempt).
    if (PartOn 'Q') {
    $VERDICT_MARK = (Uni 0x24) + 'script:pass++'
    $VERDICT_ORD = 'StringComparison]::Ordinal'
    $VERDICT_EXEMPT = 'verdict-exempt:'
    }
    function VqScan([string]$path) {
        if (-not (Test-Path $path)) { return 0 }
        $lines = [System.IO.File]::ReadAllLines($path)
        $n = 0
        for ($i = 0; $i -lt $lines.Count; $i++) {
            if ($lines[$i].IndexOf($VERDICT_MARK, [System.StringComparison]::Ordinal) -lt 0) { continue }
            # A comment line is not a verdict site -- separate lines that TALK about the token
            # from lines that USE it (this part's own explanatory comment got caught, measured).
            if ($lines[$i].TrimStart().StartsWith('#', [System.StringComparison]::Ordinal)) { continue }
            $ok = $false
            for ($j = [Math]::Max(0, $i - 2); $j -le $i; $j++) {
                if ($lines[$j].IndexOf($VERDICT_ORD, [System.StringComparison]::Ordinal) -ge 0) { $ok = $true }
                if ($lines[$j].IndexOf($VERDICT_EXEMPT, [System.StringComparison]::Ordinal) -ge 0) { $ok = $true }
            }
            if (-not $ok) { $n++ }
        }
        return $n
    }
    function VqRunners() { @(Get-ChildItem -Path (Join-Path $ROOT 'tests') -Directory | ForEach-Object { Join-Path $_.FullName 'run.ps1' } | Where-Object { Test-Path $_ }) }
    function VqSites() {
        $n = 0
        foreach ($f in VqRunners) {
            foreach ($l in [System.IO.File]::ReadAllLines($f)) {
                if ($l.TrimStart().StartsWith('#', [System.StringComparison]::Ordinal)) { continue }
                if ($l.IndexOf($VERDICT_MARK, [System.StringComparison]::Ordinal) -ge 0) { $n++ }
            }
        }
        return $n
    }
    function VqTotal() { $n = 0; foreach ($f in VqRunners) { $n += (VqScan $f) }; return $n }
    function VqFixture([string]$mode) {
        # unpin: strip the Ordinal token / nodecl: strip the exemption / redecl: unpin then declare
        $f = Join-Path $sbx ('vq-' + $mode + '.ps1')
        $src = if ($mode -eq 'nodecl') { Join-Path $ROOT 'tests/multi-repo/run.ps1' } else { Join-Path $ROOT 'tests/mutation/run.ps1' }
        $out = New-Object System.Collections.ArrayList
        foreach ($l in [System.IO.File]::ReadAllLines($src)) {
            $s = $l
            if ($mode -ne 'nodecl') {
                $p = $s.IndexOf($VERDICT_ORD, [System.StringComparison]::Ordinal)
                if ($p -ge 0) {
                    $s = $s.Substring(0, $p) + 'zzz-unpinned' + $s.Substring($p + $VERDICT_ORD.Length)
                    if ($mode -eq 'redecl') { $s = $s + '   # ' + $VERDICT_EXEMPT + ' zzz-fixture' }
                }
            } else {
                $p = $s.IndexOf($VERDICT_EXEMPT, [System.StringComparison]::Ordinal)
                if ($p -ge 0) { $s = $s.Substring(0, $p) }
            }
            [void]$out.Add($s)
        }
        [System.IO.File]::WriteAllLines($f, $out.ToArray(), (New-Object System.Text.UTF8Encoding($false)))
        return $f
    }
    if (PartOn 'Q') {
    Chk "Q1: verdict-site extraction positive-control (>0)" $(if ((VqSites) -gt 0) { 'ok' } else { 'no' }) 'ok'
    Chk "Q2: main check -- verdict sites neither pinned nor declared: 0" ([string](VqTotal)) '0'
    # Fixture controls -- the REAL verdict runs on the copy (M46 precedent), two directions.
    Chk "Q3: control -- losing the Ordinal pin is caught" ([string](VqScan (VqFixture 'unpin'))) '1'
    Chk "Q4: control -- losing the exemption declaration is caught" ([string](VqScan (VqFixture 'nodecl'))) '1'
    # False-positive direction -- a DECLARED site passes. Reddening here would make the
    # convention's "declare it and you are done" a lie.
    Chk "Q5: false-positive direction -- unpinned but declared passes" ([string](VqScan (VqFixture 'redecl'))) '0'
    }

    # === Part R -- release-coverage bookkeeping declaration (M58) ===========
    # The set the coverage check subtracts lived in TWO places (conventions and the release
    # skill) with no machine tying them -- fix one and the other goes stale, the very class this
    # repo already closed for command counts, status-value sets and the phase roster. The single
    # declaration is the conventions' `coverage-bookkeeping:` line; consumers only POINT at it.
    # The tokens are abstract (`bk-...`) because the version file differs per project and a path
    # token would read as duplication whenever a consumer mentions that path for another reason.
    $BK_KEY = 'coverage-bookkeeping:'
    function BkTokens { return ((DeclTail $CONV $BK_KEY) -split '\s+' | Where-Object { $_ -ne '' }) }
    function BkDupIn([string]$path) {
        $n = 0
        foreach ($tok in BkTokens) { if ((HasToken $path $tok) -eq 'yes') { $n++ } }
        return $n
    }
    function BkFixture {
        $f = Join-Path $sbx 'rel-bk.md'
        $lines = New-Object System.Collections.ArrayList
        foreach ($l in [System.IO.File]::ReadAllLines($REL_SKILL)) { [void]$lines.Add($l) }
        # An empty declaration must degrade the way the sh copy does (R4 red on a completed
        # run), not throw: indexing [0] into an empty array aborts the whole harness and the
        # two copies stop giving the same verdict on the same tree (M55 Part P precedent).
        $bkAll = @(BkTokens)
        $bkFirst = ''
        if ($bkAll.Count -gt 0) { $bkFirst = $bkAll[0] }
        [void]$lines.Add('zzz ' + $bkFirst + ' zzz')
        [System.IO.File]::WriteAllLines($f, $lines.ToArray(), (New-Object System.Text.UTF8Encoding($false)))
        return $f
    }
    if (PartOn 'R') {
    # (R2) extraction positive-control -- zero tokens would make the main check vacuously green.
    Chk "R2: token extraction positive-control (>0)" $(if (@(BkTokens).Count -gt 0) { 'ok' } else { 'no' }) 'ok'
    # (R3) MAIN CHECK -- a consumer that re-enumerates becomes a second declaration site.
    Chk "R3: main check -- the release skill does not re-enumerate" ([string](BkDupIn $REL_SKILL)) '0'
    # Fixture control -- the REAL verdict runs on the copy (M46 precedent): a leaked token is caught.
    Chk "R4: control -- a leaked token is caught" ([string](BkDupIn (BkFixture))) '1'
    # (R5) wiring -- not re-enumerating is not enough: DELETING the reference also scores 0, so ask
    # whether the consumer points at the declaration name (otherwise this check goes vacuous).
    Chk "R5: wiring -- the release skill points at the declaration name" (HasToken $REL_SKILL $BK_KEY) 'yes'
    }

    # --- conventions fallback wording (M113, external issue 71) ---
    # The reach rule (the multi-repo / target-repo section) says since M58 that a file which
    # exists but lacks the pointed section / declaration also falls back to the installed copy,
    # yet the skill wording kept the old form that speaks of file absence only, so downstream
    # repos got a silently empty result. Ask that the old-form phrase is on no line of the target
    # set. A form split across lines is not asked (boundary -- README Part R). Phrases are
    # written as code points (no non-ASCII in this file).
    $FB_OLD = Uni 0xADF8,0x0020,0xD30C,0xC77C,0xC774,0x0020,0xC5C6,0xC73C,0xBA74
    $FB_NEW = Uni 0xAC00,0xB9AC,0xD0A8,0x0020,0xC808,0x0020,0x00B7,0x0020,0xC120,0xC5B8,0xC774,0x0020,0xC5C6,0xC73C,0xBA74
    function FbFiles {
        $out = New-Object System.Collections.ArrayList
        $sk = Join-Path $ROOT 'skills'
        if (Test-Path -LiteralPath $sk) {
            foreach ($d in @(Get-ChildItem -LiteralPath $sk -Directory)) {
                foreach ($n in @('SKILL.md', 'template.md')) {
                    $p = Join-Path $d.FullName $n
                    if (Test-Path -LiteralPath $p -PathType Leaf) { [void]$out.Add($p) }
                }
            }
        }
        foreach ($dir in @((Join-Path $ROOT 'docs'), (Join-Path $ROOT 'site\docs'))) {
            if (Test-Path -LiteralPath $dir) {
                foreach ($f in @(Get-ChildItem -LiteralPath $dir -File -Filter '*.md')) { [void]$out.Add($f.FullName) }
            }
        }
        $rm = Join-Path $ROOT 'README.md'
        if (Test-Path -LiteralPath $rm -PathType Leaf) { [void]$out.Add($rm) }
        return $out.ToArray()
    }
    function FbCountIn([string]$phrase, [string]$path) {
        $n = 0
        foreach ($l in [System.IO.File]::ReadAllLines($path, [System.Text.Encoding]::UTF8)) {
            if ($l.IndexOf($phrase, [System.StringComparison]::Ordinal) -ge 0) { $n++ }
        }
        return $n
    }
    function FbCountSet([string]$phrase) {
        $n = 0
        foreach ($p in @(FbFiles)) { $n += (FbCountIn $phrase $p) }
        return $n
    }
    if (PartOn 'R') {
    # (R6) positive-control -- the target set is read and holds the new-form phrase at least once.
    Chk "R6: fallback wording positive-control (new form >0)" $(if ((FbCountSet $FB_NEW) -gt 0) { 'ok' } else { 'no' }) 'ok'
    # (R7) MAIN CHECK -- the old-form phrase (file absence only) is gone from the target set.
    Chk "R7: main check -- no old-form fallback wording in the target set" ([string](FbCountSet $FB_OLD)) '0'
    # (R8) control -- plant one old-form line in a release-skill copy; the same count catches it.
    $fbx = Join-Path $sbx 'rel-fb.md'
    $fbl = New-Object System.Collections.ArrayList
    foreach ($l in [System.IO.File]::ReadAllLines($REL_SKILL, [System.Text.Encoding]::UTF8)) { [void]$fbl.Add($l) }
    [void]$fbl.Add('zzz ' + $FB_OLD + ' zzz')
    [System.IO.File]::WriteAllLines($fbx, $fbl.ToArray(), (New-Object System.Text.UTF8Encoding($false)))
    Chk "R8: control -- planting one old-form line is caught" ([string](FbCountIn $FB_OLD $fbx)) '1'
    }

    # === Part S -- publish-availability axis / unpublishable terminal state (M59) ====
    # The release procedure assumed a reachable remote, so a correct tree (add/commit/tag done)
    # was reported as a failure whenever push could not run. M59 closed that by NAMING two things
    # -- `push-availability` (the push axis, split from the gh publish axis) and
    # `unpublished-release` (the success terminal state when that axis does not pass). Names get
    # RESTATED in the skill and the catalog, so a split declaration site goes stale silently --
    # the class Part E and Part R already closed. One declaration in the conventions fragment;
    # consumers only POINT at it.
    $PA_KEY = 'push-availability:'
    $TS_KEY = 'terminal-state:'
    $CMD_CANON = Join-Path $ROOT 'docs/commands.md'
    function TsToken { $t = @((DeclTail $CONV_REL $TS_KEY) -split '\s+' | Where-Object { $_ -ne '' }); if ($t.Count -gt 0) { return $t[0] } else { return '' } }
    function PaToken { $t = @((DeclTail $CONV_REL $PA_KEY) -split '\s+' | Where-Object { $_ -ne '' }); if ($t.Count -gt 0) { return $t[0] } else { return '' } }
    function TsFixture {
        $f = Join-Path $sbx 'rel-ts.md'
        $tok = TsToken
        $lines = New-Object System.Collections.ArrayList
        # An empty token must not turn the control into a no-op that reads green: leave the copy
        # untouched so S7 goes RED, and let S3's extraction control name the cause.
        foreach ($l in [System.IO.File]::ReadAllLines($REL_SKILL)) {
            if ($tok -ne '') { [void]$lines.Add($l.Replace($tok, 'zzz')) } else { [void]$lines.Add($l) }
        }
        [System.IO.File]::WriteAllLines($f, $lines.ToArray(), (New-Object System.Text.UTF8Encoding($false)))
        return $f
    }
    if (PartOn 'S') {
    # (S3) extraction positive-control -- an empty tail would make the checks below split on an
    # empty token and pass vacuously.
    Chk "S3: both declaration tails extract (positive-control)" $(if ((PaToken) -ne '' -and (TsToken) -ne '') { 'ok' } else { 'no' }) 'ok'
    # (S4/S5) MAIN CHECKS -- is the terminal-state name actually present in both consumers.
    # Change the value in the conventions and these go red, so restatement sites get fixed too.
    Chk "S4: main check -- release skill carries the terminal-state name" (HasToken $REL_SKILL (TsToken)) 'yes'
    Chk "S5: main check -- command catalog carries the terminal-state name" (HasToken $CMD_CANON (TsToken)) 'yes'
    }
    # (S6) wiring -- asking only about the terminal state leaves the AXIS name free to vanish
    # while staying green, and the axis is what triggers that state. What is bound is not the
    # declaration KEY but the ASCII alias it names (the key minus its trailing colon) -- the alias
    # is what gets restated in consumers (the conventions' ASCII-alias rule).
    function PaName { return $PA_KEY.TrimEnd(':') }
    if (PartOn 'S') {
    Chk "S6: wiring -- release skill carries the push axis name" (HasToken $REL_SKILL (PaName)) 'yes'
    # (S7) fixture control -- the REAL verdict runs on the copy (M46 precedent).
    Chk "S7: control -- a missing name is caught" (HasToken (TsFixture) (TsToken)) 'no'
    }

    # (S8-S19, M74) DOCUMENT-COMMIT PATH -- the allowed paths of `/tide:release docs` (epic and retro docs committed outside a
    # release) live in ONE line of the conventions fragment, `docs-commit-paths:`; the release skill only POINTS at it (same
    # shape as Part R). Bound: (1) the line is unique, separator-clean, extracts (2) value form (`*` only as one trailing `/*`,
    # no empty/`.`/`..` segment, an `@` tail names ANOTHER declared value, no value-shaped token without `/`) (3) no value is
    # outside `docs/` or under a deny prefix -- the prefixes are the `docs-commit-deny:` declaration (M75; not re-listed
    # here); a glob `X/*` is judged by what it COVERS
    # (red when a deny prefix starts with `X/`) (4) every value's path exists (5) the
    # skill's document-commit section points at the key and does not re-enumerate the paths (6) the retro auto-run
    # non-firing item carries the `docs` action (7) the three restatement sites carry the key. Whether a run actually commits
    # under those preconditions is prompt procedure, not this check. Helpers are defined OUTSIDE the part guard (rf-60).
    $DC_KEY = 'docs-commit-paths:'
    $DC_SEC = Uni 0xBB38,0xC11C,0x0020,0xCEE4,0xBC0B,0x0020,0xACBD,0xB85C
    $DC_ANCHOR = Uni 0xB3CC,0xC9C0,0x0020,0xC54A,0xB294,0x0020,0xBD84,0xAE30
    $DC_TOK = '`docs`'
    $CLAUDE_MD = Join-Path $ROOT 'CLAUDE.md'
    function DcVals([string]$conv = $CONV_REL) {
        # Tokens of the tail split by ONE ASCII space that contain a `/` -- the .sh twin splits on /[ ]/.
        $tail = DeclTail $conv $DC_KEY
        if ($null -eq $tail) { return @() }
        return @($tail -split ' ' | Where-Object { $_.Contains('/') })
    }
    function DcFormBad {
        # Ordinal (case-sensitive) set -- a plain @{} ignores case and split the copies on `@DOCS/...` (M74 review recommendation 6).
        $vals = @(DcVals); $set = New-Object System.Collections.Generic.HashSet[string]([System.StringComparer]::Ordinal)
        foreach ($v in $vals) { [void]$set.Add($v) }
        $nb = 0
        foreach ($v in $vals) {
            $p = $v; $c = ''; $k = $v.IndexOf('@', [System.StringComparison]::Ordinal)
            if ($k -ge 0) { $p = $v.Substring(0, $k); $c = $v.Substring($k + 1) }
            $s = $p
            if ($s.Length -ge 2 -and $s.EndsWith('/*', [System.StringComparison]::Ordinal)) { $s = $s.Substring(0, $s.Length - 2) }
            $bad = ($s.Contains('*') -or $p.StartsWith('/', [System.StringComparison]::Ordinal) -or $p -eq '')
            foreach ($seg in ($s -split '/')) { if ($seg -eq '' -or $seg -eq '.' -or $seg -eq '..') { $bad = $true } }
            if ($k -ge 0 -and ($c -eq '' -or -not $set.Contains($c) -or $c.Contains('@') -or [string]::Equals($c, $v, [System.StringComparison]::Ordinal))) { $bad = $true }
            if ($bad) { $nb++ }
        }
        return [string]($nb + (DcSlashless))
    }
    # Value-shaped tail tokens WITHOUT a `/` -- the value rule only picks `/` tokens, so appending ` CHANGELOG.md` used to be
    # silently ignored and green (M74 review round 1 rec. 4). Tokens made only of space/tab/CR/VT/FF are skipped (S9's job);
    # the trim set is spelled out so it matches the .sh twin's [ \t\r\v\f] exactly (.NET Trim() would also eat NBSP).
    function DcSlashless {
        $tail = DeclTail $CONV_REL $DC_KEY
        if ($null -eq $tail) { return 0 }
        $ws = [char[]]@([char]0x20, [char]0x09, [char]0x0D, [char]0x0B, [char]0x0C)
        $c = 0
        foreach ($t in ($tail -split ' ')) { if (-not $t.Contains('/') -and $t.Trim($ws) -ne '') { $c++ } }
        return $c
    }
    function DcPath([string]$v) { $k = $v.IndexOf('@', [System.StringComparison]::Ordinal); if ($k -ge 0) { return $v.Substring(0, $k) } else { return $v } }
    # Deny prefixes live in ONE line of the conventions fragment, `docs-commit-deny:` (M75 -- lifted out of runner source, rf-72).
    # Comparison folds ASCII case only (rf-75 -- `docs/Reports/...` passed); A-Z is folded by hand so it matches the .sh twin's
    # LC_ALL=C tolower exactly (.NET ToLower/OrdinalIgnoreCase would also fold non-ASCII letters).
    # A glob value `X/*` is judged by what it COVERS: red when a deny prefix starts with `X/` (e.g. `docs/reports/*`).
    $DCD_KEY = 'docs-commit-deny:'
    function AsciiLower([string]$s) { return [regex]::Replace($s, '[A-Z]', { param($m) [string][char]([int][char]$m.Value + 32) }) }
    function DcDeny {
        $tail = DeclTail $CONV_REL $DCD_KEY
        if ($null -eq $tail) { return @() }
        $ws = [char[]]@([char]0x20, [char]0x09, [char]0x0D, [char]0x0B, [char]0x0C)
        return @($tail -split ' ' | Where-Object { $_.Trim($ws) -ne '' })
    }
    function DcDenyBad {
        $nb = 0
        $o = [System.StringComparison]::Ordinal
        $deny = @(DcDeny | ForEach-Object { AsciiLower $_ })
        foreach ($v in @(DcVals)) {
            $q = DcPath $v
            $g = $false
            if ($q.Length -ge 2 -and $q.EndsWith('/*', $o)) { $g = $true; $q = $q.Substring(0, $q.Length - 1) }
            # "outside docs/" stays case-SENSITIVE (ordinal); folding is for the deny prefixes only (M75 review rec. 2: `Docs/epics/*` passed).
            $bad = (-not $q.StartsWith('docs/', $o) -or [string]::Equals($q, 'docs/', $o))
            $p = AsciiLower $q
            foreach ($d in $deny) {
                if ($p.StartsWith($d, $o)) { $bad = $true }
                if ($g -and $d.StartsWith($p, $o)) { $bad = $true }
            }
            if ($bad) { $nb++ }
        }
        return [string]$nb
    }
    function DcMissing {
        $nm = 0
        foreach ($v in @(DcVals)) {
            $p = DcPath $v
            if ($p.EndsWith('/*', [System.StringComparison]::Ordinal)) {
                if (-not (Test-Path -LiteralPath (Join-Path $ROOT $p.Substring(0, $p.Length - 2)) -PathType Container)) { $nm++ }
            } else {
                if (-not (Test-Path -LiteralPath (Join-Path $ROOT $p) -PathType Leaf)) { $nm++ }
            }
        }
        return [string]$nm
    }
    function DcSec([string]$path) {
        $out = New-Object System.Collections.Generic.List[string]
        $inside = $false
        foreach ($ln in [System.IO.File]::ReadAllLines($path)) {
            if ($ln.StartsWith('## ', [System.StringComparison]::Ordinal)) { $inside = $ln.Contains($DC_SEC); continue }
            if ($inside) { $out.Add($ln) }
        }
        return $out
    }
    # Document-commit window boundary defects -- the anchored `## ` heading is not exactly one, no `## ` heading follows it (normal 0; M84 review round 1).
    function DcAnchorBad([string]$skill = '') {
        if ($skill -eq '') { $skill = $REL_SKILL }
        $dcaN = 0; $dcaSeen = $false; $dcaAfter = $false
        foreach ($ln in [System.IO.File]::ReadAllLines($skill)) {
            if ($ln.StartsWith('## ', [System.StringComparison]::Ordinal)) {
                if ($ln.Contains($DC_SEC)) { $dcaN++; $dcaSeen = $true } elseif ($dcaSeen) { $dcaAfter = $true }
            }
        }
        $c = 0
        if ($dcaN -ne 1) { $c++ }
        if (-not $dcaAfter) { $c++ }
        return [string]$c
    }
    function DcDupIn([string]$path) {
        $sec = (@(DcSec $path)) -join "`n"
        $n = 0
        foreach ($v in @(DcVals)) {
            $p = DcPath $v
            if ($p.EndsWith('*', [System.StringComparison]::Ordinal)) { $p = $p.Substring(0, $p.Length - 1) }
            if ($p -ne '' -and $sec.Contains($p)) { $n++ }
        }
        return $n
    }
    function DcDupFixture {
        $f = Join-Path $sbx 'rel-dc.md'
        $first = @(DcVals) | Select-Object -First 1
        $v = if ($null -eq $first) { '' } else { DcPath $first }
        $lines = New-Object System.Collections.ArrayList
        foreach ($l in [System.IO.File]::ReadAllLines($REL_SKILL)) {
            [void]$lines.Add($l)
            if ($l.StartsWith('## ', [System.StringComparison]::Ordinal) -and $l.Contains($DC_SEC)) { [void]$lines.Add('zzz ' + $v + ' zzz') }
        }
        [System.IO.File]::WriteAllLines($f, $lines.ToArray(), (New-Object System.Text.UTF8Encoding($false)))
        return $f
    }
    function DcItemHas([string]$path) {
        $L = [System.IO.File]::ReadAllLines($path)
        $na = 0; $s = -1; $hit = $false
        for ($i = 0; $i -lt $L.Count; $i++) { if ($L[$i].Contains($DC_ANCHOR)) { $na++; if ($s -lt 0) { $s = $i } } }
        if ($s -ge 0) {
            $d = $L[$s].Length - $L[$s].TrimStart(' ').Length
            if ($L[$s].Contains($DC_TOK)) { $hit = $true }
            for ($j = $s + 1; $j -lt $L.Count; $j++) {
                if ($L[$j] -eq '') { break }
                if (($L[$j].Length - $L[$j].TrimStart(' ').Length) -le $d) { break }
                if ($L[$j].Contains($DC_TOK)) { $hit = $true }
            }
        }
        $yn = if ($hit) { 'yes' } else { 'no' }
        return ('{0} {1}' -f $yn, $na)
    }
    function DcItemYes([string]$path) { if ((DcItemHas $path).StartsWith('yes ', [System.StringComparison]::Ordinal)) { return 1 } else { return 0 } }
    function DcItemFixture {
        $f = Join-Path $sbx 'rel-dci.md'
        $lines = New-Object System.Collections.ArrayList
        foreach ($l in [System.IO.File]::ReadAllLines($REL_SKILL)) { [void]$lines.Add($l.Replace($DC_TOK, 'zzz')) }
        [System.IO.File]::WriteAllLines($f, $lines.ToArray(), (New-Object System.Text.UTF8Encoding($false)))
        return $f
    }
    # (S23-S30, M77) DOCUMENT-COMMIT PARTS -- the harness parts the docs path runs (one axis) live in ONE line of the conventions
    # fragment, `docs-commit-parts:`, as `{allowed path}={label}[,{label}...]` tokens. Bound: uniqueness, separators, extraction,
    # COVERAGE both ways (every docs-commit-paths path has exactly one token; no token for an undeclared path; no token without
    # `=`), every label is a label this runner's part selection knows (read from PartKnown -- no label list is re-typed here),
    # and the release skill points at the key. Which parts really read a path is measured by the M77-T01 taint run, not here.
    $DP_KEY = 'docs-commit-parts:'
    function DpToks([string]$dpConv = '') {
        if ($dpConv -eq '') { $dpConv = $CONV_REL }
        $tail = DeclTail $dpConv $DP_KEY
        if ($null -eq $tail) { return @() }
        $ws = [char[]]@([char]0x20, [char]0x09, [char]0x0D, [char]0x0B, [char]0x0C)
        return @($tail -split ' ' | Where-Object { $_.Trim($ws) -ne '' })
    }
    function DpBad([string]$dpConv = '') {
        if ($dpConv -eq '') { $dpConv = $CONV_REL }
        $o = [System.StringComparison]::Ordinal
        $cnt = New-Object 'System.Collections.Generic.Dictionary[string,int]'([System.StringComparer]::Ordinal)
        foreach ($v in @(DcVals $dpConv)) { $p = DcPath $v; if (-not $cnt.ContainsKey($p)) { $cnt[$p] = 0 } }
        $nb = 0
        foreach ($t in @(DpToks $dpConv)) {
            $k = $t.IndexOf('=', $o)
            if ($k -lt 0) { $nb++; continue }
            $p = $t.Substring(0, $k)
            if ($cnt.ContainsKey($p)) { $cnt[$p] = $cnt[$p] + 1 } else { $nb++ }
        }
        foreach ($p in @($cnt.Keys)) { if ($cnt[$p] -ne 1) { $nb++ } }
        return [string]$nb
    }
    function DpLabelBad([string]$dpConv = '') {
        if ($dpConv -eq '') { $dpConv = $CONV_REL }
        $nb = 0
        foreach ($t in @(DpToks $dpConv)) {
            $k = $t.IndexOf('=', [System.StringComparison]::Ordinal)
            if ($k -lt 0) { continue }
            foreach ($lab in ($t.Substring($k + 1) -split ',')) { if ($lab -eq '' -or (PartKnown $lab) -eq 'no') { $nb++ } }
        }
        return [string]$nb
    }
    # Fixture: a copy of the conventions fragment whose first parts token is dropped ('drop') or gets an unknown label ('label').
    function DpFixture([string]$mode) {
        $f = Join-Path $sbx ('conv-dp-' + $mode + '.md')
        $first = @(DpToks) | Select-Object -First 1
        $w = '`' + $DP_KEY + '`'
        $lines = New-Object System.Collections.ArrayList
        foreach ($l in [System.IO.File]::ReadAllLines($CONV_REL)) {
            if ($null -ne $first -and $l.TrimStart([char[]]@([char]0x20, [char]0x09)).StartsWith('- ' + $w, [System.StringComparison]::Ordinal)) {
                $i = $l.IndexOf(' ' + $first, [System.StringComparison]::Ordinal)
                if ($i -ge 0) {
                    $j = $i + 1 + $first.Length
                    if ($mode -eq 'drop') { $l = $l.Substring(0, $i) + $l.Substring($j) } else { $l = $l.Substring(0, $j) + ',zz' + $l.Substring($j) }
                }
            }
            [void]$lines.Add($l)
        }
        [System.IO.File]::WriteAllLines($f, $lines.ToArray(), (New-Object System.Text.UTF8Encoding($false)))
        return $f
    }
    # (S31-S47, M83) THE DOCUMENT-COMMIT PRECONDITIONS AND EPIC-REGISTRATION CASES ARE NAME DECLARATIONS -- `docs-commit-preconds:`
    # carries the precondition names and `docs-commit-epic-cases:` the epic case names, in the conventions fragment. Reading goes
    # through the M79 shared helpers (Dn*) with the fragment passed in; names are never written here. The count is asked as the
    # SET the skill section points at versus the declared set, not against a hand-kept constant (M82 retro rf-97). A rename that
    # leaves the old name behind is caught by the stray check (same shape as the M82 review round 0 recommendation 2).
    $DCP_KEY = 'docs-commit-preconds:'
    $DCE_KEY = 'docs-commit-epic-cases:'
    $DCN_PFX = 'dc-'
    # Distinct backtick `dc-...` tokens in the given lines.
    function DcnToks($lines) {
        $bt = [string][char]0x60
        $seen = New-Object System.Collections.Generic.HashSet[string]([System.StringComparer]::Ordinal)
        foreach ($ln in @($lines)) {
            $s = [string]$ln
            while (($i = $s.IndexOf($bt + $DCN_PFX, [System.StringComparison]::Ordinal)) -ge 0) {
                $s = $s.Substring($i + 1)
                $j = $s.IndexOf($bt, [System.StringComparison]::Ordinal)
                if ($j -lt 0) { break }
                [void]$seen.Add($s.Substring(0, $j))
                $s = $s.Substring($j + 1)
            }
        }
        return @($seen | Where-Object { $_ -ne '' })
    }
    # Bold span of each numbered step head (`N. **...**`) -- mentions in a step body or section prose do not count as coverage
    # (M83 review round 0 blocking 1).
    function DcnHeads($lines) {
        $out = New-Object System.Collections.Generic.List[string]
        foreach ($ln in @($lines)) {
            $s = [string]$ln
            if (-not [regex]::IsMatch($s, '^[0-9]+\. \*\*')) { continue }
            $s = $s.Substring($s.IndexOf('**', [System.StringComparison]::Ordinal) + 2)
            $j = $s.IndexOf('**', [System.StringComparison]::Ordinal)
            if ($j -ge 0) { $out.Add($s.Substring(0, $j)) }
        }
        return $out.ToArray()
    }
    # Size of the symmetric difference between the `dc-` tokens of the step heads in the skill's document-commit section and the precondition names (normal 0).
    function DcnCoverBad([string]$conv = '', [string]$skill = '') {
        if ($conv -eq '') { $conv = $CONV_REL }
        if ($skill -eq '') { $skill = $REL_SKILL }
        $names = OrdSet @(DnNames $DCP_KEY $conv)
        $toks = OrdSet @(DcnToks @(DcnHeads @(DcSec $skill)))
        $bad = 0
        foreach ($n in $names) { if (-not $toks.Contains($n)) { $bad++ } }
        foreach ($t in $toks) { if (-not $names.Contains($t)) { $bad++ } }
        return [string]$bad
    }
    # `dc-` tokens in the conventions set, the release skill and the catalog (plus an optional extra file) that neither declaration names.
    function DcnStray([string]$extra = '') {
        $u = OrdSet @(@(DnNames $DCP_KEY $CONV_REL) + @(DnNames $DCE_KEY $CONV_REL))
        $files = @(Get-ChildItem -Path (Join-Path $ROOT 'docs') -Filter 'conventions*.md' -File | ForEach-Object { $_.FullName }) + @($REL_SKILL, $CMD_CANON)
        if ($extra -ne '') { $files += $extra }
        $lines = New-Object System.Collections.Generic.List[string]
        foreach ($f in $files) { foreach ($l in [System.IO.File]::ReadAllLines($f)) { $lines.Add($l) } }
        return [string]@(DcnToks $lines | Where-Object { -not $u.Contains($_) }).Count
    }
    # Copies that ask a verdict's RESPONSE (the real files are never touched).
    function DcnFixture([string]$mode) {
        $f = Join-Path $sbx ('dcn-' + $mode + '.md')
        $bt = [string][char]0x60
        $ptok = $bt + 'dc-zz-planted' + $bt
        $tok = '9. **zz ' + $ptok + '** zz'
        if ($mode -eq 'prose') { $tok = 'zz ' + $ptok + ' zz' }
        if ($mode -eq 'headtail') { $tok = '9. **zz** ' + $ptok + ' zz' }
        $out = New-Object System.Collections.ArrayList
        if ($mode -eq 'defdrop') {
            $v = @(DnNames $DCP_KEY $CONV_REL) | Select-Object -First 1
            $h = '- **' + $bt + $v + $bt + '**'; $done = $false
            foreach ($l in [System.IO.File]::ReadAllLines($CONV_REL)) {
                $i = $l.IndexOf($h, [System.StringComparison]::Ordinal)
                if ($i -ge 0 -and -not $done) { $l = $l.Substring(0, $i) + '- **' + $v + '**' + $l.Substring($i + $h.Length); $done = $true }
                [void]$out.Add($l)
            }
        } elseif ($mode -eq 'addname') {
            $w = '- ' + $bt + $DCP_KEY + $bt
            foreach ($l in [System.IO.File]::ReadAllLines($CONV_REL)) {
                if ($l.TrimStart([char[]]@([char]0x20, [char]0x09)).StartsWith($w, [System.StringComparison]::Ordinal)) { $l = $l + ' dc-zz-added' }
                [void]$out.Add($l)
            }
        } elseif ($mode -eq 'outside' -or $mode -eq 'inside' -or $mode -eq 'prose' -or $mode -eq 'headtail') {
            $done = $false
            foreach ($l in [System.IO.File]::ReadAllLines($REL_SKILL)) {
                $hit = (-not $done) -and $l.StartsWith('## ', [System.StringComparison]::Ordinal) -and $l.Contains($DC_SEC)
                if ($hit -and $mode -eq 'outside') { [void]$out.Add($tok); $done = $true }
                [void]$out.Add($l)
                if ($hit -and $mode -ne 'outside') { [void]$out.Add($tok); $done = $true }
            }
        } elseif ($mode -eq 'after') {
            # after the NEXT `## ` heading that follows the section heading (behind the window -- not counted; M84, rf-101)
            $seen = $false; $done = $false
            foreach ($l in [System.IO.File]::ReadAllLines($REL_SKILL)) {
                [void]$out.Add($l)
                if ($l.StartsWith('## ', [System.StringComparison]::Ordinal)) {
                    if ($l.Contains($DC_SEC)) { $seen = $true }
                    elseif ($seen -and -not $done) { [void]$out.Add($tok); $done = $true }
                }
            }
        } elseif ($mode -eq 'anclast') {
            # demote every `## ` heading after the section heading (no heading closes the window -- the anchor verdict must grow by one)
            $seen = $false
            foreach ($l in [System.IO.File]::ReadAllLines($REL_SKILL)) {
                if ($l.StartsWith('## ', [System.StringComparison]::Ordinal)) {
                    if ($l.Contains($DC_SEC)) { $seen = $true } elseif ($seen) { $l = '#' + $l }
                }
                [void]$out.Add($l)
            }
        } elseif ($mode -eq 'ancdup') {
            # append a second `## ` heading carrying the section anchor (the anchor verdict must grow by one)
            foreach ($l in [System.IO.File]::ReadAllLines($REL_SKILL)) { [void]$out.Add($l) }
            [void]$out.Add('## zz ' + $DC_SEC + ' zz')
        } else {
            [void]$out.Add('see ' + $bt + 'dc-zz-gone' + $bt + ' here')
        }
        [System.IO.File]::WriteAllLines($f, $out.ToArray(), (New-Object System.Text.UTF8Encoding($false)))
        return $f
    }
    # (S48-S66, M84) RELEASE PREFLIGHTS ARE A NAME DECLARATION -- `release-preflights:` in docs/conventions.md carries the names
    # and their order. The bold span of each numbered step head inside the release skill's preflight window (the lines after the
    # line starting with the preflight-start anchor and before the line starting with the preflight-end anchor) must name the
    # same SET and in the same ORDER -- no hand-kept constant (rf-97). The window is controlled before, inside and after (rf-101).
    $PFS_KEY = 'release-preflights:'
    $PF_PFX = 'pf-'
    $PF_START = Uni 0xD504,0xB9AC,0xD50C,0xB77C,0xC774,0xD2B8,0x0020,0x0028
    $PF_END = Uni 0xD504,0xB9AC,0xD50C,0xB77C,0xC774,0xD2B8,0x0020,0xD1B5,0xACFC,0x0020,0xD6C4
    function PfSec([string]$path) {
        $out = New-Object System.Collections.Generic.List[string]
        $inside = $false
        foreach ($ln in [System.IO.File]::ReadAllLines($path)) {
            if ($ln.StartsWith($PF_END, [System.StringComparison]::Ordinal)) { $inside = $false }
            if ($inside) { $out.Add($ln) }
            if ($ln.StartsWith($PF_START, [System.StringComparison]::Ordinal)) { $inside = $true }
        }
        return $out
    }
    # Window boundary anchor defects -- start line not exactly one, end line not exactly one, end before start (normal 0; M84 review round 0 blocker 1).
    function PfAnchorBad([string]$skill = '') {
        if ($skill -eq '') { $skill = $REL_SKILL }
        $pfaNa = 0; $pfaNb = 0; $pfaSa = -1; $pfaSb = -1; $pfaI = 0
        foreach ($ln in [System.IO.File]::ReadAllLines($skill)) {
            $pfaI++
            if ($ln.StartsWith($PF_START, [System.StringComparison]::Ordinal)) { $pfaNa++; if ($pfaSa -lt 0) { $pfaSa = $pfaI } }
            if ($ln.StartsWith($PF_END, [System.StringComparison]::Ordinal)) { $pfaNb++; if ($pfaSb -lt 0) { $pfaSb = $pfaI } }
        }
        $c = 0
        if ($pfaNa -ne 1) { $c++ }
        if ($pfaNb -ne 1) { $c++ }
        if ($pfaNa -ge 1 -and $pfaNb -ge 1 -and $pfaSb -lt $pfaSa) { $c++ }
        return [string]$c
    }
    # Backtick `pf-...` tokens in order of appearance (duplicates kept).
    function PfToks($lines) {
        $bt = [string][char]0x60
        $res = New-Object System.Collections.Generic.List[string]
        foreach ($ln in @($lines)) {
            $s = [string]$ln
            while (($i = $s.IndexOf($bt + $PF_PFX, [System.StringComparison]::Ordinal)) -ge 0) {
                $s = $s.Substring($i + 1)
                $j = $s.IndexOf($bt, [System.StringComparison]::Ordinal)
                if ($j -lt 0) { break }
                $res.Add($s.Substring(0, $j))
                $s = $s.Substring($j + 1)
            }
        }
        return $res.ToArray()
    }
    function PfHeadsToks([string]$skill = '') {
        if ($skill -eq '') { $skill = $REL_SKILL }
        return @(PfToks @(DcnHeads @(PfSec $skill)))
    }
    function PfCoverBad([string]$cv = '', [string]$skill = '') {
        if ($cv -eq '') { $cv = $CONV }
        $names = OrdSet @(DnNames $PFS_KEY $cv)
        $toks = OrdSet @(PfHeadsToks $skill)
        $bad = 0
        foreach ($n in $names) { if (-not $toks.Contains($n)) { $bad++ } }
        foreach ($t in $toks) { if (-not $names.Contains($t)) { $bad++ } }
        return [string]$bad
    }
    function PfOrderBad([string]$cv = '', [string]$skill = '') {
        if ($cv -eq '') { $cv = $CONV }
        # compare the order of the names present on BOTH sides only -- a set difference is PfCoverBad's job (keeps the two checks apart)
        $nm = @(DnNames $PFS_KEY $cv); $hd = @(PfHeadsToks $skill)
        $nmSet = OrdSet $nm; $hdSet = OrdSet $hd
        $a = (@($nm | Where-Object { $hdSet.Contains($_) }) -join ' ')
        $b = (@($hd | Where-Object { $nmSet.Contains($_) }) -join ' ')
        if ([string]::Equals($a, $b, [System.StringComparison]::Ordinal)) { return '0' } else { return '1' }
    }
    function PfStray([string]$extra = '') {
        $u = OrdSet @(DnNames $PFS_KEY $CONV)
        $files = @(Get-ChildItem -Path (Join-Path $ROOT 'docs') -Filter 'conventions*.md' -File | ForEach-Object { $_.FullName }) + @($REL_SKILL, (Join-Path $ROOT 'skills/cycle/SKILL.md'), $CMD_CANON)
        if ($extra -ne '') { $files += $extra }
        $lines = New-Object System.Collections.Generic.List[string]
        foreach ($f in $files) { foreach ($l in [System.IO.File]::ReadAllLines($f)) { $lines.Add($l) } }
        $ts = OrdSet @(PfToks $lines)
        $c = 0
        foreach ($t in $ts) { if (-not $u.Contains($t)) { $c++ } }
        return [string]$c
    }
    function PfFixture([string]$mode) {
        $f = Join-Path $sbx ('pf-' + $mode + '.md')
        $bt = [string][char]0x60
        $ptok = $bt + 'pf-zz-planted' + $bt
        $head = '9. **zz ' + $ptok + '** zz'
        $out = New-Object System.Collections.ArrayList
        if ($mode -eq 'defdrop') {
            $v = @(DnNames $PFS_KEY $CONV) | Select-Object -First 1
            $h = '- **' + $bt + $v + $bt + '**'; $done = $false
            foreach ($l in [System.IO.File]::ReadAllLines($CONV)) {
                $i = $l.IndexOf($h, [System.StringComparison]::Ordinal)
                if ($i -ge 0 -and -not $done) { $l = $l.Substring(0, $i) + '- **' + $v + '**' + $l.Substring($i + $h.Length); $done = $true }
                [void]$out.Add($l)
            }
        } elseif ($mode -eq 'addname') {
            $w = '- ' + $bt + $PFS_KEY + $bt
            foreach ($l in [System.IO.File]::ReadAllLines($CONV)) {
                if ($l.TrimStart([char[]]@([char]0x20, [char]0x09)).StartsWith($w, [System.StringComparison]::Ordinal)) { $l = $l + ' pf-zz-added' }
                [void]$out.Add($l)
            }
        } elseif ($mode -eq 'swap') {
            $nm = @(DnNames $PFS_KEY $CONV)
            $x = $bt + $nm[0] + $bt; $y = $bt + $nm[1] + $bt
            foreach ($l in [System.IO.File]::ReadAllLines($REL_SKILL)) {
                if ([regex]::IsMatch($l, '^[0-9]+\. \*\*')) {
                    $i = $l.IndexOf($x, [System.StringComparison]::Ordinal)
                    if ($i -ge 0) { $l = $l.Substring(0, $i) + $y + $l.Substring($i + $x.Length) }
                    else {
                        $i = $l.IndexOf($y, [System.StringComparison]::Ordinal)
                        if ($i -ge 0) { $l = $l.Substring(0, $i) + $x + $l.Substring($i + $y.Length) }
                    }
                }
                [void]$out.Add($l)
            }
        } elseif ($mode -eq 'stray') {
            [void]$out.Add('see ' + $bt + 'pf-zz-gone' + $bt + ' here')
        } elseif ($mode -eq 'endrename') {
            # rename the head of the end line (a window that lost its anchor -- the verdict must grow by one)
            foreach ($l in [System.IO.File]::ReadAllLines($REL_SKILL)) {
                if ($l.StartsWith($PF_END, [System.StringComparison]::Ordinal)) { $l = 'zz ' + $l }
                [void]$out.Add($l)
            }
        } elseif ($mode -eq 'endbefore') {
            # move the end line to just before the start line (end before start -- the verdict must grow by one)
            $all = [System.IO.File]::ReadAllLines($REL_SKILL)
            $e = @($all | Where-Object { $_.StartsWith($PF_END, [System.StringComparison]::Ordinal) }) | Select-Object -First 1
            $moved = $false; $put = $false
            foreach ($l in $all) {
                if ((-not $moved) -and $l.StartsWith($PF_END, [System.StringComparison]::Ordinal)) { $moved = $true; continue }
                if ((-not $put) -and $l.StartsWith($PF_START, [System.StringComparison]::Ordinal)) { [void]$out.Add([string]$e); $put = $true }
                [void]$out.Add($l)
            }
        } else {
            $line = $head
            if ($mode -eq 'prose') { $line = 'zz ' + $ptok + ' zz' }
            if ($mode -eq 'headtail') { $line = '9. **zz** ' + $ptok + ' zz' }
            $done = $false
            foreach ($l in [System.IO.File]::ReadAllLines($REL_SKILL)) {
                $isStart = $l.StartsWith($PF_START, [System.StringComparison]::Ordinal)
                $isEnd = $l.StartsWith($PF_END, [System.StringComparison]::Ordinal)
                if ((-not $done) -and $mode -eq 'before' -and $isStart) { [void]$out.Add($line); $done = $true }
                [void]$out.Add($l)
                if ((-not $done) -and $mode -eq 'after' -and $isEnd) { [void]$out.Add($line); $done = $true }
                if ((-not $done) -and ($mode -eq 'inside' -or $mode -eq 'prose' -or $mode -eq 'headtail') -and $isStart) { [void]$out.Add($line); $done = $true }
            }
        }
        [System.IO.File]::WriteAllLines($f, $out.ToArray(), (New-Object System.Text.UTF8Encoding($false)))
        return $f
    }
    $DC_ALIAS = $DC_KEY.TrimEnd(':')
    if (PartOn 'S') {
    # (S10) extraction positive-control -- empty values or a vanished skill section would make S11-S13/S15 pass on "0".
    Chk "S10: declaration values and skill section extract (positive-control)" $(if (@(DcVals).Count -ge 1 -and @(DcSec $REL_SKILL).Count -gt 0) { 'ok' } else { 'no' }) 'ok'
    Chk "S11: main check -- value form (one trailing /*, @ names another declared value)" (DcFormBad) '0'
    Chk "S12: main check -- no value is a rule source, a cycle artifact or outside docs" (DcDenyBad) '0'
    Chk "S13: main check -- every value's path exists" (DcMissing) '0'
    Chk "S14: wiring -- the release skill points at the declaration key" (HasToken $REL_SKILL $DC_KEY) 'yes'
    Chk "S15: main check -- the skill's document-commit section does not re-enumerate the paths" ([string](DcDupIn $REL_SKILL)) '0'
    # (S16) fixture control -- asks the verdict's RESPONSE (control-reads-delta): planting one path must move it by exactly 1.
    Chk "S16: control -- a path planted in the section is caught" ([string]((DcDupIn (DcDupFixture)) - (DcDupIn $REL_SKILL))) '1'
    Chk "S17: main check -- the retro non-firing item carries the docs action (anchor on 1 line)" (DcItemHas $REL_SKILL) 'yes 1'
    Chk "S18: control -- a docs token dropped from the item is caught" ([string]((DcItemYes $REL_SKILL) - (DcItemYes (DcItemFixture)))) '1'
    # (S21) extraction positive-control -- with no deny prefix S12 only checks "outside docs/" and a declaration allowing verdict reports goes green.
    Chk "S21: deny prefixes extract (positive-control, >=1)" $(if (@(DcDeny).Count -ge 1) { 'ok' } else { 'no' }) 'ok'
    Chk "S19: main check -- the three restatement sites (conventions body, catalog, CLAUDE.md) carry the key" ((HasToken $CONV $DC_ALIAS) + (HasToken $CMD_CANON $DC_ALIAS) + (HasToken $CLAUDE_MD $DC_ALIAS)) 'yesyesyes'
    # (S25) extraction positive-control -- with no token S26 would only count missing paths and S27 would pass on "0".
    Chk "S25: docs-commit-parts tokens extract (positive-control, >=1)" $(if (@(DpToks).Count -ge 1) { 'ok' } else { 'no' }) 'ok'
    Chk "S26: main check -- every allowed path has exactly one parts token and every token names an allowed path" (DpBad) '0'
    Chk "S27: main check -- every parts label is a label the part selection knows" (DpLabelBad) '0'
    Chk "S28: wiring -- the release skill points at the docs-commit-parts key" (HasToken $REL_SKILL $DP_KEY) 'yes'
    # (S29/S30) fixture controls -- ask the verdicts' RESPONSE (control-reads-delta).
    Chk "S29: control -- dropping one parts token is caught" ([string]([int](DpBad (DpFixture 'drop')) - [int](DpBad))) '1'
    Chk "S30: control -- an unknown label is caught" ([string]([int](DpLabelBad (DpFixture 'label')) - [int](DpLabelBad))) '1'
    Chk "S33: no forbidden separator in either declaration tail" ([string]([int](BadSeps $CONV_REL $DCP_KEY) + [int](BadSeps $CONV_REL $DCE_KEY))) '0'
    # (S34) extraction positive-control -- with no names or no `dc-` token in the skill section step heads S35-S40 would pass on "0".
    Chk "S34: names of both declarations and dc- tokens of the skill section step heads extract (positive-control)" $(if (@(DnNames $DCP_KEY $CONV_REL).Count -ge 1 -and @(DnNames $DCE_KEY $CONV_REL).Count -ge 1 -and @(DcnToks @(DcnHeads @(DcSec $REL_SKILL))).Count -ge 1) { 'ok' } else { 'no' }) 'ok'
    Chk "S39: main check -- dc- names pointed at by the step heads of the skill's document-commit section equal the precondition names" (DcnCoverBad) '0'
    Chk "S40: main check -- every dc- token in the conventions set, the release skill and the catalog is a declared name" (DcnStray) '0'
    # (S41-S45) transform controls (rf-88) -- ask the verdict's RESPONSE as a delta (control-reads-delta): definition range, helper
    # wiring (fragment argument), name extraction, skill section window, backtick token extraction.
    Chk "S41: transform control -- dropping one definition in a fragment copy moves the definition check by one" ([string]([int](DnDefBad $DCP_KEY (DcnFixture 'defdrop')) - [int](DnDefBad $DCP_KEY $CONV_REL))) '1'
    Chk "S42: transform control -- one more precondition name in a fragment copy moves the coverage check by one" ([string]([int](DcnCoverBad (DcnFixture 'addname')) - [int](DcnCoverBad))) '1'
    Chk "S43: transform control -- a step-head dc- token planted before the skill section is not counted" ([string]([int](DcnCoverBad $CONV_REL (DcnFixture 'outside')) - [int](DcnCoverBad))) '0'
    Chk "S44: transform control -- a step-head dc- token planted inside the skill section is counted" ([string]([int](DcnCoverBad $CONV_REL (DcnFixture 'inside')) - [int](DcnCoverBad))) '1'
    Chk "S45: transform control -- one undeclared dc- token is counted" ([string]([int](DcnStray (DcnFixture 'stray')) - [int](DcnStray))) '1'
    # (S46, S47) controls of the step-head window (M83 review round 0 blocking 1) -- inside the section, a prose line and a mention after
    # the bold span do not count as coverage.
    Chk "S46: transform control -- a dc- token on a prose line inside the skill section is not counted" ([string]([int](DcnCoverBad $CONV_REL (DcnFixture 'prose')) - [int](DcnCoverBad))) '0'
    Chk "S47: transform control -- a dc- token after the bold span of a step head is not counted" ([string]([int](DcnCoverBad $CONV_REL (DcnFixture 'headtail')) - [int](DcnCoverBad))) '0'
    # (S50) extraction positive-control -- with no names or no `pf-` token in the window's step heads S51-S57 would pass on "0".
    Chk "S50: preflight names and pf- tokens of the window step heads extract (positive-control)" $(if (@(DnNames $PFS_KEY $CONV).Count -ge 1 -and @(PfHeadsToks).Count -ge 1) { 'ok' } else { 'no' }) 'ok'
    Chk "S55: main check -- pf- names in the step heads of the skill's preflight window equal the declared names" (PfCoverBad) '0'
    Chk "S56: main check -- the order of names in those step heads equals the declaration order" (PfOrderBad) '0'
    Chk "S57: main check -- every pf- token in the conventions set, the release and cycle skills and the catalog is a declared name" (PfStray) '0'
    # (S58-S66) transform controls (rf-88) -- ask the verdict's RESPONSE as a delta (control-reads-delta): definition range, helper wiring,
    # name extraction, the window before / inside / after (rf-101), the step-head window (prose, after the bold span), order, token extraction.
    Chk "S58: transform control -- dropping one definition in a conventions copy moves the definition check by one" ([string]([int](DnDefBad $PFS_KEY (PfFixture 'defdrop')) - [int](DnDefBad $PFS_KEY $CONV))) '1'
    Chk "S59: transform control -- one more name in the declaration moves the coverage check by one" ([string]([int](PfCoverBad (PfFixture 'addname')) - [int](PfCoverBad))) '1'
    Chk "S60: window control -- a step head planted before the preflight window is not counted" ([string]([int](PfCoverBad $CONV (PfFixture 'before')) - [int](PfCoverBad))) '0'
    Chk "S61: window control -- a step head planted inside the preflight window is counted" ([string]([int](PfCoverBad $CONV (PfFixture 'inside')) - [int](PfCoverBad))) '1'
    Chk "S62: window control -- a step head planted after the preflight window is not counted" ([string]([int](PfCoverBad $CONV (PfFixture 'after')) - [int](PfCoverBad))) '0'
    Chk "S63: window control -- a pf- token on a prose line inside the window is not counted" ([string]([int](PfCoverBad $CONV (PfFixture 'prose')) - [int](PfCoverBad))) '0'
    Chk "S64: window control -- a pf- token after the bold span of a step head is not counted" ([string]([int](PfCoverBad $CONV (PfFixture 'headtail')) - [int](PfCoverBad))) '0'
    Chk "S65: transform control -- swapping the first two names in the step heads turns the order check red" ([string]([int](PfOrderBad $CONV (PfFixture 'swap')) - [int](PfOrderBad))) '1'
    Chk "S66: transform control -- one undeclared pf- token is counted" ([string]([int](PfStray (PfFixture 'stray')) - [int](PfStray))) '1'
    # (S67) the dc_sec window end (M83 review round 1 boundary record, rf-101) -- a step head planted after the next `## ` heading is not counted.
    Chk "S67: window control -- a dc- step head planted after the heading that follows the document-commit section is not counted" ([string]([int](DcnCoverBad $CONV_REL (DcnFixture 'after')) - [int](DcnCoverBad))) '0'
    # (S68-S70) window boundary anchors exist (M84 review round 0 blocker 1) -- with the end anchor lost the window ran to EOF and S62's fixture
    # planted nothing, so its delta was 0 and it stayed green. Rewording the skill line and editing the runner anchor constant both turn red here.
    Chk "S68: main check -- the preflight window start and end anchor lines are each exactly one and the end follows the start" (PfAnchorBad) '0'
    Chk "S69: transform control -- a copy with the end line reworded grows the anchor verdict by one" ([string]([int](PfAnchorBad (PfFixture 'endrename')) - [int](PfAnchorBad))) '1'
    Chk "S70: transform control -- a copy with the end line moved before the start line grows the anchor verdict by one" ([string]([int](PfAnchorBad (PfFixture 'endbefore')) - [int](PfAnchorBad))) '1'
    # (S71-S73) document-commit window boundary (M84 review round 1, checklist item 7) -- with no `## ` heading after the section S67's fixture
    # planted nothing, and a second heading carrying the anchor would merge two sections into one window.
    Chk "S71: main check -- exactly one document-commit section heading and a following ## heading closes the window" (DcAnchorBad) '0'
    Chk "S72: transform control -- a copy with every heading after the section demoted grows the anchor verdict by one" ([string]([int](DcAnchorBad (DcnFixture 'anclast')) - [int](DcAnchorBad))) '1'
    Chk "S73: transform control -- a copy with a second anchored heading grows the anchor verdict by one" ([string]([int](DcAnchorBad (DcnFixture 'ancdup')) - [int](DcAnchorBad))) '1'
    # (S79-S81) do the consumer sites name the review-report release definition `review-released` (M114, rf-141)? The sites come
    # from the convention's `review-released-sites:` (no hand list); each must exist and carry the backticked name. The verdict's
    # behaviour (the git reads' result) is not asked.
    $RR_DECL = 'review-released-decl:'; $RR_SITES = 'review-released-sites:'
    function RrName { return [string](@(DnNames $RR_DECL $CONV) | Select-Object -First 1) }
    function RrSiteBad([string]$base = '') {
        if ($base -eq '') { $base = $ROOT }
        $tok = [string][char]0x60 + (RrName) + [string][char]0x60
        $n = 0
        foreach ($f in @(DnNames $RR_SITES $CONV)) {
            $p = Join-Path $base $f
            if (-not (Test-Path -LiteralPath $p -PathType Leaf)) { $n++; continue }
            if (-not ([System.IO.File]::ReadAllText($p)).Contains($tok)) { $n++ }
        }
        return [string]$n
    }
    function RrFixture {
        $x = Join-Path $sbx 'rr-fx'
        if (Test-Path -LiteralPath $x) { Remove-Item -LiteralPath $x -Recurse -Force }
        $bt = [string][char]0x60
        $first = $true
        foreach ($f in @(DnNames $RR_SITES $CONV)) {
            $dst = Join-Path $x $f
            [void](New-Item -ItemType Directory -Force -Path (Split-Path -Parent $dst))
            $src = Join-Path $ROOT $f
            if ($first) {
                $t = [System.IO.File]::ReadAllText($src).Replace($bt + (RrName) + $bt, $bt + 'zz-renamed' + $bt)
                [System.IO.File]::WriteAllText($dst, $t, (New-Object System.Text.UTF8Encoding($false)))
                $first = $false
            } else { Copy-Item -LiteralPath $src -Destination $dst }
        }
        return $x
    }
    Chk "S79: positive-control -- the sites declaration yields at least one site and the definition name is read" $(if (@(DnNames $RR_SITES $CONV).Count -gt 0 -and (RrName) -ne '') { 'ok' } else { 'no' }) 'ok'
    Chk "S80: main check -- every declared consumer site exists and carries the backticked definition name" (RrSiteBad) '0'
    Chk "S81: transform control -- a copied site tree with the first site's name renamed grows the verdict by one" ([string]([int](RrSiteBad (RrFixture)) - [int](RrSiteBad))) '1'
    }

    # === Part T -- runner source EOL contract (M59 review blocker 1 -> M60) ====
    # `.gitattributes` pins `*.sh` to `eol=lf` and even writes the reason in a comment
    # ("CRLF breaks sh execution"), yet ZERO machines checked it. In M59 `run.sh` turned CRLF and
    # **only dash died** (`set: Illegal option -`, 0 seconds) while bash, Windows PowerShell 5.1
    # and pwsh 7 all went green -- neither "both copies agree" nor "four environments, same count"
    # covers a copy that dies in ONE shell. The pattern's single declaration site is
    # `.gitattributes`; the runner only READS it (the conventions' `source-eol:` line points there).
    $GITATTR = Join-Path $ROOT '.gitattributes'
    function EolGlobs([string]$path = '') {
        # The path is a parameter so that T7 can FEED A DIFFERENT FILE and prove the extraction
        # reads the file rather than a constant; otherwise "not hardcoded" stays a claim.
        $src = $GITATTR
        if ($path -ne '') { $src = $path }
        if (-not (Test-Path $src)) { return @() }
        $out = New-Object System.Collections.ArrayList
        foreach ($l in [System.IO.File]::ReadAllLines($src)) {
            $s = $l.TrimEnd("`r")
            if ($s -match '^\s*#') { continue }
            if ($s -notmatch 'eol=lf') { continue }
            $tok = @($s -split '\s+' | Where-Object { $_ -ne '' })
            if ($tok.Count -gt 0) { [void]$out.Add($tok[0]) }
        }
        return $out.ToArray()
    }
    function EolFiles {
        $acc = New-Object System.Collections.ArrayList
        foreach ($g in EolGlobs) {
            $r = & git -C $ROOT ls-files $g 2>$null
            foreach ($f in @($r)) { if ($f -ne '' -and -not $acc.Contains($f)) { [void]$acc.Add($f) } }
        }
        return $acc.ToArray()
    }
    function CrlfIn([string]$path) {
        # .NET reads raw bytes, so the text-mode CR stripping that makes an awk-based judgment
        # vacuous under Git Bash (measured in M60, see the sh copy) does not apply here. The two
        # copies still ask the same question: does the file carry any CR byte.
        if (-not (Test-Path $path)) { return 'no' }
        $b = [System.IO.File]::ReadAllBytes($path)
        foreach ($x in $b) { if ($x -eq 13) { return 'yes' } }
        return 'no'
    }
    function EolBad([string]$extra) {
        $n = 0
        foreach ($f in EolFiles) { if ((CrlfIn (Join-Path $ROOT $f)) -eq 'yes') { $n++ } }
        if ($extra -ne '' -and (CrlfIn $extra) -eq 'yes') { $n++ }
        return $n
    }
    function EolFixture([string]$kind) {
        $f = Join-Path $sbx ("eol-" + $kind + ".sh")
        if ($kind -eq 'crlf') { $bytes = [byte[]](97,13,10,98,13,10) } else { $bytes = [byte[]](97,10,98,10) }
        [System.IO.File]::WriteAllBytes($f, $bytes)
        return $f
    }
    if (PartOn 'T') {
    # (T2) extraction positive-control -- zero patterns makes "0 detected" vacuous.
    Chk "T2: eol=lf pattern extraction positive-control (>0)" $(if (@(EolGlobs).Count -gt 0) { 'ok' } else { 'no' }) 'ok'
    # (T3) target positive-control -- patterns but zero tracked files is the same vacuum.
    Chk "T3: target tracked-file positive-control (>0)" $(if (@(EolFiles).Count -gt 0) { 'ok' } else { 'no' }) 'ok'
    # (T4) MAIN CHECK -- does the real tree keep the declared contract.
    Chk "T4: main check -- target files carrying CRLF: 0" ([string](EolBad '')) '0'
    # (T5) fixture control -- the REAL verdict runs on the copy (M46 precedent).
    Chk "T5: control -- a CRLF copy is caught" (CrlfIn (EolFixture 'crlf')) 'yes'
    # (T6) negative control -- an LF-only copy must not redden (false-positive direction).
    Chk "T6: negative control -- an LF copy passes" (CrlfIn (EolFixture 'lf')) 'no'
    }
    function EolGaFixture {
        $f = Join-Path $sbx 'gitattr-probe'
        [System.IO.File]::WriteAllLines($f, @('# probe','*.zzz text eol=lf'), (New-Object System.Text.UTF8Encoding($false)))
        return $f
    }
    # (T7) wiring -- prove the pattern comes FROM THE FILE, not from a constant, by feeding a
    # different one. A refutation pass (M60 review) opened this: the earlier form was
    # `HasToken $GITATTR 'eol=lf'`, which stayed green even for a COMMENTED-OUT declaration and
    # was strictly weaker than T2 -- it could never redden on its own. That is a claim, not a check.
    if (PartOn 'T') {
    Chk "T7: wiring -- a different .gitattributes changes the extraction" (@(EolGlobs (EolGaFixture)) -join ',') '*.zzz'
    }

    # === Part U -- measurement-order rule + exposing the silent skip (M60) ====
    # The harness READS the impl report (Part P), yet `crit_targets` silently skips milestones
    # that have no report. So a run taken BEFORE the report is written is "green while never
    # looking at this cycle at all" -- M59 ran in exactly that order and two blockers survived
    # to review. **The filter stays** (dropping it would keep the tree red through all of impl
    # and the harness would stop being a progress signal). What gets fixed is the SILENCE.
    $MO_KEY = 'measure-order:'
    $IMPL_SKILL = Join-Path $ROOT 'skills/impl/SKILL.md'
    $IMPL_TPL   = Join-Path $ROOT 'skills/impl/template.md'
    function MoName { $t = @((DeclTail $CONV $MO_KEY) -split '\s+' | Where-Object { $_ -ne '' }); if ($t.Count -gt 0) { return $t[0] } else { return '' } }
    function SkippedMs([string]$extra) {
        $out = New-Object System.Collections.ArrayList
        foreach ($f in Get-ChildItem -Path (Join-Path $PLAN_DIR 'milestones') -Filter 'M*.md') {
            $n = $f.BaseName.Substring(1)
            if (-not ($n -match '^\d+$')) { continue }
            if ([int]$n -lt [int]$CRITN) { continue }
            if (-not (Test-Path (Join-Path $ROOT ("docs/reports/M" + $n + "-impl.md")))) { [void]$out.Add($n) }
        }
        if ($extra -ne '') { [void]$out.Add($extra) }
        return $out.ToArray()
    }
    function SkippedN([string]$extra) { return @(SkippedMs $extra).Count }
    if (PartOn 'U') {
    # (U2) extraction positive-control -- an empty tail would bind the empty token everywhere.
    Chk "U2: alias extraction positive-control" $(if ((MoName) -ne '') { 'ok' } else { 'no' }) 'ok'
    # (U3-U5) MAIN CHECKS -- the alias must actually be present in all three restatement sites.
    Chk "U3: main check -- impl skill carries the alias" (HasToken $IMPL_SKILL (MoName)) 'yes'
    Chk "U4: main check -- impl template carries the alias" (HasToken $IMPL_TPL (MoName)) 'yes'
    Chk "U5: main check -- release skill carries the alias" (HasToken $REL_SKILL (MoName)) 'yes'
    # (U6) EXPOSING THE SILENT SKIP. A non-zero count is the machine signal for "this run did not
    # look at that cycle" -- exactly the state a pre-report measurement is in.
    Chk "U6: milestones skipped by the criteria cross-check: 0" ([string](SkippedN '')) '0'
    # (U7) fixture control -- the exposure is not vacuous: adding a report-less number raises it.
    Chk "U7: control -- a new skip raises the count by one" ([string]((SkippedN '9999') - (SkippedN ''))) '1'
    }

    # === Part V -- the machine READS the reversal table (M61) ===============
    # The checklist's REVERSAL MEASUREMENT demands "neuter each case one by one and confirm THAT
    # case reddens" -- and nobody ever asked whether that held. M60's `T7` is the instance: the
    # doc said it checked wiring, the implementation only looked for a token, so it was strictly
    # weaker than `T2` and NEVER reddened alone across eight rows (always with `T2`/`T3`). Had the
    # table been readable, the machine would have named it. Here the table becomes a DECLARED
    # format and this part reads it; the format's single source is the convention.
    if (PartOn 'V') {
    $RVB_KEY = 'reversal-block:'
    $RVC_KEY = 'reversal-columns:'
    $RVS_KEY = 'reversal-sep:'
    $RVN_KEY = 'reversal-since:'
    $RVA_KEY = 'mutation-axes:'
    # Pin the fallback in BOTH copies (same mechanism as `criteria-since:`): an empty marker would
    # match EVERY line and open the window wholesale, an empty separator would loop forever. A
    # token that appears nowhere makes the row count 0, and `V6` reddens to say so.
    # BOTH COPIES MUST FALL BACK THE SAME WAY (M61 review, recommendation 2): `DeclTail` returns
    # $null when the declaration is gone, and calling .Trim() on it ABORTS the run -- so the same
    # tree read "cases named by name" in sh and "incomplete run" here. Coerce to string first.
    $RVBLK = @(("" + (DeclTail $CONV $RVB_KEY)).Trim() -split '\s+' | Where-Object { $_ -ne '' })
    $RVBLK = if ($RVBLK.Count -gt 0) { $RVBLK[0] } else { 'zzz-reversal-block-unset' }
    $RVSEP = @(("" + (DeclTail $CONV $RVS_KEY)).Trim() -split '\s+' | Where-Object { $_ -ne '' })
    $RVSEP = if ($RVSEP.Count -gt 0) { $RVSEP[0] } else { 'zzz-reversal-sep-unset' }
    $RVCOL = @(("" + (DeclTail $CONV $RVC_KEY)).Trim() -split '\s+' | Where-Object { $_ -ne '' })
    # The axis value set comes from the `mutation-axes:` declaration -- the runner does NOT know
    # the axis names. Strip the backticks and that IS the set; empty means every cell counts as
    # outside the set and the axis check reddens.
    $RVAX = @((("" + (DeclTail $CONV $RVA_KEY)) -replace '`', '').Trim() -split '\s+' | Where-Object { $_ -ne '' })
    $RVN = 999999
    $rvs0 = @(("" + (DeclTail $CONV $RVN_KEY)).Trim() -split '\s+' | Where-Object { $_ -ne '' })
    if ($rvs0.Count -gt 0 -and $rvs0[0] -match '^M([0-9]+)$') { $RVN = [int]$Matches[1] }
    }
    function RvCol([string]$tok) {
        for ($i = 0; $i -lt $RVCOL.Count; $i++) { if ($RVCOL[$i] -ceq $tok) { return ($i + 1) } }
        return 0
    }
    function RvTargets([int]$since) {
        $out = New-Object System.Collections.ArrayList
        foreach ($m in Get-ChildItem -Path (Join-Path $PLAN_DIR 'milestones') -Filter 'M*.md' -File) {
            if ($m.BaseName -notmatch '^M([0-9]+)$') { continue }
            $n = [int]$Matches[1]
            if ($n -lt $since) { continue }
            if (-not (Test-Path (Join-Path $ROOT ("docs/reports/M$n-impl.md")))) { continue }
            [void]$out.Add($n)
        }
        return $out.ToArray()
    }
    function RvRep([int]$n, [string]$copy) {
        if ($copy -ne '' -and $n -eq $RVN) { return $copy }
        return (Join-Path $ROOT ("docs/reports/M$n-impl.md"))
    }
    function RvColCells([string]$path, [string]$col, [string]$marker) {
        # -> the normalized cell of that COLUMN for each data row inside the marker window.
        # The header is skipped STRUCTURALLY: only rows after the `---` separator are data.
        # THE WINDOW OPENS ON WHOLE-LINE EQUALITY -- a mention is not a marker (opened by
        # measurement during this cycle's impl). Widen it to a substring and the window opens
        # the moment the report's PROSE names the marker, and some other table (the criteria
        # cross-check) gets read as reversal rows. That state actually happened here, and `V6`
        # stayed GREEN while only `V8` reddened -- i.e. the extraction positive-control was
        # VACUOUS. `tests/site-includes` carries the same precedent (a real section marker needs
        # the `--8<-- ` prefix). Columns are chosen BY NAME and their position comes from the
        # declaration, so the header may be written in Korean with no literal in this runner.
        if (-not (Test-Path $path)) { return @() }
        $mk = $marker; if ($mk -eq '') { $mk = $RVBLK }
        $s = '<!-- ' + $mk + ':start -->'
        $e = '<!-- ' + $mk + ':end -->'
        $ci = RvCol $col
        $out = New-Object System.Collections.ArrayList
        $w = $false; $sep = $false
        foreach ($t in [System.IO.File]::ReadAllLines($path)) {
            if (-not $w) {
                if ($t -ceq $s) { $w = $true; $sep = $false }
                continue
            }
            if ($t -ceq $e) { $w = $false; continue }
            if (-not $t.StartsWith('|', [System.StringComparison]::Ordinal)) { continue }
            if (-not $sep) { if ($t.IndexOf('---', [System.StringComparison]::Ordinal) -ge 0) { $sep = $true }; continue }
            $f = $t -split '\|'
            if ($ci -lt 1 -or $f.Count -lt ($ci + 2)) { continue }
            $a = ($f[$ci] -replace '[ \r\*]', '')
            if ($a -eq '') { continue }
            [void]$out.Add($a)
        }
        return $out.ToArray()
    }
    function RvRows([string]$path, [string]$marker) {
        return @(RvColCells $path 'reddened' $marker)
    }
    function RvMain([string]$path, [string]$marker) {
        # -> the case names on the in-block declaration line.
        if (-not (Test-Path $path)) { return @() }
        $mk = $marker; if ($mk -eq '') { $mk = $RVBLK }
        $s = '<!-- ' + $mk + ':start -->'
        $e = '<!-- ' + $mk + ':end -->'
        $k = '<!-- ' + $mk + '-main:'
        $w = $false
        foreach ($t in [System.IO.File]::ReadAllLines($path)) {
            if (-not $w) {
                if ($t -ceq $s) { $w = $true }
                continue
            }
            if ($t -ceq $e) { $w = $false; continue }
            $p = $t.IndexOf($k, [System.StringComparison]::Ordinal)
            if ($p -lt 0) { continue }
            $r = $t.Substring($p + $k.Length)
            $q = $r.IndexOf('-->', [System.StringComparison]::Ordinal)
            if ($q -ge 0) { $r = $r.Substring(0, $q) }
            return @($r -split '\s+' | Where-Object { $_ -ne '' })
        }
        return @()
    }
    function RvSplit([string]$cell, [string]$sep) {
        # -> the cell split on the DECLARED separator, empty parts kept (the caller decides).
        $parts = New-Object System.Collections.ArrayList
        $s = $cell
        while ($true) {
            $p = $s.IndexOf($sep, [System.StringComparison]::Ordinal)
            if ($p -lt 0) { [void]$parts.Add($s); break }
            [void]$parts.Add($s.Substring(0, $p))
            $s = $s.Substring($p + $sep.Length)
        }
        return $parts.ToArray()
    }
    function RvSolo($cells, [string]$c) {
        # -> 'yes' when some cell holds THAT case and nothing else. Rows that reddened several
        # cases do not count here -- that is exactly where `T7` sat for eight rows.
        foreach ($cell in $cells) {
            $n = 0; $hit = $false
            foreach ($u in (RvSplit $cell $RVSEP)) {
                if ($u -ne '') { $n++; if ($u -ceq $c) { $hit = $true } }
            }
            if ($n -eq 1 -and $hit) { return 'yes' }
        }
        return 'no'
    }
    function RvLonely([string]$copy, [string]$marker) {
        $n = 0
        foreach ($t in RvTargets $RVN) {
            $rep = RvRep $t $copy
            $main = @(RvMain $rep $marker)
            if ($main.Count -eq 0) { continue }
            $rows = @(RvRows $rep $marker)
            foreach ($c in $main) { if ((RvSolo $rows $c) -ne 'yes') { $n++ } }
        }
        return $n
    }
    function RvRowsN([string]$copy, [string]$marker) {
        $n = 0
        foreach ($t in RvTargets $RVN) { $n += @(RvRows (RvRep $t $copy) $marker).Count }
        return $n
    }
    function RvMainN() {
        $n = 0
        foreach ($t in RvTargets $RVN) { $n += @(RvMain (Join-Path $ROOT ("docs/reports/M$t-impl.md")) '').Count }
        return $n
    }
    function RvUnread([string]$path) {
        # -> 1 when the solo verdict CANNOT read that report (no rows, or an empty main list).
        # THE COUNTED SILENCE AND THE SKIPPED SILENCE MUST BE THE SAME SET (M61 review, round 1
        # blocker). The earlier shape had `RvLonely` skip on an EMPTY MAIN LIST while this counted
        # only reports with ZERO ROWS -- so "a report that has the table but lost the `-main` line"
        # sat in the difference and nobody looked at it.
        if (@(RvRows $path '').Count -le 0) { return 1 }
        if (@(RvMain $path '').Count -le 0) { return 1 }
        return 0
    }
    function RvNoBlock([int]$since, [string]$extra) {
        # `RvLonely` SKIPS such a report (else a cycle in progress reddens all the way through and
        # the harness stops being a progress signal), so the silence is counted here -- the same
        # shape as `U6` on the `criteria-since:` side.
        $n = 0
        foreach ($t in RvTargets $since) {
            $n += RvUnread (Join-Path $ROOT ("docs/reports/M$t-impl.md"))
        }
        if ($extra -ne '') { $n += RvUnread $extra }
        return $n
    }
    function RvMainBad([string]$path, [string]$marker) {
        # -> 1 when the list DECLARATION is not THE PRESCRIBED SINGLE-LINE SHAPE.
        # ASSERT THE WHOLE LINE'S SHAPE INSTEAD OF PILING UP NEGATIVE CHECKS (M61 review, round 4
        # blocker). This one seat opened FIVE times across five rounds, each time as a VARIANT of
        # the same line: (1) no block at all (2) the difference of two silences (3) a duplicated
        # line (4) a folded line (5) A NAME LEFT PAST THE CLOSER. Every prescription so far added
        # ONE MORE forbidden state, so the next variant survived. The last one pins it down: move
        # the final name past the `-->` and the line still "closes on itself", so the closure test
        # passed -- while `RvMain` stops at `-->` and that name silently left the solo verdict,
        # leaving `V8` FALSELY GREEN (measured on the live tree: 345/0, every axis green).
        # ASKING FOR THE SHAPE PUTS FOUR VARIANTS UNDER ONE VERDICT, and whatever leaves the shape
        # next is caught the moment it does.
        #
        # PRESCRIPTION (the convention is the single source): exactly ONE list line inside the
        # window, and, with surrounding blanks removed, it STARTS WITH THE KEY, ENDS WITH `-->`,
        # and holds nothing between them but ASCII alphanumeric/hyphen names separated by blanks
        # (an empty list is shape-valid; that it is empty is counted separately by `RvUnread`).
        # THE NAME RULE IS A CONSTANT REGEX -- the marker name is only ever compared as a fixed
        # string, so the two copies cannot split on regex dialect (POSIX ERE vs .NET).
        # ZERO lines is already counted by `RvUnread`, so it is not counted here.
        # This verdict IS the enforcement of what the `nosolo` fixture assumes (round 3,
        # recommendation 3): that fixture only acts when the `-main` line carries `-->` on the same
        # line; without it the fixture no-ops and the CONTROL reddens although what broke is not
        # what the control watches. The convention declares the premise, this bites it.
        if (-not (Test-Path $path)) { return 0 }
        $mk = $marker; if ($mk -eq '') { $mk = $RVBLK }
        $s = '<!-- ' + $mk + ':start -->'
        $e = '<!-- ' + $mk + ':end -->'
        $k = '<!-- ' + $mk + '-main:'
        $w = $false; $n = 0; $bad = 0
        foreach ($t in [System.IO.File]::ReadAllLines($path)) {
            if (-not $w) { if ($t -ceq $s) { $w = $true }; continue }
            if ($t -ceq $e) { $w = $false; continue }
            if ($t.IndexOf($k, [System.StringComparison]::Ordinal) -lt 0) { continue }
            $n++
            $u = $t.Trim([char]0x20, [char]0x09)
            if (-not $u.StartsWith($k, [System.StringComparison]::Ordinal)) { $bad++; continue }
            if ($u.Length -lt ($k.Length + 3) -or -not $u.EndsWith('-->', [System.StringComparison]::Ordinal)) { $bad++; continue }
            $mid = $u.Substring($k.Length, $u.Length - $k.Length - 3)
            if ($mid -notmatch '^([ \t]+[A-Za-z0-9-]+)*[ \t]*$') { $bad++ }
        }
        if ($n -ge 2 -or $bad -gt 0) { return 1 }
        return 0
    }
    function RvMainBadN([int]$since, [string]$extra) {
        $n = 0
        foreach ($t in RvTargets $since) {
            $n += RvMainBad (Join-Path $ROOT ("docs/reports/M$t-impl.md")) ''
        }
        if ($extra -ne '') { $n += RvMainBad $extra '' }
        return $n
    }
    function RvAxisBad([string]$copy) {
        # -> axis cells outside the declared set, EMPTY ones included. Declare a column and never
        # check its values and you have a DEAD DECLARATION -- this cycle took exactly that finding
        # on `reversal-sep:` (M61 review, recommendation 5).
        $n = 0
        foreach ($t in RvTargets $RVN) {
            $rep = RvRep $t $copy
            $rows = @(RvColCells $rep 'row' '').Count
            $ax = @(RvColCells $rep 'axis' '')
            foreach ($v in $ax) { if ($RVAX -cnotcontains $v) { $n++ } }
            $n += ($rows - $ax.Count)
        }
        return $n
    }
    function RvCellBad([string]$copy, [string]$sep) {
        # -> empty / duplicate names inside the reddened cells. THIS is where the separator
        # declaration is actually USED (M61 review, recommendation 5): the solo verdict alone came
        # out the same whatever the separator was, so the declaration was DEAD. Hand it another
        # separator and `A<sep>A` no longer splits, so the duplicate is missed -- `V23` checks that.
        $sp = $sep; if ($sp -eq '') { $sp = $RVSEP }
        $n = 0
        foreach ($t in RvTargets $RVN) {
            $rep = RvRep $t $copy
            foreach ($cell in @(RvColCells $rep 'reddened' '')) {
                $hassep = $cell.IndexOf($sp, [System.StringComparison]::Ordinal) -ge 0
                $seen = New-Object System.Collections.Generic.HashSet[string]
                foreach ($u in (RvSplit $cell $sp)) {
                    if ($u -eq '') { if ($hassep) { $n++ } }
                    elseif (-not $seen.Add($u)) { $n++ }
                }
            }
        }
        return $n
    }
    function RvTplMarkers() {
        # The `-main` LINE IS COUNTED TOO (M61 review, round 1): counting only the marker pair
        # leaves the template green after losing that line, and then the next report comes out
        # with no list at all -- straight into the state `RvUnread` bites.
        # THE COUNT IS NOW WINDOW-SCOPED AND THE SHAPE IS ASKED (M61 review, round 4 record --
        # impl follow-ups 7 and 9 were the same blind spot in this one function): the line used to
        # stay green (1) after moving OUTSIDE the block and (2) while FOLDED, even though the report
        # side reads only inside the window and now asserts the shape. The template being the looser
        # of the two means the next cycle copies the bad form and `V25` catches it ONE LAYER LATE.
        # The shape verdict is `RvMainBad` itself -- two predicates for one rule is where the next
        # variant would live.
        $p = Join-Path $ROOT 'skills/impl/template.md'
        if (-not (Test-Path $p)) { return 'no' }
        if ((RvMainBad $p '') -ne 0) { return 'no' }
        $s = '<!-- ' + $RVBLK + ':start -->'
        $e = '<!-- ' + $RVBLK + ':end -->'
        $k = '<!-- ' + $RVBLK + '-main:'
        $a = 0; $b = 0; $c = 0; $w = $false
        foreach ($t in [System.IO.File]::ReadAllLines($p)) {
            if ($t -ceq $s) { $a++ }
            if ($t -ceq $e) { $b++ }
            if (-not $w) { if ($t -ceq $s) { $w = $true }; continue }
            if ($t -ceq $e) { $w = $false; continue }
            if ($t.IndexOf($k, [System.StringComparison]::Ordinal) -ge 0) { $c++ }
        }
        if ($a -eq 1 -and $b -eq 1 -and $c -eq 1) { return 'ok' }
        return 'no'
    }
    function RvFixture([string]$mode) {
        # AN ABSENT SOURCE YIELDS AN EMPTY COPY (M61 review, round 1 recommendation 2). Lose the
        # `reversal-since:` declaration and the start number falls back to a sentinel that is then
        # DEREFERENCED AS A PATH -- this copy used to ABORT opening it while the .sh twin ran to
        # completion, i.e. the same tree failed in two different SHAPES. Absorb the absence the
        # same way on both sides; that the target set went empty is reddened by `V6`/`V7`.
        $f = Join-Path $sbx ('rev-' + $mode + '.md')
        $src = Join-Path $ROOT ("docs/reports/M$RVN-impl.md")
        if (-not (Test-Path $src)) {
            [System.IO.File]::WriteAllText($f, '', (New-Object System.Text.UTF8Encoding($false)))
            return $f
        }
        $s = '<!-- ' + $RVBLK + ':start -->'
        $e = '<!-- ' + $RVBLK + ':end -->'
        $k = '<!-- ' + $RVBLK + '-main:'
        $ci = RvCol 'reddened'
        $ai = RvCol 'axis'
        $out = New-Object System.Collections.ArrayList
        $done1 = $false; $done2 = $false; $w = $false; $sep0 = $false
        foreach ($t in [System.IO.File]::ReadAllLines($src)) {
            if ($mode -eq 'nomarker' -and ($t -ceq $s -or $t -ceq $e)) { continue }
            if ($mode -eq 'nomain' -and $t.IndexOf($k, [System.StringComparison]::Ordinal) -ge 0) { continue }
            # ONE MORE list line -- a human reads it as declared, the verdict stops at the first.
            if ($mode -eq 'dupmain' -and $t.IndexOf($k, [System.StringComparison]::Ordinal) -ge 0) { [void]$out.Add($t); [void]$out.Add($t); continue }
            # FOLD the list line onto two lines -- the first holds the key and NO `-->`. The number
            # of key-bearing lines stays 1, which is why the line-count verdict never saw this
            # state (round 3 blocker).
            if ($mode -eq 'foldmain' -and $t.IndexOf($k, [System.StringComparison]::Ordinal) -ge 0) {
                $p = $t.IndexOf('-->', [System.StringComparison]::Ordinal)
                if ($p -gt 0) { [void]$out.Add($t.Substring(0, $p)); [void]$out.Add('  zzz-folded -->'); continue }
            }
            # Push the last name PAST THE CLOSER -- the line still "closes on itself", which is why
            # the closure-only verdict passed it while the name left `RvMain`'s sight (round 4 blocker).
            if ($mode -eq 'aftermain' -and $t.IndexOf($k, [System.StringComparison]::Ordinal) -ge 0) {
                $p = $t.IndexOf('-->', [System.StringComparison]::Ordinal)
                if ($p -gt 0) { [void]$out.Add($t.Substring(0, $p) + '--> zzz-after'); continue }
            }
            # plant a line where PROSE names the marker, ahead of the table -- a substring window
            # would open there and read the next table as reversal rows; whole-line does nothing.
            if ($mode -eq 'mention' -and -not $done1 -and $t.StartsWith('## ', [System.StringComparison]::Ordinal)) {
                $done1 = $true
                [void]$out.Add('zzz-mention ' + $s + ' in prose')
                [void]$out.Add($t)
                continue
            }
            if ($mode -eq 'nosolo' -and $t.IndexOf($k, [System.StringComparison]::Ordinal) -ge 0) {
                $p = $t.IndexOf('-->', [System.StringComparison]::Ordinal)
                if ($p -gt 0) { [void]$out.Add($t.Substring(0, $p) + ' zzz-nosolo -->'); continue }
            }
            if ($t -ceq $s) { $w = $true; $sep0 = $false; [void]$out.Add($t); continue }
            if ($w -and $t -ceq $e) { $w = $false; [void]$out.Add($t); continue }
            # touch ONLY the first data row -- the point is whether the verdict turns on that row.
            if ($w -and $t.StartsWith('|', [System.StringComparison]::Ordinal)) {
                if (-not $sep0) {
                    if ($t.IndexOf('---', [System.StringComparison]::Ordinal) -ge 0) { $sep0 = $true }
                    [void]$out.Add($t); continue
                }
                if (-not $done2 -and ($mode -eq 'dupname' -or $mode -eq 'badaxis')) {
                    $f2 = $t -split '\|'
                    if ($f2.Count -ge 5) {
                        $done2 = $true
                        if ($mode -eq 'dupname' -and $ci -ge 1 -and $f2.Count -ge ($ci + 2)) { $f2[$ci] = $f2[$ci] + $RVSEP + $f2[$ci] }
                        if ($mode -eq 'badaxis' -and $ai -ge 1 -and $f2.Count -ge ($ai + 2)) { $f2[$ai] = ' zzz-not-an-axis ' }
                        [void]$out.Add(($f2 -join '|')); continue
                    }
                }
            }
            [void]$out.Add($t)
        }
        [System.IO.File]::WriteAllLines($f, $out.ToArray(), (New-Object System.Text.UTF8Encoding($false)))
        return $f
    }
    $CF_KEY = 'control-form:'
    $DISCR = Join-Path $ROOT 'tests/discover/README.md'
    $SITER = Join-Path $ROOT 'tests/site-includes/README.md'
    function CfName { $a = @((DeclTail $CONV $CF_KEY) -split '\s+' | Where-Object { $_ -ne '' }); if ($a.Count -gt 0) { return $a[0] } else { return '' } }
    function CfDefn([string]$alias) {
        # -> how many lines in the convention DEFINE that alias. THE DECLARED VALUE MUST CHANGE A
        # VERDICT (M61 review, round 3 recommendation 2): the earlier shape asked only "is that
        # string somewhere in the README", so shrinking `control-reads-delta` to `control` still
        # passed on a SUBSTRING hit inside `positive-control` -- not isomorphic to what
        # `reversal-sep:` does in `V21`-`V23`, where the value really drives the parse. So match
        # BACKTICKED TOKENS and use the value AS A KEY to find its definition line.
        # Counted per LINE, exactly as the .sh twin's `grep -cF` does -- counting OCCURRENCES here
        # would split the two copies on a line that carried it twice.
        $needle = '**`' + $alias + '`**'
        if (-not (Test-Path $CONV)) { return 0 }
        $n = 0
        foreach ($t in [System.IO.File]::ReadAllLines($CONV)) {
            if ($t.IndexOf($needle, [System.StringComparison]::Ordinal) -ge 0) { $n++ }
        }
        return $n
    }
    function CfRestated([string]$alias) {
        # -> how many RESTATEMENT SITES carry the alias as a BACKTICKED TOKEN. There are TWO (this
        # harness README and the `tests/site-includes` one); the earlier shape bound only one, so
        # losing it on the other side reddened nothing (M61 review, unverified residual risk 2).
        # Same shape as `U3`-`U5`, which bind all three restatement sites of `measure-order:`.
        $needle = '`' + $alias + '`'
        $n = 0
        foreach ($f in @($DISCR, $SITER)) { if ((HasToken $f $needle) -eq 'yes') { $n++ } }
        return $n
    }
    if (PartOn 'V') {
    # (V6/V7) two extraction positive-controls -- either empty and the main check below would
    # pass VACUOUSLY as 0 == 0.
    Chk "V6: reversal-row extraction positive-control (>0)" $(if ((RvRowsN '' '') -gt 0) { 'ok' } else { 'no' }) 'ok'
    Chk "V7: main-case list extraction positive-control (>0)" $(if ((RvMainN) -gt 0) { 'ok' } else { 'no' }) 'ok'
    # (V8) MAIN CHECK. Any main-check case with no row where it reddens ALONE shows up here.
    Chk "V8: main check -- main-check cases with no solo row: 0" ([string](RvLonely '' '')) '0'
    # (V9) fixture control -- the exposure is not vacuous. Asked as a DELTA (`control-form:`).
    Chk "V9: control -- planting a case with no solo row raises it by one" ([string]((RvLonely (RvFixture 'nosolo') '') - (RvLonely '' ''))) '1'
    # (V10) fixture control -- with the markers gone the window never opens. IT READS ONE COPY ONLY,
    # so the baseline is CONSTANT 0 by construction (more targets do not add markers to this copy)
    # -- that is the same-line justification `control-form:` asks for.
    Chk "V10: control -- removing the markers drops that copy's rows to 0" ([string](@(RvRows (RvFixture 'nomarker') '').Count)) '0'
    # (V11) negative control -- an untouched copy equals the baseline.
    Chk "V11: negative control -- an untouched copy equals the baseline" ([string]((RvLonely (RvFixture 'clean') '') - (RvLonely '' ''))) '0'
    # (V12) WIRING -- the marker name comes from the CONVENTION. Hardcode it here and another name
    # would still open the window, leaving this green. NO report carries the other marker, so the
    # baseline is CONSTANT 0 by construction (same-line justification).
    Chk "V12: wiring -- another marker name opens no window" ([string](RvRowsN '' 'zzz-other-marker')) '0'
    # (V13) consumer wiring -- the impl template carries the pair, else the next report loses the format.
    Chk "V13: the impl template carries the marker pair and the list line" (RvTplMarkers) 'ok'
    # (V14) DOES THE NON-RETROACTIVE BOUNDARY ACTUALLY FILTER? Lower the start number to 1 and
    # reports written before this format existed come into scope with no block at all.
    Chk "V14: boundary control -- lowering the start number to 1 yields block-less reports (>0)" $(if ((RvNoBlock 1 '') -gt 0) { 'ok' } else { 'no' }) 'ok'
    # (V15) FALSE-POSITIVE DIRECTION -- prose that NAMES the marker must not open the window (the
    # window is whole-line equality). While that seat was open, `V6` stayed green and only `V8`
    # reddened (measured during this cycle's impl). Reddening here means the window widened back
    # to a substring match.
    Chk "V15: false-positive direction -- a prose mention opens no window" ([string]((RvRowsN (RvFixture 'mention') '') - (RvRowsN '' ''))) '0'
    # (V16) MAIN CHECK -- EXPOSING THE SILENT SKIP. Without it, the next cycle can drop the whole
    # reversal section and the machine says nothing (M61 review, blocker 1: in that state all
    # fifteen of `V1`-`V15` stayed green).
    Chk "V16: main check -- target reports the solo verdict cannot read: 0" ([string](RvNoBlock $RVN '')) '0'
    # (V17/V24/V18) fixture and negative controls -- the exposure is not vacuous. Asked as DELTAS.
    # Two fixtures make the TWO silences separately: no markers means no rows, dropping only the
    # `-main` line means an empty list.
    Chk "V17: control -- adding a marker-less report raises it by one" ([string]((RvNoBlock $RVN (RvFixture 'nomarker')) - (RvNoBlock $RVN ''))) '1'
    Chk "V24: control -- adding a list-less report raises it by one too" ([string]((RvNoBlock $RVN (RvFixture 'nomain')) - (RvNoBlock $RVN ''))) '1'
    Chk "V18: negative control -- adding an untouched copy does not raise it" ([string]((RvNoBlock $RVN (RvFixture 'clean')) - (RvNoBlock $RVN ''))) '0'
    # (V25) MAIN CHECK -- THE EXTENT OF THE LIST DECLARATION. `RvMain` returns at the first match and,
    # with no `-->` on it, returns ONLY the names on that line -- so a duplicated second line AND a
    # folded tail both fall out of the verdict. Round 3 bit only DUPLICATION, leaving the trigger the
    # return had named -- FOLDING -- open, and `V8` went falsely green (M61 review, round 3 blocker).
    # ASKING FOR CLOSURE PUTS BOTH STATES UNDER ONE VERDICT.
    Chk "V25: main check -- target reports whose list declaration is off the prescribed shape: 0" ([string](RvMainBadN $RVN '')) '0'
    # (V26/V30/V33/V27) fixture and negative controls -- the exposure is not vacuous. Asked as DELTAS.
    # THREE fixtures make the three states separately: duplicating the line, folding one onto two,
    # and pushing a name past the closer. A human reads all three as declared; ONE verdict bites all.
    Chk "V26: control -- adding a report with a duplicated list line raises it by one" ([string]((RvMainBadN $RVN (RvFixture 'dupmain')) - (RvMainBadN $RVN ''))) '1'
    Chk "V30: control -- adding a report with a folded list line raises it by one too" ([string]((RvMainBadN $RVN (RvFixture 'foldmain')) - (RvMainBadN $RVN ''))) '1'
    Chk "V33: control -- adding a report with a name past the closer raises it by one too" ([string]((RvMainBadN $RVN (RvFixture 'aftermain')) - (RvMainBadN $RVN ''))) '1'
    Chk "V27: negative control -- adding an untouched copy does not raise it" ([string]((RvMainBadN $RVN (RvFixture 'clean')) - (RvMainBadN $RVN ''))) '0'
    # (V19) MAIN CHECK -- axis values belong to the declared set. The reversal directions are held by
    # the `mutation-axes:` declaration and the table records one per row. A column whose values are never checked
    # is a dead declaration, so EMPTY cells count as outside the set too.
    Chk "V19: main check -- axis cells outside the declared set or empty: 0" ([string](RvAxisBad '')) '0'
    # (V20) fixture control -- asked as a DELTA.
    Chk "V20: control -- planting an out-of-set axis raises it by one" ([string]((RvAxisBad (RvFixture 'badaxis')) - (RvAxisBad ''))) '1'
    # (V21) MAIN CHECK -- format integrity of the reddened cells. Empty names (`A;;B`, `A;`) and
    # duplicates (`A;A`) make the table unreadable. INDEPENDENT of the solo verdict: a broken
    # multi-name cell leaves the solo rows intact, so this one can redden alone.
    Chk "V21: main check -- empty or duplicate names in reddened cells: 0" ([string](RvCellBad '' '')) '0'
    # (V22) fixture control -- asked as a DELTA.
    Chk "V22: control -- planting a duplicate name raises it by one" ([string]((RvCellBad (RvFixture 'dupname') '') - (RvCellBad '' ''))) '1'
    # (V23) WIRING -- the separator comes from the CONVENTION. Hand it another separator and the
    # fixture no longer splits, so the duplicate is missed. Without this case `reversal-sep:` was a
    # DEAD declaration: changing its value left every axis green (M61 review, recommendation 5).
    # It reads ONE fixture only, so the baseline is CONSTANT 0 by construction (same-line justification).
    Chk "V23: wiring -- another separator misses that fixture" ([string](RvCellBad (RvFixture 'dupname') 'zzz-other-sep')) '0'
    # (V28/V29) THE `control-form:` VALUE IS ACTUALLY READ. `V1` counts declaration LINES only, so the
    # value could be anything and every axis stayed green -- the same cycle wrote "a declaration must
    # really be used by the verdict" for `reversal-sep:` and then repeated the defect on its fifth key
    # (M61 review, round 2 recommendation 2). Same shape as `U2`-`U5` for `measure-order:`.
    # A SUBSTRING HIT IS NOT ENOUGH (M61 review, round 3 recommendation 2): shrinking the value to
    # `control` still matched inside `positive-control` and every axis stayed green. Match BACKTICKED
    # TOKENS and use the value as a KEY into the convention's definition line (`V31`), so that
    # changing the value really changes a verdict.
    Chk "V28: control-form alias extraction positive-control" $(if ((CfName) -ne '') { 'ok' } else { 'no' }) 'ok'
    Chk "V29: main check -- both restatement sites carry that alias as a backticked token" ([string](CfRestated (CfName))) '2'
    Chk "V31: main check -- the convention has exactly one definition line for that alias" ([string](CfDefn (CfName))) '1'
    # (V32) WIRING -- the restatement verdict really uses the alias it is HANDED. It reads ONE given
    # token and that token appears in no file, so the baseline is CONSTANT 0 by construction (the
    # same-line justification `control-form:` asks for). Without it `CfRestated` could ignore its
    # argument and `V29` would stay green.
    Chk "V32: wiring -- another alias leaves no restatement site" ([string](CfRestated 'zzz-other-form')) '0'

    # (V40-V71 / M92) CASE RETIREMENT -- the rule that TAKES a case away (conventions "case retirement" section).
    # A retirement is one README line `- retired: {ID}={way}@{report}[>{survivor},...]`; the way must be a
    # `retire-ways:` name, the report must exist and hold a reversal-table row named `retire-{ID}`, those rows must SHOW the
    # way (on every row where the retired ID reddened, a `retire-subsumed` survivor reddened too; a `retire-impossible` line has
    # no such row; a `retire-subsumed` line also needs at least one row where the retired ID reddened -- M92 review round 1 rec 2),
    # the ID must be gone from both runners, must not be retired twice, and a `retire-subsumed` line must name
    # survivors that live in both runners while a `retire-impossible` line names none. Hygiene of `retire-ways:` itself is the
    # registry rows V34-V39.
    # NUMBER LEDGER (M92 rework -- review blocker 1): deleting a case WITHOUT any line left the checks above nothing to read, so it
    # was green. So per part, every number from 1 up to the largest must be LIVE in a runner, on a retired line, or on a number-gap
    # line (`- number-gap: {ID}@{report}`). A number-gap is a number that was empty BEFORE this rule (never assigned, or M73's prose
    # retirement). A suffixed ID (G8a) fills its base number. The ledger is PER NUMBERED ID (M92 review round 1 blocker 1): a label
    # with no number (A:, D:, ...) and the extra lines of an ID several case lines share (B1, C3, ...) are outside it -- deleting
    # them is not caught here (conventions "case retirement" section, "not asked" item).
    # LIST-FORM DRIFT (review blocker 2): indenting a retired line or writing it with another list mark made the canonical extraction
    # zero and every check vacuous -- a list line that carries either key but is not in canonical form is counted.
    function RtWays { $t = DeclTail $CONV 'retire-ways:'; if ($null -eq $t) { return @() }; return @($t -split '[ ]+' | Where-Object { $_ -ne '' }) }
    function RtMarker { $t = DeclTail $CONV 'reversal-block:'; if ($null -eq $t) { return '' }; $a = @($t -split '[ ]+' | Where-Object { $_ -ne '' }); if ($a.Count -gt 0) { return $a[0] } else { return '' } }
    # Case IDs of a runner source -- the SrcCaseIds rule (space/tab-stripped `chk "ID:` / `Chk "ID:` or a registry case row, comment
    # lines excluded) plus the digit tail after a suffix (G8b0, the form AkCaseIds takes). A case left only in a comment is NOT live
    # (review recommendation 3).
    function RtIds([string]$src) {
        $q = [string][char]0x22
        $O = [System.StringComparison]::Ordinal
        $s = New-Object 'System.Collections.Generic.HashSet[string]'([System.StringComparer]::Ordinal)
        foreach ($ln in [System.IO.File]::ReadAllLines($src)) {
            $t = $ln.TrimStart([char[]]@([char]0x20, [char]0x09))
            if ($t.StartsWith('chk ' + $q, $O) -or $t.StartsWith('Chk ' + $q, $O)) {
                $r = $t.Substring(5); $j = $r.IndexOf(':', $O)
                if ($j -gt 0) { $id = $r.Substring(0, $j); if ([regex]::IsMatch($id, '^[A-Z][0-9]+[a-z]*[0-9]*$')) { [void]$s.Add($id) } }
                continue
            }
            if ([regex]::IsMatch($t, '^[A-Z]\|[A-Z][0-9]+[a-z]*[0-9]*\|[a-z-]+\|')) { [void]$s.Add(($t -split '\|')[1]) }
        }
        return ,$s
    }
    # -> case lines with no ledger key (part letter + number) plus lines sharing a ledger key with another case line (M93). The case-line
    # rule equals RtIds (comment lines out, registry case rows in); a label starting with '$' (the call that emits registry rows) is not a
    # case line. The ledger (V61) asks for gaps per part, so an unnumbered label or a (part, number) used by several lines (suffix-only
    # differences included) can be deleted without leaving a gap.
    function RtKeyBad([string]$src) {
        $q = [string][char]0x22
        $O = [System.StringComparison]::Ordinal
        $c = @{}
        $u = 0
        foreach ($ln in [System.IO.File]::ReadAllLines($src)) {
            $t = $ln.TrimStart([char[]]@([char]0x20, [char]0x09))
            $id = $null
            if ($t.StartsWith('chk ' + $q, $O) -or $t.StartsWith('Chk ' + $q, $O)) {
                $r = $t.Substring(5); $j = $r.IndexOf(':', $O)
                if ($j -lt 1) { continue }
                $id = $r.Substring(0, $j)
                if ($id.StartsWith('$', $O)) { continue }
            } elseif ([regex]::IsMatch($t, '^[A-Z]\|[A-Z][0-9]+[a-z]*[0-9]*\|[a-z-]+\|')) {
                $id = ($t -split '\|')[1]
            } else { continue }
            if (-not [regex]::IsMatch($id, '^[A-Z][0-9]+[a-z]*[0-9]*$')) { $u++; continue }
            $m = [regex]::Match($id, '^([A-Z])([0-9]+)')
            $k = $m.Groups[1].Value + '|' + [string]([int]$m.Groups[2].Value)
            if ($c.ContainsKey($k)) { $c[$k]++ } else { $c[$k] = 1 }
        }
        foreach ($v in $c.Values) { if ($v -gt 1) { $u += $v } }
        return [string]$u
    }
    function RtKeyBadFixture {
        $f = Join-Path $sbx 'runner-keybad.txt'
        $q = [string][char]0x22
        $lines = @(('chk ' + $q + 'A: unnumbered' + $q + ' x x'), ('    Chk ' + $q + 'Q2: shared' + $q + ' x x'), ('chk ' + $q + 'Q2: shared again' + $q + ' x x'),
            ('chk ' + $q + 'Q3a: suffix' + $q + ' x x'), ('    Chk ' + $q + 'Q3b: suffix' + $q + ' x x'), ('# chk ' + $q + 'Q4: commented' + $q + ' x x'),
            ('chk ' + $q + '$_x: dynamic' + $q + ' x x'), 'Q|Q5|count|CONV|zz:|row', ('chk ' + $q + 'Q6: unique' + $q + ' x x'))
        [System.IO.File]::WriteAllLines($f, [string[]]$lines, (New-Object System.Text.UTF8Encoding($false)))
        return $f
    }
    # -> one entry per data row inside the marker window: @(row name, reddened IDs...). Column positions come from
    # `reversal-columns:`, the reddened cell is split on `reversal-sep:`.
    function RtRows([string]$path, [string]$marker) {
        $out = New-Object System.Collections.ArrayList
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { return ,$out }
        $ri = RvCol 'row'; $ci = RvCol 'reddened'
        $s = '<!-- ' + $marker + ':start -->'; $e = '<!-- ' + $marker + ':end -->'
        $open = $false; $head = $false
        foreach ($ln in [System.IO.File]::ReadAllLines($path)) {
            $t = $ln.Trim()
            if ($t -ceq $s) { $open = $true; $head = $false; continue }
            if ($t -ceq $e) { $open = $false; continue }
            if (-not $open -or -not $t.StartsWith('|', [System.StringComparison]::Ordinal)) { continue }
            if (-not $head) { if ($t.IndexOf('---', [System.StringComparison]::Ordinal) -ge 0) { $head = $true }; continue }
            $f = $t -split '\|'
            if ($ri -lt 1 -or $ci -lt 1 -or $f.Count -lt ($ri + 2) -or $f.Count -lt ($ci + 2)) { continue }
            $r = $f[$ri] -replace '[ \t\*`]', ''; $c = $f[$ci] -replace '[ \t\*`]', ''
            if ($r -eq '') { continue }
            $cells = @($r) + @($c -split [regex]::Escape($RVSEP) | Where-Object { $_ -ne '' })
            [void]$out.Add($cells)
        }
        return ,$out
    }
    # -> "form way report row live dup surv incl stray gap und lines" (each a count of offending lines; lines = retired lines seen)
    function RtAudit([string]$readme, [string]$root, [string]$ps1Path, [string]$shPath) {
        $ways = @(RtWays); $mk = RtMarker
        $P = RtIds $ps1Path; $S = RtIds $shPath
        $form = 0; $way = 0; $rep = 0; $row = 0; $live = 0; $dup = 0; $surv = 0; $incl = 0; $stray = 0; $gap = 0; $n = 0
        $seen = New-Object 'System.Collections.Generic.HashSet[string]'([System.StringComparer]::Ordinal)
        $gseen = New-Object 'System.Collections.Generic.HashSet[string]'([System.StringComparer]::Ordinal)
        $all = @()
        if (Test-Path -LiteralPath $readme -PathType Leaf) { $all = @([System.IO.File]::ReadAllLines($readme)) }
        foreach ($ln in $all) {
            $t = $ln.TrimStart([char[]]@([char]0x20, [char]0x09))
            if ([regex]::IsMatch($t, '^([-*+]|[0-9]+[.)])[ \t]+(retired|number-gap):') -and -not [regex]::IsMatch($ln, '^- (retired|number-gap): ')) { $stray++ }
        }
        $idre = '[A-Z][0-9]+[a-z]*[0-9]*'
        foreach ($ln in @($all | Where-Object { $_.StartsWith('- retired:', [System.StringComparison]::Ordinal) })) {
            $n++
            $m = [regex]::Match($ln, '^- retired: (' + $idre + ')=([a-z-]+)@([^ >]+)(>(' + $idre + '(,' + $idre + ')*))?$')
            if (-not $m.Success) { $form++; continue }
            $id = $m.Groups[1].Value; $w = $m.Groups[2].Value; $rp = $m.Groups[3].Value; $sv = $m.Groups[5].Value
            $svs = @($sv -split ',' | Where-Object { $_ -ne '' })
            if ($ways -notcontains $w) { $way++ }
            $rpath = Join-Path $root $rp
            if (-not (Test-Path -LiteralPath $rpath -PathType Leaf)) { $rep++ }
            else {
                $hit = @((RtRows $rpath $mk) | Where-Object { $_[0] -ceq ('retire-' + $id) -or $_[0].StartsWith('retire-' + $id + '-', [System.StringComparison]::Ordinal) })
                if ($hit.Count -eq 0) { $row++ }
                else {
                    $bad = $false; $anyRed = $false
                    foreach ($h in $hit) {
                        $rest = @($h | Select-Object -Skip 1)
                        $red = ($rest -ccontains $id)
                        if ($red) { $anyRed = $true }
                        $withSurv = $false; foreach ($x in $svs) { if ($rest -ccontains $x) { $withSurv = $true } }
                        if ($red -and (($w -eq 'retire-subsumed' -and -not $withSurv) -or $w -eq 'retire-impossible')) { $bad = $true }
                    }
                    # (review round 1 rec 2) a subsumed line needs at least one evidence row where the retired ID reddens -- otherwise
                    # "every red row also reddens a survivor" holds vacuously and the rows look the same as impossible-way evidence.
                    if ($w -eq 'retire-subsumed' -and -not $anyRed) { $bad = $true }
                    if ($bad) { $incl++ }
                }
            }
            if ($P.Contains($id) -or $S.Contains($id)) { $live++ }
            if (-not $seen.Add($id)) { $dup++ }
            if ($w -eq 'retire-subsumed') {
                $bad = ($svs.Count -eq 0)
                foreach ($x in $svs) { if (-not ($P.Contains($x) -and $S.Contains($x))) { $bad = $true } }
                if ($bad) { $surv++ }
            } elseif ($w -eq 'retire-impossible' -and $svs.Count -gt 0) { $surv++ }
        }
        foreach ($ln in @($all | Where-Object { $_.StartsWith('- number-gap:', [System.StringComparison]::Ordinal) })) {
            $m = [regex]::Match($ln, '^- number-gap: (' + $idre + ')@([^ ]+)$')
            if (-not $m.Success) { $gap++; continue }
            $id = $m.Groups[1].Value; $bad = $false
            if (-not (Test-Path -LiteralPath (Join-Path $root $m.Groups[2].Value) -PathType Leaf)) { $bad = $true }
            if ($P.Contains($id) -or $S.Contains($id)) { $bad = $true }
            if ($seen.Contains($id)) { $bad = $true }
            if (-not $gseen.Add($id)) { $bad = $true }
            if ($bad) { $gap++ }
        }
        # NUMBER LEDGER -- per part, up to the largest number in (live U retired U number-gap), count the numbers missing from that union.
        $C = @{}; $mx = @{}
        foreach ($x in (@($P) + @($S) + @($seen) + @($gseen))) {
            $mm = [regex]::Match($x, '^([A-Z])([0-9]+)')
            if (-not $mm.Success) { continue }
            $pt = $mm.Groups[1].Value; $k = [int]$mm.Groups[2].Value
            if ($k -lt 1) { continue }
            $C[$pt + ':' + $k] = 1
            if (-not $mx.ContainsKey($pt) -or $k -gt $mx[$pt]) { $mx[$pt] = $k }
        }
        $und = 0
        foreach ($pt in @($mx.Keys)) { for ($k = 1; $k -le $mx[$pt]; $k++) { if (-not $C.ContainsKey($pt + ':' + $k)) { $und++ } } }
        return ('{0} {1} {2} {3} {4} {5} {6} {7} {8} {9} {10} {11}' -f $form, $way, $rep, $row, $live, $dup, $surv, $incl, $stray, $gap, $und, $n)
    }
    function RtField([string]$audit, [int]$i) { return @($audit -split ' ')[$i] }
    $RT_PS1 = Join-Path $ROOT 'tests/discover/run.ps1'
    $RT_SH = Join-Path $ROOT 'tests/discover/run.sh'
    $rtReal = RtAudit $DISC_README $ROOT $RT_PS1 $RT_SH
    # (V40) extraction positive-control -- with no way names, no marker name or no runner case IDs every check below is vacuous, and
    # this README carries retirements (a retirement is never undone), so a canonical retired-line extraction of 0 means "declared but
    # extracted 0" (review blocker 2, milestone T03 (1)).
    Chk "V40: retirement extraction positive-control (ways, reversal marker, runner case IDs, retired lines)" $(if (@(RtWays).Count -gt 0 -and (RtMarker) -ne '' -and (RtIds $RT_PS1).Count -gt 0 -and (RtIds $RT_SH).Count -gt 0 -and [int](RtField $rtReal 11) -gt 0) { 'ok' } else { 'no' }) 'ok'
    # (V41-V47 / V58-V61) MAIN CHECKS on the real README.
    Chk "V41: main check -- every retired line has the declared form" (RtField $rtReal 0) '0'
    Chk "V42: main check -- every retirement way is a retire-ways name" (RtField $rtReal 1) '0'
    Chk "V43: main check -- every retirement evidence report exists" (RtField $rtReal 2) '0'
    Chk "V44: main check -- every evidence report holds a retire-{ID} reversal row" (RtField $rtReal 3) '0'
    Chk "V45: main check -- no retired ID is still a case in either runner" (RtField $rtReal 4) '0'
    Chk "V46: main check -- no ID is retired twice" (RtField $rtReal 5) '0'
    Chk "V47: main check -- survivors of retire-subsumed live in both runners, retire-impossible names none" (RtField $rtReal 6) '0'
    Chk "V58: main check -- the evidence rows show the way (a subsumed line has a row where the retired ID reddens and a survivor reddens on every such row; an impossible line has no such row)" (RtField $rtReal 7) '0'
    Chk "V59: main check -- every list line carrying the retired / number-gap key is in canonical form" (RtField $rtReal 8) '0'
    Chk "V60: main check -- every number-gap line keeps form, report exists, absent from runners, not retired, unique" (RtField $rtReal 9) '0'
    Chk "V61: main check -- per part every number up to the largest is live, retired or a number-gap (no undeclared deletion below the largest number; outside the ledger is a documented boundary)" (RtField $rtReal 10) '0'
    # (V48-V57 / V62-V71) FIXTURE CONTROLS -- a synthetic README, reports AND SYNTHETIC RUNNERS in the sandbox (the real runners'
    # ledger is not leaned on). The synthetic runner has X1 (Chk), an indented X2 (chk), a registry row X3, a suffixed X4b0, X7, and
    # X5 / X9 left ONLY IN COMMENTS -- so X5 and X6 are empty numbers, and the clean fixture (V48) reading live 0 confirms a comment
    # line is not a case. The flat runner (X1-X3) has no empty number (V57).
    $rtDir = Join-Path $sbx 'retire-fx'
    New-Item -ItemType Directory -Force -Path (Join-Path $rtDir 'r') | Out-Null
    $u8r = New-Object System.Text.UTF8Encoding($false)
    $rtMk = RtMarker
    $rtFxLines = @(
        'Chk "X1: a" "x" "x"',
        '    chk "X2: b" "x" "x"',
        'X|X3|count|CONV|zz:|c',
        'chk "X4b0: d" "x" "x"',
        '# chk "X5: retired, comment only" "x" "x"',
        '    # chk "X9: comment only" "x" "x"',
        'chk "X7: e" "x" "x"')
    [System.IO.File]::WriteAllText((Join-Path $rtDir 'fx.run'), (($rtFxLines | ForEach-Object { $_ + "`n" }) -join ''), $u8r)
    $rtFlatLines = @('Chk "X1: a" "x" "x"', 'chk "X2: b" "x" "x"', 'X|X3|count|CONV|zz:|c')
    [System.IO.File]::WriteAllText((Join-Path $rtDir 'flat.run'), (($rtFlatLines | ForEach-Object { $_ + "`n" }) -join ''), $u8r)
    function RtFxRep([string]$file, [string[]]$rows) {
        $ri = RvCol 'row'; $ci = RvCol 'reddened'
        $b = '<!-- ' + $rtMk + ":start -->`n| a | b | c | d | e |`n|---|---|---|---|---|`n"
        foreach ($rw in $rows) {
            $pr = $rw -split ' '
            $o = '|'
            for ($i = 1; $i -le 5; $i++) { if ($i -eq $ri) { $o += ' ' + $pr[0] + ' |' } elseif ($i -eq $ci) { $o += ' ' + $pr[1] + ' |' } else { $o += ' x |' } }
            $b += $o + "`n"
        }
        $b += '<!-- ' + $rtMk + ":end -->`n"
        [System.IO.File]::WriteAllText((Join-Path (Join-Path $rtDir 'r') $file), $b, $u8r)
    }
    RtFxRep 'ok.md' @('retire-X5-a X5;X1', 'retire-X5-b X1', 'retire-X1 X1;X2')
    RtFxRep 'norow.md' @('other-X5 X5;X1')
    RtFxRep 'imp.md' @('retire-X5 X1')
    RtFxRep 'bad.md' @('retire-X5 X5;X2')
    [System.IO.File]::WriteAllText((Join-Path (Join-Path $rtDir 'r') 'gap.md'), "X6 was never assigned`n", $u8r)
    function RtFx([string]$name, [string]$runner, [string[]]$body) {
        $p = Join-Path $rtDir ($name + '.md')
        [System.IO.File]::WriteAllText($p, ("# fixture`n" + (($body | ForEach-Object { $_ + "`n" }) -join '')), $u8r)
        $rn = Join-Path $rtDir ($runner + '.run')
        return (RtAudit $p $rtDir $rn $rn)
    }
    $rtGood = '- retired: X5=retire-subsumed@r/ok.md>X1'
    $rtGap = '- number-gap: X6@r/gap.md'
    Chk "V48: control -- a well-formed retirement and number-gap audit clean (an ID left only in a comment is not live)" (RtFx 'good' 'fx' @($rtGood, $rtGap)) '0 0 0 0 0 0 0 0 0 0 0 1'
    Chk "V49: control -- a way outside retire-ways is caught" (RtFx 'way' 'fx' @('- retired: X5=retire-cheap@r/ok.md>X1', $rtGap)) '0 1 0 0 0 0 0 0 0 0 0 1'
    Chk "V50: control -- a missing evidence report is caught" (RtFx 'rep' 'fx' @('- retired: X5=retire-subsumed@r/none.md>X1', $rtGap)) '0 0 1 0 0 0 0 0 0 0 0 1'
    Chk "V51: control -- a report with no retire-{ID} row is caught" (RtFx 'row' 'fx' @('- retired: X5=retire-subsumed@r/norow.md>X1', $rtGap)) '0 0 0 1 0 0 0 0 0 0 0 1'
    Chk "V52: control -- retiring a live case is caught" (RtFx 'live' 'fx' @($rtGood, $rtGap, '- retired: X1=retire-subsumed@r/ok.md>X2')) '0 0 0 0 1 0 0 0 0 0 0 2'
    Chk "V53: control -- retiring the same ID twice is caught" (RtFx 'dup' 'fx' @($rtGood, $rtGood, $rtGap)) '0 0 0 0 0 1 0 0 0 0 0 2'
    Chk "V54: control -- a subsumed line whose survivor is not a case is caught" (RtFx 'surv' 'fx' @('- retired: X5=retire-subsumed@r/ok.md>X1,Z9', $rtGap)) '0 0 0 0 0 0 1 0 0 0 0 1'
    Chk "V55: control -- an impossible line that names a survivor is caught" (RtFx 'imp' 'fx' @('- retired: X5=retire-impossible@r/imp.md>X1', $rtGap)) '0 0 0 0 0 0 1 0 0 0 0 1'
    Chk "V56: control -- a malformed retired line is caught" (RtFx 'form' 'fx' @($rtGood, '- retired: X5 = retire-subsumed@r/ok.md', $rtGap)) '1 0 0 0 0 0 0 0 0 0 0 2'
    Chk "V57: control -- a README with no empty number and no retired line is no target" (RtFx 'none' 'flat' @('- cases: 1')) '0 0 0 0 0 0 0 0 0 0 0 0'
    Chk "V62: control -- an evidence row where the retired ID reddens without a survivor is caught" (RtFx 'incls' 'fx' @('- retired: X5=retire-subsumed@r/bad.md>X1', $rtGap)) '0 0 0 0 0 0 0 1 0 0 0 1'
    Chk "V63: control -- an impossible line whose evidence row reddens the retired ID is caught" (RtFx 'incli' 'fx' @('- retired: X5=retire-impossible@r/ok.md', $rtGap)) '0 0 0 0 0 0 0 1 0 0 0 1'
    Chk "V64: control -- a survivor left only in a comment is caught" (RtFx 'survc' 'fx' @('- retired: X5=retire-subsumed@r/ok.md>X1,X9', $rtGap)) '0 0 0 0 0 0 1 0 0 0 0 1'
    Chk "V65: control -- an indented retired line is caught" (RtFx 'indent' 'fx' @($rtGood, $rtGap, '  - retired: X8=retire-subsumed@r/ok.md>X1')) '0 0 0 0 0 0 0 0 1 0 0 1'
    Chk "V66: control -- a number-gap line with another list mark is caught" (RtFx 'bullet' 'fx' @($rtGood, $rtGap, '* number-gap: X8@r/gap.md')) '0 0 0 0 0 0 0 0 1 0 0 1'
    Chk "V67: control -- a number-gap line for a live number is caught" (RtFx 'gaplive' 'fx' @($rtGood, $rtGap, '- number-gap: X1@r/gap.md')) '0 0 0 0 0 0 0 0 0 1 0 1'
    Chk "V68: control -- a number-gap line pointing at a missing report is caught" (RtFx 'gaprep' 'fx' @($rtGood, '- number-gap: X6@r/none.md')) '0 0 0 0 0 0 0 0 0 1 0 1'
    Chk "V69: control -- a malformed number-gap line is caught" (RtFx 'gapform' 'fx' @($rtGood, $rtGap, '- number-gap: X8')) '0 0 0 0 0 0 0 0 0 1 0 1'
    Chk "V70: control -- an undeclared empty number is caught (a case deleted and no line added)" (RtFx 'undecl' 'fx' @($rtGood)) '0 0 0 0 0 0 0 0 0 0 1 1'
    # (V71) a subsumed line whose evidence rows never redden the retired ID -- "on every red row" held vacuously (M92 review round 1 rec 2).
    # (V72 / V73, M93) ONE LEDGER KEY PER CASE LINE -- an unnumbered label or a (part, number) used by several lines can be deleted without
    # V61 reddening (M92 boundaries 3 and 4). M93 numbered every such line in both runners; this asks about new ones.
    Chk "V72: main check -- every case line of both runners has a ledger key (part + number) that no other line in that runner uses" ([string]([int](RtKeyBad $RUN_SH) + [int](RtKeyBad $RUN_PS1))) '0'
    Chk "V73: control -- an unnumbered label, a repeated ID and a suffix-only repeat are caught; a comment, a dollar label and a unique ID are not" (RtKeyBad (RtKeyBadFixture)) '5'
    Chk "V71: control -- a subsumed line with no evidence row reddening the retired ID is caught" (RtFx 'inclv' 'fx' @('- retired: X5=retire-subsumed@r/imp.md>X1', $rtGap)) '0 0 0 0 0 0 0 1 0 0 0 1'
    }

    # === Part W -- inspection-scope declaration (M62) =======================
    # "I checked X" leaves the SCOPE to the inspector and nobody looks at it. In the first full cycle
    # an external repo ran, this class RECURRED FOUR TIMES ALONG DIFFERENT AXES (grep pattern -> file
    # set -> compared items -> SEARCH ROOT), and the fourth was found only AFTER it had shipped in a
    # release. The convention now plants one ASCII co-term there, so this part binds it as a
    # DECLARATION-CONSISTENCY check -- without a co-term the restatement sites go stale while staying
    # green, exactly as Part E's `E8`/`E9` measured. Single source: the conventions "scope declaration"
    # section. What is bitten: declaration uniqueness, the co-term living in all three seats, and the
    # boundary markers being really used. Whether the DECLARED scope equals the search actually run is
    # not statically decidable, and the convention writes that boundary in the same section.
    if (PartOn 'W') {
    $SCOPE_KEY     = 'scope-decl:'
    $SCOPE_LIM_KEY = 'scope-limits:'
    # The co-term COMES FROM THE DECLARATION (hard-coding it here would keep every axis green when the
    # value changes -- same shape as `control-form:` in `V28`-`V32`). The fallback for a LOST
    # declaration is pinned IDENTICALLY IN BOTH COPIES: an empty value would make the backticked needle
    # two characters that match anywhere, so deleting the declaration would turn the tree GREEN.
    $SCOPE_ALIAS = ''
    $scTail = DeclTail $CONV $SCOPE_KEY
    if ($null -ne $scTail) {
        # SPLIT WIDTH is pinned to the .sh twin's awk default FS under LC_ALL=C (space and tab), for the
        # reason `MarkersOf` records: `\s+` also eats NBSP, so one pasted NBSP kept THIS copy green while
        # the .sh copy lost the co-term -- the totals then differ over a tree neither copy calls broken.
        # Matching the width is not enough on its own, so `W26`/`W27` below forbid the character outright
        # (same pairing as `I10`-`I13`).
        $scA = @($scTail -split '[ \t]+' | Where-Object { $_ -ne '' })
        if ($scA.Count -gt 0) { $SCOPE_ALIAS = $scA[0] }
    }
    if ($SCOPE_ALIAS -eq '') { $SCOPE_ALIAS = 'zzz-scope-decl-unset' }
    $SCOPE_MARKS = @(MarkersOf $SCOPE_LIM_KEY)
    $NSCM = $SCOPE_MARKS.Count
    }
    function ScopeAll([string]$alias) {
        # FOUR SITES SINCE M63 -- the M62 review noted that the alias sat in the impl template and the
        # review SKILL while the review TEMPLATE was empty with no stated reason; filling that slot adds
        # a restatement site. Widening the binding along with it is not optional: leave it at three and
        # the conventions say "three restatement sites" while the machine watches two, which is exactly
        # the failure this section exists to prevent ("no co-term, and a stale restatement stays green").
        foreach ($f in @($CONV, $REV_SKILL, $REV_TPL, $IMPL_TPL)) {
            if ((HasToken $f $alias) -ne 'yes') { return 'no' }
        }
        return 'yes'
    }
    function ScopeDefn([string]$alias) {
        # -> how many lines in the convention DEFINE that co-term (same shape as `V31`). Counted per
        # LINE, exactly as the .sh twin's `grep -cF` does.
        $needle = '**`' + $alias + '`**'
        if (-not (Test-Path $CONV)) { return 0 }
        $n = 0
        foreach ($t in [System.IO.File]::ReadAllLines($CONV)) {
            if ($t.IndexOf($needle, [System.StringComparison]::Ordinal) -ge 0) { $n++ }
        }
        return $n
    }
    function MarksUsedIn([string]$file, [string]$key, $marks) {
        # -> how many declared markers are really used INSIDE THE SECTION the DECLARATION LINE lives in.
        # Declaring markers and then deleting the boundary sentences leaves a DEAD declaration -- the
        # same class `mutation-axes:` was in while the column existed and nothing measured it. The
        # declaration line itself is not a subject (same exclusion as Part I / Part L).
        #
        # THE WINDOW IS THE SECTION, NOT THE WHOLE FILE (M62 review round 0, blocking 1). Counted
        # file-wide, ANOTHER SECTION merely citing the same marker keeps the count whole even after
        # the real boundary sentence is deleted -- measured.
        #
        # THE ANCHOR IS THE DECLARATION LINE, NOT THE FIRST MENTION OF THE KEY (round 1, blocking 1).
        # Anchored on the first backticked mention, a section ahead of the declaration merely citing
        # the key drags the window there, and if that section carries the markers the real boundary
        # sentences can ALL be deleted and this stays green (measured: a two-line citation kept `W9`
        # at 3). So the anchor predicate is the SAME one `DeclLines` uses -- indent, dash, space,
        # backticked key. The two predicates drifting apart is what made the pass vacuous.
        # A section runs from the line AFTER the heading the declaration sits under to just before the
        # next heading (the heading line itself is outside the window -- a marker in a title is not a
        # boundary sentence); heading level does not matter (any line starting with the number sign).
        if (-not (Test-Path $file)) { return 0 }
        $lines = [System.IO.File]::ReadAllLines($file)
        $declRe = '^[ \t]*-[ \t]+`' + [regex]::Escape($key) + '`'
        $decl = -1
        for ($i = 0; $i -lt $lines.Count; $i++) {
            if ($lines[$i] -cmatch $declRe) { $decl = $i; break }
        }
        if ($decl -lt 0) { return 0 }
        $start = 0
        for ($i = $decl; $i -ge 0; $i--) {
            if ($lines[$i].StartsWith('#', [System.StringComparison]::Ordinal)) { $start = $i + 1; break }
        }
        $end = $lines.Count
        for ($i = $decl + 1; $i -lt $lines.Count; $i++) {
            if ($lines[$i].StartsWith('#', [System.StringComparison]::Ordinal)) { $end = $i; break }
        }
        # WHAT IS COUNTED IS "USED AS A BOUNDARY SENTENCE", NOT "THE TOKEN APPEARS" (round 2, blocking 1).
        # With the token-appears predicate, ONE LINE LISTING THE MARKERS inside the same section is
        # counted instead, so every boundary sentence can be deleted and this stays green (measured: a
        # tree with only the listing line left matched the baseline). Two filters, both copies alike:
        # (1) drop LISTING lines -- a line carrying EVERY declared marker (the declaration line and its
        # duplicates have that shape); switched off when only one marker is declared, since then every
        # use is a "carries them all" line. (2) count only markers written as a BOLD CODE SPAN, the form
        # the convention uses for a boundary sentence and `ScopeDefn` already requires of the co-term;
        # a listing does not use it. THE REMAINING HOLE IS WRITTEN DOWN: a bold listing SPLIT ACROSS TWO
        # LINES, neither carrying them all, still passes. The README Part W notice carries that residue.
        $bound = New-Object System.Collections.Generic.List[string]
        for ($i = $start; $i -lt $end; $i++) {
            $t = $lines[$i]
            if ($t.IndexOf($key, [System.StringComparison]::Ordinal) -ge 0) { continue }
            if (@($marks).Count -gt 1) {
                $all = $true
                foreach ($m2 in $marks) {
                    if ($t.IndexOf($m2, [System.StringComparison]::Ordinal) -lt 0) { $all = $false; break }
                }
                if ($all) { continue }
            }
            [void]$bound.Add($t)
        }
        $n = 0
        foreach ($m in $marks) {
            $needle = '**`' + $m + '`**'
            $hit = 0
            foreach ($t in $bound) {
                if ($t.IndexOf($needle, [System.StringComparison]::Ordinal) -ge 0) { $hit = 1; break }
            }
            $n += $hit
        }
        return $n
    }
    # fixture -- one marker sits in the declaration's own section, the other in a DIFFERENT section.
    # With the section window the answer is 1; if the window regresses to file-wide it becomes 2 and
    # `W22` reddens (a control that does not redden when the judgement is broken is not a control).
    if (PartOn 'W') {
    $MK_FIX = Join-Path $SBX 'marks-crosssection.md'
    [System.IO.File]::WriteAllLines($MK_FIX, [string[]]@(
        '## Sec A',
        '- `zzz-mk:` `zzz-m1` `zzz-m2`',
        'uses **`zzz-m1`** in its own section',
        '## Sec B',
        'uses **`zzz-m2`** in a different section'))
    # second fixture -- a section AHEAD of the declaration cites the key IN PROSE and carries both
    # markers; the bullet declaration sits in a later section that uses only one. With the declaration
    # anchor the answer is 1; if the anchor regresses to "first mention" the window moves ahead and it
    # becomes 2 -- `W23` bites that regression.
    $MK_FIX2 = Join-Path $SBX 'marks-citeahead.md'
    [System.IO.File]::WriteAllLines($MK_FIX2, [string[]]@(
        '## Sec A',
        'the `zzz-mk:` list is cited here in prose',
        'and it names **`zzz-m1`** and **`zzz-m2`** on this line',
        '## Sec B',
        '- `zzz-mk:` `zzz-m1` `zzz-m2`',
        'uses **`zzz-m1`** in the declaration section'))
    # third fixture -- the declaration's OWN section carries a PLAIN-BACKTICK line, and the boundary
    # sentence belongs to the OTHER marker. THE PLAIN LINE CARRIES ONLY ONE MARKER: carrying them all
    # would trip the listing filter first, the bold requirement would stop deciding, and this fixture
    # would be a DEAD control (M62 review round 3 measured exactly that -- with the bold requirement
    # deleted both copies stayed fully green). With the bold-span predicate the answer is 1; regress to
    # "the token appears" and it becomes 2 -- `W24` bites that. This is the exact shape round 2s
    # blocking finding took in the real tree.
    $MK_FIX3 = Join-Path $SBX 'marks-plainlist.md'
    [System.IO.File]::WriteAllLines($MK_FIX3, [string[]]@(
        '## Sec A',
        '- `zzz-mk:` `zzz-m1` `zzz-m2`',
        'the markers are `zzz-m2` in a plain list',
        'uses **`zzz-m1`** as a boundary sentence'))
    # fourth fixture -- the listing is BOLD and carries EVERY declared marker. With the listing filter
    # the answer is 1; drop the filter and it becomes 2 -- `W25` bites that.
    $MK_FIX4 = Join-Path $SBX 'marks-boldlist.md'
    [System.IO.File]::WriteAllLines($MK_FIX4, [string[]]@(
        '## Sec A',
        '- `zzz-mk:` `zzz-m1` `zzz-m2`',
        'the markers are **`zzz-m1`** and **`zzz-m2`** on one line',
        'uses **`zzz-m1`** as a boundary sentence'))
    # (W2) extraction positive-control -- with no co-term the binds below run on the FALLBACK token and
    # all redden; this case separates "the declaration is gone" from "a seat lost the co-term".
    Chk "W2: co-term extraction positive-control" $(if ($SCOPE_ALIAS -ne 'zzz-scope-decl-unset') { 'ok' } else { 'no' }) 'ok'
    # (W3) MAIN CHECK -- the co-term lives in conventions + review SKILL + impl template (three-way
    # bind, same layer as E2/E5).
    Chk "W3: scope co-term ($SCOPE_ALIAS) in all four files" (ScopeAll $SCOPE_ALIAS) 'yes'
    # (W4-W6) EACH SEAT IS ALSO ASKED SEPARATELY -- with only the conjunction, losing one seat hides
    # WHICH seat died (Part E keeps the three-file bind and the per-seat assertions together in
    # `E10`/`E11`). The convention side is asked for its DEFINITION line; the two restatement sites are
    # asked for a BACKTICKED token, which separates a restatement from prose that merely says the word.
    Chk "W4: the convention has exactly one definition line for that co-term" ([string](ScopeDefn $SCOPE_ALIAS)) '1'
    Chk "W5: review SKILL carries the co-term as a backticked token" (ScopeTok $REV_SKILL $SCOPE_ALIAS) 'yes'
    Chk "W6: impl template carries the co-term as a backticked token" (ScopeTok $IMPL_TPL $SCOPE_ALIAS) 'yes'
    # (W30) PER-SITE ASSERTION FOR THE THIRD RESTATEMENT SITE (M63). Widening only the combination
    # (`W3`) hides WHICH site died -- the same judgement `W4`-`W6` record for the first three.
    Chk "W30: review template carries the co-term as a backticked token" (ScopeTok $REV_TPL $SCOPE_ALIAS) 'yes'
    # (W8) marker extraction positive-control -- at 0 the check below would pass VACUOUSLY as 0 == 0.
    Chk "W8: boundary-marker extraction positive-control (>0)" $(if ($NSCM -gt 0) { 'ok' } else { 'no' }) 'ok'
    # (W9) MAIN CHECK -- every declared boundary marker is really used inside the declaration section.
    Chk "W9: every boundary marker is used inside the declaration section" ([string](MarksUsedIn $CONV $SCOPE_LIM_KEY $SCOPE_MARKS)) ([string]$NSCM)
    # (W22) FIXTURE CONTROL -- does the judgement really use the section window? One of the two markers
    # sits outside the declaration's section, so the section window answers 1 and a file-wide regression
    # answers 2. A control that does not redden when the judgement is broken is not a control.
    # WHY THE BASELINE IS CONSTANT: the only thing read is the ONE fixture file this part just
    # wrote, so the value cannot move when artifacts are added or removed (the absolute-value
    # exception `control-form:` allows -- same reason as `W12` / `W18`).
    Chk "W22: fixture control -- a marker used in another section does not count" ([string](MarksUsedIn $MK_FIX 'zzz-mk:' @('zzz-m1', 'zzz-m2'))) '1' 
    # (W23) ADVERSARIAL CONTROL -- is the window anchored on the DECLARATION LINE or on the first
    # mention of the key? A section ahead cites the key in prose and carries both markers, so the
    # answer is 2 under a first-mention anchor and 1 under the declaration anchor. That is exactly
    # where round 1 was vacuous. The baseline is constant for the same reason as `W22`.
    Chk "W23: adversarial control -- a key cited in an earlier section does not move the window" ([string](MarksUsedIn $MK_FIX2 'zzz-mk:' @('zzz-m1', 'zzz-m2'))) '1'
    # (W24) ADVERSARIAL CONTROL -- is the predicate "the token appears" or "used as a boundary sentence"?
    # The declaration's own section carries a plain-backtick listing of both markers while only one has a
    # bold use, so the answer is 2 under the token predicate and 1 under the bold-span predicate. That is
    # exactly where round 2 was vacuous. The baseline is constant for the same reason as `W22`.
    Chk "W24: adversarial control -- a plain listing in the same section does not count" ([string](MarksUsedIn $MK_FIX3 'zzz-mk:' @('zzz-m1', 'zzz-m2'))) '1'
    # (W25) ADVERSARIAL CONTROL -- a BOLD listing that carries EVERY declared marker must not count
    # either; drop the listing filter and this becomes 2. `W24` asks the boldness axis, `W25` the
    # carries-them-all axis. The baseline is constant for the same reason as `W22`.
    Chk "W25: adversarial control -- a bold listing carrying every marker does not count" ([string](MarksUsedIn $MK_FIX4 'zzz-mk:' @('zzz-m1', 'zzz-m2'))) '1'
    # negative control -- a bogus co-term must not be in the convention (same shape as Part E's -bogus).
    Chk "W165: control -- conventions has no bogus scope co-term" (HasToken $CONV ($SCOPE_ALIAS + '-bogus')) 'no'
    # cross control -- scope declaration is a review/impl-report asset, so the milestone template has none.
    Chk "W166: control -- milestone template has no scope co-term" (HasToken $MS_TPL $SCOPE_ALIAS) 'no'
    # (W12) WIRING -- the bind really uses the co-term it is HANDED. Without it `ScopeAll` could ignore
    # its argument and `W3` would stay green (same shape as `V32`; the token is in no file, so the
    # baseline is constant by construction).
    Chk "W12: wiring -- another co-term does not satisfy the bind" (ScopeAll 'zzz-other-scope') 'no'
    # (W13-W18 / M62-T03) where a measurement is FORGED BY A CACHE OR A SKIP. Part U bites the ORDER,
    # and even with the order kept, a build system that marks a task UP-TO-DATE makes only "the command
    # ran" true while the VALUE comes from an OLD TREE (measured twice externally -- Gradle `test`
    # turned a three-month-old XML into "the last measurement"). The convention plants one more co-term
    # there, so this binds it in the same shape. The layer is TWO SEATS (convention = definition, impl
    # skill = procedure); a report-template slot would only add a duplicated declaration (`E6`/`E9`
    # write that same judgement).
    $MC_KEY = 'measure-cache:'
    $MC_ALIAS = ''
    $mcTail = DeclTail $CONV $MC_KEY
    if ($null -ne $mcTail) {
        # split width pinned for the same reason as the scope co-term above (`W27` forbids the rest).
        $mcA = @($mcTail -split '[ \t]+' | Where-Object { $_ -ne '' })
        if ($mcA.Count -gt 0) { $MC_ALIAS = $mcA[0] }
    }
    if ($MC_ALIAS -eq '') { $MC_ALIAS = 'zzz-measure-cache-unset' }
    # (W14) extraction positive-control -- same reason as `W2` (running on the fallback hides the cause).
    Chk "W14: cache co-term extraction positive-control" $(if ($MC_ALIAS -ne 'zzz-measure-cache-unset') { 'ok' } else { 'no' }) 'ok'
    # (W16/W17) MAIN CHECK -- W15 (co-term in convention AND impl skill) retired in M92 as retire-subsumed by W17. Each seat is
    # also asked on its own: the convention for its DEFINITION line, the skill for a BACKTICKED token
    # (same division of layers as `W4`-`W6`).
    Chk "W16: the convention has exactly one definition line for the cache co-term" ([string](ScopeDefn $MC_ALIAS)) '1'
    Chk "W17: impl SKILL carries the cache co-term as a backticked token" (ScopeTok $IMPL_SKILL $MC_ALIAS) 'yes'
    # negative control / cross control -- same shape as the two above (discrimination / asset boundary).
    Chk "W167: control -- conventions has no bogus cache co-term" (HasToken $CONV ($MC_ALIAS + '-bogus')) 'no'
    Chk "W168: control -- milestone template has no cache co-term" (HasToken $MS_TPL $MC_ALIAS) 'no'
    # (W18) WIRING -- same shape as `W12` (it reads only the token it is handed, which is in no file).
    Chk "W18: wiring -- another cache co-term does not satisfy the bind" (InBoth 'zzz-other-cache' $CONV $IMPL_SKILL) 'no'
    # (W19-W21 / M62-T04) does the artifact write WHAT THE PASS COVERS for `fleet-verify`? Externally,
    # the hook's smoke step sat EMPTY and the run still passed, and that pass read as "the integration
    # is verified". The convention declares three markers, so this bites them with the SAME MECHANISM as
    # `W7`-`W9` (markers are declared in the convention, the runner only reads -- no Hangul literals).
    # The prose of the skill is not judged here; that layer belongs to review.
    $VS_KEY = 'verify-scope:'
    $VS_MARKS = @(MarkersOf $VS_KEY)
    $NVSM = $VS_MARKS.Count
    # (W20) extraction positive-control -- at 0 the check below would pass VACUOUSLY (same as `W8`).
    Chk "W20: verify-scope marker extraction positive-control (>0)" $(if ($NVSM -gt 0) { 'ok' } else { 'no' }) 'ok'
    # (W21) MAIN CHECK -- every declared marker is really used outside the declaration line.
    Chk "W21: every verify-scope marker is used inside the declaration section" ([string](MarksUsedIn $CONV $VS_KEY $VS_MARKS)) ([string]$NVSM)
    # (W26-W27) the SEPARATOR IN THE TAIL is pinned for the two co-term keys this part introduced, which
    # is M42's prescription (`I10`-`I13`, same helper) inherited here. When the two copies split the tail
    # at different widths, one invisible character (NBSP, TAB) reddens ONE copy only and the totals
    # disagree over a tree neither copy calls broken -- measured. Forbidding the character makes that
    # split reach BOTH axes at once. `I12`/`I13` already prove the ban is not vacuous, so no new fixture.
    # (W49-W57 / M65) EVIDENCE FOR A STRUCTURAL-INFEASIBILITY CLAIM -- the co-term in the opposite
    # direction of `scope-decl:`. Layer, restatement sites and mechanism match `W1`-`W6` / `W12` / `W26`,
    # so this calls THE SAME HELPERS (`ScopeAll` / `ScopeDefn` / `ScopeTok` / `BadSeps`). Sharing rests
    # on the FACT that the convention names the same restatement list for both co-terms -- if only one
    # list grows, the sharing is wrong; split the helpers then and fix this comment and the convention
    # sentence in the same edit. The fallback is pinned the same way as `W2` (an empty value would make
    # a two-character backticked needle that matches anything).
    $INF_KEY = 'infeasible-decl:'
    $INF_ALIAS = ''
    $infTail = DeclTail $CONV $INF_KEY
    if ($null -ne $infTail) {
        # split width pinned to the .sh twin's awk default FS (space and tab) -- same reason as `W26`.
        $infA = @($infTail -split '[ \t]+' | Where-Object { $_ -ne '' })
        if ($infA.Count -gt 0) { $INF_ALIAS = $infA[0] }
    }
    if ($INF_ALIAS -eq '') { $INF_ALIAS = 'zzz-infeasible-decl-unset' }
    Chk "W50: infeasibility co-term extraction positive-control" $(if ($INF_ALIAS -ne 'zzz-infeasible-decl-unset') { 'ok' } else { 'no' }) 'ok'
    # (W51) MAIN CHECK -- the convention plus the three restatement sites, a four-file bind (same helper as `W3`).
    Chk "W51: infeasibility co-term ($INF_ALIAS) in all four files" (ScopeAll $INF_ALIAS) 'yes'
    # (W52-W55) EACH SEAT IS ALSO ASKED -- with only the bind, which seat died is hidden (same as `W4`-`W6` / `W30`).
    Chk "W52: the convention has exactly one definition line for the infeasibility co-term" ([string](ScopeDefn $INF_ALIAS)) '1'
    Chk "W53: review SKILL carries the infeasibility co-term as a backticked token" (ScopeTok $REV_SKILL $INF_ALIAS) 'yes'
    Chk "W54: impl template carries the infeasibility co-term as a backticked token" (ScopeTok $IMPL_TPL $INF_ALIAS) 'yes'
    Chk "W55: review template carries the infeasibility co-term as a backticked token" (ScopeTok $REV_TPL $INF_ALIAS) 'yes'
    # (W56) WIRING -- same shape as `W12` (it reads only the token it is handed, which is in no file, so the
    # baseline is CONSTANT BY CONSTRUCTION).
    Chk "W56: wiring -- another infeasibility co-term does not satisfy the bind" (ScopeAll 'zzz-other-infeasible') 'no'
    # (W57) tail separator -- same helper and reason as `W26`.
    # (W58-W66 / M66) BRANCHES OF A CLAIM THAT LEANS ON ANOTHER PROCEDURE -- the third co-term in the same
    # layer as `scope-decl:` / `infeasible-decl:`; its restatement sites are the same three, so it calls THE
    # SAME HELPERS (the reason and the breaking condition are those in the `W49` comment). Whether a sentence
    # IS such a claim is not asked here -- the convention puts that judgement in the review's list check.
    $LEAN_KEY = 'lean-decl:'
    $LEAN_ALIAS = ''
    $leanTail = DeclTail $CONV $LEAN_KEY
    if ($null -ne $leanTail) {
        $leanA = @($leanTail -split '[ \t]+' | Where-Object { $_ -ne '' })
        if ($leanA.Count -gt 0) { $LEAN_ALIAS = $leanA[0] }
    }
    if ($LEAN_ALIAS -eq '') { $LEAN_ALIAS = 'zzz-lean-decl-unset' }
    Chk "W59: leaning-claim co-term extraction positive-control" $(if ($LEAN_ALIAS -ne 'zzz-lean-decl-unset') { 'ok' } else { 'no' }) 'ok'
    # (W60) MAIN CHECK -- the convention plus the three restatement sites (same helper as `W3` / `W51`).
    Chk "W60: leaning-claim co-term ($LEAN_ALIAS) in all four files" (ScopeAll $LEAN_ALIAS) 'yes'
    # (W61-W64) EACH SEAT IS ALSO ASKED (same judgement as `W52`-`W55`).
    Chk "W61: the convention has exactly one definition line for the leaning-claim co-term" ([string](ScopeDefn $LEAN_ALIAS)) '1'
    Chk "W62: review SKILL carries the leaning-claim co-term as a backticked token" (ScopeTok $REV_SKILL $LEAN_ALIAS) 'yes'
    Chk "W63: impl template carries the leaning-claim co-term as a backticked token" (ScopeTok $IMPL_TPL $LEAN_ALIAS) 'yes'
    Chk "W64: review template carries the leaning-claim co-term as a backticked token" (ScopeTok $REV_TPL $LEAN_ALIAS) 'yes'
    # (W65) WIRING -- same shape as `W12` / `W56` (the token handed in is in no file, so the baseline is
    # CONSTANT BY CONSTRUCTION).
    Chk "W65: wiring -- another leaning-claim co-term does not satisfy the bind" (ScopeAll 'zzz-other-lean') 'no'
    # (W67-W72 / M66) SCAN POSITIVE CONTROL -- the co-term in the convention's release build-output section and
    # ONE restatement site (`skills/release/SKILL.md`). With one site a bind would duplicate the per-site check,
    # so only the definition line (`W69`) and the site token (`W70`) are asked. Here the release-skill token is
    # found FILE-WIDE; co-presence with the step anchor in one item window is asked separately by `W82` (M68; `W81` retired in M92 as subsumed by `W82`).
    $SCAN_KEY = 'scan-control:'
    $SCAN_ALIAS = ''
    $scanTail = DeclTail $CONV $SCAN_KEY
    if ($null -ne $scanTail) {
        $scanA = @($scanTail -split '[ \t]+' | Where-Object { $_ -ne '' })
        if ($scanA.Count -gt 0) { $SCAN_ALIAS = $scanA[0] }
    }
    if ($SCAN_ALIAS -eq '') { $SCAN_ALIAS = 'zzz-scan-control-unset' }
    Chk "W68: scan positive-control co-term extraction positive-control" $(if ($SCAN_ALIAS -ne 'zzz-scan-control-unset') { 'ok' } else { 'no' }) 'ok'
    Chk "W69: the convention has exactly one definition line for the scan positive-control co-term" ([string](ScopeDefn $SCAN_ALIAS)) '1'
    Chk "W70: release SKILL carries the scan positive-control co-term as a backticked token" (ScopeTok $REL_SKILL $SCAN_ALIAS) 'yes'
    # (W71) WIRING -- a token found in no file must give `no`; without this case `ScopeTok` could ignore its
    # argument and `W70` would stay green (baseline constant by construction -- same shape as `W12`).
    Chk "W71: wiring -- another scan positive-control co-term is not in release SKILL" (ScopeTok $REL_SKILL 'zzz-other-scan') 'no'
    # (W73-W78 / M67) ABSENT JOB UNJUDGED -- the co-term in the convention's measurement-allocation block
    # (`absent-job:`) and ONE restatement site (the pr-mode finalize bullet of `skills/release/SKILL.md`).
    # Same layer and shape as `W67`-`W72`. With one site a bind would duplicate the per-site check, so only
    # the definition line (`W75`) and the site token (`W76`) are asked. Here the release-skill token is found
    # FILE-WIDE; co-presence with the step anchor in one item window is asked separately by `W88` (M68; `W87` retired in M92 as subsumed by `W88`).
    # Whether finalize actually walked that branch is procedure and is not asked.
    $ABSENT_KEY = 'absent-job:'
    $ABSENT_ALIAS = ''
    $absentTail = DeclTail $CONV $ABSENT_KEY
    if ($null -ne $absentTail) {
        $absentA = @($absentTail -split '[ \t]+' | Where-Object { $_ -ne '' })
        if ($absentA.Count -gt 0) { $ABSENT_ALIAS = $absentA[0] }
    }
    if ($ABSENT_ALIAS -eq '') { $ABSENT_ALIAS = 'zzz-absent-job-unset' }
    Chk "W74: absent-job co-term extraction positive-control" $(if ($ABSENT_ALIAS -ne 'zzz-absent-job-unset') { 'ok' } else { 'no' }) 'ok'
    Chk "W75: the convention has exactly one definition line for the absent-job co-term" ([string](ScopeDefn $ABSENT_ALIAS)) '1'
    Chk "W76: release SKILL carries the absent-job co-term as a backticked token" (ScopeTok $REL_SKILL $ABSENT_ALIAS) 'yes'
    # (W77) WIRING -- a token found in no file must give `no`; without this case `ScopeTok` could ignore its
    # argument and `W76` would stay green (baseline constant by construction -- same shape as `W71`).
    Chk "W77: wiring -- another absent-job co-term is not in release SKILL" (ScopeTok $REL_SKILL 'zzz-other-absent') 'no'
    # (W79-W90 / M68) STEP WINDOW -- the two co-term tokens above must sit in the SAME ITEM WINDOW as an anchor
    # naming their step, not merely somewhere in the file. The window is the SUBTREE OF THE INNERMOST LIST ITEM
    # holding the token (from the item line through the following lines indented deeper; blank lines do not
    # cut it). It does NOT share the Part N `FloorHitsIn` window (the subtree of the TOP-LEVEL item): with that
    # definition the whole publish-branch item is one window and a token moved to the `open` sub-bullet stays
    # green (M68-T01 measurement). `W70`/`W76` (file-wide co-presence) stay -- deleting a token must still go red
    # even if the window verdict breaks. The anchor value may hold spaces, so the FIRST BACKTICK SEGMENT of the
    # declaration tail is read (same shape as `FloorMarks`).
    function AnchorOf([string]$key) {
        $t = DeclTail $CONV $key
        if ($null -eq $t) { return '' }
        $p = $t.Split([char]96)
        if ($p.Count -ge 3 -and $p[1] -ne '') { return $p[1] }
        return ''
    }
    function WinIndent([string]$s) { $n = 0; while ($n -lt $s.Length -and $s[$n] -eq ' ') { $n++ }; return $n }
    function WinIsItem([string]$s) {
        $r = $s.Substring((WinIndent $s))
        return ($r.StartsWith('- ', [System.StringComparison]::Ordinal) -or ($r -match '^[0-9]+\. '))
    }
    function ItemWinProbe([string]$path, [string]$tok, [string]$anc) {
        # -> "<anchor in window yes|no> <anchor lines in file> <anchor lines in window>". Walk up from the token's
        # FIRST line to the nearest item line such that every non-blank line down to the token is deeper; the
        # window ends right before the next non-blank line indented the same or shallower. Spaces only count
        # as indentation; ReadAllLines already drops the CR (the twin strips it explicitly).
        $lines = @()
        if (Test-Path -LiteralPath $path) { $lines = @([System.IO.File]::ReadAllLines($path)) }
        $needle = [string][char]96 + $tok + [string][char]96
        $tl = -1
        for ($i = 0; $i -lt $lines.Count; $i++) {
            if ($lines[$i].IndexOf($needle, [System.StringComparison]::Ordinal) -ge 0) { $tl = $i; break }
        }
        $ws = -1; $we = -1
        if ($tl -ge 0) {
            for ($k = $tl; $k -ge 0; $k--) {
                if ($lines[$k] -eq '' -or -not (WinIsItem $lines[$k])) { continue }
                $d = WinIndent $lines[$k]; $ok = $true
                for ($j = $k + 1; $j -le $tl; $j++) {
                    if ($lines[$j] -ne '' -and (WinIndent $lines[$j]) -le $d) { $ok = $false; break }
                }
                if ($ok) {
                    $ws = $k; $we = $k
                    for ($j = $k + 1; $j -lt $lines.Count; $j++) {
                        if ($lines[$j] -eq '') { continue }
                        if ((WinIndent $lines[$j]) -le $d) { break }
                        $we = $j
                    }
                    break
                }
            }
        }
        $na = 0; $nin = 0
        for ($i = 0; $i -lt $lines.Count; $i++) {
            if ($lines[$i].IndexOf($anc, [System.StringComparison]::Ordinal) -ge 0) {
                $na++
                if ($ws -ge 0 -and $i -ge $ws -and $i -le $we) { $nin++ }
            }
        }
        $yn = 'no'; if ($nin -gt 0) { $yn = 'yes' }
        return ('{0} {1} {2}' -f $yn, $na, $nin)
    }
    function WinUnique([string]$probe) {
        $f = $probe.Split(' ')
        if ([int]$f[1] -gt 0 -and [int]$f[1] -eq [int]$f[2]) { return 'ok' }
        return 'no'
    }
    $SCAN_ANCHOR = AnchorOf 'scan-control-anchor:'
    if ($SCAN_ANCHOR -eq '') { $SCAN_ANCHOR = 'zzz-scan-anchor-unset' }
    $ABSENT_ANCHOR = AnchorOf 'absent-job-anchor:'
    if ($ABSENT_ANCHOR -eq '') { $ABSENT_ANCHOR = 'zzz-absent-anchor-unset' }
    $scanWin = ItemWinProbe $REL_SKILL $SCAN_ALIAS $SCAN_ANCHOR
    $absentWin = ItemWinProbe $REL_SKILL $ABSENT_ALIAS $ABSENT_ANCHOR
    # (W83/W89) FIXTURE CONTROLS -- a fixture carrying the anchor BOTH above the token item (on its parent line)
    # and below it (on the next sibling item) is fed to the SAME helper. It reads `no` only when the window is
    # exactly the token item, so these two go red if the helper (1) stops cutting windows and treats the whole file
    # as one, (2) widens the window to the TOP-LEVEL item subtree -- a regression to the Part N definition -- or
    # (3) loses the window END boundary. The M68 review measured all three slipping through the earlier fixture.
    # STILL UNCOVERED: the depth guard that picks the window head (the `ok` loop skipping items that do not hold
    # the token) is walked by no fixture -- removing it kept the full run green. It needs a new fixture; deferred.
    $u8w = New-Object System.Text.UTF8Encoding($false)
    $bq = [string][char]96
    $winFxScan = Join-Path $sbx 'winfx_scan.md'
    [System.IO.File]::WriteAllText($winFxScan, ('1. step ' + $SCAN_ANCHOR + "`n   - a " + $bq + $SCAN_ALIAS + $bq + "`n   - b " + $SCAN_ANCHOR + "`n"), $u8w)
    $winFxAbsent = Join-Path $sbx 'winfx_absent.md'
    [System.IO.File]::WriteAllText($winFxAbsent, ('1. step ' + $ABSENT_ANCHOR + "`n   - a " + $bq + $ABSENT_ALIAS + $bq + "`n   - b " + $ABSENT_ANCHOR + "`n"), $u8w)
    Chk "W80: scan step anchor extraction positive-control" $(if ($SCAN_ANCHOR -ne 'zzz-scan-anchor-unset') { 'ok' } else { 'no' }) 'ok'
    Chk "W82: the scan step anchor appears in the file only inside that window" (WinUnique $scanWin) 'ok'
    Chk "W83: control -- a scan token in an item window without the anchor is caught" ((ItemWinProbe $winFxScan $SCAN_ALIAS $SCAN_ANCHOR).Split(' ')[0]) 'no'
    Chk "W86: absent-job step anchor extraction positive-control" $(if ($ABSENT_ANCHOR -ne 'zzz-absent-anchor-unset') { 'ok' } else { 'no' }) 'ok'
    Chk "W88: the absent-job step anchor appears in the file only inside that window" (WinUnique $absentWin) 'ok'
    Chk "W89: control -- an absent-job token in an item window without the anchor is caught" ((ItemWinProbe $winFxAbsent $ABSENT_ALIAS $ABSENT_ANCHOR).Split(' ')[0]) 'no'
    # (W91-W98 / M70) LIFECYCLE STATE TABLE FOR NEW JUDGEMENTS -- the co-term of the convention's subsection and
    # its two restatement sites (impl SKILL, impl template). Same shape as `lean-decl:` (W58-W66) but a different
    # site set, so the three-file join uses InAllThree. Whether the table covers every state and whether the
    # measurement really ran are not asked (the convention puts them in the review's layer).
    $LIFE_KEY = 'lifecycle-decl:'
    $LIFE_ALIAS = ''
    $lifeTail = DeclTail $CONV $LIFE_KEY
    if ($null -ne $lifeTail) {
        $lifeA = @($lifeTail -split '[ \t]+' | Where-Object { $_ -ne '' })
        if ($lifeA.Count -gt 0) { $LIFE_ALIAS = $lifeA[0] }
    }
    if ($LIFE_ALIAS -eq '') { $LIFE_ALIAS = 'zzz-lifecycle-decl-unset' }
    Chk "W92: lifecycle co-term extraction positive-control" $(if ($LIFE_ALIAS -ne 'zzz-lifecycle-decl-unset') { 'ok' } else { 'no' }) 'ok'
    Chk "W94: the convention has exactly one definition line for the lifecycle co-term" (ScopeDefn $LIFE_ALIAS) '1'
    Chk "W95: impl SKILL carries the lifecycle co-term as a backtick token" (ScopeTok $IMPL_SKILL $LIFE_ALIAS) 'yes'
    Chk "W96: impl template carries the lifecycle co-term as a backtick token" (ScopeTok $IMPL_TPL $LIFE_ALIAS) 'yes'
    # (W97) WIRING -- same shape as W65 (the given token is in no file, so the baseline is structurally constant).
    Chk "W97: wiring -- another lifecycle co-term breaks the join" (InAllThree 'zzz-other-lifecycle' $CONV $IMPL_SKILL $IMPL_TPL) 'no'
    # (W99-W110 / M71) TRANSITION TABLE -- the same subsection now derives the state list from the TRANSITIONS of the
    # skill flow instead of a hand-grown enumeration. Each transition has one declaration line (`tr-...:`) whose tail
    # carries the source file in its first backtick segment and an anchor inside that file in its second. The state
    # list cites transitions inside an ASCII marker block. Four things are bitten: uniqueness of each transition's
    # declaration, the anchor sitting on EXACTLY ONE line, COVERAGE (every transition is cited) and ORPHAN citations (not in the
    # table). NOT asked: whether the table covers every skill branch, whether an anchor sits inside its branch sentence,
    # whether the per-judgement GRID was walked, and whether an impl report's table covers the list and the grid -- the
    # convention puts all four in the review's layer.
    # The helpers take the convention file and root as arguments so the fixture controls below feed the SAME helpers.
    $LTR_KEY = 'lifecycle-transitions:'
    function LtrIds($conv) {
        $tail = DeclTail $conv $LTR_KEY
        if ($null -eq $tail) { return @() }
        return @(($tail -replace '[`*]', '') -split ' ' | Where-Object { $_ -ne '' })
    }
    function LtrSeg($conv, [string]$id, [int]$n) {
        # n-th backtick segment of the transition's declaration tail (awk a[2n] in the .sh twin), '' when absent.
        $tail = DeclTail $conv ($id + ':')
        if ($null -eq $tail) { return '' }
        $a = $tail.Split([char]96)
        if ($a.Count -ge (2 * $n + 1) -and $a[2 * $n - 1] -ne '') { return $a[2 * $n - 1] }
        return ''
    }
    function LtrDup($conv) {
        $n = 0
        foreach ($t in @(LtrIds $conv)) { if ((DeclCount $conv ($t + ':')) -ne '1') { $n++ } }
        return [string]$n
    }
    function LtrAnchorMissing($conv, $root) {
        # A transition with no declaration line is not counted here -- LtrDup bites that (one defect, one case).
        # EXACTLY ONE LINE, not "present" (M71 review round 0 blocker 1): with presence only, an anchor that occurs on
        # several lines stayed green after its branch was deleted (the `pr` create branch went, the operations note kept
        # the same token). Lines are counted the way the .sh twin's `grep -cF` counts them.
        $n = 0
        foreach ($t in @(LtrIds $conv)) {
            if ([int](DeclCount $conv ($t + ':')) -lt 1) { continue }
            $p = LtrSeg $conv $t 1; $a = LtrSeg $conv $t 2
            $ok = $false
            if ($p -ne '' -and $a -ne '') {
                $f = Join-Path $root $p
                if (Test-Path -LiteralPath $f -PathType Leaf) {
                    $raw = ReadUtf8 $f
                    if ($null -ne $raw) {
                        $hits = @($raw -split "`r?`n" | Where-Object { $_.IndexOf($a, [System.StringComparison]::Ordinal) -ge 0 }).Count
                        if ($hits -eq 1) { $ok = $true }
                    }
                }
            }
            if (-not $ok) { $n++ }
        }
        return [string]$n
    }
    function LtrCited($conv) {
        # A citation is a run of [a-z0-9-] starting with `tr-` -- the .sh twin gets the same tokens with `tr -c`.
        $raw = ReadUtf8 $conv
        if ($null -eq $raw) { return @() }
        $on = $false
        $sb = New-Object System.Text.StringBuilder
        foreach ($l in ($raw -split "`r?`n")) {
            if ($l.Contains('<!-- lifecycle-states:start -->')) { $on = $true; continue }
            if ($l.Contains('<!-- lifecycle-states:end -->')) { $on = $false; continue }
            if ($on) { [void]$sb.Append($l).Append("`n") }
        }
        $set = New-Object 'System.Collections.Generic.SortedSet[string]' ([System.StringComparer]::Ordinal)
        foreach ($m in [regex]::Matches($sb.ToString(), '[a-z0-9-]+')) {
            if ($m.Value.StartsWith('tr-', [System.StringComparison]::Ordinal)) { [void]$set.Add($m.Value) }
        }
        return @($set)
    }
    function LtrUncovered($conv) {
        $c = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
        foreach ($x in @(LtrCited $conv)) { [void]$c.Add($x) }
        $n = 0
        foreach ($t in @(LtrIds $conv)) { if (-not $c.Contains($t)) { $n++ } }
        return [string]$n
    }
    function LtrOrphans($conv) {
        $d = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::Ordinal)
        foreach ($x in @(LtrIds $conv)) { [void]$d.Add($x) }
        $n = 0
        foreach ($t in @(LtrCited $conv)) { if (-not $d.Contains($t)) { $n++ } }
        return [string]$n
    }
    function LtrMarkLines($conv, [string]$mark) {
        $raw = ReadUtf8 $conv
        if ($null -eq $raw) { return 0 }
        return @($raw -split "`r?`n" | Where-Object { $_.Contains($mark) }).Count
    }
    $nLtr = @(LtrIds $CONV).Count
    $nLci = @(LtrCited $CONV).Count
    $ltrMarks = '{0} {1}' -f (LtrMarkLines $CONV '<!-- lifecycle-states:start -->'), (LtrMarkLines $CONV '<!-- lifecycle-states:end -->')
    # (W108-W110) FIXTURE CONTROLS -- three transitions (`tr-fa`, `tr-fb`, `tr-fc`) are declared; the source file holds
    # `tr-fa`'s anchor on one line, `tr-fc`'s anchor on TWO lines and no `tr-fb` anchor. The state block cites `tr-fa`,
    # `tr-fc` and `tr-fzz`, which is not in the table. Anchors read 2 (one missing, one on two lines), coverage and
    # orphans read 1 -- turning a verdict into "always 0", reverting the anchor verdict to "present" (reads 1), or reading
    # the citations from the TABLE ITSELF (self-comparison -- always covered) goes red here. Only the fixture is read,
    # so the baseline is structurally constant.
    $ltrFx = Join-Path $sbx 'ltrfx'
    New-Item -ItemType Directory -Force -Path $ltrFx | Out-Null
    $ltrFxConv = Join-Path $ltrFx 'conv.md'
    [System.IO.File]::WriteAllText($ltrFxConv, ('  - ' + $bq + 'lifecycle-transitions:' + $bq + " tr-fa tr-fb tr-fc`n  - " + $bq + 'tr-fa:' + $bq + ' ' + $bq + 'sk.md' + $bq + ' ' + $bq + 'anc-a' + $bq + "`n  - " + $bq + 'tr-fb:' + $bq + ' ' + $bq + 'sk.md' + $bq + ' ' + $bq + 'anc-b' + $bq + "`n  - " + $bq + 'tr-fc:' + $bq + ' ' + $bq + 'sk.md' + $bq + ' ' + $bq + 'anc-c' + $bq + "`n<!-- lifecycle-states:start -->`n  - s1 " + $bq + 'tr-fa' + $bq + ' ' + $bq + 'tr-fc' + $bq + ' ' + $bq + 'tr-fzz' + $bq + "`n<!-- lifecycle-states:end -->`n"), $u8w)
    [System.IO.File]::WriteAllText((Join-Path $ltrFx 'sk.md'), "anc-a`nanc-c one`nanc-c two`n", $u8w)
    Chk "W100: transition extraction positive-control (>0)" $(if ($nLtr -gt 0) { 'ok' } else { 'no' }) 'ok'
    Chk "W102: transitions whose declaration line is not exactly one: 0" (LtrDup $CONV) '0'
    Chk "W103: transitions whose anchor is not on exactly one line of the source file: 0" (LtrAnchorMissing $CONV $ROOT) '0'
    Chk "W104: the state block markers each appear exactly once" $ltrMarks '1 1'
    Chk "W105: transition citation extraction positive-control (>0)" $(if ($nLci -gt 0) { 'ok' } else { 'no' }) 'ok'
    Chk "W106: transitions the state list does not cite: 0" (LtrUncovered $CONV) '0'
    Chk "W107: citations of transitions outside the table: 0" (LtrOrphans $CONV) '0'
    Chk "W108: control -- counts the fixture transitions whose anchor is missing or on two lines" (LtrAnchorMissing $ltrFxConv $ltrFx) '2'
    Chk "W109: control -- counts the fixture transition that is not cited" (LtrUncovered $ltrFxConv) '1'
    Chk "W110: control -- counts the fixture citation outside the table" (LtrOrphans $ltrFxConv) '1'
    # (W28-W29) the two MARKER keys get the same ban, for a different failure: `MarkersOf` is width-pinned
    # to one ASCII space in both copies, so a forbidden character there does NOT split the axes -- it
    # MERGES two markers into one token in BOTH, the declared count drops, and `W9`/`W21` compare the
    # smaller number to itself and pass. The positive controls (`W8`/`W20`) stay green because the count
    # is still above zero. An invisible character must not be able to retire a boundary marker.

    # (W111-W151 / M72, M73) DOES THE CYCLE START POINT READ THE REVIEW VERDICT. The no-argument start point
    # of /tide:cycle did not look at the verdict, so a "not possible" verdict went to a new milestone
    # (the accident state `st-fail-then-draft` in the state list) instead of rework, disagreeing with
    # /tide:status, which is the single source of that rule. Two ASCII tokens are coupled -- the
    # declaration of HOW the verdict is read (`review-report`) and the NAME of that disagreement
    # (`st-fail-then-draft`).
    #   Why the verdict words themselves are not the anchor: both already occurred several times in
    #   this skill before the M72 edit (3 and 7). A presence-only case stays green even if the whole
    #   branch is deleted -- a tautology, the class the checklist blocks with "already green proves
    #   nothing". `review-report` occurred zero times before the edit.
    #   W113 asks by WINDOW rather than file-wide for the same reason W82 exists -- keeping the
    #   pointer while moving the branch elsewhere leaves file-wide coexistence green.
    $CYC_SKILL = Join-Path $ROOT 'skills/cycle/SKILL.md'
    $SI_ROW_TOK = 'review-report'
    $ST_ACC_TOK = 'st-fail-then-draft'
    # (W111) extraction positive-control -- both ends must really exist in the convention, otherwise
    # the coupling below holds vacuously on empty tokens (same shape as W8/W20).
    $siRowN = @(Select-String -Path $CONV -SimpleMatch $SI_ROW_TOK).Count
    $stAccN = @(Select-String -Path $CONV -SimpleMatch $ST_ACC_TOK).Count
    Chk "W111: positive-control for the convention side of the verdict-read coupling" $(if ($siRowN -gt 0 -and $stAccN -gt 0) { 'ok' } else { 'no' }) 'ok'
    # (W112) retired in M92 as retire-subsumed by W113 (the window probe needs the pointer token, so no pointer reddens both).
    # (W113) main check -- that pointer and the accident-state name sit in the SAME item window.
    Chk "W113: verdict branch and accident state share one window" ((ItemWinProbe $CYC_SKILL $SI_ROW_TOK $ST_ACC_TOK).Split(' ')[0]) 'yes'
    # (W114) control -- a fixture with the anchor moved out of the window is caught (like W83/W89).
    $cycFxDir = Join-Path $SBX 'cycfx'
    if (-not (Test-Path $cycFxDir)) { New-Item -ItemType Directory -Path $cycFxDir | Out-Null }
    $cycFx = Join-Path $cycFxDir 'cycle.md'
    Set-Content -LiteralPath $cycFx -Encoding ascii -Value @(
        '- no argument',
        '  - report pair present -> split by verdict (`review-report` row)',
        '    - verdict ok -> milestone',
        '- another item at the same depth',
        '  - `st-fail-then-draft` moved out of the window')
    Chk "W114: control -- an accident-state anchor moved out of the window is caught" ((ItemWinProbe $cycFx $SI_ROW_TOK $ST_ACC_TOK).Split(' ')[0]) 'no'
    # (W115-W116) WHAT THE ADVERSARIAL MUTATION OPENED. Deleting the branch entirely and putting the
    # pointer and the accident state ON ONE LINE leaves the window check (W113) green -- a single line
    # is always inside its own window (measured in the M72 reversal R3: 116/0 green). So we also ask
    # that the accident state sit on a LINE OTHER THAN the pointer's. While the branch lives, the two
    # verdict values stand on their own lines under the pointer; fold the branch into one sentence and
    # that line is gone.
    #   Why not by indent (measured): the pointer is a CONTINUATION line of its item, so its indent
    #   equals that of the sibling items -- an indent test reddened on the real file during M72. The
    #   "other line" test is the minimal condition that separates this mutation, and W113 already asks
    #   whether they share a window. Both must pass for the branch to be alive.
    function InnerOnOtherLine([string]$path, [string]$outer, [string]$inner) {
        foreach ($ln in [System.IO.File]::ReadAllLines($path)) {
            if ($ln.Contains($inner) -and -not $ln.Contains($outer)) { return 'yes' }
        }
        return 'no'
    }
    Chk "W115: the accident state sits on a line other than the pointer's" (InnerOnOtherLine $CYC_SKILL $SI_ROW_TOK $ST_ACC_TOK) 'yes'
    # (W116) control -- the adversarial mutation promoted to a fixture. Both tokens on ONE line means
    # the branch is gone, so it must redden.
    $cycFlat = Join-Path $cycFxDir 'flat.md'
    Set-Content -LiteralPath $cycFlat -Encoding ascii -Value @(
        '- no argument',
        '  - report pair present -> milestone',
        '- the `review-report` row is how the verdict is read, and `st-fail-then-draft` is the mismatch')
    Chk "W116: control -- a flattened one-line mutation without the branch is caught" (InnerOnOtherLine $cycFlat $SI_ROW_TOK $ST_ACC_TOK) 'no'

    # (W117-W121, W127, W128, W131-W136 / M73) A BRANCH ITEM IS EXACTLY ONE LINE ASSEMBLED FROM THE DECLARATION
    # (`start-point-line`). M72 narrowed the seat it READ the destination from for four rounds (line -> item window
    # -> fixed phrase -> after the arrow, before the parenthesis); every narrowing opened the opposite direction, and
    # in round 3 a negation or a retrospective with no parenthesis inside the read seat was still 133/0 GREEN in
    # both copies (accepted as residual risk). M73 repeats the switch M61 made: instead of adding prohibitions it
    # asserts that the WHOLE item equals the expected line. The expected line is assembled from the convention's
    # `start-point-map:` declaration, so nothing is pinned in the runner. Explanations live in sibling items and
    # their MEANING is not asked (open boundary -- convention). The M72 "read seat" checks (W122-W126, W129, W130)
    # are retired (README).
    $STEP_WORD = Uni 0xB2E8,0xACC4,0xBD80,0xD130                        # dan-gye-bu-teo = "from the ... step"
    $ARROW = [string][char]0x2192
    $CYC_SEC_ANCHOR = Uni 0xC2DC,0xC791,0xC810,0x0020,0xD310,0xB2E8     # si-jak-jeom pan-dan = start-point decision
    $SPM_KEY = 'start-point-map:'
    $VERDICT_WORD = Uni 0xD310,0xC815                                   # pan-jeong = verdict
    $VERDICT_FAIL = Uni 0xBD88,0xAC00                                   # bul-ga    = not possible
    $VERDICT_OK = Uni 0xAC00,0xB2A5                                     # ga-neung  = possible
    $VERDICT_UNREAD = Uni 0xC77D,0xC9C0,0xBABB,0xD568                   # ilk-ji-mot-ham = cannot be read (map key)
    $KEY_FAIL = '- ' + $VERDICT_WORD + ' `' + $VERDICT_FAIL + '`'
    $KEY_OK = '- ' + $VERDICT_WORD + ' `' + $VERDICT_OK + '`'
    $KEY_UNREAD = '- **' + (Uni 0xD310,0xC815,0xC744,0x0020,0xC77D,0xC9C0,0x0020,0xBABB,0xD558,0xBA74) + '**'
    # (M95 / rf-106) the fourth branch -- verdict not-possible, but the impl report's rework round is larger than the review's
    # metric, so the rework is already done (declaration key "jae-jak-eop-kkeut"). Its head does not start with "- verdict `", so it
    # is never counted as a KEY_FAIL item -- a bold-phrase head like the unreadable branch.
    $VERDICT_REWORK = Uni 0xC7AC,0xC791,0xC5C5,0xB05D                    # jae-jak-eop-kkeut = rework done (map key)
    $bpK3Full = '**' + $VERDICT_WORD + ' `' + $VERDICT_FAIL + '`' + (Uni 0xC774,0xACE0,0x0020,0xC7AC,0xC791,0xC5C5,0xC774,0x0020,0xC774,0xBBF8,0x0020,0xB05D,0xB0AC,0xC73C,0xBA74) + '**'
    $KEY_REWORK = '- ' + $bpK3Full
    # (M95 round 1 / review minor 4) the third shape head is the WHOLE bold verdict head ("**verdict `") -- counting only the
    # rework-done head left a look-alike conflicting branch ("**verdict `not-possible` and {other condition}**") uncounted.
    $bpK3 = '**' + $VERDICT_WORD + ' `'
    $fpWs = [char[]]@([char]0x20, [char]0x09)   # space and tab only -- the sh copy strips exactly [ \t]
    function SecSpan([string]$path, [string]$anchor) {
        $out = New-Object System.Collections.Generic.List[string]
        $inside = $false
        foreach ($ln in [System.IO.File]::ReadAllLines($path)) {
            if ($ln.StartsWith('## ', [System.StringComparison]::Ordinal)) { $inside = $ln.Contains($anchor); continue }
            if ($inside) { $out.Add($ln) }
        }
        return $out
    }
    function SpmDest([string]$conv, [string]$key) {
        foreach ($tok in ((DeclTail $conv $SPM_KEY) -split ' ')) {
            $p = $tok.IndexOf('=')
            if ($p -gt 0 -and [string]::Equals($tok.Substring(0, $p), $key, [System.StringComparison]::Ordinal)) { return $tok.Substring($p + 1) }
        }
        return ''
    }
    function SpmPairs([string]$conv) {
        $c = 0
        foreach ($tok in ((DeclTail $conv $SPM_KEY) -split ' ')) { if ($tok.IndexOf('=') -gt 0) { $c++ } }
        return $c
    }
    function SpmLine([string]$conv, [string]$declKey, [string]$itemKey) {
        $d = SpmDest $conv $declKey
        if ($d -eq '') { return '' }
        return ($itemKey + ' ' + $ARROW + ' **' + $d + ' ' + $STEP_WORD + '**')
    }
    function FormProbe([string]$path, [string]$anchor, [string]$key, [string]$want) {
        # A line whose leading space/tab-stripped text STARTS with the key is a branch item. Depth is the count of
        # leading spaces; a following non-blank line that is deeper is a continuation of that item.
        $n = 0; $eq = 0; $cont = 0; $open = $false; $depth = 0
        foreach ($ln in (SecSpan $path $anchor)) {
            $t = $ln.TrimStart($fpWs)
            $d = $ln.Length - $ln.TrimStart(' ').Length
            if ($t.StartsWith($key, [System.StringComparison]::Ordinal)) {
                $n++; $open = $true; $depth = $d
                if ([string]::Equals($t, $want, [System.StringComparison]::Ordinal)) { $eq++ }
                continue
            }
            if ($open) {
                if ($t -eq '') { continue }
                if ($d -gt $depth) { $cont++; continue }
                $open = $false
            }
        }
        $same = if ($n -eq 1 -and $eq -eq 1) { 'yes' } else { 'no' }
        $hasCont = if ($cont -gt 0) { 'yes' } else { 'no' }
        return ('{0} {1} {2}' -f $n, $same, $hasCont)
    }
    # (W117) extraction positive-control -- an empty section makes the probes answer a vacuous "0 no no".
    $cycBrKey = '- ' + $VERDICT_WORD + ' `'
    $cycBrN = @(SecSpan $CYC_SKILL $CYC_SEC_ANCHOR | Where-Object { $_.Contains($cycBrKey) }).Count
    Chk "W117: positive-control for branch lines in the start-point section (>=2)" $(if ($cycBrN -ge 2) { 'ok' } else { 'no' }) 'ok'
    # (W127-W128) THE DECLARATION SIDE -- exactly one declaration line, and pairs actually extracted.
    Chk "W128: positive-control for declared pairs (>=3)" $(if ((SpmPairs $CONV) -ge 3) { 'ok' } else { 'no' }) 'ok'
    # (W118-W120) MAIN CHECKS -- is each branch item the one line assembled from the declaration: exactly one
    # item per key, byte-equal to the expected line, no continuation lines ("1 yes no").
    Chk "W118: the not-possible branch is the line assembled from the declaration" (DnLabel $SPF_KEY (FormProbe $CYC_SKILL $CYC_SEC_ANCHOR $KEY_FAIL (SpmLine $CONV $VERDICT_FAIL $KEY_FAIL))) (DnLabel $SPF_KEY '1 yes no')
    Chk "W119: the possible branch is the line assembled from the declaration" (DnLabel $SPF_KEY (FormProbe $CYC_SKILL $CYC_SEC_ANCHOR $KEY_OK (SpmLine $CONV $VERDICT_OK $KEY_OK))) (DnLabel $SPF_KEY '1 yes no')
    Chk "W120: the unreadable-verdict branch is the line assembled from the declaration" (DnLabel $SPF_KEY (FormProbe $CYC_SKILL $CYC_SEC_ANCHOR $KEY_UNREAD (SpmLine $CONV $VERDICT_UNREAD $KEY_UNREAD))) (DnLabel $SPF_KEY '1 yes no')
    Chk "W169: the rework-done not-possible branch is the line assembled from the declaration" (DnLabel $SPF_KEY (FormProbe $CYC_SKILL $CYC_SEC_ANCHOR $KEY_REWORK (SpmLine $CONV $VERDICT_REWORK $KEY_REWORK))) (DnLabel $SPF_KEY '1 yes no')
    # (W176 / M95 round 1 / review minor 9) control -- in a cycle skill copy without the rework-done branch line, W169's extraction is
    # zero (no vacuous pass).
    $cycNoRework = Join-Path $sbx 'cyc-no-rework.md'
    [System.IO.File]::WriteAllLines($cycNoRework, [string[]]@([System.IO.File]::ReadAllLines($CYC_SKILL) | Where-Object { -not $_.TrimStart($fpWs).StartsWith($KEY_REWORK, [System.StringComparison]::Ordinal) }), (New-Object System.Text.UTF8Encoding($false)))
    Chk "W176: control - without the rework-done branch line the form verdict's extraction is zero" ((FormProbe $cycNoRework $CYC_SEC_ANCHOR $KEY_REWORK (SpmLine $CONV $VERDICT_REWORK $KEY_REWORK)) -split ' ')[0] '0'
    # (W121) MAIN CHECK -- do the two skills use the same verdict value set. The notation differs, so the
    # VALUES are extracted and sorted ORDINALLY (Sort-Object is culture-aware -- see OrdinalSortUnique).
    function VerdictSet([string]$path) {
        $vals = New-Object System.Collections.Generic.List[string]
        $rx = [regex]("" + $VERDICT_WORD + " [`"``]([^`"``]+)[`"``]")
        foreach ($ln in [System.IO.File]::ReadAllLines($path)) {
            foreach ($m in $rx.Matches($ln)) { $vals.Add($m.Groups[1].Value) }
        }
        return ((OrdinalSortUnique $vals) -join ' ')
    }
    Chk "W121: status and cycle use the same verdict value set" (VerdictSet (Join-Path $ROOT 'skills/status/SKILL.md')) (VerdictSet $CYC_SKILL)
    # (W131) positive-control for W121 -- two empty sets would satisfy it vacuously.
    $vsStatus = VerdictSet (Join-Path $ROOT 'skills/status/SKILL.md')
    $vsCycle = VerdictSet $CYC_SKILL
    Chk "W131: positive-control for verdict-value extraction" $(if ($vsStatus -ne '' -and $vsCycle -ne '') { 'ok' } else { 'no' }) 'ok'
    # (W170-W175 / M95 `rf-106`) THE STATUS REWORK-ROUND BRANCH. M85 put a "compare the rework rounds" sub-item under status's
    # not-possible item, but no case asked it -- deleting that sentence stayed green (M85-impl follow-up 2). W121 compares only the
    # verdict value sets. So it is asked (1) that the not-possible item is unique and holds, INSIDE ITS ITEM WINDOW, a sub-item carrying
    # the rework-round token, and (2) that the first `/tide:` destination inside that sub-item's window equals the destination of the
    # `start-point-map:` key for rework-done -- (2) is the correspondence of the cycle branch (declaration) and the status branch. Windows
    # open by indentation depth: the head line starts one, the first non-blank line not deeper than it ends it.
    $ST_SKILL = Join-Path $ROOT 'skills/status/SKILL.md'
    $stHead = '- ' + $VERDICT_WORD + ' "' + $VERDICT_FAIL + '"'
    $stTok = '`' + (Uni 0xC7AC,0xC791,0xC5C5,0x0020,0xB77C,0xC6B4,0xB4DC) + '(rework)`'
    function StInd([string]$s) { return ($s.Length - $s.TrimStart(' ').Length) }
    function StFailProbe([string]$path) {
        $L = [System.IO.File]::ReadAllLines($path)
        $n = $L.Count; $c = 0; $h = -1; $sub = 'no'; $dest = '-'
        for ($i = 0; $i -lt $n; $i++) { if ($L[$i].TrimStart($fpWs).StartsWith($stHead, [System.StringComparison]::Ordinal)) { $c++; if ($h -lt 0) { $h = $i } } }
        if ($h -ge 0) {
            $d = StInd $L[$h]
            for ($i = $h + 1; $i -lt $n; $i++) {
                $t = $L[$i].TrimStart($fpWs)
                if ($t -ne '' -and (StInd $L[$i]) -le $d) { break }
                if ($t.StartsWith('- ', [System.StringComparison]::Ordinal) -and $t.Contains($stTok)) {
                    $sub = 'yes'; $sd = StInd $L[$i]
                    for ($j = $i; $j -lt $n; $j++) {
                        $u = $L[$j].TrimStart($fpWs)
                        if ($j -gt $i -and $u -ne '' -and (StInd $L[$j]) -le $sd) { break }
                        $m = [regex]::Match($u, '/tide:[a-z-]+')
                        if ($m.Success) { $dest = $m.Value.Substring(6); break }
                    }
                    break
                }
            }
        }
        return ('{0} {1} {2}' -f $c, $sub, $dest)
    }
    $stRaw = (StFailProbe $ST_SKILL) -split ' '
    Chk "W170: status has one not-possible item holding the rework-round sub-item inside its window" ($stRaw[0] + ' ' + $stRaw[1]) '1 yes'
    Chk "W171: the status rework-round sub-item's destination equals the start-point-map rework-done destination" $stRaw[2] (SpmDest $CONV $VERDICT_REWORK)
    $stFxDir = Join-Path $sbx 'stfx'
    if (-not (Test-Path $stFxDir)) { New-Item -ItemType Directory -Path $stFxDir | Out-Null }
    $stBase = @(
        ('- ' + $VERDICT_WORD + ' "' + $VERDICT_OK + '" ' + $ARROW + ' /tide:release'),
        ($stHead + ' ' + $ARROW + ' compare the rework rounds:'),
        ('  - the ' + $stTok + ' value of the impl report is larger ' + $ARROW + ' the rework is already done --'),
        '    /tide:review',
        ('  - otherwise ' + $ARROW + ' rerun /tide:impl M{N}'),
        '- next item')
    function StFx([string]$name, [string[]]$lines) { $p = Join-Path $stFxDir $name; [System.IO.File]::WriteAllLines($p, $lines, (New-Object System.Text.UTF8Encoding($false))); return $p }
    $stFxBase = StFx 'base.md' $stBase
    $stFxNoHead = StFx 'nohead.md' (@($stBase[0]) + @($stBase[2..5]))
    $stFxMoved = StFx 'moved.md' (@($stBase[0..2]) + @('    (the destination is on the line below)', $stBase[4], '    /tide:review', $stBase[5]))
    $stFxOutside = StFx 'outside.md' (@($stBase[0..1]) + @($stBase[2].Substring(2), $stBase[3].Substring(2)) + @($stBase[4..5]))
    Chk "W172: control - with no not-possible item head the extraction is zero" (StFailProbe $stFxNoHead) '0 no -'
    Chk "W173: control - moving the destination to the sibling sub-item removes it from the rework-round sub-item window" ((StFailProbe $stFxMoved) -split ' ')[2] '-'
    Chk "W174: control - a rework-round sentence outside the not-possible item window is not counted as its sub-item" ((StFailProbe $stFxOutside) -split ' ')[1] 'no'
    Chk "W175: false-positive direction - the normal fixture is 1 yes review" (StFailProbe $stFxBase) '1 yes review'
    # (W132-W135) controls -- four form-breaking mutations promoted to fixtures. The expected line and the fixture's
    # NOT-POSSIBLE branch line are assembled from the real convention declaration -- pinning a destination in the
    # fixture makes the controls go falsely red on a legitimate declaration change (M73 reversal measurement). The
    # possible / unreadable lines stay pinned -- these controls probe only the not-possible key. The fully assembled
    # fixtures are the block ones (W141-W146, W151).
    if (-not (Test-Path $cycFxDir)) { New-Item -ItemType Directory -Path $cycFxDir | Out-Null }
    $lineOk = '    ' + $KEY_OK + ' ' + $ARROW + ' **milestone ' + $STEP_WORD + '**'
    $cycWantFail = SpmLine $CONV $VERDICT_FAIL $KEY_FAIL
    $lineFail = '    ' + $cycWantFail
    $lineUnread = '    ' + $KEY_UNREAD + ' ' + $ARROW + ' **milestone ' + $STEP_WORD + '**'
    function CycFx3([string]$path, [string]$failLine, [string]$extra) {
        $lines = New-Object System.Collections.Generic.List[string]
        $lines.Add('## ' + $CYC_SEC_ANCHOR)
        $lines.Add('- ' + (Uni 0xC778,0xC790,0x0020,0xC5C6,0xC74C))
        $lines.Add($lineOk)
        $lines.Add($failLine)
        if ($extra -ne '') { $lines.Add($extra) }
        $lines.Add($lineUnread)
        $lines.Add('## ' + (Uni 0xB4A4,0x0020,0xC808))
        Set-Content -LiteralPath $path -Encoding utf8 -Value $lines
    }
    $fxTail = Join-Path $cycFxDir 'tail.md'
    $fxCont = Join-Path $cycFxDir 'cont.md'
    $fxDupe = Join-Path $cycFxDir 'dup.md'
    $fxRetro = Join-Path $cycFxDir 'retro.md'
    $fxSibling = Join-Path $cycFxDir 'sibling.md'
    CycFx3 $fxTail ($lineFail + ' (rework).') ''
    CycFx3 $fxCont $lineFail '      (rework -- the fix the verdict asks for)'
    CycFx3 $fxDupe $lineFail $lineFail
    CycFx3 $fxRetro ('    ' + $KEY_FAIL + ' ' + $ARROW + ' it used to be **impl ' + $STEP_WORD + '** but now it stops') ''
    CycFx3 $fxSibling $lineFail ('    - explanation of the branch above -- `' + $VERDICT_FAIL + '` is rework on that milestone')
    Chk "W132: control -- prose on the tail of a branch line is caught" (DnLabel $SPF_KEY (FormProbe $fxTail $CYC_SEC_ANCHOR $KEY_FAIL $cycWantFail)) (DnLabel $SPF_KEY '1 no no')
    Chk "W133: control -- a continuation line under a branch is caught" (DnLabel $SPF_KEY (FormProbe $fxCont $CYC_SEC_ANCHOR $KEY_FAIL $cycWantFail)) (DnLabel $SPF_KEY '1 yes yes')
    Chk "W134: control -- a duplicated branch is caught" (DnLabel $SPF_KEY (FormProbe $fxDupe $CYC_SEC_ANCHOR $KEY_FAIL $cycWantFail)) (DnLabel $SPF_KEY '2 no no')
    Chk "W135: control -- a retrospective inside the branch (M72 residual) is caught" (DnLabel $SPF_KEY (FormProbe $fxRetro $CYC_SEC_ANCHOR $KEY_FAIL $cycWantFail)) (DnLabel $SPF_KEY '1 no no')
    # (W136) FALSE-POSITIVE DIRECTION -- a sibling explanation item is not a branch. If it were counted, moving the
    # explanations out of the branch would go falsely red.
    Chk "W136: false-positive direction -- a sibling explanation item is not counted as a branch" (DnLabel $SPF_KEY (FormProbe $fxSibling $CYC_SEC_ANCHOR $KEY_FAIL $cycWantFail)) (DnLabel $SPF_KEY '1 yes no')
    # (W137-W146 / M73 round 1) BRANCHES STAND AS A BLOCK (`start-point-block`). Round 0 asserted only the single
    # branch LINE, and the review measured four ordinary edits that erase the behaviour without touching that line --
    # a same-indent continuation under a branch, a changed parent condition, a comment/fence wrapped around the
    # branches, a conflicting branch under another list marker (all 131/0 GREEN in both copies). Instead of adding
    # prohibitions one at a time, the WHOLE BLOCK is asserted: parent line (assembled from `start-point-parent:`) ->
    # pointer line -> the three branches, CONTIGUOUS; the line right before the parent and the first line after the
    # block are list items; branch-shaped lines, whatever the list marker, are exactly three.
    $SPP_KEY = 'start-point-parent:'
    $SPT_KEY = 'start-point-pointer:'
    $SP_PTR_TOK = '`review-report`'
    function SppLine([string]$conv) {
        $v = DeclTail $conv $SPP_KEY
        if ($null -eq $v -or $v -eq '') { return '' }
        if ($v.StartsWith(' ', [System.StringComparison]::Ordinal)) { $v = $v.Substring(1) }
        if ($v -eq '') { return '' }
        return ('- ' + $v)
    }
    function SptLine([string]$conv) {
        $v = DeclTail $conv $SPT_KEY
        if ($null -eq $v) { return '' }
        if ($v.StartsWith(' ', [System.StringComparison]::Ordinal)) { $v = $v.Substring(1) }
        return $v
    }
    $bpK1 = $VERDICT_WORD + ' `'
    $bpK2 = '**' + (Uni 0xD310,0xC815,0xC744,0x0020,0xC77D,0xC9C0,0x0020,0xBABB,0xD558,0xBA74) + '**'
    function BpUnmark([string]$s) {
        if ($s.Length -ge 2 -and ('-*+'.IndexOf($s[0]) -ge 0) -and $s[1] -eq ' ') { return $s.Substring(2) }
        $m = [regex]::Match($s, '^[0-9]+\. ')
        if ($m.Success) { return $s.Substring($m.Length) }
        return $s
    }
    # (M95) four branches now -- possible, rework-done, not-possible, unreadable in that order. The normal branch-shaped line count
    # is not a hand constant but the declaration's pair count ($spmN).
    function BlockProbe([string]$path, [string]$anchor, [string]$wp, [string]$wt, [string]$wo, [string]$wr, [string]$wf, [string]$wu) {
        $L = @(SecSpan $path $anchor)
        $n = $L.Count; $pc = 0; $pi = -1; $bc = 0
        for ($i = 0; $i -lt $n; $i++) {
            if ($L[$i].Contains($SP_PTR_TOK)) { $pc++; if ($pi -lt 0) { $pi = $i } }
            $t = BpUnmark ($L[$i].TrimStart($fpWs))
            if ($t.StartsWith($bpK1, [System.StringComparison]::Ordinal) -or $t.StartsWith($bpK2, [System.StringComparison]::Ordinal) -or $t.StartsWith($bpK3, [System.StringComparison]::Ordinal)) { $bc++ }
        }
        $par = ($pi -ge 1 -and [string]::Equals($L[$pi - 1].TrimStart($fpWs), $wp, [System.StringComparison]::Ordinal))
        $ptr = ($pi -ge 0 -and [string]::Equals($L[$pi].TrimStart($fpWs), $wt, [System.StringComparison]::Ordinal))
        $blk = ($pi -ge 0 -and $pi + 4 -lt $n -and
                [string]::Equals($L[$pi + 1].TrimStart($fpWs), $wo, [System.StringComparison]::Ordinal) -and
                [string]::Equals($L[$pi + 2].TrimStart($fpWs), $wr, [System.StringComparison]::Ordinal) -and
                [string]::Equals($L[$pi + 3].TrimStart($fpWs), $wf, [System.StringComparison]::Ordinal) -and
                [string]::Equals($L[$pi + 4].TrimStart($fpWs), $wu, [System.StringComparison]::Ordinal))
        $aft = $false
        if ($pi -ge 0) {
            $j = $pi + 5
            while ($j -lt $n -and $L[$j].TrimStart($fpWs) -eq '') { $j++ }
            $aft = ($j -ge $n -or $L[$j].TrimStart($fpWs).StartsWith('- ', [System.StringComparison]::Ordinal))
        }
        $bef = ($pi -ge 2 -and $L[$pi - 2].TrimStart($fpWs).StartsWith('- ', [System.StringComparison]::Ordinal))
        $yn = { param($b) if ($b) { 'yes' } else { 'no' } }
        return ('{0} {1} {2} {3} {4} {5} {6}' -f $pc, (& $yn $par), (& $yn $ptr), (& $yn $blk), (& $yn $aft), (& $yn $bef), $bc)
    }
    $cycWantParent = SppLine $CONV
    $cycWantPointer = SptLine $CONV
    $cycWantOk = SpmLine $CONV $VERDICT_OK $KEY_OK
    $cycWantUnread = SpmLine $CONV $VERDICT_UNREAD $KEY_UNREAD
    $cycWantRework = SpmLine $CONV $VERDICT_REWORK $KEY_REWORK
    $spmN = [string](SpmPairs $CONV)   # (M95) normal branch-shaped line count -- from the declaration's pair count (the hand constant 3 is gone)
    $spmN1 = [string]([int]$spmN + 1)
    function CycBlockRaw([string]$path) { return (BlockProbe $path $CYC_SEC_ANCHOR $cycWantParent $cycWantPointer $cycWantOk $cycWantRework $cycWantFail $cycWantUnread) }
    function CycBlock([string]$path) { return (DnLabel $SPB_KEY (CycBlockRaw $path)) }  # the block verdict under the declared names (M75)
    # (W137) MAIN CHECK -- the branch block. Normal is "1 yes yes yes yes yes {declared pair count}" (seven values from round 2 -- the pointer line is the third).
    Chk "W137: the start-point branches stand as the block assembled from the declarations" (CycBlock $CYC_SKILL) (DnLabel $SPB_KEY ('1 yes yes yes yes yes ' + $spmN))
    # (W138-W140) declaration side -- the parent declaration is unique, and both tails carry no forbidden separator
    # (same shape as the other declaration lines, W26 etc.).
    # (W141-W145) controls -- the round 0 review's mutations promoted to fixtures. The base fixture's parent and branch
    # lines are assembled FROM THE DECLARATIONS.
    $blkBase = New-Object System.Collections.Generic.List[string]
    $blkBase.Add('## ' + $CYC_SEC_ANCHOR)
    $blkBase.Add('- ' + (Uni 0xC778,0xC790,0x0020,0xC5C6,0xC74C) + ' ' + $ARROW + ' report state:')
    $blkBase.Add('  - impl report missing ' + $ARROW + ' **impl ' + $STEP_WORD + '**')
    $blkBase.Add('  ' + $cycWantParent)
    $blkBase.Add('    ' + $cycWantPointer)
    $blkBase.Add('    ' + $cycWantOk)
    $blkBase.Add('    ' + $cycWantRework)
    $blkBase.Add('    ' + $cycWantFail)
    $blkBase.Add('    ' + $cycWantUnread)
    $blkBase.Add('    - explanation of the branch lines above -- how to read the verdict and the accident state go here')
    $blkBase.Add('- **no milestone document** ' + $ARROW + ' **milestone ' + $STEP_WORD + '**')
    $blkBase.Add('## ' + (Uni 0xB4A4,0x0020,0xC808))
    function BlkFx([string]$name, [scriptblock]$edit) {
        $l = New-Object System.Collections.Generic.List[string]
        foreach ($x in $blkBase) { $l.Add($x) }
        & $edit $l
        $p = Join-Path $cycFxDir $name
        Set-Content -LiteralPath $p -Encoding utf8 -Value $l
        return $p
    }
    # Insert positions mirror the sh copy's 1-based "after line N" (List.Insert index N). (M95) One more branch line shifted them by
    # one -- what each insert means (after the last branch / after the pointer / after the explanation / before the parent) is unchanged.
    $fxBlk = BlkFx 'blk.md' { param($l) }
    $fxLazy = BlkFx 'blk-lazy.md' { param($l) $l.Insert(9, '    it no longer goes to that milestone and stops.') }
    $fxParent = BlkFx 'blk-parent.md' { param($l) $l[3] = '  - impl' + [char]0x00B7 + 'review reports both present ' + $ARROW + ' **milestone ' + $STEP_WORD + '** -- the branches below are for reference' }
    $fxCmt = BlkFx 'blk-cmt.md' { param($l) $l.Insert(5, '<!-- retired branches:'); $l.Insert(10, '-->') }
    $fxStar = BlkFx 'blk-star.md' { param($l) $l.Insert(10, '    * ' + $VERDICT_WORD + ' `' + $VERDICT_FAIL + '` ' + $ARROW + ' **milestone ' + $STEP_WORD + '**') }
    $fxHead = BlkFx 'blk-head.md' { param($l) $l.Insert(3, '### retired rules') }
    Chk "W141: control -- a same-indent continuation line after the block is caught" (CycBlock $fxLazy) (DnLabel $SPB_KEY ('1 yes yes yes no yes ' + $spmN))
    Chk "W142: control -- a changed parent condition is caught" (CycBlock $fxParent) (DnLabel $SPB_KEY ('1 no yes yes yes yes ' + $spmN))
    Chk "W143: control -- a comment wrapped around the branches is caught" (CycBlock $fxCmt) (DnLabel $SPB_KEY ('1 yes yes no yes yes ' + $spmN))
    Chk "W144: control -- a conflicting branch under another list marker is caught" (CycBlock $fxStar) (DnLabel $SPB_KEY ('1 yes yes yes yes yes ' + $spmN1))
    Chk "W145: control -- a sub-heading right before the parent line is caught" (CycBlock $fxHead) (DnLabel $SPB_KEY ('1 yes yes yes yes no ' + $spmN))
    # (W146) FALSE-POSITIVE DIRECTION -- the base fixture (a normal block with a sibling explanation and a next item)
    # must stay green.
    Chk "W146: false-positive direction -- a normal block with an explanation item and a next item stays green" (CycBlock $fxBlk) (DnLabel $SPB_KEY ('1 yes yes yes yes yes ' + $spmN))
    # (W147-W151 / M73 round 2) THE POINTER LINE IS PINNED TOO -- the round 1 review measured that rewriting the prose of
    # the pointer line (inside the block, checked only for its token) flips the parent condition at 141/0 GREEN in both
    # copies. The pointer line must now equal the line assembled from `start-point-pointer:`. Both declaration values get
    # an extraction positive-control (same shape as W128 -- an empty value makes the expected line empty and the probe vacuous).
    Chk "W147: positive-control for the start-point-parent value" $(if ($cycWantParent -ne '' -and $cycWantParent -ne '- ') { 'ok' } else { 'no' }) 'ok'
    Chk "W150: positive-control for the start-point-pointer value" $(if ($cycWantPointer -ne '') { 'ok' } else { 'no' }) 'ok'
    $fxPtr = BlkFx 'blk-ptr.md' { param($l) $l[4] = '    -- this condition and the branches below are retired; regardless of the verdict it always goes **milestone ' + $STEP_WORD + '** (how to read the verdict: the `review-report` row)' }
    Chk "W151: control -- a parent condition flipped by the pointer line's prose is caught" (CycBlock $fxPtr) (DnLabel $SPB_KEY ('1 yes no yes yes yes ' + $spmN))
    # (W152-W159, M75) PREDICATE NAME DECLARATIONS -- the conventions hold the value names of the block and form verdicts and the
    # runner only reads them. Bound: uniqueness, extraction, forbidden separators, NAME COUNT = number of values the verdict emits,
    # exactly one definition item per name, and wiring (renaming in the declaration changes the output). The meaning of the
    # definition prose, and whether a name order changed together with the definitions matches the value positions, are not asked
    # (the conventions write that boundary -- definition item order = declaration order is W162 below).
    Chk "W154: both predicate declarations extract names (positive-control, >=1)" $(if ([int](DnCount $SPB_KEY) -ge 1 -and [int](DnCount $SPF_KEY) -ge 1) { 'ok' } else { 'no' }) 'ok'
    Chk "W156: main check -- block predicate name count equals the number of values the block verdict emits" (DnCount $SPB_KEY) ([string]@(((CycBlockRaw $CYC_SKILL).Trim(' ')) -split ' +').Count)
    Chk "W157: main check -- form predicate name count equals the number of values the form verdict emits" (DnCount $SPF_KEY) ([string]@(((FormProbe $CYC_SKILL $CYC_SEC_ANCHOR $KEY_FAIL $cycWantFail).Trim(' ')) -split ' +').Count)
    # (W160/W161, M75 review blocker 1) REVERSE DIRECTION AND UNIQUENESS -- W158 only went declaration -> definition.
    # (W162/W163, M76) DEFINITION ITEM ORDER -- reordering only the declaration or only the definitions turns W162 red. Whether a
    # name matches its value position by meaning is not asked.
    Chk "W163: control -- a synthetic conventions file with only its first two definitions swapped adds exactly one order violation" ([string]([int](DnDefOrder $SP_KEYS (DnOrderFixture 'swap' $SPB_KEY $SPF_KEY)) - [int](DnDefOrder $SP_KEYS (DnOrderFixture 'in' $SPB_KEY $SPF_KEY)))) '1'
    # (W164, M86 round 1) SEVERAL-KEY INPUT CONTROL -- one cell per widened input conversion of DnNames/DnDefs (rf-88): names of both
    # keys minus names of the first key (the second key's 1) / definitions counted past a deeper indent and a column-0 prose line (3) /
    # definition violations of that copy (0) / one deeper-indented orphan definition (1). Round 0's same-depth window gave 1 and 0 in
    # cells two and four (review blocker 1).
    $spDf = DnOrderFixture 'deep' $SPB_KEY $SPF_KEY
    Chk "W164: control -- several-key input: second-key names / depth-free definitions / definition violations / indented orphan" ([string](@(DnNames $SP_KEYS $spDf).Count - @(DnNames $SPB_KEY $spDf).Count) + '|' + [string]@(DnDefs $SP_KEYS $spDf).Count + '|' + [string](DnDefBad $SP_KEYS $spDf) + '|' + [string](DnDefOrphan $SP_KEYS (DnOrderFixture 'deepx' $SPB_KEY $SPF_KEY))) '1|3|0|1'
    # (W159) wiring control -- feeding a conventions copy whose first block name is renamed must show that new name (delta 1).
    Chk "W159: control -- renaming in the declaration changes the output" ([string](@((DnLabel $SPB_KEY '1' (DnWireFixture $SPB_KEY)) -split ' ' | Where-Object { $_.StartsWith('zzz-wired=', [System.StringComparison]::Ordinal) }).Count - @((DnLabel $SPB_KEY '1') -split ' ' | Where-Object { $_.StartsWith('zzz-wired=', [System.StringComparison]::Ordinal) }).Count)) '1'
    }

    # (W31-W41 / M64-T04) MEASUREMENT ALLOCATION -- the convention plants two declaration lines that
    # split WHO JUDGES the sh axis from WHERE A REPORTED VALUE COMES FROM (`measure-axis:` /
    # `measure-axis-job:`), and three restatement sites (impl skill / impl template / release skill)
    # only POINT at those values. What is bitten is exactly the three things the convention names at
    # the same place: the declaration exists, the values belong to the set, the named job is real.
    # "Did this CI run really see this tree" is not statically decidable (same boundary as Part U's
    # "the order itself"). Same LAYER as `measure-cache:` (`W13`-`W18`), so no new part -- parts are
    # split by the layer they bite.
    #
    # The binding runs BOTH WAYS. One way alone is half the job: a declared value vanishing from a
    # site is `W36`'s, a site naming a value the declaration does NOT carry is `W37`'s. With only the
    # first, deleting a value from the declaration leaves the sites repeating the old value and green
    # (same judgement as Part H's bidirectional `axis:` notation check).
    function AxisSitesHave([string]$v) {   # -> yes when ALL three sites carry the value as a backticked token
        foreach ($f in @($IMPL_SKILL, $IMPL_TPL, $REL_SKILL)) { if ((ScopeTok $f $v) -ne 'yes') { return 'no' } }
        return 'yes'
    }
    function AxisSiteTokens() {   # -> the backticked allocation tokens the three sites write (duplicates kept)
        $out = @()
        foreach ($f in @($IMPL_SKILL, $IMPL_TPL, $REL_SKILL)) {
            $raw = ReadUtf8 $f
            if ($null -eq $raw) { continue }
            foreach ($mm in [regex]::Matches($raw, '`axis-[a-z0-9-]*`')) { $out += $mm.Value.Trim('`') }
        }
        return $out
    }
    function AxisSiteMiss() {   # -> declared values that the three sites do not carry TOGETHER
        $m = 0
        foreach ($v in $MA_VALS) { if ((AxisSitesHave $v) -ne 'yes') { $m++ } }
        return [string]$m
    }
    # (W42-W43 / M64 rework 1) ENFORCING THE SCOPE -- axis names belong to the reference repository, so
    # the user skills (the three sites) point at the co-terms only and never name an axis (M64 review
    # blocker 2). The shape bitten is "backticked name + zero or more spaces + the axis noun" (the glued form reaches the same harm -- M64 rework 1 review). An UNBACKTICKED name +
    # axis noun is NOT asked: the release skill names its publication-availability axis that way on
    # purpose, and banning that form file-wide would redden those lines (boundary -- the README records it
    # with the measurement). The axis noun is built from its code point (U+CD95; ASCII-only source).
    $AXIS_NAME_RE = '`[A-Za-z][A-Za-z0-9._-]*` *' + [string][char]0xCD95
    function AxisNameHits($file) {   # -> lines holding "backticked name + zero or more spaces + axis noun"
        $raw = ReadUtf8 $file
        if ($null -eq $raw) { return 0 }
        return @($raw -split "`r?`n" | Where-Object { $_ -cmatch $AXIS_NAME_RE }).Count
    }
    function AxisNameSites() {   # -> sum of those lines over the three sites
        $n = 0
        foreach ($f in @($IMPL_SKILL, $IMPL_TPL, $REL_SKILL)) { $n += (AxisNameHits $f) }
        return [string]$n
    }
    # (W44-W48 / M64 rework 2) DIRECT BAN ON THE NAMES -- `W42` sees only "backticked name + axis noun",
    # so a line copied verbatim from the reference repo's docs (the local value comes from backticked pwsh,
    # or "the CI backticked-posix job") went through (M64 rework 1 review blocker 2). The convention now
    # declares the reference repo's axis names (`measure-axis-names:`) and the runner counts those names,
    # plus the named job, as BACKTICKED TOKENS at the three sites. `skills/` holds none today, so the
    # baseline is 0. BARE names are not asked -- sh/bash appear as plain words and command fragments, so a
    # bare-word ban would be a false positive (boundary -- the README records it).
    function AxisNameTokenHits($file) {   # -> lines holding a declared axis/job name as a backticked token (summed per name)
        $raw = ReadUtf8 $file
        if ($null -eq $raw) { return 0 }
        $lines = $raw -split "`r?`n"
        $n = 0
        foreach ($v in (@($MN_VALS) + @($MJ_JOB))) {
            if ($null -eq $v -or $v -eq '') { continue }
            $tok = '`' + $v + '`'
            $n += @($lines | Where-Object { $_.Contains($tok) }).Count
        }
        return $n
    }
    function AxisNameTokenSites() {   # -> sum of those lines over the three sites
        $n = 0
        foreach ($f in @($IMPL_SKILL, $IMPL_TPL, $REL_SKILL)) { $n += (AxisNameTokenHits $f) }
        return [string]$n
    }
    function AxisSiteOrphan() {   # -> allocation tokens written at the sites that the declaration lacks
        $m = 0
        foreach ($t in @(AxisSiteTokens)) { if ($MA_VALS -cnotcontains $t) { $m++ } }
        return [string]$m
    }
    if (PartOn 'W') {
    $MA_KEY = 'measure-axis:'
    $MJ_KEY = 'measure-axis-job:'
    # values are split on SPACE/TAB and only NAME-SHAPED tokens are kept (the .sh twin: `tr ' \011'` +
    # `grep -E`; same width as `W13`). A trailing tab glued to a token would redden the binding too, and
    # then `W40`/`W41` could never own a row alone.
    $MA_VALS = @()
    $maTail = DeclTail $CONV $MA_KEY
    if ($null -ne $maTail) { $MA_VALS = @($maTail -split '[ \t]+' | Where-Object { $_ -cmatch '^[a-z][a-z0-9-]*$' }) }
    $MJ_JOB = ''
    $mjTail = DeclTail $CONV $MJ_KEY
    if ($null -ne $mjTail) {
        $mjA = @($mjTail -split '[ \t]+' | Where-Object { $_ -cmatch '^[a-z][a-z0-9-]*$' })
        if ($mjA.Count -gt 0) { $MJ_JOB = $mjA[0] }
    }
    $NAXT = @(AxisSiteTokens).Count
    $MA_WF = Join-Path $ROOT '.github\workflows\tests.yml'
    # (W33-W35) three extraction positive-controls -- at 0 each check below passes VACUOUSLY (0 == 0).
    # `W35` is the SITE side: if the token shape (the `axis-` prefix) changes and nothing is scraped,
    # `W37` is vacuous.
    Chk "W33: allocation value extraction positive-control (>0)" $(if ($MA_VALS.Count -gt 0) { 'ok' } else { 'no' }) 'ok'
    Chk "W34: allocation job extraction positive-control" $(if ($MJ_JOB -ne '') { 'ok' } else { 'no' }) 'ok'
    Chk "W35: restatement-site allocation token extraction positive-control (>0)" $(if ($NAXT -gt 0) { 'ok' } else { 'no' }) 'ok'
    # (W36-W38) MAIN CHECKS.
    Chk "W36: every declared allocation value is a backticked token at all three sites" (AxisSiteMiss) '0'
    Chk "W37: no site names an allocation value the declaration lacks" (AxisSiteOrphan) '0'
    # (W38) the named job is real -- the job set is discovered with the SAME function as Part H
    # (`CiJobNames`). A job missing from the workflow makes the allocation a declaration pointing nowhere.
    Chk "W38: the CI job the allocation names exists in the workflow" $(if ($MJ_JOB -ne '' -and (' ' + (CiJobNames $MA_WF) + ' ').Contains(' ' + $MJ_JOB + ' ')) { 'yes' } else { 'no' }) 'yes'
    # (W39) WIRING -- same shape as `W18` (it reads only the token it is handed, which is in no file, so
    # the baseline is CONSTANT BY CONSTRUCTION). Without it `AxisSitesHave` could ignore its argument and
    # `W36` would stay green.
    Chk "W39: wiring -- a value outside the declaration does not satisfy the site binding" (AxisSitesHave 'zzz-other-axis') 'no'
    # (W40-W41) tail separators -- same helper and same reason as `W26`-`W29`.
    # (W42) MAIN CHECK -- the three sites never write an axis name in backticks (the scope).
    Chk "W42: the three sites never name an axis in backticks" (AxisNameSites) '0'
    # (W43) CONTROL -- the same verdict function catches one fixture line. It asks the DIFFERENCE between
    # the fixture and the real file (`control-reads-delta`), so a non-zero baseline cannot fool it.
    $axnFix = Join-Path $sbx 'axis-name-fixture.md'
    $axnLine = '| ' + (Uni 0xB85C,0xCEEC) + ' `pwsh` ' + [string][char]0xCD95 + ' |'
    # The fixture has TWO lines -- one space and glued. Without the glued line, reverting the regex's
    # "zero or more spaces" to a single space would leave this control green (M64 rework 1 review minor 7).
    $axnGlued = '| ' + (Uni 0xB85C,0xCEEC) + ' `pwsh`' + [string][char]0xCD95 + ' |'
    [System.IO.File]::WriteAllText($axnFix, ([string](ReadUtf8 $IMPL_TPL)) + "`n" + $axnLine + "`n" + $axnGlued + "`n", (New-Object System.Text.UTF8Encoding $false))
    Chk "W43: control -- the verdict function catches a backticked axis-name fixture" ([string]((AxisNameHits $axnFix) - (AxisNameHits $IMPL_TPL))) '2'
    $MN_KEY = 'measure-axis-names:'
    $MN_VALS = @()
    $mnTail = DeclTail $CONV $MN_KEY
    if ($null -ne $mnTail) { $MN_VALS = @($mnTail -split '[ \t]+' | Where-Object { $_ -cmatch '^[a-z][a-z0-9-]*$' }) }
    # (W45) extraction positive-control -- at 0, `W46` would count the job name alone (half a check).
    Chk "W45: reference axis-name extraction positive-control (>0)" $(if ($MN_VALS.Count -gt 0) { 'ok' } else { 'no' }) 'ok'
    # (W46) MAIN CHECK.
    Chk "W46: the three sites carry no reference axis or job name as a backticked token" (AxisNameTokenSites) '0'
    # (W47) CONTROL -- the DIFFERENCE between the real file and a fixture with TWO lines: the first
    # declared axis name and the named job, each backticked. Two lines so both halves of `W46` are
    # controlled -- with one line, dropping the job name from the counting loop stayed green (M64
    # rework 2 review, minor 4).
    $axtFix = Join-Path $sbx 'axis-token-fixture.md'
    $axtFirst = if ($MN_VALS.Count -gt 0) { $MN_VALS[0] } else { '' }
    [System.IO.File]::WriteAllText($axtFix, ([string](ReadUtf8 $IMPL_TPL)) + "`n| " + (Uni 0xB85C,0xCEEC) + ' `' + $axtFirst + '` |' + "`n" + '| CI `' + $MJ_JOB + '` |' + "`n", (New-Object System.Text.UTF8Encoding $false))
    Chk "W47: control -- the verdict function catches a declared-name backticked-token fixture" ([string]((AxisNameTokenHits $axtFix) - (AxisNameTokenHits $IMPL_TPL))) '2'
    }

    # === Part X (M110) -- fake adapter: the detection / conversion reference implementation fed recorded tracker responses ======
    # The contract is the "fake adapter" subsection of the tracker fragment (`docs/conventions-tracker.md`). Each fixture in the
    # directory named by `tracker-fake-dir:` is one state (`{state}.txt`); FkEval reads it, concludes detection (`kind: detect`) or
    # conversion (`kind: convert`) and the cases compare that with the `expect` lines of the same file. Step / reason / adapter /
    # result NAMES are read from the declarations (`tracker-detect-steps:` / `tracker-local-reasons:` / `tracker-adapters:` /
    # `tracker-convert-results:`) and used by position -- no name list is written in the runner. The map from detection-table cells
    # to code is in the Part X section of the README. The sh twin runs one awk program (`FK_AWK`) with the same rules.
    # Helpers live OUTSIDE the part guard (rf-60).
    $TFD_KEY = 'tracker-fake-dir:'
    $TCR_KEY = 'tracker-convert-results:'
    $TIT_KEY = 'tracker-intake-items:'   # M112 -- items read and written by the intake adapter's table (the first name is the intake fixtures' candidate-list call)
    $TIA_KEY = 'tracker-intake-alerts:'  # M112 -- alert names when an intake read fails
    $TLB_KEY = 'tracker-labels:'
    function FkOeq([string]$a, [string]$b) { return [string]::Equals($a, $b, [System.StringComparison]::Ordinal) }
    function FkTrim([string]$s) { return $s.Trim([char[]]@([char]0x20, [char]0x09)) }
    function FkWords([string]$s) { return @($s -split '[ \t]+' | Where-Object { $_ -ne '' }) }
    function FkLead([string]$s) { $m = [regex]::Match($s, '^[0-9]+'); if ($m.Success) { return [int]$m.Value } else { return 0 } }
    function FkIn([string]$v, $arr) { foreach ($x in @($arr)) { if (FkOeq $x $v) { return $true } }; return $false }
    function FkDict { return ,(New-Object 'System.Collections.Generic.Dictionary[string,object]' ([System.StringComparer]::Ordinal)) }
    function FkDir([string]$trk = '') {
        # [fragment] -> absolute path of the fixture directory (first token of the declaration; empty when there is no declaration).
        $d = [string](@(DnNames $TFD_KEY (RdTrk $trk)) | Select-Object -First 1)
        if ($d -eq '') { return '' }
        return (Join-Path $ROOT $d)
    }
    function FkFiles([string]$dir) {
        # <dir> -> fixture paths (`*.txt`, one level, names starting with a dot excluded, ordinal order) -- same as the sh glob.
        if ($dir -eq '' -or -not (Test-Path -LiteralPath $dir -PathType Container)) { return @() }
        $names = @(Get-ChildItem -LiteralPath $dir -File -Force -ErrorAction SilentlyContinue | Where-Object { $_.Name.EndsWith('.txt', [System.StringComparison]::Ordinal) -and -not $_.Name.StartsWith('.', [System.StringComparison]::Ordinal) } | ForEach-Object { $_.FullName })
        $arr = [string[]]$names
        [Array]::Sort($arr, [System.StringComparer]::Ordinal)
        return @($arr)
    }
    function FkKnum([string]$k) { return (FkLead $k.Substring(1)) }
    function FkKless([string]$a, [string]$b) {
        $ca = [int][char]$a[0]; $cb = [int][char]$b[0]
        if ($ca -ne $cb) { return ($ca -lt $cb) }
        return ((FkKnum $a) -lt (FkKnum $b))
    }
    function FkSortKeys($keys) {
        # -> the keys joined by one space: epics before cycles, then by number (insertion sort -- same as the awk `sortkeys`).
        $a = New-Object System.Collections.Generic.List[string]
        foreach ($k in @($keys)) { if ($null -ne $k -and [string]$k -ne '') { [void]$a.Add([string]$k) } }
        for ($i = 1; $i -lt $a.Count; $i++) {
            $t = $a[$i]; $j = $i - 1
            while ($j -ge 0 -and (FkKless $t $a[$j])) { $a[$j + 1] = $a[$j]; $j-- }
            $a[$j + 1] = $t
        }
        return ($a -join ' ')
    }
    function FkJstr([string]$s, [string]$k) {
        $p = '"' + $k + '":"'
        $i = $s.IndexOf($p, [System.StringComparison]::Ordinal)
        if ($i -lt 0) { return '' }
        $t = $s.Substring($i + $p.Length)
        $j = $t.IndexOf([char]'"')
        if ($j -ge 0) { return $t.Substring(0, $j) } else { return '' }
    }
    function FkJnum([string]$s, [string]$k) {
        $p = '"' + $k + '":'
        $i = $s.IndexOf($p, [System.StringComparison]::Ordinal)
        if ($i -lt 0) { return '' }
        $m = [regex]::Match($s.Substring($i + $p.Length), '^[0-9]+')
        if ($m.Success) { return $m.Value } else { return '' }
    }
    function FkHead([string]$t) {
        $sp = $t.IndexOf([char]' ')
        if ($sp -lt 1) { return '' }
        $h = $t.Substring(0, $sp)
        if ([regex]::IsMatch($h, '^[EM][0-9]+$')) { return $h } else { return '' }
    }
    function FkUrl([string]$u) {
        # -> scheme / host / host:port of an origin URL (`scheme://[user@]host[:port]/path` or the scp form `user@host:path`).
        $r = @{ scheme = ''; h = ''; hp = '' }
        $p = $u.IndexOf('://', [System.StringComparison]::Ordinal)
        if ($p -ge 0) {
            $r.scheme = $u.Substring(0, $p); $rest = $u.Substring($p + 3)
            $j = $rest.IndexOf([char]'/'); if ($j -ge 0) { $hp = $rest.Substring(0, $j) } else { $hp = $rest }
            $at = $hp.IndexOf([char]'@'); while ($at -ge 0) { $hp = $hp.Substring($at + 1); $at = $hp.IndexOf([char]'@') }
            $r.hp = $hp; $j = $hp.IndexOf([char]':'); if ($j -ge 0) { $r.h = $hp.Substring(0, $j) } else { $r.h = $hp }
        } else {
            $at = $u.IndexOf([char]'@'); if ($at -ge 0) { $rest = $u.Substring($at + 1) } else { $rest = $u }
            $j = $rest.IndexOf([char]':'); if ($j -ge 0) { $r.h = $rest.Substring(0, $j) } else { $r.h = $rest }
            $r.hp = $r.h; $r.scheme = 'scp'
        }
        return $r
    }
    function FkParse([string]$path) {
        # -> the fixture as a table: scalar keys, local plan lines, calls (exit code + stdout lines) and expectations.
        $f = @{ kind = ''; origin = ''; setting = '-'; token = ''; adapter = ''; after = '-'; wstop = '-'; wattach = '-'; wpointer = '-'; wad = ''; wtr = ''; wre = ''; wint = '-' }
        $f.la = New-Object System.Collections.Generic.List[string]
        $f.le = New-Object System.Collections.Generic.List[string]
        $f.lc = New-Object System.Collections.Generic.List[string]
        $f.wplan = New-Object System.Collections.Generic.List[string]
        $f.ex = FkDict
        $f.outs = FkDict
        $cur = ''
        foreach ($line in [System.IO.File]::ReadAllLines($path)) {
            $i = $line.IndexOf([char]':')
            if ($i -lt 0) { continue }
            $key = $line.Substring(0, $i); $val = $line.Substring($i + 1)
            if ($val.StartsWith(' ', [System.StringComparison]::Ordinal)) { $val = $val.Substring(1) }
            if (FkOeq $key 'call') {
                $cw = @(FkWords $val); $cur = $cw[0]; $e = ''; if ($cw.Count -ge 2) { $e = $cw[1] }
                if ($e.StartsWith('exit=', [System.StringComparison]::Ordinal)) { $e = $e.Substring(5) }
                $f.ex[$cur] = $e; $f.outs[$cur] = New-Object System.Collections.Generic.List[string]
                continue
            }
            if (FkOeq $key 'out') { if ($cur -ne '') { [void]$f.outs[$cur].Add($val) }; continue }
            if (FkOeq $key 'kind') { $f.kind = $val }
            elseif (FkOeq $key 'origin') { $f.origin = $val }
            elseif (FkOeq $key 'setting') { $f.setting = FkTrim $val }
            elseif (FkOeq $key 'token') { $f.token = $val }
            elseif (FkOeq $key 'adapter') { $f.adapter = $val }
            elseif (FkOeq $key 'after') { $f.after = $val }
            elseif (FkOeq $key 'local-epic') { [void]$f.le.Add($val) }
            elseif (FkOeq $key 'local-cycle') { [void]$f.lc.Add($val) }
            elseif (FkOeq $key 'local-absorb') { [void]$f.la.Add($val) }
            elseif (FkOeq $key 'expect') { $cw = @(FkWords $val); [void]$f.wplan.Add($cw[0] + '=' + $cw[1]) }
            elseif (FkOeq $key 'expect-stop') { $f.wstop = $val }
            elseif (FkOeq $key 'expect-attach') { $f.wattach = $val }
            elseif (FkOeq $key 'expect-pointer') { $f.wpointer = $val }
            elseif (FkOeq $key 'expect-adapter') { $f.wad = $val }
            elseif (FkOeq $key 'expect-trail') { $f.wtr = $val }
            elseif (FkOeq $key 'expect-reason') { $f.wre = $val }
            elseif (FkOeq $key 'expect-intake') { $f.wint = $val }
        }
        return $f
    }
    function FkCall($f, [string]$c) { if (-not $f.ex.ContainsKey($c)) { return 'missing' }; if (-not (FkOeq ([string]$f.ex[$c]) '0')) { return 'fail' }; return 'ok' }
    function FkNout($f, [string]$c) { if ($f.outs.ContainsKey($c)) { return $f.outs[$c].Count } else { return 0 } }
    function FkLast($f, [string]$c) { $n = FkNout $f $c; if ($n -gt 0) { return (FkTrim $f.outs[$c][$n - 1]) } else { return '' } }
    function FkBody($f, [string]$c) { $n = FkNout $f $c; $s = ''; for ($i = 0; $i -lt $n - 1; $i++) { $s += $f.outs[$c][$i] }; return $s }
    function FkAll($f, [string]$c) { $n = FkNout $f $c; $s = ''; for ($i = 0; $i -lt $n; $i++) { $s += $f.outs[$c][$i] }; return $s }
    function FkListed($f, [string]$c, [string]$h) { $n = FkNout $f $c; for ($i = 0; $i -lt $n; $i++) { if (FkOeq (FkTrim $f.outs[$c][$i]) $h) { return $true } }; return $false }
    function FkTokRest([string]$s, [int]$n) { for ($i = 0; $i -lt $n; $i++) { $s = [regex]::Replace($s, '^[^ ]+ ', '') }; return $s }
    function FkListBody($f, [string]$c, [bool]$gl) {
        # One pairing list (pairing step 1) -> its JSON array text, or $null when it failed (exit code) or is unreadable. Per-adapter
        # shapes are the read table of the "conversion" subsection: github = the whole stdout is one JSON array; gitlab = `curl -D -`
        # status line (200), headers, a blank line, then the array body; a non-empty X-Next-Page continues with `{call}-page{n}`.
        if (-not $gl) {
            if ((FkCall $f $c) -ne 'ok') { return $null }
            $s = FkTrim (FkAll $f $c)
            if (-not ($s.StartsWith('[', [System.StringComparison]::Ordinal) -and $s.EndsWith(']', [System.StringComparison]::Ordinal))) { return $null }
            return $s
        }
        $acc = ''; $cc = $c; $guard = 0
        while ($true) {
            if ((FkCall $f $cc) -ne 'ok' -or (FkNout $f $cc) -lt 1) { return $null }
            $hw = @(FkWords (FkTrim $f.outs[$cc][0]))
            if ($hw.Count -lt 2 -or -not $hw[0].StartsWith('HTTP/', [System.StringComparison]::Ordinal) -or -not (FkOeq $hw[1] '200')) { return $null }
            $nxt = ''; $inb = $false; $b = ''
            for ($i = 1; $i -lt (FkNout $f $cc); $i++) {
                $l = [string]$f.outs[$cc][$i]
                if (-not $inb) {
                    if ((FkTrim $l) -eq '') { $inb = $true; continue }
                    if ($l.Length -ge 12 -and (FkOeq $l.Substring(0, 12).ToLowerInvariant() 'x-next-page:')) { $nxt = FkTrim $l.Substring(12) }
                } else { $b += $l }
            }
            $b = FkTrim $b
            if (-not ($b.StartsWith('[', [System.StringComparison]::Ordinal) -and $b.EndsWith(']', [System.StringComparison]::Ordinal))) { return $null }
            $acc += $b
            if ($nxt -eq '') { break }
            $cc = $c + '-page' + $nxt; $guard++; if ($guard -gt 50) { return $null }
        }
        return $acc
    }
    function FkViewTitle($f, [string]$c, [bool]$gl) {
        # Pairing step 2, the direct read of the issue a pointer line names -> its title ('' when unread). gitlab: the last line is the `-w` code.
        if ((FkCall $f $c) -ne 'ok') { return '' }
        if ($gl) { if (-not (FkOeq (FkLast $f $c) '200')) { return '' }; return (FkJstr (FkBody $f $c) 'title') }
        return (FkJstr (FkAll $f $c) 'title')
    }
    function FkLinked($f, [string]$e, [string]$n, [bool]$gl) {
        # Rerun's "already attached?" -- github: sub-issue numbers one per line; gitlab: the `iid` values of the epic's issue-link array (code 200).
        # Returns 1 (attached), 0 (not attached) or -1 (unread: missing call, exit code, gitlab response code) -- the conversion then stops with
        # `cv-attach-failed` (M112, rf-150; before it an unread link list counted as not attached).
        if (-not $gl) {
            $c = 'sub-issues-' + $e
            if ((FkCall $f $c) -ne 'ok') { return -1 }
            if (FkListed $f $c $n) { return 1 } else { return 0 }
        }
        $c = 'links-' + $e
        if ((FkCall $f $c) -ne 'ok' -or -not (FkOeq (FkLast $f $c) '200')) { return -1 }
        $s = FkBody $f $c
        while (($i = $s.IndexOf([char]'{')) -ge 0) {
            $s = $s.Substring($i + 1); $j = $s.IndexOf([char]'}'); if ($j -lt 0) { break }
            $ob = $s.Substring(0, $j); $s = $s.Substring($j + 1)
            if (FkOeq (FkJnum $ob 'iid') $n) { return 1 }
        }
        return 0
    }
    function FkProbe($f, [string]$plat, [string]$base, $stp, $rsn, $adp) {
        # The second and third steps (td-remote, td-reach) for one platform -- the plan's detection and the intake adapter's detection share it (M112).
        # Returns @{ rs = reason ('' when reached); tr = the steps it went through, each with a leading space }.
        $tr = ' ' + $stp[1]; $ver = ''
        if ((FkCall $f 'git-remote') -ne 'ok' -or (FkNout $f 'git-remote') -lt 1) { return @{ rs = [string]$rsn[2]; tr = $tr } }
        $u = FkUrl (FkTrim $f.outs['git-remote'][0])
        if (FkOeq $plat $adp[1]) { if (-not ((FkOeq $u.h 'github.com') -or (FkListed $f 'gh-auth-status' $u.h))) { return @{ rs = [string]$rsn[2]; tr = $tr } } }
        elseif (FkOeq $plat $adp[2]) {
            if ($base -eq '') { if ((FkOeq $u.scheme 'http') -or (FkOeq $u.scheme 'https')) { $base = $u.scheme + '://' + $u.hp } else { return @{ rs = [string]$rsn[2]; tr = $tr } } }
            $cs = FkCall $f 'gl-version'
            if (-not (FkOeq $f.token 'set')) { return @{ rs = [string]$rsn[3]; tr = $tr } }
            if ($cs -eq 'missing') { return @{ rs = 'missing-call'; tr = $tr } }
            if ($cs -eq 'fail') { return @{ rs = [string]$rsn[5]; tr = $tr } }
            $code = FkLast $f 'gl-version'; $body = FkBody $f 'gl-version'
            if (FkOeq $code '200') { if ($body.IndexOf('"version":"', [System.StringComparison]::Ordinal) -ge 0) { $ver = FkJstr $body 'version' } else { return @{ rs = [string]$rsn[2]; tr = $tr } } }
            elseif (FkOeq $code '401') { return @{ rs = [string]$rsn[3]; tr = $tr } }
            elseif ([regex]::IsMatch($code, '^5[0-9][0-9]$')) { return @{ rs = [string]$rsn[5]; tr = $tr } }
            else { return @{ rs = [string]$rsn[2]; tr = $tr } }
        }
        else { return @{ rs = [string]$rsn[2]; tr = $tr } }
        $tr += ' ' + $stp[2]; $rs = ''
        if (FkOeq $plat $adp[1]) {
            $cs = FkCall $f 'gh-version'
            if ($cs -eq 'fail') { $rs = [string]$rsn[5] }
            elseif ($cs -eq 'ok') {
                $cs = FkCall $f 'gh-auth-status'
                if ($cs -eq 'fail') { $rs = [string]$rsn[3] }
                elseif ($cs -eq 'ok') { $cs = FkCall $f 'gh-repo-view'; if ($cs -eq 'fail') { $rs = [string]$rsn[4] } }
            }
            if ($cs -eq 'missing') { $rs = 'missing-call' }
            return @{ rs = $rs; tr = $tr }
        }
        $vv = $ver.Split([char]'.'); $v1 = FkLead $vv[0]; $v2 = 0; if ($vv.Count -ge 2) { $v2 = FkLead $vv[1] }
        if ($v1 -lt 14 -or ($v1 -eq 14 -and $v2 -lt 9)) { return @{ rs = [string]$rsn[2]; tr = $tr } }
        $cs = FkCall $f 'gl-project'
        if ($cs -eq 'missing') { return @{ rs = 'missing-call'; tr = $tr } }
        if ($cs -eq 'fail') { return @{ rs = [string]$rsn[5]; tr = $tr } }
        $code = FkLast $f 'gl-project'
        if (FkOeq $code '200') { $rs = '' }
        elseif (FkOeq $code '401') { $rs = [string]$rsn[3] }
        elseif ((FkOeq $code '403') -or (FkOeq $code '404')) { $rs = [string]$rsn[4] }
        elseif ([regex]::IsMatch($code, '^5[0-9][0-9]$')) { $rs = [string]$rsn[5] }
        else { $rs = [string]$rsn[2] }
        return @{ rs = $rs; tr = $tr }
    }
    function FkDetect($f, $stp, $rsn, $adp) {
        # Detection, cell by cell of the detection procedure table (README Part X has the map). Output: adapter / trail / reason / intake.
        # The first word is the plan's adapter. When it is local and a second word follows, that word is the intake adapter (M112, the fragment's
        # "intake only" subsection) and the plan's conclusion stays tl-forced. Left-over words (a second word after github, a third after gitlab,
        # anything after local {intake}) and an intake word that is not a tracker adapter name are tl-unsupported. Intake is the intake adapter's
        # name (reached), its reason (not reached) or - (no intake adapter).
        $trail = [string]$stp[0]; $rs = ''; $plat = ''; $intake = '-'
        if (FkOeq $f.setting '-') { $rs = [string]$rsn[0] }
        else {
            $w = @(FkWords $f.setting); $v = $w[0]
            if (FkOeq $v $adp[0]) {
                if ($w.Count -eq 1) { $rs = [string]$rsn[1] }
                else {
                    $iv = $w[1]; $lim = 2; if (FkOeq $iv $adp[2]) { $lim = 3 }
                    if ((FkOeq $iv $adp[0]) -or -not (FkIn $iv $adp) -or $w.Count -gt $lim) { $rs = [string]$rsn[2] }
                    else {
                        $rs = [string]$rsn[1]; $ib = ''; if ($w.Count -ge 3) { $ib = $w[2] }
                        $pr = FkProbe $f $iv $ib $stp $rsn $adp
                        if ($pr.rs -eq '') { $intake = $iv } else { $intake = [string]$pr.rs }
                    }
                }
            }
            elseif (-not (FkIn $v $adp)) { $rs = [string]$rsn[2] }
            else {
                $lim = 1; if (FkOeq $v $adp[2]) { $lim = 2 }
                if ($w.Count -gt $lim) { $rs = [string]$rsn[2] }
                else {
                    $plat = $v; $b = ''; if ($w.Count -ge 2) { $b = $w[1] }
                    $pr = FkProbe $f $v $b $stp $rsn $adp
                    $rs = [string]$pr.rs; $trail += [string]$pr.tr
                }
            }
        }
        if ($rs -ne '') { $trail += ' ' + $stp[3]; $plat = $adp[0] }
        $rso = $rs; if ($rso -eq '') { $rso = '-' }
        $T = @($trail -split ' ')
        $concl = $T[$T.Count - 1]
        if ((FkOeq $T[$T.Count - 1] $stp[3]) -and $T.Count -ge 2) { $concl += ' ' + $T[$T.Count - 2] }
        if ($rs -ne '') { $concl += ' ' + $rs }
        return @{ got = ($plat + ' / ' + $trail + ' / ' + $rso + ' / ' + $intake); want = ($f.wad + ' / ' + $f.wtr + ' / ' + $f.wre + ' / ' + $f.wint); concl = $concl; created = '-'; lkeys = '-' }
    }
    function FkIntake($f, $itn, $aln, $lbn) {
        # Intake -- the mixed form's candidate filter (M112, the fragment's "intake only" subsection, "drop from the candidates"; github response shape only).
        # The candidate-list call is named by the first tracker-intake-items name. An unread list (missing call, exit code, not a JSON array) is the
        # second tracker-intake-alerts name. Otherwise each outermost object (cut by brace depth -- labels are inner objects) is dropped when it carries
        # a tracker-labels label or when its number is in the absorbed block (local-absorb) of a local milestone document without a release mark.
        # The rest are the numbers in ascending order (- when none).
        $c = [string]$itn[0]; $fail = [string]$aln[1]
        $r = @{ got = $fail; want = $f.wint; concl = $fail; created = '-'; lkeys = '-' }
        if ((FkCall $f $c) -ne 'ok') { return $r }
        $s = FkTrim (FkAll $f $c)
        if (-not ($s.StartsWith('[', [System.StringComparison]::Ordinal) -and $s.EndsWith(']', [System.StringComparison]::Ordinal))) { return $r }
        $rel = OrdSet @(); $ab = OrdSet @(); $tl = OrdSet @($lbn)
        foreach ($lc in $f.lc) { $w = @(FkWords $lc); if ($w.Count -ge 2 -and (FkOeq $w[1] 'unreleased')) { [void]$rel.Add($w[0]) } }
        foreach ($la in $f.la) { $w = @(FkWords $la); if ($w.Count -ge 1 -and $rel.Contains($w[0])) { for ($j = 1; $j -lt $w.Count; $j++) { [void]$ab.Add(($w[$j] -replace '^#', '')) } } }
        $nums = New-Object System.Collections.Generic.List[int]
        $d = 0; $sb = New-Object System.Text.StringBuilder
        for ($i = 1; $i -lt $s.Length - 1; $i++) {
            $ch = $s[$i]
            if ($ch -eq [char]'{') { $d++; if ($d -eq 1) { [void]$sb.Clear(); continue } }
            elseif ($ch -eq [char]'}') {
                $d--
                if ($d -eq 0) {
                    $ob = $sb.ToString(); $num = FkJnum $ob 'number'; $skip = ($num -eq '' -or $ab.Contains($num))
                    $pp = $ob; $key = '"name":"'
                    while (-not $skip -and ($j = $pp.IndexOf($key, [System.StringComparison]::Ordinal)) -ge 0) {
                        $pp = $pp.Substring($j + $key.Length); $k = $pp.IndexOf([char]'"'); $nm = $pp.Substring(0, [Math]::Max($k, 0)); $pp = $pp.Substring($k + 1)
                        if ($tl.Contains($nm)) { $skip = $true }
                    }
                    if (-not $skip) { [void]$nums.Add([int]$num) }
                    continue
                }
            }
            if ($d -ge 1) { [void]$sb.Append($ch) }
        }
        $arr = $nums.ToArray(); [System.Array]::Sort($arr)
        $o = ($arr | ForEach-Object { [string]$_ }) -join ' '
        if ($o -eq '') { $o = '-' }
        return @{ got = $o; want = $f.wint; concl = 'candidates'; created = '-'; lkeys = '-' }
    }
    function FkConvert($f, $cvn, $adp) {
        # Conversion per the "conversion" subsection: targets (ms-min-mark only), pairing (list heads + pointer view),
        # preconditions (with the connected-repo exception), stop order (list failure first), plan, attach list, pointer lines.
        # The response shape follows the fixture's adapter (third name of tracker-adapters = gitlab).
        $gl = FkOeq $f.adapter ([string]$adp[2])
        $doc = FkDict; $ptr = FkDict; $cep = FkDict; $isT = FkDict
        $since = -1; $maxc = 0; $tg = New-Object System.Collections.Generic.List[string]
        foreach ($le in $f.le) {
            $w = @(FkWords $le); $k = $w[0]; $p = [regex]::Replace($w[2], '^pointer=#?', ''); $doc[$k] = FkTokRest $le 3
            if (FkOeq $w[1] 'open') { [void]$tg.Add($k); $isT[$k] = 1; if ($p -ne '-') { $ptr[$k] = $p } }
        }
        foreach ($lc in $f.lc) {
            $w = @(FkWords $lc); $k = $w[0]; $doc[$k] = FkTokRest $lc 4; $n = FkKnum $k; if ($n -gt $maxc) { $maxc = $n }
            if ((FkOeq $w[1] 'released') -and ($since -lt 0 -or $n -lt $since)) { $since = $n }
        }
        $floor = $since; if ($floor -lt 0) { $floor = 0 }
        foreach ($lc in $f.lc) {
            $w = @(FkWords $lc); $k = $w[0]; $n = FkKnum $k
            if (-not (FkOeq $w[1] 'released') -and $n -ge $floor) {
                [void]$tg.Add($k); $isT[$k] = 1; $cep[$k] = [regex]::Replace($w[2], '^epic=', ''); $p = [regex]::Replace($w[3], '^pointer=#?', ''); if ($p -ne '-') { $ptr[$k] = $p }
            }
        }
        $tgt = @((FkSortKeys $tg) -split ' ' | Where-Object { $_ -ne '' })
        $sw = @(FkWords $f.setting); $connected = FkOeq $sw[0] $f.adapter
        $hc = FkDict; $hn = FkDict; $ht = FkDict; $hs = FkDict; $lk = New-Object System.Collections.Generic.List[string]
        $lfail = $false; $numKey = 'number'; if ($gl) { $numKey = 'iid' }
        foreach ($c in @('list-epic', 'list-cycle')) {
            $s = FkListBody $f $c $gl
            if ($null -eq $s) { $lfail = $true; continue }
            while (($i = $s.IndexOf([char]'{')) -ge 0) {
                $s = $s.Substring($i + 1); $j = $s.IndexOf([char]'}'); if ($j -lt 0) { break }
                $ob = $s.Substring(0, $j); $s = $s.Substring($j + 1)
                $num = FkJnum $ob $numKey; $ti = FkJstr $ob 'title'; $hd = FkHead $ti
                if ($hd -eq '') { continue }
                $hk = $hd + '|' + $num; if ($hs.ContainsKey($hk)) { continue }; $hs[$hk] = 1
                if (-not $hc.ContainsKey($hd)) { $hc[$hd] = 0; $hn[$hd] = $num; $ht[$hd] = New-Object System.Collections.Generic.List[string]; [void]$lk.Add($hd) }
                $hc[$hd] = [int]$hc[$hd] + 1; [void]$ht[$hd].Add($ti)
            }
        }
        $lks = FkSortKeys $lk
        $unp = New-Object System.Collections.Generic.List[string]; $tdf = New-Object System.Collections.Generic.List[string]
        $dup = New-Object System.Collections.Generic.List[string]; $pb = New-Object System.Collections.Generic.List[string]; $pg = FkDict
        foreach ($k in @($hc.Keys)) {
            if (-not $doc.ContainsKey($k)) { if (-not ($connected -and $k.StartsWith('M', [System.StringComparison]::Ordinal) -and (FkKnum $k) -gt $maxc)) { [void]$unp.Add($k) } }
            else { foreach ($t in $ht[$k]) { if (-not (FkOeq $t ([string]$doc[$k]))) { [void]$tdf.Add($k); break } } }
            if ([int]$hc[$k] -ge 2) { [void]$dup.Add($k) }
        }
        foreach ($k in $tgt) {
            if (-not $ptr.ContainsKey($k)) { continue }
            if (-not (FkOeq (FkHead (FkViewTitle $f ('view-' + $ptr[$k]) $gl)) $k)) { [void]$pb.Add($k) } else { $pg[$k] = $ptr[$k] }
        }
        $stop = ''
        if ($lfail) { $stop = [string]$cvn[6] }
        elseif ($pb.Count -gt 0) { $stop = $cvn[5] + ' ' + (FkSortKeys $pb) }
        elseif ($unp.Count -gt 0) { $stop = $cvn[2] + ' ' + (FkSortKeys $unp) }
        elseif ($tdf.Count -gt 0) { $stop = $cvn[3] + ' ' + (FkSortKeys $tdf) }
        elseif ($dup.Count -gt 0) { $stop = $cvn[4] + ' ' + (FkSortKeys $dup) }
        $wa = $f.wattach
        if (-not (FkOeq $f.wstop '-')) { $want = 'stop=' + $f.wstop } else { $want = 'stop=- plan=' + ($f.wplan -join ' ') + ' attach=' + $wa + ' pointer=' + $f.wpointer }
        $lko = $lks; if ($lko -eq '') { $lko = '-' }
        if ($stop -ne '') { return @{ got = ('stop=' + $stop); want = $want; concl = @($stop -split ' ')[0]; created = '-'; lkeys = $lko } }
        $res = FkDict; $plan = New-Object System.Collections.Generic.List[string]; $made = New-Object System.Collections.Generic.List[string]; $cl = New-Object System.Collections.Generic.List[string]
        foreach ($k in $tgt) {
            if ($hc.ContainsKey($k) -or $pg.ContainsKey($k)) { $res[$k] = $cvn[1] } else { $res[$k] = $cvn[0] }
            [void]$plan.Add($k + '=' + $res[$k])
            if (FkOeq $res[$k] $cvn[0]) { [void]$made.Add($k) }
            if (-not (FkIn $res[$k] $cl)) { [void]$cl.Add($res[$k]) }
        }
        $att = New-Object System.Collections.Generic.List[string]; $afl = New-Object System.Collections.Generic.List[string]
        foreach ($k in $tgt) {
            if (-not $cep.ContainsKey($k) -or (FkOeq $cep[$k] '-')) { continue }
            $e = [string]$cep[$k]; $eT = $isT.ContainsKey($e)
            if (-not $eT -and -not $hc.ContainsKey($e)) { continue }
            if ((FkOeq $res[$k] $cvn[0]) -or -not ($hc.ContainsKey($e) -or $pg.ContainsKey($e))) { [void]$att.Add($k + '>' + $e); continue }
            if ($pg.ContainsKey($e)) { $enm = [string]$pg[$e] } else { $enm = [string]$hn[$e] }
            if ($pg.ContainsKey($k)) { $cnm = [string]$pg[$k] } else { $cnm = [string]$hn[$k] }
            $lr = [int](FkLinked $f $enm $cnm $gl)
            if ($lr -lt 0) { [void]$afl.Add($k) } elseif ($lr -eq 0) { [void]$att.Add($k + '>' + $e) }
        }
        # An unread attach list stops the conversion -- last in the stop order (M112, rf-150; the eighth declared result name).
        if ($afl.Count -gt 0) { $st = [string]$cvn[7] + ' ' + (FkSortKeys $afl); return @{ got = ('stop=' + $st); want = $want; concl = [string]$cvn[7]; created = '-'; lkeys = $lko } }
        $pt = New-Object System.Collections.Generic.List[string]
        foreach ($k in $tgt) { if (-not $ptr.ContainsKey($k)) { [void]$pt.Add($k) } }
        $ato = $att -join ' '; if ($ato -eq '') { $ato = '-' }
        $mo = $made -join ' '; if ($mo -eq '') { $mo = '-' }
        $pto = $pt -join ' '; if ($pto -eq '') { $pto = '-' }
        return @{ got = ('stop=- plan=' + ($plan -join ' ') + ' attach=' + $ato + ' pointer=' + $pto); want = $want; concl = ($cl -join ' '); created = $mo; lkeys = $lko }
    }
    function FkTable([string]$dir, [string]$trk = '') {
        # <dir> [fragment] -> one object per fixture: Name / Kind / Got / Want / Concl / Created / LKeys / After.
        $t = RdTrk $trk
        $nStp = @(DnNames $TDS_KEY $t); $nRsn = @(DnNames $TLR_KEY $t); $nAdp = @(DnNames $ADP_KEY $t); $nCvn = @(DnNames $TCR_KEY $t)
        $nIt = @(DnNames $TIT_KEY $t); $nAl = @(DnNames $TIA_KEY $t); $nLb = @(DnNames $TLB_KEY $t)
        $rows = New-Object System.Collections.Generic.List[object]
        foreach ($p in @(FkFiles $dir)) {
            $f = FkParse $p
            $r = @{ got = 'bad-kind'; want = '-'; concl = '-'; created = '-'; lkeys = '-' }
            if (FkOeq $f.kind 'detect') { $r = FkDetect $f $nStp $nRsn $nAdp } elseif (FkOeq $f.kind 'convert') { $r = FkConvert $f $nCvn $nAdp } elseif (FkOeq $f.kind 'intake') { $r = FkIntake $f $nIt $nAl $nLb }
            $cc = [string]$r.concl; if ($cc -eq '') { $cc = '-' }
            $ad = [string]$f.adapter; if ($ad -eq '') { $ad = '-' }
            [void]$rows.Add([pscustomobject]@{ Name = [System.IO.Path]::GetFileNameWithoutExtension($p); Kind = $f.kind; Got = [string]$r.got; Want = [string]$r.want; Concl = $cc; Created = [string]$r.created; LKeys = [string]$r.lkeys; After = $f.after; Adapter = $ad })
        }
        return ,$rows
    }
    function FkSum($rows, [string]$mode, [string]$kind = '', [string]$names = '') {
        # <rows> <mis|uncov|idem|pairs> [kind] [names] -> hit names joined by one space (`none` when empty), or for pairs "{after pairs} {fixtures with list heads}".
        $out = New-Object System.Collections.Generic.List[string]
        if ($mode -eq 'mis') { foreach ($r in $rows) { if ((FkOeq $r.Kind $kind) -and -not (FkOeq $r.Got $r.Want)) { [void]$out.Add($r.Name) } } }
        elseif ($mode -eq 'uncov') {
            $seen = OrdSet @()
            foreach ($r in $rows) { if (FkOeq $r.Kind $kind) { foreach ($x in @(FkWords $r.Concl)) { [void]$seen.Add($x) } } }
            foreach ($n in @(FkWords $names)) { if (-not $seen.Contains($n)) { [void]$out.Add($n) } }
        }
        elseif ($mode -eq 'idem') {
            foreach ($r in $rows) {
                if ($r.After -eq '-' -or $r.After -eq '') { continue }
                $j = $null; foreach ($q in $rows) { if (FkOeq $q.Name $r.After) { $j = $q; break } }
                if ($null -eq $j) { [void]$out.Add($r.Name); continue }
                $before = OrdSet @(@(FkWords $r.LKeys) | Where-Object { $_ -ne '-' })
                $aft = OrdSet @(@(FkWords $j.LKeys) | Where-Object { $_ -ne '-' })
                $made = OrdSet @(@(FkWords $r.Created) | Where-Object { $_ -ne '-' })
                $bad = $false
                foreach ($x in $aft) { if (-not $before.Contains($x) -and -not $made.Contains($x)) { $bad = $true } }
                foreach ($x in $made) { if (-not $aft.Contains($x) -or $before.Contains($x)) { $bad = $true } }
                if ($bad) { [void]$out.Add($r.Name) }
            }
        }
        elseif ($mode -eq 'pairad') {
            # adapter names (from names) with no fixture of that kind holding an after pair.
            $pa = OrdSet @()
            foreach ($r in $rows) { if ((FkOeq $r.Kind $kind) -and $r.After -ne '-' -and $r.After -ne '') { [void]$pa.Add([string]$r.Adapter) } }
            foreach ($n in @(FkWords $names)) { if (-not $pa.Contains($n)) { [void]$out.Add($n) } }
        }
        elseif ($mode -eq 'pairs') {
            $p = 0; $h = 0
            foreach ($r in $rows) { if ($r.After -ne '-' -and $r.After -ne '') { $p++ }; if ($r.LKeys -ne '-') { $h++ } }
            return ([string]$p + ' ' + [string]$h)
        }
        if ($out.Count -eq 0) { return 'none' }
        return ($out -join ' ')
    }
    function FkCount([string]$s) { if (FkOeq $s 'none') { return 0 }; return @(FkWords $s).Count }
    function FkPc([string]$dir, [string]$trk = '') {
        # <dir> [fragment] -> ok (the directory exists, at least one detect, one convert and one intake fixture, the six name declarations are not empty -- the intake two are M112) / no.
        if ($dir -eq '' -or -not (Test-Path -LiteralPath $dir -PathType Container)) { return 'no' }
        $t = RdTrk $trk
        $nd = 0; $nc = 0; $ni = 0
        foreach ($p in @(FkFiles $dir)) {
            $l1 = [string](@([System.IO.File]::ReadAllLines($p)) | Select-Object -First 1)
            if (FkOeq $l1 'kind: detect') { $nd++ } elseif (FkOeq $l1 'kind: convert') { $nc++ } elseif (FkOeq $l1 'kind: intake') { $ni++ }
        }
        foreach ($k in @($TDS_KEY, $TLR_KEY, $ADP_KEY, $TCR_KEY, $TIT_KEY, $TIA_KEY)) { if (@(DnNames $k $t).Count -eq 0) { $nd = 0 } }
        if ($nd -gt 0 -and $nc -gt 0 -and $ni -gt 0) { return 'ok' } else { return 'no' }
    }
    function FkHygiene([string]$dir) {
        # <dir> -> fixtures breaking hygiene (first line is not a kind line / not exactly one origin line / origin neither `synthetic` nor a
        #    repo file / a byte outside tab and printable ASCII / a run of six or more digits / token, node-ID or avatar shapes), `none` when clean.
        $latin = [System.Text.Encoding]::GetEncoding(28591)
        $out = New-Object System.Collections.Generic.List[string]
        foreach ($p in @(FkFiles $dir)) {
            $lines = @($latin.GetString([System.IO.File]::ReadAllBytes($p)) -split "`n")
            if ($lines.Count -gt 0 -and $lines[$lines.Count - 1] -eq '') { $lines = @($lines | Select-Object -First ($lines.Count - 1)) }
            $bad = $false; $norig = 0
            if ($lines.Count -eq 0) { $bad = $true }
            for ($i = 0; $i -lt $lines.Count; $i++) {
                $s = $lines[$i]; if ($s.EndsWith("`r", [System.StringComparison]::Ordinal)) { $s = $s.Substring(0, $s.Length - 1) }
                if ($i -eq 0 -and -not ((FkOeq $s 'kind: detect') -or (FkOeq $s 'kind: convert') -or (FkOeq $s 'kind: intake'))) { $bad = $true }
                if ([regex]::IsMatch($s, '[^\t -~]')) { $bad = $true }
                if ([regex]::IsMatch($s, '[0-9]{6}')) { $bad = $true }
                if ([regex]::IsMatch($s, 'gh[pousr]_[A-Za-z0-9]|github_pat_|glpat-|node_id|avatars[.]githubusercontent|runners_token')) { $bad = $true }
                if ($s.StartsWith('origin: ', [System.StringComparison]::Ordinal)) {
                    $norig++; $v = $s.Substring(8)
                    if (-not (FkOeq $v 'synthetic')) {
                        $op = Join-Path $ROOT $v
                        if ($v.StartsWith('/', [System.StringComparison]::Ordinal) -or $v.IndexOf('..', [System.StringComparison]::Ordinal) -ge 0 -or -not (Test-Path -LiteralPath $op -PathType Leaf) -or (Get-Item -LiteralPath $op).Length -eq 0) { $bad = $true }
                    }
                }
            }
            if ($bad -or $norig -ne 1) { [void]$out.Add([System.IO.Path]::GetFileName($p)) }
        }
        if ($out.Count -eq 0) { return 'none' }
        return ($out -join ' ')
    }
    function FkWriteLines([string]$path, $lines) {
        [System.IO.File]::WriteAllText($path, ((@($lines) -join "`n") + "`n"), (New-Object System.Text.UTF8Encoding($false)))
    }
    function FkCopy([string]$src, [string]$dst) {
        # <src dir> <dst dir> -> copies the fixtures and the README into a fresh directory.
        if (Test-Path -LiteralPath $dst) { Remove-Item -Recurse -Force -LiteralPath $dst }
        New-Item -ItemType Directory -Force -Path $dst | Out-Null
        if ($src -eq '') { return }
        foreach ($p in @(FkFiles $src)) { Copy-Item -LiteralPath $p -Destination $dst }
        $rm = Join-Path $src 'README.md'; if (Test-Path -LiteralPath $rm) { Copy-Item -LiteralPath $rm -Destination $dst }
    }
    function FkEdit([string]$path, [string]$head, [string]$new) {
        # replaces the first line starting with the head by the new line (appends it when there is none).
        if ($path -eq '' -or -not (Test-Path -LiteralPath $path -PathType Leaf)) { return }
        $done = $false; $out = New-Object System.Collections.Generic.List[string]
        foreach ($l in [System.IO.File]::ReadAllLines($path)) {
            if (-not $done -and $l.StartsWith($head, [System.StringComparison]::Ordinal)) { [void]$out.Add($new); $done = $true } else { [void]$out.Add($l) }
        }
        if (-not $done) { [void]$out.Add($new) }
        FkWriteLines $path $out
    }
    function FkPick([string]$dir, [string]$line, [string]$mode) {
        # -> fixture paths that hold a line equal to the given one (first: only the first such fixture).
        $out = New-Object System.Collections.Generic.List[string]
        foreach ($p in @(FkFiles $dir)) {
            foreach ($l in [System.IO.File]::ReadAllLines($p)) { if (FkOeq $l $line) { [void]$out.Add($p); break } }
            if ($mode -eq 'first' -and $out.Count -gt 0) { break }
        }
        return @($out)
    }
    function FkWire([string]$key) {
        # -> a fragment copy where the first name of that declaration becomes zzz-wired (wiring control).
        $fx = Join-Path $sbx 'conv-trk-wire.md'
        $o = [string](@(DnNames $key $CONV_TRK) | Select-Object -First 1)
        $k = ([string][char]0x60) + $key + ([string][char]0x60)
        $out = New-Object System.Collections.Generic.List[string]
        foreach ($l in [System.IO.File]::ReadAllLines($CONV_TRK, [System.Text.Encoding]::UTF8)) {
            $i = $l.IndexOf($k, [System.StringComparison]::Ordinal)
            if ($i -ge 0 -and $o -ne '') {
                $t = $l.Substring($i + $k.Length); $j = $t.IndexOf(' ' + $o, [System.StringComparison]::Ordinal)
                if ($j -ge 0) { $l = $l.Substring(0, $i + $k.Length) + $t.Substring(0, $j + 1) + 'zzz-wired' + $t.Substring($j + 1 + $o.Length) }
            }
            [void]$out.Add($l)
        }
        FkWriteLines $fx $out
        return $fx
    }
    function FkItemsBad([string]$t = '') {
        # [fragment] -> how many tracker-intake-items names are not tracker-read-items / tracker-write-items names (M112 review block 1).
        if ($t -eq '') { $t = $CONV_TRK }
        $rw = OrdSet (@(DnNames $RDI_KEY $t) + @(DnNames $WRI_KEY $t))
        $n = 0; foreach ($x in @(DnNames $TIT_KEY $t)) { if (-not $rw.Contains($x)) { $n++ } }
        return [string]$n
    }
    function FkWritesMissing([string]$t = '') {
        # [fragment] -> how many writes tracker-intake-writes calls (values other than none) are not tracker-intake-items names.
        if ($t -eq '') { $t = $CONV_TRK }
        $it = OrdSet @(DnNames $TIT_KEY $t)
        $n = 0
        foreach ($x in @(DnNames $IWW_KEY $t)) { $i = $x.IndexOf([char]'='); $v = $x.Substring($i + 1); if (-not (FkOeq $v 'none') -and -not $it.Contains($v)) { $n++ } }
        return [string]$n
    }
    function FkItemsScope([string]$t = '') {
        # [fragment] -> scope mismatches of tracker-intake-items (M112 review round 1 block 1): declared reads named rd-intake- that are missing,
        # plus names that are declared read or write items but neither an rd-intake- read nor a write of range intake.
        if ($t -eq '') { $t = $CONV_TRK }
        $it = OrdSet @(DnNames $TIT_KEY $t)
        $rd = @(@(DnNames $RDI_KEY $t) | Where-Object { ([string]$_).StartsWith('rd-intake-', [System.StringComparison]::Ordinal) })
        $exp = OrdSet $rd
        foreach ($x in @(DnNames $WRR_KEY $t)) { $i = $x.IndexOf([char]'='); if ($i -gt 0 -and (FkOeq $x.Substring($i + 1) 'intake')) { [void]$exp.Add($x.Substring(0, $i)) } }
        $rw = OrdSet (@(DnNames $RDI_KEY $t) + @(DnNames $WRI_KEY $t))
        $n = 0
        foreach ($x in $rd) { if (-not $it.Contains([string]$x)) { $n++ } }
        foreach ($x in @(DnNames $TIT_KEY $t)) { if ($rw.Contains($x) -and -not $exp.Contains($x)) { $n++ } }
        return [string]$n
    }
    function FkRename([string]$key, [string]$old, [string]$new) {
        # -> a fragment copy where that one name of the declaration line is renamed (removed when new is empty) (M112 review controls).
        $fx = Join-Path $sbx 'conv-trk-rename.md'
        $k = ([string][char]0x60) + $key + ([string][char]0x60)
        $out = New-Object System.Collections.Generic.List[string]
        foreach ($l in [System.IO.File]::ReadAllLines($CONV_TRK, [System.Text.Encoding]::UTF8)) {
            $i = $l.IndexOf($k, [System.StringComparison]::Ordinal)
            if ($i -ge 0) {
                $t = $l.Substring($i + $k.Length) + ' '; $j = $t.IndexOf(' ' + $old + ' ', [System.StringComparison]::Ordinal)
                if ($j -ge 0) { $r = ' '; if ($new -ne '') { $r = ' ' + $new + ' ' }; $t = $t.Substring(0, $j) + $r + $t.Substring($j + $old.Length + 2) }
                if ($t.EndsWith(' ', [System.StringComparison]::Ordinal)) { $t = $t.Substring(0, $t.Length - 1) }
                $l = $l.Substring(0, $i + $k.Length) + $t
            }
            [void]$out.Add($l)
        }
        FkWriteLines $fx $out
        return $fx
    }
    function FkReadmeBad([string]$dir) {
        # <dir> -> RcReadmeBad on that directory; 1 when the directory is empty (no declaration) -- RcReadmeBad with an empty argument
        #    reads every record directory, so passing it through would be vacuous.
        if ($dir -eq '') { return '1' }
        return (RcReadmeBad $dir)
    }
    function FkSub([string]$dir, [string]$kind, [string]$head, [string]$from, [string]$to) {
        # in the fixtures of that kind, replaces every occurrence of `from` by `to` (literally) on lines starting with the head (M112 controls).
        foreach ($p in @(FkFiles $dir)) {
            $ls = @([System.IO.File]::ReadAllLines($p)); if ($ls.Count -eq 0 -or -not (FkOeq $ls[0] ('kind: ' + $kind))) { continue }
            $out = New-Object System.Collections.Generic.List[string]
            foreach ($l in $ls) { if ($l.StartsWith($head, [System.StringComparison]::Ordinal)) { $l = $l.Replace($from, $to) }; [void]$out.Add($l) }
            FkWriteLines $p $out
        }
    }
    function FkDrop([string]$dir, [string]$kind, [string]$head) {
        # removes every line starting with the head from the fixtures of that kind (M112 controls).
        foreach ($p in @(FkFiles $dir)) {
            $ls = @([System.IO.File]::ReadAllLines($p)); if ($ls.Count -eq 0 -or -not (FkOeq $ls[0] ('kind: ' + $kind))) { continue }
            FkWriteLines $p @($ls | Where-Object { -not $_.StartsWith($head, [System.StringComparison]::Ordinal) })
        }
    }
    function FkUp($rows) { if ((FkCount (FkSum $rows 'mis' 'intake')) -gt (FkCount (FkSum $fkReal 'mis' 'intake'))) { return 'up' } else { return 'same' } }
    function CvStray([string]$skBase = '') {
        # [root] -> backticked `cv-` tokens in the skill documents that are not names of `tracker-convert-results:` (same shape as DxStray).
        $cs = OrdSet @(DnNames $TCR_KEY $CONV_TRK)
        $bad = 0
        foreach ($t in @(SkTokens 'cv-' $skBase)) { if ($t -ne '' -and -not $cs.Contains($t)) { $bad++ } }
        return [string]$bad
    }
    $FK_DIR = FkDir
    if (PartOn 'X') {
    $fkReal = FkTable $FK_DIR
    # (X9) extraction positive-control -- the declared directory exists, holds detect and convert fixtures, and the four name declarations are not empty.
    Chk "X9: extraction positive-control - fixture dir, detect and convert fixtures, four name declarations non-empty" (FkPc $FK_DIR) 'ok'
    # (X10) the fixture README names the fixture files one-to-one (RcReadmeBad pointed at that directory).
    Chk "X10: main check - the fixture README names the same set as the fixture files" (FkReadmeBad $FK_DIR) '0'
    # (X11) fixture hygiene -- kind first line, one origin line (synthetic or a repo file), ASCII, sanitized shapes.
    Chk "X11: main check - every fixture keeps the kind line, one origin line, ASCII and the sanitized shapes" (FkHygiene $FK_DIR) 'none'
    # (X12-X14) detection -- adapter / trail / reason per state equal the expectation; every declared step and reason concludes at least once.
    Chk "X12: main check - per detect fixture the reference adapter, trail and reason equal the expectation" (FkSum $fkReal 'mis' 'detect') 'none'
    Chk "X13: main check - every tracker-detect-steps step concludes in at least one detect fixture" (FkSum $fkReal 'uncov' 'detect' (@(DnNames $TDS_KEY $CONV_TRK) -join ' ')) 'none'
    Chk "X14: main check - every tracker-local-reasons reason concludes in at least one detect fixture" (FkSum $fkReal 'uncov' 'detect' (@(DnNames $TLR_KEY $CONV_TRK) -join ' ')) 'none'
    # (X15, X16) conversion -- plan / stop / attach per state equal the expectation; every declared result appears at least once.
    Chk "X15: main check - per convert fixture the reference plan, stop reason and keys, and attach list equal the expectation" (FkSum $fkReal 'mis' 'convert') 'none'
    Chk "X16: main check - every tracker-convert-results result appears in at least one convert fixture" (FkSum $fkReal 'uncov' 'convert' (@(DnNames $TCR_KEY $CONV_TRK) -join ' ')) 'none'
    # (X17, X18) idempotence -- the keys the reference creates equal the keys newly present in the after state's lists; X18 is the positive-control.
    Chk "X17: main check - the keys a first conversion creates equal the keys new in the after state's lists" (FkSum $fkReal 'idem') 'none'
    $fkPr = @((FkSum $fkReal 'pairs') -split ' ')
    Chk "X18: extraction positive-control - at least one after pair and at least one fixture with list heads" $(if ([int]$fkPr[0] -gt 0 -and [int]$fkPr[1] -gt 0) { 'ok' } else { 'no' }) 'ok'
    # (X19) backticked `cv-` tokens in skill documents are declared result names.
    Chk "X19: main check - every backticked cv- token in the skill documents is a tracker-convert-results name" (CvStray) '0'
    # --- controls (control-reads-delta) -- change one copy and ask the verdict's response as a difference ---
    $fkc20 = Join-Path $sbx 'fk-c20'; FkCopy $FK_DIR $fkc20
    FkEdit ([string](@(FkPick $fkc20 'kind: detect' 'first') | Select-Object -First 1)) 'expect-trail:' 'expect-trail: zz-flipped'
    Chk "X20: control - a copy with one detect expectation flipped has one more detect mismatch" ([string]((FkCount (FkSum (FkTable $fkc20) 'mis' 'detect')) - (FkCount (FkSum $fkReal 'mis' 'detect')))) '1'
    $fkc21 = Join-Path $sbx 'fk-c21'; FkCopy $FK_DIR $fkc21
    FkEdit ([string](@(FkPick $fkc21 'kind: convert' 'first') | Select-Object -First 1)) 'expect-stop:' 'expect-stop: zz-flipped'
    Chk "X21: control - a copy with one convert expectation flipped has one more convert mismatch" ([string]((FkCount (FkSum (FkTable $fkc21) 'mis' 'convert')) - (FkCount (FkSum $fkReal 'mis' 'convert')))) '1'
    $fkc22 = Join-Path $sbx 'fk-c22'; FkCopy $FK_DIR $fkc22
    $fkR = @(DnNames $TLR_KEY $CONV_TRK); $fkLast = [string]$fkR[$fkR.Count - 1]
    foreach ($p in @(FkPick $fkc22 ('expect-reason: ' + $fkLast) 'all')) { Remove-Item -Force -LiteralPath $p }
    Chk "X22: control - a copy without the fixtures ending in the last reason has one more unconcluded reason" ([string]((FkCount (FkSum (FkTable $fkc22) 'uncov' 'detect' ($fkR -join ' '))) - (FkCount (FkSum $fkReal 'uncov' 'detect' ($fkR -join ' '))))) '1'
    $fkc23 = Join-Path $sbx 'fk-c23'; FkCopy $FK_DIR $fkc23
    $fk23 = ''
    foreach ($p in @(FkFiles $fkc23)) { foreach ($l in [System.IO.File]::ReadAllLines($p)) { if ($l.StartsWith('after: ', [System.StringComparison]::Ordinal) -and -not (FkOeq $l 'after: -')) { $fk23 = $p; break } }; if ($fk23 -ne '') { break } }
    if ($fk23 -ne '') { [System.IO.File]::AppendAllText($fk23, "local-epic: E9 open pointer=- E9 - An extra epic`n") }
    Chk "X23: control - a copy adding one target epic to the first after-pair fixture has one more idempotence mismatch" ([string]((FkCount (FkSum (FkTable $fkc23) 'idem')) - (FkCount (FkSum $fkReal 'idem')))) '1'
    # (X24-X26) wiring controls -- a fragment copy with the first declared name renamed changes the conclusions, so mismatches rise.
    Chk "X24: control - a fragment copy renaming the first tracker-convert-results name raises convert mismatches" $(if ((FkCount (FkSum (FkTable $FK_DIR (FkWire $TCR_KEY)) 'mis' 'convert')) -gt (FkCount (FkSum $fkReal 'mis' 'convert'))) { 'up' } else { 'same' }) 'up'
    Chk "X25: control - a fragment copy renaming the first tracker-detect-steps name raises detect mismatches" $(if ((FkCount (FkSum (FkTable $FK_DIR (FkWire $TDS_KEY)) 'mis' 'detect')) -gt (FkCount (FkSum $fkReal 'mis' 'detect'))) { 'up' } else { 'same' }) 'up'
    Chk "X26: control - a fragment copy renaming the first tracker-local-reasons name raises detect mismatches" $(if ((FkCount (FkSum (FkTable $FK_DIR (FkWire $TLR_KEY)) 'mis' 'detect')) -gt (FkCount (FkSum $fkReal 'mis' 'detect'))) { 'up' } else { 'same' }) 'up'
    # (X27) control -- with the tracker-fake-dir declaration line removed the directory is not found and the positive-control is no (real: ok).
    $fkNoFake = Join-Path $sbx 'conv-trk-nofake.md'
    $fkBt = ([string][char]0x60) + $TFD_KEY + ([string][char]0x60)
    FkWriteLines $fkNoFake @([System.IO.File]::ReadAllLines($CONV_TRK, [System.Text.Encoding]::UTF8) | Where-Object { $_.IndexOf($fkBt, [System.StringComparison]::Ordinal) -lt 0 })
    Chk "X27: control - a fragment copy without the tracker-fake-dir declaration makes the fixture positive-control no" ((FkPc (FkDir $fkNoFake) $fkNoFake) + '|' + (FkPc $FK_DIR)) 'no|ok'
    # (X28) control -- a skill copy holding one undeclared cv- token raises X19 by one.
    $fkSk = Join-Path $sbx 'fk-sk'
    if (Test-Path -LiteralPath $fkSk) { Remove-Item -Recurse -Force -LiteralPath $fkSk }
    New-Item -ItemType Directory -Force -Path $fkSk | Out-Null
    Copy-Item -Recurse -LiteralPath (Join-Path $ROOT 'skills') -Destination $fkSk
    [System.IO.File]::AppendAllText((Join-Path (Join-Path (Join-Path $fkSk 'skills') 'convert') 'SKILL.md'), ([string][char]0x60) + 'cv-zz-fixture' + ([string][char]0x60) + "`n")
    Chk "X28: control - a skill copy with an undeclared cv- token has one more stray token" ([string]([int](CvStray $fkSk) - [int](CvStray))) '1'
    # (X29) control -- a copy adding two fixtures (one non-ASCII byte, one six-digit run) has two more hygiene breaks.
    $fkc29 = Join-Path $sbx 'fk-c29'; FkCopy $FK_DIR $fkc29
    [System.IO.File]::WriteAllBytes((Join-Path $fkc29 'zz-nonascii.txt'), [byte[]](@([System.Text.Encoding]::ASCII.GetBytes("kind: detect`norigin: synthetic`nsetting: caf")) + @(0xC3, 0xA9, 0x0A)))
    FkWriteLines (Join-Path $fkc29 'zz-digits.txt') @('kind: detect', 'origin: synthetic', 'setting: 1234567')
    Chk "X29: control - a copy adding a non-ASCII and a six-digit fixture has two more hygiene breaks" ([string]((FkCount (FkHygiene $fkc29)) - (FkCount (FkHygiene $FK_DIR)))) '2'
    # (X30) control -- a copy adding one fixture missing from the README raises X10 by one.
    $fkc30 = Join-Path $sbx 'fk-c30'; FkCopy $FK_DIR $fkc30
    FkWriteLines (Join-Path $fkc30 'zz-extra.txt') @('kind: detect', 'origin: synthetic', 'setting: -')
    Chk "X30: control - a copy adding a fixture missing from the README has one more README mismatch" ([string]([int](FkReadmeBad $fkc30) - [int](FkReadmeBad $FK_DIR))) '1'
    # (X31, X32, M111) the idempotence pair (X17) stands per tracker adapter -- every tracker-adapters name past the first (local
    #    documents) has at least one convert fixture holding an after pair. The control clears every after line of the last adapter's fixtures.
    $fkAd = @(DnNames $ADP_KEY $CONV_TRK); $fkTa = (@($fkAd | Select-Object -Skip 1) -join ' ')
    Chk "X31: extraction positive-control - every tracker adapter has a convert fixture holding an after pair" (FkSum $fkReal 'pairad' 'convert' $fkTa) 'none'
    $fkc32 = Join-Path $sbx 'fk-c32'; FkCopy $FK_DIR $fkc32
    foreach ($p in @(FkPick $fkc32 ('adapter: ' + [string]$fkAd[$fkAd.Count - 1]) 'all')) { FkEdit $p 'after:' 'after: -' }
    Chk "X32: control - a copy clearing the after lines of the last adapter's fixtures has one more adapter without a pair" ([string]((FkCount (FkSum (FkTable $fkc32) 'pairad' 'convert' $fkTa)) - (FkCount (FkSum $fkReal 'pairad' 'convert' $fkTa)))) '1'
    # (X42, M112) intake -- the mixed form's candidate filter (the fragment's "intake only" subsection). Per fixture the remaining candidates (or the alert name) equal the expectation.
    Chk "X42: main check - per intake fixture the reference remaining candidates equal the expectation" (FkSum $fkReal 'mis' 'intake') 'none'
    # controls -- one flipped expectation (difference 1), the unreleased condition (released -> unreleased), the absorbed-block lines (local-absorb removed),
    #    declaration wiring (first tracker-intake-items name) and the label filter (tide: label names renamed).
    $fkc43 = Join-Path $sbx 'fk-c43'; FkCopy $FK_DIR $fkc43
    FkEdit ([string](@(FkPick $fkc43 'kind: intake' 'first') | Select-Object -First 1)) 'expect-intake:' 'expect-intake: zz-flipped'
    Chk "X43: control - a copy with one intake expectation flipped has one more intake mismatch" ([string]((FkCount (FkSum (FkTable $fkc43) 'mis' 'intake')) - (FkCount (FkSum $fkReal 'mis' 'intake')))) '1'
    $fkc44 = Join-Path $sbx 'fk-c44'; FkCopy $FK_DIR $fkc44
    FkSub $fkc44 'intake' 'local-cycle: ' ' released ' ' unreleased '
    Chk "X44: control - a copy turning the intake fixtures' released local documents unreleased raises intake mismatches" (FkUp (FkTable $fkc44)) 'up'
    $fkc45 = Join-Path $sbx 'fk-c45'; FkCopy $FK_DIR $fkc45
    FkDrop $fkc45 'intake' 'local-absorb:'
    Chk "X45: control - a copy without the intake fixtures' absorbed-block lines raises intake mismatches" (FkUp (FkTable $fkc45)) 'up'
    Chk "X46: control - a fragment copy renaming the first tracker-intake-items name raises intake mismatches" (FkUp (FkTable $FK_DIR (FkWire $TIT_KEY))) 'up'
    $fkc47 = Join-Path $sbx 'fk-c47'; FkCopy $FK_DIR $fkc47
    FkSub $fkc47 'intake' 'out: ' '"name":"tide:' '"name":"zz:'
    Chk "X47: control - a copy renaming the tide labels in the intake fixtures raises intake mismatches" (FkUp (FkTable $fkc47)) 'up'
    # (X48, X49, M112 review block 1) each name of the intake-item declaration -- the reference reads only the first name, so these two ask the rest.
    Chk "X48: main check - every tracker-intake-items name is a declared read or write item name" (FkItemsBad) '0'
    Chk "X49: main check - every write tracker-intake-writes calls is a tracker-intake-items name" (FkWritesMissing) '0'
    $fkItL = [string](@(DnNames $TIT_KEY $CONV_TRK) | Select-Object -Last 1)
    Chk "X50: control - a fragment copy renaming the last tracker-intake-items name to an undeclared one raises X48 by one" ([string]([int](FkItemsBad (FkRename $TIT_KEY $fkItL 'zz-intake-typo')) - [int](FkItemsBad))) '1'
    Chk "X51: control - a fragment copy dropping the last tracker-intake-items name raises X49 by one" ([string]([int](FkWritesMissing (FkRename $TIT_KEY $fkItL '')) - [int](FkWritesMissing))) '1'
    # (X52~X54, M112 review round 1 block 1) scope of the intake-item declaration -- X48 asks membership and X49 only missing writes. Missing
    # rd-intake- reads and mixed-in non-intake items (declared, but neither an rd-intake- read nor a write of range intake) are X52's. The reference set is derived.
    Chk "X52: main check - tracker-intake-items holds every rd-intake- read and no non-intake item" (FkItemsScope) '0'
    $fkItR = [string](@(@(DnNames $TIT_KEY $CONV_TRK) | Where-Object { ([string]$_).StartsWith('rd-intake-', [System.StringComparison]::Ordinal) }) | Select-Object -Last 1)
    $fkWnx = ''
    foreach ($x in @(DnNames $WRR_KEY $CONV_TRK)) { $i = $x.IndexOf([char]'='); if ($i -gt 0 -and -not (FkOeq $x.Substring($i + 1) 'intake')) { $fkWnx = $x.Substring(0, $i); break } }
    Chk "X53: control - a fragment copy dropping the last rd-intake- read of tracker-intake-items raises X52 by one" ([string]([int](FkItemsScope (FkRename $TIT_KEY $fkItR '')) - [int](FkItemsScope))) '1'
    Chk "X54: control - a fragment copy appending one write item outside range intake to tracker-intake-items raises X52 by one" ([string]([int](FkItemsScope (FkRename $TIT_KEY $fkItL ($fkItL + ' ' + $fkWnx))) - [int](FkItemsScope))) '1'
    }

    # --- (M116) plan input root -- recorded snapshot: same, faults, one read site ------------------------------------------
    # Rules: the fragment's "harness plan input" clause; code: tests/lib/plan-input.ps1. The run-head resolution (`$PLAN_DIR`) sits
    # where the fragment path is set; here we ask its result and the recorded-source branches. Helpers stay outside the part guard
    # (`rf-60`). The static recording is tests/discover/fixtures/snapshot/ (its README holds the shape); the recording for "same" is
    # synthesized on every run from this repo's open plan (highest milestone, open epics) -- a fixed recording would go red on every
    # edit of those docs. Same as the sh twin.
    $PI_FX = Join-Path $ROOT 'tests\discover\fixtures\snapshot'
    $PI_RECNAME = @(PiPairNames (PiDecl $CONV_TRK 'plan-input-switches:')) | Select-Object -First 1
    if ($null -eq $PI_RECNAME) { $PI_RECNAME = '' }
    $PI_SNAPWORD = ''
    $piSrcNames = @(PiPairNames (PiDecl $CONV_TRK 'plan-input-sources:'))
    if ($piSrcNames.Count -ge 2) { $PI_SNAPWORD = $piSrcNames[1] }
    # The shape of a line that reads the real tree's plan path directly: the root variable (case-insensitive -- ps1 variables
    # ignore case) followed within five characters by `docs/milestones` or `docs/epics`. Only the plan input lib pair holds it.
    $PI_DIRECT_RE = '[Rr][Oo][Oo][Tt][ "''(}/]{0,5}docs[/\\](milestones|epics)'
    function PiJsonEsc([string]$s) {
        $s = $s.Replace('\', '\\').Replace('"', '\"').Replace([string][char]9, '\t')
        return $s.Replace('<', '\u003c').Replace('>', '\u003e').Replace('&', '\u0026')
    }
    function PiSynthObj([string]$path, [int]$num, [string]$tasks) {
        # -> one gh-shaped issue object for a local doc (the sh twin's `PI_SYNTH_AWK`)
        $lines = @([System.IO.File]::ReadAllLines($path, $script:PiUtf8))
        $title = ''; if ($lines.Count -gt 0) { $title = $lines[0]; if ($title.StartsWith('# ', [System.StringComparison]::Ordinal)) { $title = $title.Substring(2) } }
        $L = New-Object System.Collections.Generic.List[string]
        $sec = ''
        for ($i = 1; $i -lt $lines.Count; $i++) {
            $t = $lines[$i]
            if ($t.StartsWith('## ', [System.StringComparison]::Ordinal)) { $sec = $t }
            elseif ($tasks -ne '' -and [string]::Equals($sec, $tasks, [System.StringComparison]::Ordinal) -and $t.StartsWith('- ', [System.StringComparison]::Ordinal)) { $t = '- [ ] ' + $t.Substring(2) }
            if ($t -match '^<!-- tracker: #[0-9]+ -->$') { continue }
            $L.Add($t)
        }
        $r = PiTrimRange $L
        $parts = New-Object System.Collections.Generic.List[string]
        for ($i = $r[0]; $i -le $r[1]; $i++) { $parts.Add((PiJsonEsc $L[$i])) }
        return ('{"body":"' + ($parts -join '\n') + '","number":' + $num + ',"state":"OPEN","title":"' + (PiJsonEsc $title) + '"}')
    }
    function PiSynth([string]$plan, [string]$rec) {
        # -> the open plan moved into gh-shaped responses; returns @(@{ Key; Num }) (cycle number 1000+N, epic 900+N)
        if (Test-Path -LiteralPath $rec) { Remove-Item -LiteralPath $rec -Recurse -Force }
        New-Item -ItemType Directory -Force -Path $rec | Out-Null
        $out = @()
        $msd = Join-Path $plan 'milestones'
        $m = MstMax $msd
        $secs = @(PiTokens (PiDecl $CONV_TRK 'plan-input-sections:'))
        $tasks = ''; if ($secs.Count -ge 2) { $tasks = '## ' + $secs[1].Replace('_', ' ') }
        $mEpic = ''
        $cyc = ''
        if ($m -ne '') {
            $mp = Join-Path $msd ('M' + $m + '.md')
            foreach ($ln in [System.IO.File]::ReadAllLines($mp, $script:PiUtf8)) { $mm = [regex]::Match($ln, '^- epic: (E[0-9]+)'); if ($mm.Success) { $mEpic = $mm.Groups[1].Value; break } }
            $cyc = PiSynthObj $mp (1000 + [int]$m) $tasks
            $out += ,@{ Key = ('M' + $m); Num = [string](1000 + [int]$m) }
        }
        PiWrite (Join-Path $rec 'cycles.json') ('[' + $cyc + ']' + [char]10)
        $objs = New-Object System.Collections.Generic.List[string]
        $eps = @(Get-ChildItem -LiteralPath (Join-Path $plan 'epics') -Filter 'E*.md' -File -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName })
        $eps = [string[]]$eps; [Array]::Sort($eps, [System.StringComparer]::Ordinal)   # sort the typed array itself -- sorting a cast copy drops the result
        foreach ($ef in $eps) {
            $open = $false
            foreach ($ln in [System.IO.File]::ReadAllLines($ef, $script:PiUtf8)) { if ($ln.StartsWith('- status: open', [System.StringComparison]::Ordinal)) { $open = $true; break } }
            if (-not $open) { continue }
            $n = [System.IO.Path]::GetFileNameWithoutExtension($ef).Substring(1)
            if ($n -notmatch '^[0-9]+$') { continue }
            $objs.Add((PiSynthObj $ef (900 + [int]$n) ''))
            $sub = '[]'; if ($m -ne '' -and ('E' + $n) -eq $mEpic) { $sub = '[{"number":' + (1000 + [int]$m) + '}]' }
            PiWrite (Join-Path $rec ('sub-' + (900 + [int]$n) + '.json')) ($sub + [char]10)
            $out += ,@{ Key = ('E' + $n); Num = [string](900 + [int]$n) }
        }
        PiWrite (Join-Path $rec 'epics.json') ('[' + ($objs -join ',') + ']' + [char]10)
        return ,$out
    }
    function PiCopyRoot([string]$plan, [string]$dst, [string]$setting) {
        if (Test-Path -LiteralPath $dst) { Remove-Item -LiteralPath $dst -Recurse -Force }
        foreach ($k in @('milestones', 'epics')) { New-Item -ItemType Directory -Force -Path (Join-Path (Join-Path $dst 'docs') $k) | Out-Null }
        New-Item -ItemType Directory -Force -Path (Join-Path $dst '.tide') | Out-Null
        PiWrite (Join-Path $dst '.tide/tracker') ($setting + [char]10)
        if ($plan -eq '') { return }
        foreach ($k in @('milestones', 'epics')) {
            $letter = 'M'; if ($k -eq 'epics') { $letter = 'E' }
            foreach ($f in @(Get-ChildItem -LiteralPath (Join-Path $plan $k) -Filter ($letter + '*.md') -File -ErrorAction SilentlyContinue)) {
                Copy-Item -LiteralPath $f.FullName -Destination (Join-Path (Join-Path (Join-Path $dst 'docs') $k) $f.Name)
            }
        }
    }
    function PiPointer([string]$path, [string]$num) {
        $lines = @([System.IO.File]::ReadAllLines($path, $script:PiUtf8))
        $out = New-Object System.Collections.Generic.List[string]
        for ($i = 0; $i -lt $lines.Count; $i++) { $out.Add($lines[$i]); if ($i -eq 0) { $out.Add('<!-- tracker: #' + $num + ' -->') } }
        PiWrite $path (($out -join [string][char]10) + [char]10)
    }
    function PiRec([string]$variant) {
        $name = 'base'; if ($variant -ne '') { $name = $variant }
        $d = Join-Path $sbx ('pi-rec-' + $name)
        if (Test-Path -LiteralPath $d) { Remove-Item -LiteralPath $d -Recurse -Force }
        New-Item -ItemType Directory -Force -Path $d | Out-Null
        foreach ($f in @(Get-ChildItem -LiteralPath (Join-Path $PI_FX 'base') -File)) { Copy-Item -LiteralPath $f.FullName -Destination (Join-Path $d $f.Name) }
        if ($variant -ne '') { foreach ($f in @(Get-ChildItem -LiteralPath (Join-Path $PI_FX $variant) -File)) { Copy-Item -LiteralPath $f.FullName -Destination (Join-Path $d $f.Name) -Force } }
        return $d
    }
    function PiTry([string]$tryRoot, [string]$rec) {
        $r = PiResolve $tryRoot (Join-Path $sbx 'pi-try') (Join-Path $ROOT 'docs') $rec ''
        if ($r.Err -eq '') { return 'ok' }
        return $r.Err
    }
    function PiTreeDiff([string]$dirA, [string]$dirB) {
        # -> how many `M*.md` / `E*.md` docs differ (line-end CR ignored; a doc on one side only counts too)
        $setA = @{}; $setB = @{}
        foreach ($pair in @(@($dirA, $setA), @($dirB, $setB))) {
            foreach ($k in @('milestones', 'epics')) {
                $letter = 'M'; if ($k -eq 'epics') { $letter = 'E' }
                foreach ($f in @(Get-ChildItem -LiteralPath (Join-Path $pair[0] $k) -Filter ($letter + '*.md') -File -ErrorAction SilentlyContinue)) { $pair[1][$k + '/' + $f.Name] = $f.FullName }
            }
        }
        $n = 0
        foreach ($k in @($setA.Keys)) {
            if (-not $setB.ContainsKey($k)) { $n++; continue }
            $x = ([System.IO.File]::ReadAllText($setA[$k], $script:PiUtf8)).Replace([string][char]13, '')
            $y = ([System.IO.File]::ReadAllText($setB[$k], $script:PiUtf8)).Replace([string][char]13, '')
            if (-not [string]::Equals($x, $y, [System.StringComparison]::Ordinal)) { $n++ }
        }
        foreach ($k in @($setB.Keys)) { if (-not $setA.ContainsKey($k)) { $n++ } }
        return $n
    }
    function PiOrdJoin($xs) { $a = [string[]]@($xs | ForEach-Object { [string]$_ }); [Array]::Sort($a, [System.StringComparer]::Ordinal); return ($a -join ' ') }
    function PiVerdicts([string]$plan) {
        # -> the value each real-tree site of the T01 table yields (one line each) -- the "same" branch compares it with the original.
        # PowerShell scoping is dynamic: these LOCAL bindings are what the called verdict functions read (same as the sh MDIR swap).
        $PLAN_DIR = $plan
        $MDIR = Join-Path $plan 'milestones'
        if ($null -eq $epicMemberMark) { $epicMemberMark = EpicFirstMarker 'epic-members:' }
        if ($null -eq $epicSinceNum) { $epicSinceNum = 0; $es = EpicSinceOf; if ($es -ne '') { $epicSinceNum = [int](($es -replace '[^0-9]', '')) } }
        $crit = 1; if ($null -ne $CRITN) { $crit = [int]$CRITN }
        $rv = 1; if ($null -ne $RVN) { $rv = [int]$RVN }
        $CRITN = $crit
        $ms = MarkSince $MDIR; $msN = 0; if ($ms -ne '') { $msN = [int]$ms }
        $out = @()
        $out += 'M ' + (PiOrdJoin @(EpicScan (EpicFilesIn $plan) (MilestoneFilesIn $plan)))
        $out += 'O ' + (MstMax) + '|' + (BaseVer) + '|' + (PiOrdJoin @(MstClaims)) + '|' + (MstClaimDup) + '|' + (MstClaimEmpty) + '|' + (ClaimExtractOk $MDIR)
        $out += 'O ' + (MarkDup $MDIR) + '|' + $ms + '|' + (MarkGap $MDIR (Join-Path $ROOT 'docs/reports') $msN) + '|' + (ClaimBaseMissing $MDIR (Join-Path $ROOT 'CHANGELOG.md') $msN)
        $out += 'P ' + (@(CritTargets $crit) -join ' ')
        $out += 'U ' + (@(SkippedMs '') -join ' ')
        $out += 'V ' + (@(RvTargets $rv) -join ' ')
        return ($out -join [string][char]10)
    }
    function PiSame([string]$v) {
        # -> "differing docs|verdict values same" (a: moved local docs carry a pointer line, b: moved local docs removed)
        $rec = Join-Path $sbx 'pi-same-rec'
        $map = PiSynth $PLAN_DIR $rec
        $sameRoot = Join-Path $sbx ('pi-same-' + $v)
        PiCopyRoot $PLAN_DIR $sameRoot $PI_SNAPWORD
        foreach ($x in $map) {
            $kind = 'epics'; if ($x.Key.StartsWith('M', [System.StringComparison]::Ordinal)) { $kind = 'milestones' }
            $p = Join-Path (Join-Path (Join-Path $sameRoot 'docs') $kind) ($x.Key + '.md')
            if ($v -eq 'a') { PiPointer $p $x.Num } else { Remove-Item -LiteralPath $p -Force }
        }
        $r = PiResolve $sameRoot (Join-Path $sbx ('pi-same-w' + $v)) (Join-Path $ROOT 'docs') $rec ''
        if ($r.Err -ne '') { return ('err ' + $r.Err + '|-') }
        $same = 'differ'
        if ($null -eq $script:piVerdictsOrig) { $script:piVerdictsOrig = PiVerdicts $PLAN_DIR }
        if ([string]::Equals($script:piVerdictsOrig, (PiVerdicts $r.Dir), [System.StringComparison]::Ordinal)) { $same = 'same' }
        return ([string](PiTreeDiff $PLAN_DIR $r.Dir) + '|' + $same)
    }
    function PiDirect([string]$extra) {
        # -> how many lines of the runner / lib sources (the plan input lib pair excluded) read the real tree's plan path directly
        $files = @()
        foreach ($d in @(Get-ChildItem -LiteralPath (Join-Path $ROOT 'tests') -Directory)) {
            foreach ($n in @('run.sh', 'run.ps1')) { $f = Join-Path $d.FullName $n; if (Test-Path -LiteralPath $f) { $files += $f } }
        }
        foreach ($f in @(Get-ChildItem -LiteralPath (Join-Path $ROOT 'tests/lib') -File)) {
            if (-not ($f.Name.EndsWith('.sh', [System.StringComparison]::Ordinal) -or $f.Name.EndsWith('.ps1', [System.StringComparison]::Ordinal))) { continue }
            if ($f.Name.StartsWith('plan-input.', [System.StringComparison]::Ordinal)) { continue }
            $files += $f.FullName
        }
        if ($extra -ne '') { $files += $extra }
        $n = 0
        foreach ($f in $files) { foreach ($ln in [System.IO.File]::ReadAllLines($f, $script:PiUtf8)) { if ([regex]::IsMatch($ln, $PI_DIRECT_RE)) { $n++ } } }
        return $n
    }
    function PiChildRoot([string]$dst) {
        # -> a minimal copy to run THIS runner as a child (plan docs come from this run's plan input, pointer lines removed). Not the
        # real tree: after a conversion its local docs carry pointer lines and an empty-list recording would give `pi-pointer`.
        PiCopyRoot $PLAN_DIR $dst $PI_SNAPWORD
        foreach ($f in @(Get-ChildItem -LiteralPath (Join-Path $ROOT 'docs') -Filter '*.md' -File)) { Copy-Item -LiteralPath $f.FullName -Destination (Join-Path (Join-Path $dst 'docs') $f.Name) }
        Copy-Item -LiteralPath (Join-Path $ROOT 'tests') -Destination (Join-Path $dst 'tests') -Recurse
        foreach ($k in @('milestones', 'epics')) {
            foreach ($f in @(Get-ChildItem -LiteralPath (Join-Path (Join-Path $dst 'docs') $k) -Filter '*.md' -File)) {
                $txt = [System.IO.File]::ReadAllText($f.FullName, $script:PiUtf8)
                $cut = [regex]::Replace($txt, '(?m)^<!-- tracker: #[0-9]+ -->[^\n]*\n', '')
                if ($cut.Length -ne $txt.Length) { PiWrite $f.FullName $cut }
            }
        }
    }
    function PiChild([string]$childRoot, [string]$variant, [string]$part) {
        # -> "exit code|X61 FAIL lines|X61 PASS lines|reason on the run head (- when none)"; the child runs on THIS PowerShell edition
        if ($piSwVals.Count -lt 2 -or [string]::IsNullOrEmpty($piSwVals[0]) -or [string]::IsNullOrEmpty($piSwVals[1])) { return 'no-switch' }   # no switch declaration: do not launch (X57 names it)
        $names = @($piSwVals[0], $piSwVals[1]); $vals = @((PiRec $variant), '1'); $old = @()
        foreach ($n in $names) { $old += ,([Environment]::GetEnvironmentVariable($n)) }
        try {
            for ($i = 0; $i -lt 2; $i++) { [Environment]::SetEnvironmentVariable($names[$i], $vals[$i]) }
            $lines = @(& (Get-Process -Id $PID).Path -NoProfile -ExecutionPolicy Bypass -File (Join-Path $childRoot 'tests/discover/run.ps1') -Part $part 2>&1 | ForEach-Object { [string]$_ })
            $rc = $LASTEXITCODE
        } finally { for ($i = 0; $i -lt 2; $i++) { [Environment]::SetEnvironmentVariable($names[$i], $old[$i]) } }
        $nf = 0; $np = 0; $why = '-'
        foreach ($ln in $lines) {
            if ($ln.StartsWith('FAIL  X61:', [System.StringComparison]::Ordinal)) { $nf++ }
            if ($ln.StartsWith('PASS  X61:', [System.StringComparison]::Ordinal)) { $np++ }
            $m = [regex]::Match($ln, '^# plan input: .* FAILED \(([^)]*)\)$'); if ($m.Success -and $why -eq '-') { $why = $m.Groups[1].Value }
        }
        return ([string]$rc + '|' + $nf + '|' + $np + '|' + $why)
    }
    function PiRenderOf([string]$variant) {
        # -> how many docs of the render over an empty local tree differ from the expectation (`expect/` overlaid with `expect-{variant}/`)
        $want = Join-Path $sbx 'pi-want'
        PiCopyRoot '' (Join-Path $sbx 'pi-root-variant') $PI_SNAPWORD
        if (Test-Path -LiteralPath $want) { Remove-Item -LiteralPath $want -Recurse -Force }
        foreach ($src in @((Join-Path $PI_FX 'expect'), (Join-Path $PI_FX ('expect-' + $variant)))) {
            foreach ($k in @('milestones', 'epics')) {
                $to = Join-Path $want $k; New-Item -ItemType Directory -Force -Path $to | Out-Null
                foreach ($f in @(Get-ChildItem -LiteralPath (Join-Path $src $k) -File -ErrorAction SilentlyContinue)) { Copy-Item -LiteralPath $f.FullName -Destination (Join-Path $to $f.Name) -Force }
            }
        }
        $r = PiResolve (Join-Path $sbx 'pi-root-variant') (Join-Path $sbx 'pi-variant') (Join-Path $ROOT 'docs') (PiRec $variant) ''
        if ($r.Err -ne '') { return ('err ' + $r.Err) }
        return [string](PiTreeDiff $r.Dir $want)
    }
    function PiOrphan([string]$kind, [string]$key, [string]$num) {
        # -> the merge's conclusion on a copy whose only local doc has a key absent from the fetched issues
        $or = Join-Path $sbx 'pi-root-orphan'
        PiCopyRoot '' $or $PI_SNAPWORD
        $f = Join-Path (Join-Path (Join-Path $or 'docs') $kind) ($key + '.md')
        PiWrite $f ('# ' + $key + ' - orphan' + [char]10 + [char]10 + 'body' + [char]10)
        if ($num -ne '') { PiPointer $f $num }
        return (PiTry $or (PiRec ''))
    }
    $PI_FORM_HEAD = '**' + (Uni 0xC0AC,0xC774,0xD074,0x0020,0xC774,0xC288,0x0020,0xBCF8,0xBB38,0xC758,0x0020,0xC77D,0xAE30,0x0020,0xAF34) + '**'   # "the read shape of a cycle issue body" -- the paragraph head
    $PI_FORM_MUST = Uni 0xB294,0x0020,0xC788,0xC5B4,0xC57C,0x0020,0xD558,0xACE0                   # "must be there, and" -- ends the required-section list
    $PI_FORM_AGAIN = Uni 0xC788,0xC5B4,0xC57C,0x0020,0xD558                       # "must be" -- one more of these in the rest of the paragraph adds a requirement
    $PI_FORM_REF = Uni 0x2014,0x0020                                         # em dash + blank: right after it the phrase refers back to the list (adds nothing)
    function PiFormNames([string]$trk) {
        # -> the section names the read-shape paragraph requires (blank -> `_`, in sentence order, one line); '' when paragraph or phrase is gone
        # SOME forms of a requirement outside the list add a mark, so they differ from the declaration (no guarantee; the README lists examples of missed forms): `!stray` -- text
        # outside backticks inside the list; `!more` -- the "must be" phrase again up to the paragraph end (head line .. before a blank line).
        $s = $null; $rest = ''
        foreach ($ln in [System.IO.File]::ReadAllLines($trk, $script:PiUtf8)) {
            if ($null -eq $s) {
                if (-not $ln.StartsWith($PI_FORM_HEAD, [System.StringComparison]::Ordinal)) { continue }
                $i = $ln.IndexOf($PI_FORM_MUST, [System.StringComparison]::Ordinal); if ($i -lt 0) { return '' }
                $s = $ln.Substring(0, $i); $rest = $ln.Substring($i + $PI_FORM_MUST.Length)
            } elseif ($ln.Length -eq 0) { break } else { $rest += [string][char]10 + $ln }
        }
        if ($null -eq $s) { return '' }
        $o = @(); foreach ($m in [regex]::Matches($s, '`## ([^`]+)`')) { $o += $m.Groups[1].Value.Replace(' ', '_') }
        if ($o.Count -eq 0) { return '' }
        $f = $s.IndexOf('`## ', [System.StringComparison]::Ordinal); $pre = $s.Substring(0, $f)
        $k = $pre.LastIndexOf('. ', [System.StringComparison]::Ordinal); if ($k -ge 0) { $pre = $pre.Substring($k + 2) }
        $left = [regex]::Replace($pre + $s.Substring($f), '`## [^`]+`', '').Replace((' ' + [char]0x00B7 + ' '), '')
        if ($left.Length -gt 0) { $o += '!stray' }   # length, not -ne '': pwsh 7 calls a string of ignorable characters equal to ''
        $at = 0
        while (($k = $rest.IndexOf($PI_FORM_AGAIN, $at, [System.StringComparison]::Ordinal)) -ge 0) {
            $d = $PI_FORM_REF.Length
            if ($k -lt $d -or -not [string]::Equals($rest.Substring($k - $d, $d), $PI_FORM_REF, [System.StringComparison]::Ordinal)) { $o += '!more'; break }
            $at = $k + $PI_FORM_AGAIN.Length
        }
        return ($o -join ' ')
    }
    function PiFormSame([string]$trk) {
        # -> same|differ|none (no name extracted) -- the second token of the declaration has a meaning, so the order is compared too
        $nm = PiFormNames $trk
        if ($nm.Length -eq 0) { return 'none' }
        if ([string]::Equals($nm, (PiDecl $trk 'plan-input-sections:'), [System.StringComparison]::Ordinal)) { return 'same' }
        return 'differ'
    }
    function PiTrkSub([string]$pick, [string]$from, [string]$to) {
        # -> path of a fragment copy with the first `from` replaced on the first line holding `pick` (an empty file when nothing was replaced)
        $lines = [System.IO.File]::ReadAllLines($CONV_TRK, $script:PiUtf8); $done = $false
        for ($i = 0; $i -lt $lines.Count -and -not $done; $i++) {
            if ($lines[$i].IndexOf($pick, [System.StringComparison]::Ordinal) -lt 0) { continue }
            $j = $lines[$i].IndexOf($from, [System.StringComparison]::Ordinal)
            if ($j -ge 0) { $lines[$i] = $lines[$i].Substring(0, $j) + $to + $lines[$i].Substring($j + $from.Length); $done = $true }
        }
        $p = Join-Path $sbx 'pi-trk.md'
        if ($done) { PiWrite $p (($lines -join [string][char]10) + [char]10) } else { PiWrite $p '' }
        return $p
    }
    # (X61) the run-head resolution stood -- a failed fetch or an undeclared setting yields a reason and goes red (`$PLAN_DIR` is then empty).
    # (M122 / rf-160) A run whose resolution did not stand emits this case WHATEVER PART was selected -- a run of parts that do not read the
    # plan (or stay green on an empty root) must not go green without its input. A partial run whose resolution stood keeps its cases.
    if ((PartOn 'X') -or $PLAN_ERR -ne '') {
    $piSrcShow = $PLAN_SRC; if ($piSrcShow -eq '') { $piSrcShow = '-' }
    $piGot = $PLAN_ERR; if ($piGot -eq '') { $piGot = 'ok' }
    Chk "X61: main check - the run-head plan input stood (source line: $piSrcShow)" $piGot 'ok'
    }
    if (PartOn 'X') {
    # (X62) render of the static recording -- `base/` taken over an empty local tree equals `expect/`; the source line is the declared recorded name.
    PiCopyRoot '' (Join-Path $sbx 'pi-root-render') $PI_SNAPWORD
    $piR = PiResolve (Join-Path $sbx 'pi-root-render') (Join-Path $sbx 'pi-render') (Join-Path $ROOT 'docs') (PiRec '') ''
    $piG = ''; if ($piR.Err -eq '') { $piG = [string](PiTreeDiff $piR.Dir (Join-Path $PI_FX 'expect')) } else { $piG = 'err ' + $piR.Err }
    Chk "X62: main check - the static recording renders to the expected docs (differing docs, source)" ($piG + '|' + $piR.Src) ('0|' + $PI_RECNAME)
    # (X63, X64) same -- the open plan of this repo moved into a recording merges to a tree equal to the original, with equal T01 verdict values.
    Chk "X63: main check - same (moved local docs carry a pointer line): 0 differing docs, verdict values same" (PiSame 'a') '0|same'
    Chk "X64: main check - same (moved local docs removed): 0 differing docs, verdict values same" (PiSame 'b') '0|same'
    # (X65-X70) faults -- each branch goes red with its reason from the recorded source (the order of completion criterion 3).
    $piEmpty = Join-Path $sbx 'pi-root-empty'
    PiCopyRoot '' $piEmpty $PI_SNAPWORD
    Chk "X65: fault - a non-zero exit from the fetch command gives pi-fetch" (PiTry $piEmpty (PiRec 'bad-rc')) 'pi-fetch'
    Chk "X66: fault - a response that is not JSON gives pi-json" (PiTry $piEmpty (PiRec 'not-json')) 'pi-json'
    $piOv = Join-Path $sbx 'pi-root-overlap'
    PiCopyRoot (Join-Path $PI_FX 'expect') $piOv $PI_SNAPWORD
    Chk "X67: fault - a local doc without a pointer line and a rendered doc on one key give pi-overlap" (PiTry $piOv (PiRec '')) 'pi-overlap'
    $piPt = Join-Path $sbx 'pi-root-pointer'
    PiCopyRoot (Join-Path $PI_FX 'expect') $piPt $PI_SNAPWORD
    PiPointer (Join-Path $piPt 'docs/milestones/M1.md') '21'; PiPointer (Join-Path $piPt 'docs/epics/E1.md') '11'; PiPointer (Join-Path $piPt 'docs/milestones/M2.md') '99'
    Chk "X68: fault - a pointer line whose number differs from the rendered doc's issue gives pi-pointer" (PiTry $piPt (PiRec '')) 'pi-pointer'
    Chk "X69: fault - a cycle issue body missing a required section gives pi-form" (PiTry $piEmpty (PiRec 'no-section')) 'pi-form'
    $piSet = Join-Path $sbx 'pi-root-setting'
    PiCopyRoot '' $piSet 'zz-not-declared'
    Chk "X70: fault - a first setting word outside the declaration gives pi-setting" (PiTry $piSet (PiRec '')) 'pi-setting'
    # (X71, X72) one read site -- 0 lines outside the plan input lib read the real tree's plan path directly; a copy with one such
    # line added raises it by one. The control line is ASSEMBLED -- spelled out in this source, the main check would count it.
    $piExtra = Join-Path $sbx 'pi-direct-extra.sh'
    PiWrite $piExtra (('ls "${0}"/docs/{1}/M1.md' -f '$ROOT', 'milestones') + [char]10)
    Chk "X71: main check - 0 lines outside the plan input lib read the real tree's plan path directly" ([string](PiDirect '')) '0'
    Chk "X72: control - a copy with one direct-read line added raises X71 by one" ([string]((PiDirect $piExtra) - (PiDirect ''))) '1'
    # (X73, X74 / M122 / rf-160) run THIS runner as a child -- a run of one part that does not read the plan (Q) is red on a broken input and
    # green on a sound one. Calling the condition alone would stay green if the run flow stopped passing through it. Q is cycle-state-free and cheapest.
    $piCh = Join-Path $sbx 'pi-child'
    PiChildRoot $piCh
    Chk "X73: main check - a child run of a part that does not read the plan is red through X61 on a broken input (exit code, FAIL, PASS, reason)" (PiChild $piCh 'bad-rc' 'Q') '1|1|0|pi-fetch'
    Chk "X74: control - the same child run on the empty-list recording (sound input) is green and does not emit X61" (PiChild $piCh 'empty' 'Q') '0|0|0|-'
    # (X75, X76 / M122 / rf-161) the two branches of the epic render -- one recording takes one branch.
    Chk "X75: branch - a cycle linked only by a body checklist reference enters the epic block (differing docs)" (PiRenderOf 'checklist') '0'
    Chk "X76: branch - an epic without a block gets a new one at the end of its body (differing docs)" (PiRenderOf 'no-block') '0'
    # (X77-X79 / M122 / rf-161) a pointer line to a number absent from the fetched issues -- no rendered doc has that key, so it is not the X68 branch.
    Chk "X77: fault - a milestone doc's pointer line to a number absent from the fetched issues gives pi-pointer" (PiOrphan 'milestones' 'M9' '99') 'pi-pointer'
    Chk "X78: fault - an epic doc's pointer line to a number absent from the fetched issues gives pi-pointer" (PiOrphan 'epics' 'E9' '99') 'pi-pointer'
    Chk "X79: control - without pointer lines the merge of the same two docs stands" ((PiOrphan 'milestones' 'M9' '') + '|' + (PiOrphan 'epics' 'E9' '')) 'ok|ok'
    # (X80-X87 / M122 / rf-162) the required-section declaration equals the read-shape sentence. The control copies are built from extracted values.
    $piLast = @((PiFormNames $CONV_TRK).Split([char]32))[-1].Replace('_', ' ')
    $piTok = @(PiTokens (PiDecl $CONV_TRK 'plan-input-sections:')); $piT1 = ''; $piT2 = ''; if ($piTok.Count -ge 2) { $piT1 = $piTok[0]; $piT2 = $piTok[1] }
    $piDot = ' ' + [char]0x00B7 + ' '
    Chk "X80: main check - the plan-input-sections declaration equals the required sections of the read-shape sentence, order included" (PiFormSame $CONV_TRK) 'same'
    Chk "X81: control - a fragment copy dropping one required section from the sentence differs" (PiFormSame (PiTrkSub $PI_FORM_HEAD ($piDot + '`## ' + $piLast + '`' + $PI_FORM_MUST) $PI_FORM_MUST)) 'differ'
    Chk "X82: control - a fragment copy adding one required section to the sentence differs" (PiFormSame (PiTrkSub $PI_FORM_HEAD $PI_FORM_MUST ($piDot + '`## zz`' + $PI_FORM_MUST))) 'differ'
    Chk "X83: control - a fragment copy swapping the first two tokens of the declaration differs" (PiFormSame (PiTrkSub '`plan-input-sections:`' ($piT1 + ' ' + $piT2) ($piT2 + ' ' + $piT1))) 'differ'
    Chk "X84: control - a fragment copy with the paragraph head changed yields no name (an empty extraction is not read as same)" (PiFormSame (PiTrkSub $PI_FORM_HEAD $PI_FORM_HEAD '**zz**')) 'none'
    $piAdd = '`## zz`' + (Uni 0xB3C4,0x0020) + $PI_FORM_AGAIN + (Uni 0xBA70)   # "`## zz` must be there too, and"
    Chk "X85: control - a fragment copy adding a requirement after the phrase on the same line differs" (PiFormSame (PiTrkSub $PI_FORM_HEAD $PI_FORM_MUST ($PI_FORM_MUST + ', ' + $piAdd))) 'differ'
    Chk "X86: control - a fragment copy adding a requirement on the next line of the paragraph differs" (PiFormSame (PiTrkSub $PI_FORM_HEAD $PI_FORM_MUST ($PI_FORM_MUST + ',' + [char]10 + $piAdd))) 'differ'
    Chk "X87: control - a fragment copy adding a name without backticks inside the list differs" (PiFormSame (PiTrkSub $PI_FORM_HEAD ($piDot + '`## ' + $piLast + '`' + $PI_FORM_MUST) ($piDot + 'zz' + $piDot + '`## ' + $piLast + '`' + $PI_FORM_MUST))) 'differ'
    # (X88 / M122 rework 1) the closed form of X75 -- a cycle linked only by a checked line (`- [x]`).
    Chk "X88: branch - a cycle linked only by a checked checklist reference enters the epic block (differing docs)" (PiRenderOf 'checklist-closed') '0'
    }

    # --- DECLARATION VERDICT REGISTRY CASE ROWS (M86) -- the definitions live in the shared-helper block at the top -------------
    # Each row carries its own part label and follows part selection. The rows leave from this one place (M86 design -- the only
    # case site outside a part block).
    foreach ($rgRow in (DeclReg)) {
        $rg = $rgRow -split '\|', 6
        if ($rg[2] -eq 'cover') { continue }
        if (-not (PartOn $rg[0])) { continue }
        $rgFile = if ($rg[3] -eq 'CONV_REL') { $CONV_REL } elseif ($rg[3] -eq 'CONV_TRK') { $CONV_TRK } else { $CONV }
        $rgKeys = @($rg[4] -split ' ' | Where-Object { $_ -ne '' })
        $rgFn = @{ 'dup' = 'DnDup'; 'def' = 'DnDefBad'; 'orphan' = 'DnDefOrphan'; 'order' = 'DnDefOrder' }
        $rgBase = $rg[2] -replace '-sum$', ''
        if ($rg[2] -eq 'count') { $rgGot = DeclCount $rgFile $rg[4]; $rgWant = '1' }
        elseif ($rg[2] -eq 'seps') { $rgGot = ''; $rgWant = ''; foreach ($k in $rgKeys) { $rgGot += [string](BadSeps $rgFile $k); $rgWant += '0' } }
        elseif ($rg[2].EndsWith('-sum', [System.StringComparison]::Ordinal) -and $rgFn.ContainsKey($rgBase)) {
            $rgN = 0; foreach ($k in $rgKeys) { $rgN += [int](& $rgFn[$rgBase] $k $rgFile) }; $rgGot = [string]$rgN; $rgWant = '0' }
        elseif ($rgFn.ContainsKey($rg[2])) { $rgGot = [string](& $rgFn[$rg[2]] $rg[4] $rgFile); $rgWant = '0' }
        else { $rgGot = 'unknown-check:' + $rg[2]; $rgWant = '0' }
        Chk ($rg[1] + ': ' + $rg[5]) $rgGot $rgWant
    }


    # `F1` RUNS ONLY IN A FULL RUN (M64-T03) -- in a partial run the cross-check is red by construction
    # and the control would be vacuous. The partial run prints a DIFFERENT prefix below, which also
    # closes the misreading that its total could be compared with the case-count declaration.
    # (F58 / M95 `rf-123`) THE SET OF IDS EMITTED MORE THAN ONCE equals the list of IDs that carry a run-count check (F52-F54). A new
    # place where a loop emits several run cases under one ID -- over a literal or a declaration-derived list -- cannot come in
    # without a run-count check (the side that closes number-ledger boundary 5). The list is the IDs this runner asks run counts of.
    # This case must stand after every part (right before F1) so the record is complete. In a partial run it runs only with part F.
    # (M95 round 1 / review blocker 1) the expected side is not a hand constant but READ FROM THIS RUNNER'S SOURCE -- the set of IDs
    # asked by case lines whose got slot is exactly `(IdRuns '{ID}')` (run-count cases, `RcIds`). The earlier version was a hand list
    # (`LOOP_IDS`), so adding a new loop's ID to the list alone stayed green without any run-count case. Whether a run-count case's
    # EXPECTED value comes from a declaration is not asked (boundary -- conventions "case retirement", paragraph 5).
    function RcIds([string]$file = '') {
        if ($file -eq '') { $file = $RUN_PS1 }
        $ids = foreach ($l in [System.IO.File]::ReadAllLines($file)) {
            $m = [regex]::Match($l, '^[ \t]*Chk "[A-Z][0-9]+: [^"]*" \(IdRuns ''([A-Z][0-9]+)''\) ')
            if ($m.Success) { $m.Groups[1].Value }
        }
        return ((OrdinalSortUnique @($ids)) -join ' ')
    }
    if (PartOn 'F') {
    $dupIds = OrdinalSortUnique @($script:idsRun | Group-Object -CaseSensitive | Where-Object { $_.Count -gt 1 } | ForEach-Object { $_.Name })
    Chk "F58: the IDs emitted more than once equal the ID set asked by the run-count case lines" ($dupIds -join ' ') (RcIds)
    # (F59) control -- a runner copy with one run-count case line (F52) dropped lowers the expected set by one (the expected side is
    # derived from the source, control-reads-delta).
    $rcDrop = Join-Path $sbx 'run-drop-rc.ps1'
    [System.IO.File]::WriteAllLines($rcDrop, [string[]]@([System.IO.File]::ReadAllLines($RUN_PS1) | Where-Object { -not $_.TrimStart([char[]]@([char]0x20, [char]0x09)).StartsWith('Chk "F52:', [System.StringComparison]::Ordinal) }), (New-Object System.Text.UTF8Encoding($false)))
    Chk "F59: control - a runner copy with one run-count case line dropped lowers the expected ID set by one" ([string](@((RcIds) -split ' ' | Where-Object { $_ -ne '' }).Count - @((RcIds $rcDrop) -split ' ' | Where-Object { $_ -ne '' }).Count)) '1'
    }
    if (PartFull) {
    Chk "F1: README cases declaration == actual case count" (DeclaredCases) ([string]($script:pass + $script:fail + 1))
    }

    if (PartFull) {
        Write-Host "`n# result: PASS=$($script:pass) FAIL=$($script:fail) (actual command skills N=$N) [runtime: PowerShell $($PSVersionTable.PSVersion) $($PSVersionTable.PSEdition)]"
    } else {
        Write-Host ("`n{0} PASS={1} FAIL={2} [runtime: PowerShell {3} {4}]" -f (ResultPrefix $script:PART_SEL), $script:pass, $script:fail, $PSVersionTable.PSVersion, $PSVersionTable.PSEdition)
    }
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
# The coverage banner claims the WHOLE set was checked, so a partial run must not print it.
if (-not (PartFull)) { exit 0 }
Write-Host "# discover detection threshold (>=2->hint / <2->none / single-repo->none / hidden-not-counted) + single-source freeze (B1 count / B2 site shell / B3 catalog completeness, canonical=docs/commands.md) + declaration consistency (C1 four statuses x three files + absence control / C2 baseline x three templates / C3 phase roster both lists (writer + non-writer) conventions<->published page set equality, sole enumerator, disjointness, negative control / D cross-branch coverage (committed-diff + uncommitted-scope tokens; conventions<->skill<->canonical catalog)+number-warn conventions<->skill + PR-CI-check fragment<->skill / E review verification discipline refutation+metrics+rework conventions<->skill<->template plus metrics-line skeleton format plus re-verify declaration plus cross and negative controls / F document self-description = role-anchor extraction, canonical-row presence, consumer propagation plus case-count self-consistency / G cross-reference integrity = citation extraction vs real anchors plus empty-extraction, name-uniqueness and wrapped-citation controls / H execution-environment axis declaration = axis-name extraction, convention table row, set equality, table job: tokens exist in the workflow and sit in declared axis rows (orphans 0), coverage (every real job registered or declared exempt), exemption freshness, no-token axis control, axis: notation bidirectional equality, data-row count, negative controls -- cells naming no CI job, and the rest of a job-naming cell's prose, are the human review's layer, not asked here) confirmed"
exit 0

    # --- mutation declarations (M47) -- read by `tests/mutation` ------------
    # form: `# mutates: <file> :: <token> :: <stable case-label prefix> :: <caught|missed>`
    # Tokens ban ONLY the field separator ` :: ` and leading/trailing spaces (M63 -- the previous
    # grammar allowed alphanumerics and hyphens only, so A VERDICT-CODE LITERAL COULD NOT BE WRITTEN
    # DOWN, and that is why a dead control went unnoticed). The label is the prefix up to the first
    # interpolation and is unique within this copy. The sh copy carries the same declarations against
    # its own (Korean) labels.
    #   UNDER `# mutates:` (FIXED REPLACEMENT) a literal's counterpart must live OUTSIDE this file
    #   (measured in M63): the replace is file-wide, so when BOTH SIDES of a comparison sit in the
    #   same file they change together and behaviour is unchanged. The bold code span below has its
    #   counterpart in the conventions and the fixtures, so it dies.
    #   `# mutates-to:` CARRIES NO SUCH LIMIT (M63 review): the declaration names the replacement, so
    #   the substitution is ASYMMETRIC and a self-comparing filter (the enumeration-line filter, say)
    #   CAN be declared. M63 deferred it on COST; M65 declared it (the fifth declaration below), after M64 handed that axis's sh judgment to CI.
    #   The single source for that boundary is `tests/mutation/README.md`.
# mutates: docs/conventions.md :: declared-change-set :: D7: conventions declares :: caught
# mutates: docs/conventions.md :: mutation-negative-control-sentinel :: D7: conventions declares :: missed
# mutates-to: tests/discover/run.ps1 :: '**`' + $m + '`**' :: '`' + $m + '`' :: W24: adversarial control :: caught
# mutates-to: tests/discover/run.ps1 :: '`axis-[a-z0-9-]*`' :: '`zzz-[a-z0-9-]*`' :: W35: restatement-site allocation token extraction :: caught
# mutates-to: tests/discover/run.ps1 :: if ($all) { continue } :: if ($false) { continue } :: W25: adversarial control -- a bold listing :: caught

#!/bin/sh
# guard-latency driver (M115) -- NOT a harness: no `cases:` line, no run.sh/run.ps1, and no pass/fail
# on time (seconds differ per machine). It only measures; see README.md in this directory.
#
# usage: sh measure.sh GUARD [FORMS] [SIZES]
#   GUARD  path to a tide-guard.sh copy (the working-tree one, or `git show v2.76.0:hooks/tide-guard.sh`)
#   FORMS  space-separated form names (default: all fourteen, see below)
#   SIZES  space-separated command sizes in bytes (default: 64KB 128KB 256KB 512KB 1MB)
# env:
#   GUARD_LATENCY_AWK      label for the {awk} column (default: detected from `awk`)
#   GUARD_LATENCY_SH       shell that runs the guard (default: sh)
#   GUARD_LATENCY_TIMEOUT  seconds; cut a cell with timeout(1) and report rc `timeout`
# output, one line per cell:  {awk}|{form}|{bytes}|{rc}|{seconds}
#   bytes = length of the decoded command (what the guard reads), seconds = wall time, 2 decimals.
#
# The guard runs on its jq-free fallback path: TIDE_GUARD_EXTRACT=sed (the guard's own knob) is set
# for every cell, so a machine with jq measures the same path as one without it.
# The phase file is found through CLAUDE_PROJECT_DIR (a temp dir holding .tide/phase = impl); the
# JSON `cwd` points at the same dir, which is not a git repo, so no git is needed.
# The first four forms carry no character the split stage treats specially, so they take the guard's
# shell fast path (printf + tr, no split awk). subst-tail (`$(`) and cont-crlf (backslash, CR) take the
# split awk's character path -- the slowest path on BusyBox awk (M115 review).
# redir-head (`git ` + `>x `*N + `push`) and quoted-git (`echo ` + `"git" `*N + `push`) are the forms the M117
# rules touch: the first takes the split awk's character path and the judge's redirect pass, the second unwraps
# every quoted word (M117 T05).
# quote-sep, cmt-lines, hd-body and scan-tail are the forms the word scanner reads to the end (M118): the first
# reading finds no write, and the command holds a quote, `#` or `<`, so the scanner runs over every character.
# The first three have no write (want 0); scan-tail ends in a write only the scanner sees (want 2).
# bag-tail and bag-four are the forms the bag reading (M119) reads to the end: the bag splits every word of bag-tail
# up to the `(push)` at the end, and the write word after the git word blocks it (want 2 -- no other reading sees
# that write; with no quote, backslash or `#` the mark tracker takes its fast path); bag-four holds a backtick
# and a line continuation, so the bag reads its words four times (split and joined at backticks, each with and
# without the continuation joined) and finds no write (want 0).
# Input JSON is written with printf and an awk BEGIN loop whose units are literals in the program
# text -- never through `awk -v`, which would undo the JSON escapes (M114 trap).

guard=$1
[ -n "$guard" ] && [ -f "$guard" ] || { echo "usage: sh measure.sh GUARD [FORMS] [SIZES]" >&2; exit 64; }
forms=${2:-"push-tail git-run x-lines tag-list subst-tail cont-crlf redir-head quoted-git quote-sep cmt-lines hd-body scan-tail bag-tail bag-four"}
sizes=${3:-"65536 131072 262144 524288 1048576"}
gsh=${GUARD_LATENCY_SH:-sh}

label=${GUARD_LATENCY_AWK:-}
if [ -z "$label" ]; then
    v=$(awk --version 2>&1 | head -n 3)   # BusyBox names itself on the line after its usage error
    case $v in
        *GNU*) label=gawk ;;
        *BusyBox*) label=busybox ;;
        *"awk version"*) label=bwk ;;
        *)
            v=$(awk -W version 2>&1 | head -n 1)
            case $v in
                *mawk*) label=mawk ;;
                *) label=awk ;;
            esac ;;
    esac
fi

# Clock: GNU date %N (ns), else /proc/uptime (cs), else perl Time::HiRes (ns). Value is in `unit` per second.
clock=""
t=$(date +%s%N 2>/dev/null)
case $t in
    *[!0-9]*|'') : ;;
    *) [ ${#t} -ge 16 ] && clock=date ;;
esac
if [ -z "$clock" ] && [ -r /proc/uptime ]; then clock=uptime; fi
if [ -z "$clock" ] && command -v perl >/dev/null 2>&1; then clock=perl; fi
[ -n "$clock" ] || { echo "measure.sh: no sub-second clock (date %N, /proc/uptime, perl)" >&2; exit 69; }
now() {
    case $clock in
        date) date +%s%N ;;
        uptime) awk '{ printf "%.0f\n", $1 * 100 }' /proc/uptime ;;
        perl) perl -MTime::HiRes=time -e 'printf "%.0f\n", time * 1000000000' ;;
    esac
}
case $clock in uptime) scale=100 ;; *) scale=1000000000 ;; esac

use_timeout=0
if [ -n "${GUARD_LATENCY_TIMEOUT:-}" ] && command -v timeout >/dev/null 2>&1; then use_timeout=1; fi

work=$(mktemp -d 2>/dev/null || mktemp -d -t guardlat)
[ -n "$work" ] && [ -d "$work" ] || { echo "measure.sh: mktemp failed" >&2; exit 70; }
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/.tide"
printf 'impl\n' > "$work/.tide/phase"

for form in $forms; do
    case $form in
        push-tail|git-run|x-lines|subst-tail|cont-crlf|redir-head|quoted-git|scan-tail|bag-tail) want=2 ;;
        tag-list|quote-sep|cmt-lines|hd-body|bag-four) want=0 ;;
        *) echo "measure.sh: unknown form '$form'" >&2; exit 64 ;;
    esac
    for size in $sizes; do
        # {"cwd":..., "tool_input":{"command":"<prefix><unit x N><suffix>"}} -- N fills `size` decoded bytes.
        printf '{"session_id":"guard-latency","cwd":"%s","hook_event_name":"PreToolUse","tool_name":"Bash","tool_input":{"command":"' "$work" > "$work/in.json"
        bytes=$(awk -v f="$form" -v size="$size" '
            BEGIN {
                if (f == "push-tail") { p = "git push "; u = "x "; ud = 2; s = "" }
                else if (f == "git-run") { p = "git status "; u = "git "; ud = 4; s = "push" }
                else if (f == "x-lines") { p = ""; u = "x\\n"; ud = 2; s = "git push" }
                else if (f == "subst-tail") { p = "git push "; u = "$(x) "; ud = 5; s = "" }
                else if (f == "cont-crlf") { p = ""; u = "x \\\\\\r\\n"; ud = 4; s = "git push" }
                else if (f == "redir-head") { p = "git "; u = ">x "; ud = 3; s = "push" }
                else if (f == "quoted-git") { p = "echo "; u = "\\\"git\\\" "; ud = 6; s = "push" }
                else if (f == "quote-sep") { p = "git log -1 "; u = "\\\"a;b\\\" "; ud = 6; s = "" }
                else if (f == "cmt-lines") { p = "git status\\n"; u = "x # don\047t\\n"; ud = 10; s = "" }
                else if (f == "hd-body") { p = "cat <<E\\n"; u = "x \\\"$(y)\\\" it\047s\\n"; ud = 14; s = "E\\ngit status" }
                else if (f == "scan-tail") { p = "true "; u = "\\\"a;b\\\" "; ud = 6; s = "; git -C \\\"a b\\\" push" }
                else if (f == "bag-tail") { p = "git log "; u = "x "; ud = 2; s = "(push)" }
                else if (f == "bag-four") { p = "git log "; u = "x "; ud = 2; s = "`y` \\\\\\nz" }
                else { p = "git tag -l "; u = "x "; ud = 2; s = "" }
                lp = p; gsub(/\\./, "x", lp); lp = length(lp)   # decoded length: each JSON escape is one character
                ls = s; gsub(/\\./, "x", ls); ls = length(ls)
                n = int((size - lp - ls) / ud); if (n < 0) n = 0
                printf "%s", p > "/dev/stderr"
                for (i = 0; i < n; i++) printf "%s", u > "/dev/stderr"
                printf "%s", s > "/dev/stderr"
                print lp + n * ud + ls
            }' 2>>"$work/in.json")
        printf '"}}' >> "$work/in.json"
        t0=$(now)
        if [ "$use_timeout" = 1 ]; then
            CLAUDE_PROJECT_DIR=$work TIDE_GUARD_EXTRACT=sed timeout "$GUARD_LATENCY_TIMEOUT" "$gsh" "$guard" < "$work/in.json" >/dev/null 2>&1
        else
            CLAUDE_PROJECT_DIR=$work TIDE_GUARD_EXTRACT=sed "$gsh" "$guard" < "$work/in.json" >/dev/null 2>&1
        fi
        rc=$?
        t1=$(now)
        # GNU timeout(1) exits 124 when it cuts the command; BusyBox timeout exits 143 (the SIGTERM status).
        if [ "$use_timeout" = 1 ]; then case $rc in 124|143) rc=timeout ;; esac; fi
        secs=$(awk -v a="$t0" -v b="$t1" -v sc="$scale" 'BEGIN { printf "%.2f", (b - a) / sc }')
        mark=""
        [ "$rc" = "$want" ] || mark=" (want $want)"
        echo "$label|$form|$bytes|$rc|$secs$mark"
    done
done

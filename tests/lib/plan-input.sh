# tests/lib/plan-input.sh -- 하니스의 계획 입력 루트 (M116)
#
# 하니스가 이 저장소의 계획(마일스톤 · 에픽)을 읽는 자리는 모두 이 파일이 정한 디렉터리(`PI_DIR` — 그 아래
# `milestones/` · `epics/`)를 거친다. 규칙의 단일 원본은 `docs/conventions-tracker.md`의 "하니스 계획 입력" 절이고
# 여기서 다시 적지 않는다 — 선언(`plan-input-sources:` · `plan-input-switches:` · `plan-input-sections:`)과
# `tracker-labels:` · `epic-members:`는 실행마다 그 문서에서 읽는다. ps1 짝은 `tests/lib/plan-input.ps1`이다.
#
# 쓰는 법: pi_resolve <레포 루트> <작업 디렉터리> <규약 디렉터리> [녹화 디렉터리] [강제]
#   전역 PI_SRC(local · snapshot · recorded) · PI_DIR · PI_ERR(실패 사유 · 성공이면 빈 값)을 정한다. 반환 0 성공 · 1 실패.
#   실패면 PI_DIR은 빈 디렉터리다 — 받지 못한 실행이 로컬 문서만 읽고 초록이 되지 않게 한다.
#   작업 디렉터리는 호출자가 정하고 지운다(러너는 샌드박스 아래에 둔다 — 실행 끝에 함께 지워진다).
#
# JSON은 jq 없이 awk 하나로 읽는다(`PI_JSON_AWK`). `RS`를 큰따옴표로 두어 문자열과 그 밖을 레코드로 가른다 —
# 글자마다 이어 붙이는 꼴은 mawk · BusyBox에서 제곱 비용이 된다(M114 · M115 실측).

pi_decl() { # <파일> <키> → 그 선언 줄의 꼬리(첫 줄 · 앞뒤 공백 · CR 제거)
    LC_ALL=C awk -v k="\`$2\`" '{
        s = $0; sub(/\r$/, "", s); t = s; sub(/^[ \t]+/, "", t)
        if (substr(t, 1, 2 + length(k)) == "- " k) { t = substr(t, 3 + length(k)); sub(/^[ \t]+/, "", t); sub(/[ \t]+$/, "", t); print t; exit }
    }' "$1" 2>/dev/null
}
pi_pick() { # <꼬리> <이름> → `이름=값` 토큰의 값(이름은 글자 그대로 견준다 — 정규식이 아니다. ps1 `PiPick`의 서수 비교와 같다)
    printf '%s\n' "$1" | LC_ALL=C tr ' ' '\n' | LC_ALL=C awk -v w="$2=" 'index($0, w) == 1 { print substr($0, length(w) + 1); exit }'
}

PI_JSON_AWK='
BEGIN { RS = "\""; instr = 0; pend = ""; depth = 0; err = ""; top = 0; lastout = 0; expect = "" }
function fail(m) { if (err == "") err = m }
function hexv(h,   i, v) { v = 0; h = toupper(h); for (i = 1; i <= 4; i++) v = v * 16 + index("0123456789ABCDEF", substr(h, i, 1)) - 1; return v }
function u8(cp) {
    if (cp < 128) return sprintf("%c", cp)
    if (cp < 2048) return sprintf("%c%c", 192 + int(cp / 64), 128 + cp % 64)
    if (cp < 65536) return sprintf("%c%c%c", 224 + int(cp / 4096), 128 + int(cp / 64) % 64, 128 + cp % 64)
    return sprintf("%c%c%c%c", 240 + int(cp / 262144), 128 + int(cp / 4096) % 64, 128 + int(cp / 64) % 64, 128 + cp % 64)
}
function decode(s,   out, cp, lo, i) {
    if (index(s, "\\") == 0) return s
    gsub(/\\\\/, "\001", s)
    gsub(/\\"/, "\"", s); gsub(/\\\//, "/", s); gsub(/\\n/, "\n", s); gsub(/\\t/, "\t", s); gsub(/\\r/, "\r", s); gsub(/\\b/, "\b", s); gsub(/\\f/, "\f", s)
    out = ""
    while (match(s, /\\u[0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f]/)) {
        cp = hexv(substr(s, RSTART + 2, 4)); out = out substr(s, 1, RSTART - 1); s = substr(s, RSTART + 6)
        if (cp >= 55296 && cp < 56320 && match(s, /^\\u[dD][c-fC-F][0-9A-Fa-f][0-9A-Fa-f]/)) { lo = hexv(substr(s, 3, 4)); s = substr(s, 7); cp = 65536 + (cp - 55296) * 1024 + (lo - 56320) }
        if (cp > 0) out = out u8(cp)
    }
    s = out s
    if (index(s, "\\") > 0) fail("escape")
    # 되돌림은 split이 아니라 index로 한다 — BWK awk(macOS)는 한 글자 구분자로 split할 때 줄바꿈에서도 자른다(debug-3).
    out = ""
    while ((i = index(s, "\001")) > 0) { out = out substr(s, 1, i - 1) "\\"; s = substr(s, i + 1) }
    return out s
}
function startel() { split("", F); key = "" }
function endel(   t, f) {
    if (F["number"] !~ /^[0-9]+$/) { fail("number"); return }
    t = F["title"]; gsub(/[\t\r\n]/, " ", t)
    print F["number"] "\t" F["state"] "\t" t
    if (BD != "" && ("body" in F)) { f = BD "/" F["number"] ".body"; printf "%s", F["body"] > f; close(f) }
}
function value(v) { if (expect != "value") { fail("syntax"); return } F[key] = v; expect = "comma" }
function outside(seg,   i, c, n, lit) {
    n = length(seg)
    for (i = 1; i <= n && err == ""; i++) {
        c = substr(seg, i, 1)
        if (c == " " || c == "\t" || c == "\n" || c == "\r") continue
        if (c == "[" || c == "{") {
            if (depth == 0) { if (top) { fail("trailing"); return } if (c != "[") { fail("not-array"); return } top = 1 }
            else if (depth == 1) { if (c != "{") { fail("not-object"); return } startel(); expect = "key0" }
            else if (depth == 2) { if (expect != "value") { fail("syntax"); return } expect = "comma" }
            depth++; st[depth] = c
            continue
        }
        if (c == "]" || c == "}") {
            if (depth == 0 || (c == "]" && st[depth] != "[") || (c == "}" && st[depth] != "{")) { fail("syntax"); return }
            if (depth == 2) { if (expect != "comma" && expect != "key0") { fail("syntax"); return } endel() }
            depth--
            continue
        }
        if (c == ":") { if (depth == 2) { if (expect != "colon") { fail("syntax"); return } expect = "value" } continue }
        if (c == ",") { if (depth == 2) { if (expect != "comma") { fail("syntax"); return } expect = "key" } continue }
        lit = c
        while (i < n) { c = substr(seg, i + 1, 1); if (c ~ /[A-Za-z0-9.+-]/) { lit = lit c; i++ } else break }
        if (lit !~ /^(-?[0-9]+(\.[0-9]+)?([eE][+-]?[0-9]+)?|true|false|null)$/) { fail("literal"); return }
        if (depth == 0) { fail("not-array"); return }
        if (depth == 1) { fail("not-object"); return }
        if (depth == 2) value(lit)
    }
}
function gotstr(raw,   v) {
    if (depth == 0) { fail("not-array"); return }
    if (depth == 1) { fail("not-object"); return }
    if (depth > 2) return
    v = decode(raw)
    if (expect == "key" || expect == "key0") { key = v; expect = "colon"; return }
    value(v)
}
{
    if (err != "") next
    if (!instr) { outside($0); instr = 1; lastout = 1; next }
    s = pend $0; nb = 0; k = length(s)
    while (k > 0 && substr(s, k, 1) == "\\") { nb++; k-- }
    if (nb % 2 == 1) { pend = s "\""; lastout = 0; next }
    pend = ""; instr = 0; lastout = 0
    gotstr(s)
}
END {
    if (err == "" && (!lastout || pend != "")) fail("string")
    if (err == "" && !top) fail("not-array")
    if (err == "" && depth != 0) fail("syntax")
    if (err != "") { print "ERR\t" err; exit 3 }
}'

pi_json() { # <JSON 파일> <본문 디렉터리 또는 빈 값> → 원소마다 「번호 TAB 상태 TAB 제목」(읽지 못하면 exit 3)
    LC_ALL=C awk -v BD="$2" "$PI_JSON_AWK" "$1"
}

pi_fetch() { # <이름> <출력 파일> <레포 루트> <녹화 디렉터리> [gh 인자…] → 받기 명령의 종료 코드
    _pfn=$1; _pfo=$2; _pfr=$3; _pfd=$4; shift 4
    if [ -n "$_pfd" ]; then
        [ -f "$_pfd/$_pfn.json" ] || return 1
        cp "$_pfd/$_pfn.json" "$_pfo"
        if [ -f "$_pfd/$_pfn.rc" ]; then _pfc=$(LC_ALL=C tr -cd '0-9' < "$_pfd/$_pfn.rc"); return "${_pfc:-1}"; fi
        return 0
    fi
    ( cd "$_pfr" && gh "$@" ) > "$_pfo" 2> "$_pfo.err"
}

PI_CYCLE_AWK='
function trimcr(s) { sub(/\r$/, "", s); return s }
BEGIN { n = split(SECS, need, "|"); tasks = "## " need[2] }
{
    num = $1; title = $3
    if (!match(title, /^M[0-9]+ /)) { print "ERR\tform\t#" num " title"; bad = 1; next }
    key = substr(title, 1, RLENGTH - 1)
    if (key in seen) { print "ERR\tform\t" key " twice"; bad = 1; next }
    seen[key] = 1
    bf = BD "/" num ".body"; nl = 0; split("", has)
    while ((getline l < bf) > 0) { L[++nl] = trimcr(l); if (index(L[nl], "## ") == 1) has[L[nl]] = 1 }
    close(bf)
    for (i = 1; i <= n; i++) if (!(("## " need[i]) in has)) { print "ERR\tform\t" key " ## " need[i]; bad = 1; next }
    out = OUT "/" key ".md"
    printf "# %s\n\n", title > out
    a = 1; while (a <= nl && L[a] == "") a++
    b = nl; while (b >= a && L[b] == "") b--
    sec = ""
    for (i = a; i <= b; i++) {
        t = L[i]
        if (index(t, "## ") == 1) sec = t
        else if (sec == tasks && (index(t, "- [ ] ") == 1 || index(t, "- [x] ") == 1 || index(t, "- [X] ") == 1)) t = "- " substr(t, 7)
        print t > out
    }
    close(out)
    print "MAP\t" key "\t" num "\t" title
}'

PI_EPIC_AWK='
function trimcr(s) { sub(/\r$/, "", s); return s }
function mkey(s) { if (match(s, /^- M[0-9]+/)) return substr(s, 3, RLENGTH - 2); return "" }
BEGIN {
    while ((getline l < CMAP) > 0) { split(l, f, "\t"); if (f[1] == "MAP") CT[f[3]] = f[4] }
    close(CMAP)
    ms = "<!-- " MARK ":start -->"; me = "<!-- " MARK ":end -->"
}
{
    num = $1; title = $3
    if (!match(title, /^E[0-9]+ /)) { print "ERR\tform\t#" num " title"; next }
    key = substr(title, 1, RLENGTH - 1)
    if (key in seen) { print "ERR\tform\t" key " twice"; next }
    seen[key] = 1
    bf = BD "/" num ".body"; nl = 0
    while ((getline l < bf) > 0) L[++nl] = trimcr(l)
    close(bf)
    split("", got); nm = 0
    sf = SUBD "/" num ".tsv"
    while ((getline l < sf) > 0) { split(l, f, "\t"); if (f[1] in CT && !(f[1] in got)) { got[f[1]] = 1; MEM[++nm] = f[1] } }
    close(sf)
    for (i = 1; i <= nl; i++) if (match(L[i], /^- \[[ xX]\] #[0-9]+/)) { r = substr(L[i], 8, RLENGTH - 7); if (r in CT && !(r in got)) { got[r] = 1; MEM[++nm] = r } }
    split("", inblk)
    bs = 0; be = 0
    for (i = 1; i <= nl; i++) { if (L[i] == ms && !bs) bs = i; else if (L[i] == me && bs && !be) be = i }
    if (bs && be) for (i = bs + 1; i < be; i++) { k = mkey(L[i]); if (k != "") inblk[k] = 1 }
    add = ""
    for (j = 1; j <= nm; j++) { t = CT[MEM[j]]; k = t; sub(/ .*/, "", k); if (!(k in inblk)) { inblk[k] = 1; add = add "- " t "\n" } }
    out = OUT "/" key ".md"
    printf "# %s\n\n", title > out
    a = 1; while (a <= nl && L[a] == "") a++
    b = nl; while (b >= a && L[b] == "") b--
    for (i = a; i <= b; i++) { if (i == be && add != "") printf "%s", add > out; print L[i] > out }
    if (!(bs && be) && add != "") printf "\n%s\n%s%s\n", ms, add, me > out
    close(out)
    print "MAP\t" key "\t" num "\t" title
}'

pi_resolve() { # <레포 루트> <작업 디렉터리> <규약 디렉터리> [녹화 디렉터리] [강제]
    _pr=$1; _pw=$2; _pc=$3; _prd=${4:-}; _pforce=${5:-}
    PI_SRC=''; PI_ERR=''
    rm -rf "$_pw"; mkdir -p "$_pw/empty/milestones" "$_pw/empty/epics"
    PI_DIR="$_pw/empty"
    _ptrk="$_pc/conventions-tracker.md"
    _psrc=$(pi_decl "$_ptrk" 'plan-input-sources:')
    _pset=$(LC_ALL=C awk 'NR == 1 { sub(/\r$/, ""); print $1; exit }' "$_pr/.tide/tracker" 2>/dev/null)
    _pmode=''
    [ -n "$_pset" ] && _pmode=$(pi_pick "$_psrc" "$_pset")
    _psnap=$(printf '%s\n' "$_psrc" | LC_ALL=C tr ' ' '\n' | LC_ALL=C sed -n 's/^[^=]*=//p' | LC_ALL=C sed -n '2p')
    _plocal=$(printf '%s\n' "$_psrc" | LC_ALL=C tr ' ' '\n' | LC_ALL=C sed -n 's/^[^=]*=//p' | LC_ALL=C sed -n '1p')
    if [ -z "$_pmode" ]; then PI_SRC=$_psnap; PI_ERR='pi-setting'; return 1; fi
    [ -n "$_pforce" ] && _pmode=$_psnap
    if [ "$_pmode" = "$_plocal" ]; then PI_SRC=$_plocal; PI_DIR="$_pr/docs"; return 0; fi
    PI_SRC=$_psnap
    [ -n "$_prd" ] && PI_SRC=$(pi_decl "$_ptrk" 'plan-input-switches:' | LC_ALL=C tr ' ' '\n' | LC_ALL=C sed -n '1s/=.*//p')
    _plab=$(pi_decl "$_ptrk" 'tracker-labels:')
    _ple=$(printf '%s\n' "$_plab" | LC_ALL=C awk '{ print $1 }'); _plc=$(printf '%s\n' "$_plab" | LC_ALL=C awk '{ print $2 }')
    _psec=$(pi_decl "$_ptrk" 'plan-input-sections:' | LC_ALL=C tr '_ ' ' |')
    _pmark=$(pi_decl "$_pc/conventions.md" 'epic-members:' | LC_ALL=C awk '{ print $1 }')
    mkdir -p "$_pw/raw" "$_pw/body" "$_pw/sub" "$_pw/render/milestones" "$_pw/render/epics" "$_pw/plan/milestones" "$_pw/plan/epics"
    pi_fetch cycles "$_pw/raw/cycles.json" "$_pr" "$_prd" issue list --label "$_plc" --state all --limit 1000 --json number,title,state,body || { PI_ERR='pi-fetch'; return 1; }
    pi_fetch epics "$_pw/raw/epics.json" "$_pr" "$_prd" issue list --label "$_ple" --state all --limit 1000 --json number,title,state,body || { PI_ERR='pi-fetch'; return 1; }
    pi_json "$_pw/raw/cycles.json" "$_pw/body" > "$_pw/cycles.tsv" || { PI_ERR='pi-json'; return 1; }
    pi_json "$_pw/raw/epics.json" "$_pw/body" > "$_pw/epics.tsv" || { PI_ERR='pi-json'; return 1; }
    while IFS="$(printf '\t')" read -r _pen _pes _pet; do
        [ -n "$_pen" ] || continue
        pi_fetch "sub-$_pen" "$_pw/raw/sub-$_pen.json" "$_pr" "$_prd" api "repos/{owner}/{repo}/issues/$_pen/sub_issues" || { PI_ERR='pi-fetch'; return 1; }
        pi_json "$_pw/raw/sub-$_pen.json" '' > "$_pw/sub/$_pen.tsv" || { PI_ERR='pi-json'; return 1; }
    done < "$_pw/epics.tsv"
    LC_ALL=C awk -F '\t' -v BD="$_pw/body" -v OUT="$_pw/render/milestones" -v SECS="$_psec" "$PI_CYCLE_AWK" "$_pw/cycles.tsv" > "$_pw/cmap.tsv"
    LC_ALL=C awk -F '\t' -v BD="$_pw/body" -v OUT="$_pw/render/epics" -v SUBD="$_pw/sub" -v CMAP="$_pw/cmap.tsv" -v MARK="$_pmark" "$PI_EPIC_AWK" "$_pw/epics.tsv" > "$_pw/emap.tsv"
    if LC_ALL=C grep -q '^ERR' "$_pw/cmap.tsv" "$_pw/emap.tsv"; then PI_ERR='pi-form'; return 1; fi
    # 합치기 — 로컬 문서를 먼저 옮기고, 렌더 문서가 같은 키를 들면 짝 줄(`<!-- tracker: #{번호} -->`)로 가린다.
    # 파일마다 `cp`를 띄우지 않는다 — 디렉터리마다 한 번이다(Windows의 프로세스 생성 비용 · 점으로 시작하는 이름은 글롭이 뺀다).
    for _pk in milestones epics; do cp "$_pr/docs/$_pk"/* "$_pw/plan/$_pk/" 2>/dev/null; done
    for _pf in "$_pr/docs/milestones"/M*.md "$_pr/docs/epics"/E*.md; do [ -f "$_pf" ] && printf '%s\n' "$_pf"; done > "$_pw/local.txt"
    LC_ALL=C awk -v LIST="$_pw/local.txt" 'BEGIN { while ((getline f < LIST) > 0) { k = f; sub(/^.*\//, "", k); sub(/\.md$/, "", k)
            while ((getline l < f) > 0) { sub(/\r$/, "", l); if (match(l, /^<!-- tracker: #[0-9]+ -->$/)) { n = l; gsub(/[^0-9]/, "", n); print k "\t" n; break } }
            close(f) } }' < /dev/null > "$_pw/pointers.tsv"
    _pbad=$(LC_ALL=C awk -F '\t' -v PTR="$_pw/pointers.tsv" -v LOC="$_pw/local.txt" '
        BEGIN { while ((getline l < PTR) > 0) { split(l, f, "\t"); P[f[1]] = f[2] }
                while ((getline g < LOC) > 0) { k = g; sub(/^.*\//, "", k); sub(/\.md$/, "", k); H[k] = 1 } }
        $1 == "MAP" { R[$2] = $3; if (($2 in H) && !($2 in P)) { print "pi-overlap"; exit } if (($2 in P) && P[$2] != $3) { print "pi-pointer"; exit } }
        END { for (k in P) if (!(k in R)) { print "pi-pointer"; exit } print "ok" }' "$_pw/cmap.tsv" "$_pw/emap.tsv" | head -1)
    if [ "$_pbad" != ok ]; then PI_ERR=${_pbad:-pi-pointer}; return 1; fi
    for _pk in milestones epics; do cp "$_pw/render/$_pk"/*.md "$_pw/plan/$_pk/" 2>/dev/null; done
    PI_DIR="$_pw/plan"
    return 0
}

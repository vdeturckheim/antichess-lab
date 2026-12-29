# Read attempted keys, then the ordered six-column frontier. Each choice
# (column 3) needs a win on every still-missing reply (column 5). One
# attempted reply qualifies the choice. Include its untried siblings too.
# GAPS caps each group and LIMIT caps the total number of new roots.
# The frontier is already sorted by priority, then by full path. Preserve
# that order in both the root list and the unselected plan, including
# moves with a fifth UCI promotion byte. No search result is inferred.
BEGIN {
    FS = "\t"
    if (limit !~ /^[1-9][0-9]*$/ || gaps !~ /^[1-9][0-9]*$/)
        fail("invalid group budget")
}
function fail(message) {
    bad = 1
    print "groups: " message > "/dev/stderr"
    exit 2
}
function flush(    i, take) {
    if (!n) return
    if (n != missing) fail("incomplete reply list for " parent)
    take = tried && n <= gaps && used + n <= limit
    for (i = 1; i <= n; ++i) {
        if (take) print keys[i]
        else if (rest != "") print rows[i] > rest
    }
    if (take) used += n
    n = tried = 0
}
FILENAME == ARGV[1] { attempted[$1] = 1; next }
{
    if (NF != 6 || !$1 || !$2 || !$3 || $4 !~ /^[0-9]+$/ ||
        $5 !~ /^[1-9][0-9]*$/ || $6 !~ /^[01]$/)
        fail("malformed plan row " FNR)
    if ($3 != parent) {
        flush()
        parent = $3
        if (parent in seen) fail("noncontiguous choice " parent)
        seen[parent] = 1
        root = $2
        known = $4
        missing = $5
        hinted = $6
    }
    if (root != $2 || known != $4 || missing != $5 || hinted != $6)
        fail("inconsistent metadata for " parent)
    if ($1 in emitted) fail("duplicate reply " $1)
    emitted[$1] = 1
    if ($1 in attempted) tried = 1
    rows[++n] = $0
    keys[n] = $1
}
END { if (!bad) flush() }

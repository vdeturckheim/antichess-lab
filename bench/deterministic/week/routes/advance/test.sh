#!/usr/bin/env bash
set -euo pipefail
w=$(realpath "$1")
d=$(cd "$(dirname "$0")" && pwd)
t=$(mktemp -d)
trap 'rm -rf -- "$t"' EXIT
cd "$t"
bash "$d/advance.sh" "$w" dry >baseline
# Remove the two bishop captures. The route through 9...Bh3 needs both.
mkdir bad
(cd bad
    awk -F'\t' 'FILENAME==ARGV[1]{s[$1];next}!($1 in s)' "$d/bh3.tsv" ../dry/support |
        "$w/book" local.db add
    if "$w/routes" local.db <../dry/more 2>err;then exit 1;fi
    grep -q 'missing supporting proof' err)
bash "$d/../enable.sh" "$w" 3 >previous
[[ $(wc -l <catalog) == 27 ]]
bash "$d/advance.sh" "$w" out --install >installed
[[ -e out/COMPLETE && $(wc -l <catalog) == 33 ]]
cmp out/proposed catalog
(cd routes.current && sha256sum --strict --quiet -c SHA256SUMS)
awk '$3!="open"||$4{exit 1}END{if(NR!=17)exit 1}' routes.current/routes.tsv
cut -f2 routes.current/tasks.tsv |sort |uniq -d >duplicates
test ! -s duplicates
# Refuse a second install without silently altering a custom catalog.
if bash "$d/advance.sh" "$w" bad-again --install >duplicate.log 2>&1;then exit 1;fi
cmp out/proposed catalog
echo "PASS 17 strategies, 33 histories, no duplicate target keys"

#!/usr/bin/env bash
# Read-only. Match scheduled results to the post-wave graph by full FEN.
set -euo pipefail
export LC_ALL=C
first=$1 last=$2
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
for ((i=first;i<=last;i++));do
    d=waves/$i
    test -e "$d/complete"
    cat "$d"/focus/job????.score |
    awk -F'\t' -v turn="$i" 'FILENAME=="-"{
        split($1,a," ");if(a[5])status[a[1]]=a[5];next}
        $1 in status {print turn"\t"$1"\t"status[$1]"\t"$2}
    ' - "$d/deep"
done >"$tmp/solved"
before=$(stat -c '%i %s %y' latest.tsv)
awk -F'\t' 'FILENAME==ARGV[1]{
    if(($4 in sign)&&sign[$4]!=$3)exit 3
    sign[$4]=$3;key[$4]=$2;n++;next}
    $7 in sign{
        if(sign[$7]!=$2)next
        live[$7]=1
        if(key[$7]==$1)literal[$7]=1
    }
    END{print n+0,length(sign),length(live),length(literal)}
' "$tmp/solved" latest.tsv >"$tmp/result"
[[ $before == "$(stat -c '%i %s %y' latest.tsv)" ]]
cat "$tmp/result"

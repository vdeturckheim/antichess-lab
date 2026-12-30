#!/usr/bin/env bash
# Replay an aggregate of measured and subsequent frontier proofs. Writes only
# to a new directory. Neither the seed DB nor a live DB is an input.
set -euo pipefail
export LC_ALL=C
umask 077
unset PRIOR_GRAPH NOMINATIONS REPAIR_EXPORT
[[ $# -ge 4 ]]
w=$(realpath "$1")
base=$(realpath "$2")
runs=$(realpath "$3")
d=$(cd "$(dirname "$0")" && pwd)
[[ -e $base/COMPLETE ]]
cmp "$runs/results.tsv" "$d/results.tsv"
mkdir "$4"
t=$(realpath "$4")
shift 4
cat "$runs"/{0,1,2,3}/end/solved >"$t/discovered"
for f in "$@";do cat "$f" >>"$t/extra";done
cd "$t"
root=xc2c4b8c6d2d4
check(){
    "$w/check" <"$1" >"$1.sign"
    "$w/bits" <"$1" |cmp - "$1.sign"
}
cp "$base/known" known
check known
"$base/audit" known "$d/open" |cmp - "$d/requests"
"$w/book" proof.db add <known
check discovered
awk '$2!=1||$3!=503151{exit 1}END{if(NR!=1)exit 1}' discovered.sign
for f in discovered extra;do
    [[ -s $f ]] || continue
    # Replays of different witnesses to the same exact history may be
    # supplied separately. Validate them before inserting into the book.
    while IFS= read -r row || [[ -n $row ]];do
        printf '%s\n' "$row" >one
        check one
        awk 'FILENAME==ARGV[1]{valid[$1];next}
            !($1 in valid){exit 1} END{if(FNR!=1)exit 1}' "$d/requests" one.sign
        "$w/book" proof.db add <one
    done <"$f"
done
"$w/book" proof.db check
"$w/book" proof.db probe <"$d/open" >hits
check hits
if [[ ! -s extra ]];then
    awk '$2!=1||$3!=503151{exit 1}END{if(NR!=2)exit 1}' hits.sign
    awk 'FILENAME==ARGV[1]{s[$1];next}!($1 in s)' hits.sign "$d/open" >expected
    cat known hits >updated
    "$base/audit" updated expected >active
fi
awk '{print $1,0}' known "$d/open" >paths
PRIOR_GRAPH=$PWD/paths "$w/repair" proof.db "$root" black 0 1 16 1 result
if [[ -s result/win.tsv ]];then
    check result/win.tsv
    awk -v key="$root" '$1!=key||($2!=1&&$2!=-1){exit 1}END{if(NR!=1)exit 1}' result/win.tsv.sign
    gzip -nc result/win.tsv >verdict.gz
    cat result/win.tsv.sign
else
    "$w/check" --positions <result/gaps >positions
    awk -F '\t' '!rep[$2]++{print $1}' positions >queue
    if [[ ! -s extra ]];then
        sort expected|cmp - <(sort result/gaps)
        [[ $(wc -l <queue) == 73 && $(wc -l <positions) == 175 ]]
    fi
    awk '{board[$2 FS $3 FS $4 FS $5]++;fen[$2 FS $3 FS $4 FS $5 FS $6 FS $7]++}
         END{print "OPEN",NR,length(board),length(fen)}' positions
fi
touch COMPLETE

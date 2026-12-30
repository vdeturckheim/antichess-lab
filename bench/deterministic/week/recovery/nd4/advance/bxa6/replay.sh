#!/usr/bin/env bash
# Rebuild this partial strategy and require a full-history check of each edge.
set -euo pipefail
export LC_ALL=C
unset PRIOR_GRAPH NOMINATIONS REPAIR_EXPORT
[[ $# -ge 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIR [ADDITIONAL_TSV ...]' >&2;exit 1; }
w=$(realpath "$1")
d=$(cd "$(dirname "$0")" && pwd)
p=$d/..
mkdir "$2"
out=$(realpath "$2")
shift 2
for f in "$@"; do cat "$f";done >"$out/extra"
cd "$out"
start=xc2c4b8c6d2d4
base=${start}c6d4d1d4g7g5
root=${base}d4a7a8a7c1g5a7a2
old=${root}a1a2b7b5c4b5c8a6g5e7g8e7
a=${root}a1a2b7b5g5e7g8e7c4b5c8a6
b=${root}g5e7g8e7a1a2b7b5c4b5c8a6
printf '%s\n' "${base}d4d7c8d7" "${base}d4h8g8h6" >prior
grep "^${root}a1a2b7b5c4b5" "$p/siblings" >>prior
zstd -qdc "$p"/{d4,nd4}.zst "$p"/../data/{2,0}/hybrid.zst |
    awk 'NR==FNR{use[$1]=1;next}$1 in use{print;delete use[$1]}END{if(length(use))exit 1}' prior - >old
[[ $(wc -l <old) == 40 ]]
grep "^${root}a1a2b7b5c4b5" "$p/gaps" >existing
printf '%s\n' "${base}c1g5" >open
cat existing >>open
cp old support
for dest in "$a" "$b";do
    awk -v src="$old" -v dest="$dest" 'index($1,src)==1{print dest substr($0,length(src)+1)}' old >>support
    awk -v src="$old" -v dest="$dest" 'index($1,src)==1{print dest substr($0,length(src)+1)}' existing >>open
done
[[ $(wc -l <support) == 78 && $(wc -l <open) == 17 ]]
grep "^${a}a2a6" support |cmp - "$d/rxa6.tsv"
"$w/check" <support >signed
"$w/bits" <support |cmp - signed
awk '$2!=(length($1)%8==1?-1:1){exit 1} {sum+=$3} END{print NR,sum}' signed >counts
bash "$d/audit.sh" "$w" signed open
"$w/book" checked.db add <support
"$w/book" checked.db check
awk '{print $1,0}' support open >paths
PRIOR_GRAPH=$PWD/paths "$w/repair" checked.db "$start" black 0 1 16 1 before
sort before/gaps |cmp - <(sort open)
[[ ! -s before/win.tsv ]]
"$w/check" --positions <open >positions
awk '$3!="b"{exit 1}{p=$2 FS $3 FS $4 FS $5;count[p]++;f[p FS $6 FS $7]++}
  END{for(i in count)t[count[i]]++;if(NR!=17||t[1]!=1||t[4]!=4)exit 1;
      print NR,length(count),length(f)}' positions >summary
cmp counts <(echo "78 3635")
cmp summary <(echo "17 5 7")
cat counts summary
awk '!seen[$2 FS $3 FS $4 FS $5]++{print $1}' positions >queue
cmp "$d/queue" queue
if [[ -s extra ]];then
    "$w/check" <extra >additional
    "$w/bits" <extra |cmp - additional
    awk 'FILENAME==ARGV[1]{allow[$1]=1;next} !allow[$1] || seen[$1]++ || $2!=1{exit 1}' open additional
    "$w/book" checked.db add <extra
    "$w/book" checked.db check
    PRIOR_GRAPH=$PWD/paths "$w/repair" checked.db "$start" black 0 1 16 1 after
    if [[ -s after/win.tsv ]];then
        "$w/check" <after/win.tsv >result
        "$w/bits" <after/win.tsv |cmp - result
        awk -v r="$start" 'NR!=1 || $1!=r || $2!=1 {exit 1} END{if(NR!=1)exit 1}' result
        echo VERIFIED
    else
        echo OPEN
        wc -l after/gaps
    fi
else
    echo OPEN
fi

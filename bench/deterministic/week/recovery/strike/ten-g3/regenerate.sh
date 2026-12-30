#!/usr/bin/env bash
# Re-run bounded shared-owner DFPN and compose the same proof trees.
set -euo pipefail
export LC_ALL=C
unset WITNESS_POOL D5_NO_SHARE
p=$(cd "$(dirname "$0")" && pwd)
export w=$(realpath "$1") solver=$(realpath "$2") out=$(realpath -m "$3")
mkdir "$out"
awk 'NR>1 {print NR,$2,$3,$4,$5,$6,$7}' "$p/search.tsv" >"$out/tasks"
xargs -P"${JOBS:-1}" -n7 bash -euc '
  "$solver" "$2" "$3" "$4" "$5" "$6" "$7" "$out/$1.gaps" >"$out/$1.rows" 2>"$out/$1.log"
' _ <"$out/tasks"
cat "$out"/*.rows >"$out/input"
awk -v r="$(head -1 "$p/sign.tsv" |cut -f1)" '
index($1,r)==1 {
    k=$1
    while(length(k)>length(r)){
        k=substr(k,1,length(k)-(k~/[1-8]$/ ? 4:5))
        print k
    }
}' "$out/input" | sort -u >"$out/parents"
"$w/combine" "$out/parents" "$out/input" >"$out/assembled"
awk 'NR==FNR {key[++n]=$1;next}
     {row[$1]=$0}
     END{for(i=1;i<=n;i++){if(!(key[i] in row))exit 1;print row[key[i]]}}' \
    "$p/sign.tsv" "$out/input" "$out/assembled" >"$out/selected"
"$w/check" <"$out/selected" |cmp - "$p/sign.tsv"
"$w/bits" <"$out/selected" |cmp - "$p/sign.tsv"
zstd -qdc "$p/proofs.zst" |cmp - "$out/selected"

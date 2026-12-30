#!/usr/bin/env bash
# Resume at the plan boundary. Partial move streams are never inputs.
set -euo pipefail
export LC_ALL=C PILOT_SIDE=white PILOT_SIGN=1
: "${WDL:?local antichess table directories}"
[[ $# == 3 ]]
w=$(realpath "$1")
src=$(realpath "$2")
mkdir "$3"
cd "$3"
key=$(cut -f1 "$src/request.tsv")
test -s "$src/plan"
cp "$src/plan" plan
/usr/bin/time -f '%e\t%M' -o finish.time "$w/finish" "$key" plan 74000000 candidate \
    >finish.tsv 2>finish.log
printf '%s\t1\n' "$key" >candidate/manifest
for v in verify verifybits;do
    /usr/bin/time -f '%e\t%M' -o "$v.time" "$w/white/$v" candidate \
        <candidate/manifest >"$v.tsv"
done
cmp verify.tsv verifybits.tsv
awk -v k="$key" '$1!=k||$2!=1||NF!=6{exit 1}END{if(NR!=1)exit 1}' verify.tsv
cp verify.tsv candidate/sign
mv candidate verified
cat verified/sign

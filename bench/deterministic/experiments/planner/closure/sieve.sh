#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C DISCOUNT=${DISCOUNT:-14}
unset ORDER_MOVE
b=$(realpath "$1")
batch=$(realpath "$2")
audit=$(realpath "$3")
out=$(realpath -m "$4")
shift 4
mkdir -- "$out"
for source in "$@";do
    test -e "$source/PREPARED"
    cat "$source/plan" >>"$out/routes"
    cut -f1 "$source/base.tsv" >>"$out/solved"
    cat "$source/tried.txt" >>"$out/tried"
done
cd "$out"
awk -F'\t' 'FILENAME==ARGV[1]{known[$1]=1;next}
    FILENAME==ARGV[2]{tried[$1]=1;next}
    {k=$2;blocked=0
     while(length(k)>1){if(k in known){blocked=1;break}
       k=substr(k,1,length(k)-(k~/[0-9]$/?4:5))}
     if(!blocked && !($3 in tried) && !($3 in known) && !a[$3]++)print $3
    }' solved tried routes |sort >parents
"$b/check" --positions <parents >targets
awk -F'\t' '!a[$2]++' targets >unique
wc -l parents unique
split -d -a 5 -l "${WIDTH:-192}" unique block
for block in block?????;do
    if [[ -f STOP || $(date +%s) -ge ${UNTIL:-4102444800} ]];then exit 3;fi
    start=$(date +%s%N)
    "$batch" "${SLOTS:-150000}" "${WORKERS:-8}" <"$block" >"$block.tmp" 2>"$block.nodes"
    if [[ -s "$block.tmp" ]];then
        "$b/check" <"$block.tmp" >"$block.signs"
        "$audit" <"$block.tmp" |cmp - "$block.signs"
    else : >"$block.signs";fi
    mv "$block.tmp" "$block.checked"
    echo "$block $(wc -l <"$block.checked") $(cat "$block.nodes") $((($(date +%s%N)-start)/1000))"
done
cat block?????.checked >raw
if [[ -s raw ]];then
    "$b/graft" raw targets >proofs
    "$b/check" <proofs >signs
    "$audit" <proofs |cmp - signs
    awk '{n[$2]++;s+=$3}END{print "checked",NR,n[1]+0,n[-1]+0,s}' signs
else touch proofs signs;fi
touch COMPLETE

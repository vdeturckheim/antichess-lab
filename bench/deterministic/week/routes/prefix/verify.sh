#!/usr/bin/env bash
# Check every retained JSON tree. For unresolved parents also reconstruct
# candidate DAGs on *every* legal White reply under the chosen Black move.
set -euo pipefail
export LC_ALL=C
unset JOIN_SELECT JOIN_COUNTER
[[ $# -ge 5 ]] || { echo 'usage: verify.sh TOOLS CHILDREN SAMPLE NEW_DIR RAW_DIR...' >&2;exit 2; }
w=$(realpath "$1")
children=$(realpath "$2")
sample=$(realpath "$3")
mkdir "$4"
o=$(realpath "$4")
shift 4
declare -A keys
while read -r id clock immediate key; do keys[$id]=$key; done <"$sample"
for src in "$@";do
    while read -r id mode expanded used trees gaps seconds; do
        r=$src/$id/$mode
        p=$o/$id-$mode
        k=${keys[$id]}
        if [[ -s "$r.tsv" ]];then
            "$w/check" <"$r.tsv" >"$p.sign"
            "$w/bits" <"$r.tsv" | cmp - "$p.sign"
        else
            : >"$p.sign"
        fi
        [[ $(wc -l <"$p.sign") == "$trees" && $(wc -l <"$r.open") == "$gaps" ]]
        winner=0 choice=- legal=0 covered=0 blocked=0
        if ((gaps==0)); then
            [[ $trees == 1 ]]
            read -r name winner _ <"$p.sign"
            [[ $name == "$k" ]]
        else
            "$children" "$k" "$r.open" >"$p.children"
            if [[ -s "$p.children" ]];then
                read -r child <"$p.children"
                choice=${child#"$k"}
                legal=$(( $(wc -l <"$p.children")-1 ))
                { echo "$k";tail -n+2 "$p.children"; } | "$w/join" --safe >"$p.roots"
                "$w/join" --safe <"$r.open" >"$p.safe"
                blocked=$(( gaps - $(wc -l <"$p.safe") ))
                "$w/join" --forest "$k" "$p.safe" "$r.tsv" "$p.out" <"$p.roots" >"$p.manifest"
                "$w/verify-dag" "$p.out" <"$p.manifest" >"$p.checked"
                "$w/verify-dag-bits" "$p.out" <"$p.manifest" | cmp - "$p.checked"
                awk -v k="$k" '$2!=1{exit 1}
                    $1==k {win=1; next} {++n} END{print win+0,n+0}' "$p.checked" >"$p.count"
                read -r winner covered <"$p.count"
            fi
        fi
        printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
            "$id" "$mode" "$expanded" "$used" "$trees" "$gaps" "$seconds" "$winner" "$choice" "$legal" "$covered" "$blocked" >>"$o/report"
    done <"$src/raw.tsv"
done
sort -n -k1,1 -k2,2 "$o/report" >"$o/verified"
awk -v single="${ALLOW_SINGLE:-}" 'NR==FNR{a[$1]=1;next}
     !($1 in a)||($2!="control" && $2!="guarded")||++b[$1,$2]!=1{exit 1}
     END{for(i in a) if(b[i,"control"]!=1 || (single!=1 && b[i,"guarded"]!=1))exit 1}' "$sample" "$o/verified"

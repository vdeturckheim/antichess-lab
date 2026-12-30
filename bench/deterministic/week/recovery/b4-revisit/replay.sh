#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
w=$(realpath "$1")
dest=$(realpath -m "$2")
cd "$(dirname "$0")"
mkdir "$dest"
if [[ ${3:-} == search ]];then
    while read -r job key side slots profile scale depth rest;do
        [[ $job == job ]] && continue
        if awk -v id="$job" '$1==id {used=1} END{exit !used}' provenance.tsv; then
            "$w/jobs/split" "$key" "$side" "$slots" "$profile" "$scale" "$depth" "$dest/gaps" >"$dest/job"
            awk -v id="$job" 'NR==FNR{if($1==id)src[$2]=1;next} $1 in src' provenance.tsv "$dest/job" >>"$dest/raw"
        fi
    done <trials.tsv
    awk -F'\t' 'NR==FNR{proof[$1]=$2;next}
        !($2 in proof){exit 1} {print ($3?$3:$2) "\t" proof[$2]}' "$dest/raw" provenance.tsv >"$dest/seeds"
else
    zstd -qdc seeds.zst >"$dest/seeds"
fi
verify() {
    "$w/check" <"$1" >"$1.signs"
    "$w/bits" <"$1" |cmp - "$1.signs"
}
verify "$dest/seeds"
cmp "$dest/seeds.signs" signs.tsv
awk '{print ($3?$3:$2)}' provenance.tsv|cmp - <(cut -f1 "$dest/seeds")
base=xc2c4b8c6b2b4c6b4
echo "${base%c6b4}" |"$w/check" --positions|"$w/expand" |cut -f1|cmp - <(echo "$base")
echo "$base" |"$w/check" --positions |"$w/expand"|cut -f1 |sort >"$dest/thirds"
"$w/book" "$dest/db" add <"$dest/seeds"
join_proof() {
    local name=$1 key=$2 side=$3
    local dir="$dest/$name"
    awk -v k="$key" 'index($1,k)==1{print $1,0}' "$dest/seeds" frontier >"$dir.plan"
    PRIOR_GRAPH="$dir.plan" "$w/repair" "$dest/db" "$key" "$side" 0 1 16 1 "$dir"
    cat "$dir/report"
    if [[ -s $dir/win.tsv ]];then
        verify "$dir/win.tsv"
        cat "$dir/win.tsv.signs" >>"$dest/joined"
    else
        sort "$dir/gaps" |cmp - <(grep "^$key" frontier|sort)
    fi
}
join_proof d3 "${base}d2d3" black
join_proof h3 "${base}h2h3" black
join_proof e4 "$(head -1 frontier |cut -c1-97)e2e4" black
c5="${base}c4c5b4a2a1a2a8b8a2a7d7d6c5d6"
join_proof cxd6 "${c5}c7d6" white
join_proof exd6 "${c5}e7d6" white
join_proof qxd6 "${c5}d8d6" white
for d in d7d5 d7d6; do join_proof "$d" "xc2c4b8c6c4c5${d}c5d6d8d6" black; done
for d in b7b5 b7b6; do join_proof "$d" "xc2c4b8c6c4c5${d}c5b6c7b6" black; done
sort "$dest/joined"|cmp - joined.tsv
cat "$dest/seeds.signs" "$dest/joined"|awk 'length($1)==21 && $2==1{print $1}' |sort >"$dest/solved"
comm -23 "$dest/thirds" "$dest/solved" >"$dest/open"
cmp "$dest/open" open
echo "$(wc -l <"$dest/solved") Black wins among $(wc -l <"$dest/thirds") legal White third moves"
# Keep the two opposing plans under 3.c5 separate. Rebuild the Black
# frontier from the forced second reply through the 3.h3 strategy.
{
    awk '{print $1,0}' "$dest/thirds"
    cat "$dest/d3.plan" "$dest/h3.plan"
} >"$dest/b4.plan"
PRIOR_GRAPH="$dest/b4.plan" "$w/repair" "$dest/db" "${base%c6b4}" black 0 1 16 1 "$dest/b4"
{ grep -v h2h3$ open; cat "$dest/h3/gaps"; }|sort|cmp - <(sort "$dest/b4/gaps")
[[ ! -s $dest/b4/win.tsv ]]
cat "$dest/b4/report"
# Count how many 14th moves are already ruled out for Black.
"$w/check" --positions <"$dest/h3/gaps" |"$w/expand" |cut -f1|sort >"$dest/fourteen"
awk 'NR==FNR{key[$1]=1;next} $1 in key && $2==1{print $1}' "$dest/fourteen" signs.tsv|sort >"$dest/refuted"
comm -23 "$dest/fourteen" "$dest/refuted" >"$dest/untested-or-open"
test "$(wc -l <"$dest/fourteen")" = 24
test "$(wc -l <"$dest/refuted")" = 8

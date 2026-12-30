#!/usr/bin/env bash
# Verify the separate CPU controls for the four two-tempo lines.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
tools=$(realpath "$1")
run=$(realpath "$2")
mkdir -- "$3"
cd "$3"
cut -c1-21 "$run/parents" |sort -u >roots
"$tools/check" --positions <roots|"$run/expand"|cut -f1|sort >legal
[[ $(wc -l <roots) == 4 && $(wc -l <legal) == 81 ]]
cut -d, -f1 "$d/tempo.csv"|cmp - legal
if [[ ${RESEARCH:-0} == 1 ]];then
    split=$tools/split
    if [[ ! -x "$split" ]];then split=$tools/jobs/split;fi
    while IFS= read -r key;do
        "$split" "$key" white 5320000 13 4 8 "$key.gaps" >"$key.tsv" 2>>tempo.csv
        awk -F'\t' -v k="$key" '$1==k' "$key.tsv" >>cold
    done <legal
    cmp <(cut -d, -f1-5 "$d/tempo.csv") <(cut -d, -f1-5 tempo.csv)
    zstd -dc "$d/tempo.zst"|cmp - cold
else
    zstd -dc "$d/tempo.zst">cold
fi
dual() {
    "$tools/check" <"$1" >"$1.sign"
    "$tools/bits" <"$1" |cmp - "$1.sign"
    awk -F'\t' '$2!=1{exit 1}{print $1}' "$1.sign" >"$1.keys"
    comm -13 legal "$1.keys" >unexpected
    [[ ! -s unexpected ]]
}
dual cold
# Give the imported move priority only at these four positions.
awk -F'\t' 'NR==FNR{used[$1]++;print;next} !($1 in used)' "$run/joined" cold |sort -k1,1 >mixed
dual mixed
comm -13 cold.keys mixed.keys >added
[[ $(cat added) == xc2c4g8h6g2g3f7f6e2e3f6f5 ]]
comm -23 legal mixed.keys >open
for p in $(cat roots);do
    printf '%s  %s cold, %s with imports, %s legal\n' "$p" "$(grep -c "^$p" cold.keys)" "$(grep -c "^$p" mixed.keys)" "$(grep -c "^$p" legal)"
done

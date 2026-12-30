#!/usr/bin/env bash
# Rerun individual CPU search trials by data-row number, starting at one.
set -euo pipefail
export LC_ALL=C
unset D5_NO_SHARE BISHOP_FILTER DISCOUNT WITNESS_POOL WITNESS_LOG
p=$(cd "$(dirname "$0")" && pwd)
b=$(realpath "$1")
w=$(realpath "$2")
mkdir "$3"
cd "$3"
shift 3
for row in "$@";do
    [[ $row =~ ^[1-9][0-9]*$ ]]
    IFS=$'\t' read -r group key goal budget profile scale cut pn dn reuse expanded used kept open seconds < <(
        sed -n "$((row+1))p" "$p/trials.tsv")
    "$b/shared/split" "$key" "$goal" "$budget" "$profile" "$scale" "$cut" "$row.gaps" >"$row.json.tsv" 2>"$row.log"
    printf '%s\t%s\t%s\t%s\n' "$key" "$pn" "$dn" "$reuse" |cmp - <(head -1 "$row.log")
    printf '%s,%s,%s,%s,%s\n' "$key" "$expanded" "$used" "$kept" "$open" |cmp - <(tail -1 "$row.log" |cut -d, -f1-5)
    [[ $(wc -l <"$row.gaps") == "$open" && $(wc -l <"$row.json.tsv") == "$kept" ]]
    if ((kept)); then
        "$w/check" <"$row.json.tsv" >"$row.sign"
        "$w/bits" <"$row.json.tsv" |cmp - "$row.sign"
    fi
done

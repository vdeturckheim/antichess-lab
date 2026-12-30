#!/usr/bin/env bash
# Compare exactly where the planner hands the first position to the
# completion step. All trials use identical files and budgets.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo "usage: levels.sh BIN NEW_DIRECTORY" >&2; exit 1; }
p=$(cd "$(dirname "$0")" && pwd)
bin=$(realpath "$1")
mkdir -- "$2"
out=$(realpath "$2")
bash "$p/pin.sh" levels "$out/tables"
export WDL="$out/tables"
unset D5_NO_SHARE
key=$(head -1 "$p/../ne7/g6.keys")
printf 'run\tpieces\tstatus\tpn\tdn\texpanded\tused\treused\tprobes\tknown\tgraph\tprescribed\tpilot_us\tfinish_s\tfinish_kib\tstates\tchoices\tverified_s\n' >"$out/times.tsv"
i=0
for t in 4 5 6 6 5 4; do
    ((++i))
    a="$out/$i"
    if bash "$p/run.sh" "$bin" "$key" "$a" "$t" 7000000 5100000 13 6 >"$out/$i.log" 2>&1; then
        zstd -qdc "$p/example.zst" |cmp - "$a/verified/1.dag"
        head -1 "$p/sign.tsv" |cmp - "$a/verified/sign"
        status=verified
        tail=$(paste <(cut -f4,5 "$a/verified/sign") "$a/seconds")
    else
        [[ $? == 3 && $t == 6 && ! -e $a/verified ]]
        grep -q "unavailable or adverse WDL 0" "$a/finish.log"
        status=missing
        tail=$'-\t-\t-'
    fi
    printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$i" "$t" "$status" \
        "$(paste -sd $'\t' "$a/pilot.log")" "$(tail -1 "$a/finish.time")" "$tail" >>"$out/times.tsv"
done
cat "$out/times.tsv"

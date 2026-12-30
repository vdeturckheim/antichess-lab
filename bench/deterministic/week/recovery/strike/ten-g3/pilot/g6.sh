#!/usr/bin/env bash
# Rebuild all 11 independently. On the discovery run histories 9 and
# 10 shared a suffix. Here each gets its own DFPN and guide pass.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo "usage: g6.sh BIN NEW_DIRECTORY" >&2; exit 1; }
p=$(cd "$(dirname "$0")" && pwd)
bin=$(realpath "$1")
mkdir -- "$2"
out=$(realpath "$2")
bash "$p/pin.sh" tables "$out/tables"
export WDL="$out/tables"
unset D5_NO_SHARE
mapfile -t keys <"$p/../ne7/g6.keys"
[[ ${#keys[@]} == 11 ]]
printf 'id\tpieces\tslots\tguide_budget\tpn\tdn\texpanded\tused\treused\tprobes\tknown\tgraph\tprescribed\tpilot_us\tguide_steps\tplans\tstates\tchoices\tguide_us\tpilot_s\tpilot_kib\tfinish_s\tfinish_kib\tmail_s\tmail_kib\tbits_s\tbits_kib\tverified_s\n' >"$out/times.tsv"
mkdir "$out/bundle"
for i in {1..11}; do
    t=5; n=7000000; b=5100000
    if ((i > 7)); then t=4; n=2000000; b=12200000; fi
    if ((i == 9 || i == 10)); then n=26000000; fi
    a="$out/$i"
    bash "$p/run.sh" "$bin" "${keys[i-1]}" "$a" "$t" "$n" "$b" 13 6
    cat "$a/verified/manifest" >>"$out/bundle/manifest"
    cat "$a/verified/sign" >>"$out/bundle/sign"
    ln "$a/verified/1.dag" "$out/bundle/$i.dag"
    {
        printf '%s\t%s\t%s\t%s\t' "$i" "$t" "$n" "$b"
        cat "$a/pilot.log" "$a/finish.tsv" "$a"/{pilot,finish,verify,verifybits}.time "$a/seconds" |paste -sd $'\t'
    } >>"$out/times.tsv"
done
cmp "$p/sign.tsv" "$out/bundle/sign"
(cd "$out/bundle"; sha256sum -c --quiet "$p/proofs.sha256")

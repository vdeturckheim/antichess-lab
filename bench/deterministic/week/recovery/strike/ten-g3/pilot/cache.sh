#!/usr/bin/env bash
# Matched runs alternate order. Include search, completion and both
# independent replays in wall time. Pin the files outside the timing.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo "usage: cache.sh PLAIN_BIN CACHED_BIN NEW_DIRECTORY" >&2; exit 1; }
p=$(cd "$(dirname "$0")" && pwd)
plain=$(realpath "$1")
cached=$(realpath "$2")
[[ $plain != "$cached" && ! -e $plain/leaf && -e $cached/leaf/guide.rs ]]
mkdir -- "$3"
out=$(realpath "$3")
bash "$p/pin.sh" tables "$out/tables"
export WDL="$out/tables"
unset D5_NO_SHARE
printf 'id\trun\tcache\tpilot_s\tpilot_kib\tfinish_s\tfinish_kib\tmail_s\tmail_kib\tbits_s\tbits_kib\tverified_s\n' >"$out/times.tsv"
for id in 1 8; do
    key=$(sed -n "${id}p" "$p/../ne7/g6.keys")
    if ((id == 1)); then args=(5 7000000 5100000); else args=(4 2000000 12200000); fi
    i=0
    for mode in plain cached cached plain; do
        ((++i))
        a="$out/$id-$i"
        bash "$p/run.sh" "${!mode}" "$key" "$a" "${args[@]}" 13 6
        sed -n "${id}p" "$p/sign.tsv" |cmp - "$a/verified/sign"
        expected=$(awk -v name="$id.dag" '$2 == name {print $1}' "$p/proofs.sha256")
        printf '%s  %s\n' "$expected" "$a/verified/1.dag" |sha256sum --check --quiet
        {
            printf '%s\t%s\t%s\t' "$id" "$i" "$mode"
            cat "$a"/{pilot,finish,verify,verifybits}.time "$a/seconds" |paste -sd $'\t'
        } >>"$out/times.tsv"
    done
done
cat "$out/times.tsv"

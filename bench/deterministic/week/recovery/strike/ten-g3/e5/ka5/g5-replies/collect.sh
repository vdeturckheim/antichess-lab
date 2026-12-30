#!/usr/bin/env bash
# Run on one finished worker. Preserve all slot misses as unknowns.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]]
white=$(realpath "$1")
src=$(realpath "$2")
mkdir "$3";cd "$3"
cut -f1 "$src/timeline" |cmp - <(cut -c150- "$src/assigned")
mkdir streams
n=0
while read -r m rc;do
    [[ $m =~ ^[a-h][1-8][a-h][1-8]$ ]]
    q=$src/$m
    read -r key _ <"$q/request.tsv"
    [[ ${key: -4} == "$m" ]]
    printf '%s\t%s\t' "$m" "$rc" >>results
    head -1 "$q/pilot.log" >>results
    if ((rc==0));then
        n=$((n+1))
        cp "$q/verified/1.dag" "streams/$n.dag"
        printf '%s\t1\n' "$key" >>manifest
        cat "$q/verified/sign" >>sign.tsv
    fi
done <"$src/timeline"
for v in verify verifybits;do
    "$white/$v" streams <manifest |cmp - sign.tsv
done
tar -cf - -C streams . |zstd -q -8 -c >streams.tar.zst
wc -l results manifest
awk '{states+=$4;n+=$5}END{print states,n}' sign.tsv

#!/usr/bin/env bash
# Pack the outputs of race.sh, branches.sh and last.sh.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]]
out=$(realpath -m "$2")
mkdir "$out";cd "$1"
for f in native device branches last;do test -e "$f/COMPLETE";done
cmp native/keys device/keys
cmp native/keys branches/keys
[[ ! -s native/direct && ! -s device/direct ]]
cp native/result "$out/cpu.tsv"
cp device/result "$out/gpu.tsv"
cp native/search.csv device/run/{scores.tsv,rounds.tsv} "$out/"
cat native/partial/*.proofs |zstd -q -5 -c >"$out/cpu.zst"
cat native/partial/*.gaps |zstd -q -5 -c >"$out/gaps.zst"
cp branches/{cost1,cost2} last/{cases,trace} "$out/"
cp last/gpu/rounds.tsv "$out/last.rounds"
cp last/gpu/scores.tsv "$out/last.scores"
for f in branches/leaves1 branches/leaves2 last/native last/device;do
    zstd -q -5 -c "$f" >"$out/${f##*/}.zst"
done

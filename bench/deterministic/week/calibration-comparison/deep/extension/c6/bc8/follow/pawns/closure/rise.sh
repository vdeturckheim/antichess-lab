#!/usr/bin/env bash
# Verify the surrounding 32 White wins and two safe continuations at the
# original a6 and Ne4 history. Only verified outcomes may become leaves.
set -euo pipefail
[[ $# == 5 ]]||{ echo 'usage: rise.sh WEEK_BIN FOREST_BIN JOIN_BIN WHITE_DAG_BIN NEW_DIR' >&2;exit 2; }
here=$(cd "$(dirname "$0")"&&pwd)
bin=$(realpath "$1")
forest=$(realpath "$2")
join=$(realpath "$3")
white=$(realpath "$4")
shared=$here/../../shared
mkdir "$5";cd "$5"
mkdir proof
for i in {1..8};do zstd -dc "$shared/$i.zst" >"proof/$i.dag";done
zstd -dc "$shared/compact.zst" >compact
for v in verify verifybits;do
    "$white/$v" proof <"$shared/manifest" >"$v.tsv"
    cmp "$v.tsv" "$shared/graph.tsv"
done
for v in check bits;do
    "$bin/$v" <compact >"$v.tsv"
    cmp "$v.tsv" "$shared/compact.tsv"
done
bash "$here/replay.sh" "$bin" "$forest" "$join" king
sort king/verified >leaves
sort "$shared/open" |cmp - leaves
awk '$2!=1{exit 1}{print $1}END{if(NR!=32)exit 1}' verify.tsv check.tsv >>leaves
key=$(cat "$shared/anchor")
for v in connect connectbits;do "$join/$v" "$key" <leaves >"$v.log";done
cmp connect.log connectbits.log
cat connect.log
# Step back to 21...f5. The other eleven replies to 22.exf5 were already
# found by the initial 18.Bc8 search. Recheck all of them separately.
parent=${key%e4f5e7e6}
[[ $parent != "$key" ]]
zstd -dc "$here/../../../wins.zst" |grep "^${parent}e4f5" >f5
for v in check bits;do "$bin/$v" <f5 >"f5.$v";done
cmp f5.check f5.bits
awk '$2!=1{exit 1}{print $1}END{if(NR!=11)exit 1}' f5.check >f5.leaves
echo "$key" >>f5.leaves
for v in connect connectbits;do "$join/$v" "$parent" <f5.leaves >"f5.$v";done
cmp f5.connect f5.connectbits
cat f5.connect

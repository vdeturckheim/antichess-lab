#!/usr/bin/env bash
# Recheck the other knight move order from the initial position. The
# downstream board is equal, but every verifier gets the new full history.
set -euo pipefail
[[ $# == 5 ]]||{ echo 'usage: ng4.sh WEEK_BIN FOREST_BIN JOIN_BIN WHITE_DAG_BIN NEW_DIR' >&2;exit 2; }
here=$(cd "$(dirname "$0")"&&pwd)
bin=$(realpath "$1")
forest=$(realpath "$2")
join=$(realpath "$3")
white=$(realpath "$4")
follow=$here/../..
bc=$follow/..
shared=$follow/shared
mkdir "$5";cd "$5"
prefix=$(cat "$bc/anchor")a6c8d7c8g1h3f6g4
root=${prefix}f3g4
alt=${root}e6e5h1h2f7f5g4f5e7e6
base=$(cat "$shared/anchor")
replace(){ sed "s/^$base/$alt/"; }
printf '%s\n%s\n' "$base" "$alt" | "$bin/check" --positions >boards
[[ $(wc -l <boards) == 2 && $(cut -f2 boards|sort -u|wc -l) == 1 ]]
mkdir proof
for i in {1..8};do zstd -dc "$shared/$i.zst" >"proof/$i.dag";done
zstd -dc "$bc/3.zst" >proof/9.dag
zstd -dc "$bc/4.zst" >proof/10.dag
zstd -dc "$bc/7.zst" >proof/11.dag
zstd -dc "$follow/2.zst" >proof/12.dag
{
    replace <"$shared/graph.tsv"
    sed -n '3p;4p;7p' "$bc/graph.tsv"
    sed -n '2p' "$follow/results.tsv"
} >expected
cut -f1,2 expected >manifest
for v in verify verifybits;do
    "$white/$v" proof <manifest >"$v.tsv"
    cmp "$v.tsv" expected
done
{
    zstd -dc "$shared/compact.zst"|replace
    zstd -dc "$bc/wins.zst"|grep "^$root"
} >compact
for v in check bits;do "$bin/$v" <compact >"$v.tsv";done
cmp check.tsv bits.tsv
awk '$2!=1{exit 1}{print $1}END{if(NR!=68)exit 1}' verify.tsv check.tsv >leaves
bash "$here/../paths.sh" "$bin" input
policy(){
    local name=$1 file=$2
    shift 2
    cat "$@"|replace >"$name.keys"
    mapfile -t paths <"$name.keys"
    zstd -dc "$file.zst" >"$name.moves"
    for v in mail bits;do
        "$forest/$v" "${paths[@]}" <"$name.moves" >"$name.$v"
        cmp "$name.$v" "$file.stats"
    done
    cat "$name.mail"
    cat "$name.keys" >>leaves
}
policy king "$follow/king/forest/white" input/forest/paths
policy h6 "$here/../guard/h6" input/b7.h6 input/b8.h6
policy b7 "$here/b7" input/b7.h5
policy b8 "$here/b8" input/b8.h5
for v in connect connectbits;do "$join/$v" "$prefix" <leaves >"$v.log";done
cmp connect.log connectbits.log
cat connect.log

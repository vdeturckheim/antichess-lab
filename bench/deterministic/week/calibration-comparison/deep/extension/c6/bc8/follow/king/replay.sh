#!/usr/bin/env bash
# Replay the complete root history without tables, hints, or a search engine.
set -euo pipefail
[[ $# == 4 ]]||{ echo 'usage: replay.sh WEEK_BIN BLACK_DAG_BIN POLICY_BIN NEW_DIR' >&2;exit 2; }
export LC_ALL=C
here=$(cd "$(dirname "$0")"&&pwd)
week=$(realpath "$1")
black=$(realpath "$2")
policy=$(realpath "$3")
mkdir "$4";cd "$4"
key=$(cat "$here/root")
start=$(grep 'c8b7$' "$here/../shared/open")
[[ $key == "${start}h3f4e5f4g2g3f4g3f8c5g3h2c5g1h2g1ba1g1b7a6g1g6h7g6" ]]
kids(){ echo "$1"|"$week/check" --positions|"$week/expand"|cut -f1|sort; }
kids "$key" >legal
[[ $(wc -l <legal) == 12 ]]
grep -vxF "${key}h4h5" legal >losses
[[ $(wc -l <losses) == 11 ]]
awk 'NF!=2 || $2!=1{exit 1} {print $1}' "$here/manifest" |cmp - losses
for v in verify verifybits;do
    "$black/$v" "$here/wins" <"$here/manifest" >"$v.sign"
    cmp "$here/wins.tsv" "$v.sign"
done
awk 'NF!=6 || $2!=1{exit 1}END{if(NR!=11)exit 1}' verify.sign
kids "${key}h4h5" >forced
[[ $(cat forced) == "${key}h4h5g6h5" ]]
zstd -dc "$here/white.zst" >white
for v in mail bits;do
    "$policy/$v" "$key" <white >"white.$v"
    cmp "$here/white.stats" "white.$v"
done
echo '11 Black wins, 32.h5 is the only non-losing White move.'
cat white.bits

#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo "usage: replay.sh WEEK_BIN NEW_DIRECTORY" >&2;exit 2; }
here=$(cd "$(dirname "$0")"&&pwd)
bin=$(realpath "$1")
mkdir "$2";cd "$2"
unset JOIN_COUNTER JOIN_SKIP JOIN_REOPEN JOIN_MATERIAL JOIN_LOG_SKIP
export WDL_PIECES=0 JOIN_SELECT=1
t(){ local name=$1;shift; /usr/bin/time -o "$name.time" -f "$name\t%e\t%M" "$@"; }
anchor=$(cat "$here/anchor")
pos=${anchor}a1c1d2e2g1e2
kids(){ echo "$1"|"$bin/check" --positions|"$bin/expand"|cut -f1; }
mkdir end
zstd -dc "$here/wins.zst" >trees
zstd -dc "$here/endgame.zst" >end/1.dag
for v in check bits;do
  t "$v" "$bin/$v" <trees >"$v.tsv"
  cmp "$here/sign.tsv" "$v.tsv"
done
for v in verify-dag verify-dag-bits;do
  t end-"$v" "$bin/$v" end <"$here/endgame.tsv" >"$v.end"
done
cmp verify-dag.end verify-dag-bits.end
t assembly "$bin/join" --forest "$anchor" "$here/paths" trees forest "$here/endgame.tsv" end <"$here/targets" >manifest
awk 'NF!=3||$2!=1||$3!=0{exit 1}END{if(NR!=4)exit 1}' manifest
for v in verify-dag verify-dag-bits;do
  t "$v" "$bin/$v" forest <manifest >"$v.tsv"
done
cmp verify-dag.tsv verify-dag-bits.tsv
cat verify-dag.end verify-dag.tsv >signed
awk 'NF!=6||$2!=(NR==1?-1:1){exit 1} END{if(NR!=5)exit 1}' signed
# Inspect complete immediate move sets, never add nested counts.
cat check.tsv signed >signs
for parent in "$anchor" "$pos" "${pos}e8d8" "${pos}e8d7e2f4g5f4";do
  kids "$parent" |awk -v k="$parent" 'NR==FNR{won[$1]=$2;next}
     {if(won[$1]==1)n++;else {print $1 >>"open"} m++}
     END{print k "\t" n+0 "\t" m}' signs - >>counts
done
cat counts
# Verify the transpositions, first after the two sacrifices and then after
# the compulsory capture on g3. The full moves and quiet clock agree.
for arm in e8d7c1c7d7c7e2f4g5f4 e8d8c1c7d8c7e2f4g5f4 e8d7e2f4g5f4c1c7d7c7 e8d8e2f4g5f4c1c7d8c7;do
  p=$pos$arm
  echo "$p" >>common
  for g in g2g3 g2g4;do
    [[ $(kids "$p$g") == "$p${g}f4g3" ]]
    echo "$p${g}f4g3" >>capture
  done
done
for keys in common capture;do
    "$bin/check" --positions <"$keys"|cut -f2|sort -u >"$keys.fen"
    [[ $(wc -l <"$keys.fen") == 1 ]]
done
# Dropping the ordinary capture on g3 must expose a hole even though the
# en passant path to that very same board still has a complete strategy.
grep -v 'g2g3f4g3$' "$here/paths" >damaged
"$bin/join" --forest "$anchor" damaged trees negative "$here/endgame.tsv" end <"$here/targets" >negative.tsv
awk 'NF!=3||$2!=0||$3!=1{exit 1} END{if(NR!=4)exit 1}' negative.tsv
cmp "$here/counts" counts
cmp "$here/open" open
cmp "$here/dag.tsv" signed

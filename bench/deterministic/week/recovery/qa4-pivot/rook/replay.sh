#!/usr/bin/env bash
# Rebuild the 3.Qxa7 arm and optionally close 2.Qa4 with a 5.g4 proof.
set -euo pipefail
export LC_ALL=C
unset JOIN_SELECT JOIN_SKIP JOIN_LOG_SKIP JOIN_MATERIAL JOIN_COUNTER WDL
umask 077
[[ $# == 3 || $# == 4 ]] || { echo 'usage: replay.sh BIN BLACK_CHECKERS NEW_DIR [G4.dag]' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
b=$(realpath "$2")
extra=
if [[ $# == 4 ]];then extra=$(realpath "$4");test -s "$extra";fi
mkdir "$3";cd "$3"
bash "$d/../replay.sh" "$w" seed
base=xc2c4b8c6d1a4
a=$base'd7d5a4a7'
c=$base'd7d5c4d5d8d5a4a7'
check(){
    local s=$1 v
    awk 'NF<2||$2!=1||$3>0{exit 1}END{if(!NR)exit 1}' "$s/manifest"
    for v in verify verifybits;do
        "$b/$v" "$s" <"$s/manifest" >"$s/$v.tsv"
    done
    cmp "$s/verify.tsv" "$s/verifybits.tsv"
    awk 'NF!=6||$2!=1{exit 1}END{if(!NR)exit 1}' "$s/verify.tsv"
}
mkdir gap
zstd -qdc "$d/1.dag.zst" >gap/1.dag
awk '{print $1,1}' "$d/request.tsv" >gap/manifest
check gap
cmp gap/verify.tsv "$d/gap.tsv"
zstd -qdc "$d/graph.zst" >graph
zstd -qdc "$d/hits.zst" >hits
"$w/check" <hits >hits.sign
"$w/bits" <hits |cmp - hits.sign
key=$(head -1 seed/a4a7a8a7.open)
# The default traversal cannot assemble this version of the graph.
echo "$key" |"$w/join" --forest "$key" graph hits naive gap/manifest gap >naive.tsv
cmp naive.tsv "$d/default.tsv"
echo "$key" |JOIN_SELECT=1 "$w/join" --forest "$key" graph hits twin gap/manifest gap >one
zstd -dcq "$d/d4.zst" |cmp - twin/1.dag
ln twin/{1,2}.dag
awk '{print $1,1}' seed/a4a7a8a7.open >twin/manifest
check twin
cmp twin/verify.tsv "$d/roots.tsv"
cut -f1 seed/a4a7a8a7.wins >sibs
printf '%s\n' "$a" "$c" |JOIN_SELECT=1 "$w/join" --forest "$base" sibs seed/a4a7a8a7.wins arms twin/manifest twin >arm-sign
mv arm-sign arms/manifest
check arms
cmp arms/verify.tsv "$d/parents.tsv"
cat arms/verify.tsv
# seed/replay audited the partial strategy including all three White captures.
# Remove only the exact two verified fifth-move histories.
cut -f1 twin/verify.tsv |cmp - seed/a4a7a8a7.open
cat seed/a4c6b7c6.open seed/a4a7a8a7.open |cmp - seed/a4a7a8a7.gaps
cp seed/a4c6b7c6.open open
"$w/check" --positions <open |cut -f2 |uniq >fen
[[ $(wc -l <open) == 2 && $(wc -l <fen) == 1 ]]
if [[ -n $extra ]];then
    mkdir g4
    cp "$extra" g4/1.dag
    ln g4/{1,2}.dag
    awk '{print $1,1}' open >g4/manifest
    check g4
    cut -f1 seed/a4c6b7c6.wins >branches
    echo "$base" |JOIN_SELECT=1 "$w/join" --forest "$base" branches seed/a4c6b7c6.wins \
        whole arms/manifest arms g4/manifest g4 >final
    mv final whole/manifest
    check whole
    cat whole/verify.tsv
else
    echo 'OPEN 2 histories, 1 full FEN'
fi
touch COMPLETE

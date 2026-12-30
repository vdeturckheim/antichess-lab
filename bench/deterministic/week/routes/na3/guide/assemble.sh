#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
unset JOIN_SELECT JOIN_COUNTER
[[ $# == 4 ]] || { echo "usage: assemble.sh WHITE_TOOLS WEEK_TOOLS RANKS NEW_DIR" >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
white=$(realpath "$1")
w=$(realpath "$2")
ranks=$(realpath "$3")
b=$d/components
mkdir -- "$4"
cd "$4"
A4_BIN="$w" bash "$d/../verify.sh" >ke7 2>ke7.log
key=$(head -1 "$d/../tips.txt" |cut -c1-149)
root=${key:0:121}
mkdir pieces
: >signatures
awk -F'\t' -v k="${key}f7e7" '$1==k' ke7 >short
[[ $(wc -l <short) == 1 ]]
awk -F'\t' -v k="$key" 'index($1,k)==1 && substr($1,150,4)!="f7e8"' "$b"/[0-3]/small >>short
i=0
for sig in "$b"/[0-3]/*.sig;do
    i=$((i+1))
    cat "$sig" >>signatures
    k=$(cut -f1 "$sig")
    [[ $k == "$root"* ]]
    printf '%s\t1\n' "$k" >>manifest
    zstd -qdc "${sig%.sig}.zst" |"$ranks" decode white "$k" >"pieces/$i.dag" 2>piece.stats
    cmp "${sig%.sig}.size" piece.stats
done
[[ $i == 21 ]]
"$w/check" <short >small.sign
"$w/bits" <short |cmp - small.sign
awk '$2!=1{exit 1}END{if(NR!=8)exit 1}' small.sign
for v in verify verifybits;do "$white/$v" pieces <manifest |cmp - signatures;done
# The same rook move order can rescue the other line with a different clock.
echo "${key}f7g6a3d3g6g7d3g3" >graph
{ cat graph;echo "${key}f7g7a3g3"; } |"$w/check" --positions >arrival
[[ $(cut -d' ' -f1-4 arrival |cut -f2-|sort -u|wc -l) == 1 ]]
[[ $(awk '{print $6}' arrival|paste -sd,) == 4,2 ]]
"$white/join" "$root" graph short complete manifest pieces >gaps
[[ ! -s gaps && -s complete/1.dag ]]
printf '%s\t1\n' "$root" >parent
"$white/verify" complete <parent >top
"$white/verifybits" complete <parent |cmp - top
head -1 "$d/both"|cmp - top
cat top

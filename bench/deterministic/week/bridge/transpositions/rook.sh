#!/usr/bin/env bash
# Swap two move pairs. Only the first path ends on a capture.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: bash rook.sh SHARED_TOOLS WEEK_TOOLS NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
r=$(realpath "$d/../../calibration-comparison/deep/extension/c6/bc8/follow/rooks")
w=$(realpath "$2")
tools=$(realpath "$1")
mkdir "$3";cd "$3"
a=$(sed -n '7p' "$r/rh1b/verified.tsv"|cut -f1)
base=${a%c3d3c8d7h4h3g5h3}
[[ "$base" != "$a" ]]
b=${base}h4h3g5h3c3d3c8d7
printf '%s\n' "$a" "$b" >keys
"$w/check" --positions <keys >roots
awk -F'\t' '{split($2,a," ");print a[5]}' roots |cmp - <(printf '0\n2\n')
zstd -qdc "$r/rh1b/7.zst" >1.dag
bash "$d/check.sh" "$tools" black 1.dag <keys >verified
awk -F'\t' -v k="$b" 'BEGIN{OFS=FS} NR==7{print;$1=k;print}' "$r/rh1b/verified.tsv" |cmp - verified
# Include the quiet reply to verify the actual decision with the
# original checkers, then check that this is a new White move.
mkdir parent
{ echo c8d7;cat 1.dag; } >parent/1.dag
printf '%s\t1\n' "${b%????}" >manifest
for v in verify-dag verify-dag-bits;do
    "$w/$v" parent <manifest >"$v"
done
cmp verify-dag verify-dag-bits
awk -v k="${b%????}" '$1!=k || $2!=1 || $4!=3184983 || $6!=210{exit 1}END{if(NR!=1)exit 1}' verify-dag
bash "$r/rh1/knight/replay.sh" "$w" earlier
root=${base}h4h3g5h3
echo "$root" |"$w/check" --positions |"$w/expand" |cut -f1 |sort >legal
awk -v r="$root" 'index($1,r)==1 && length($1)==length(r)+4 && $2==1{print $1}' earlier/check.tsv >before
cat before <(cut -f1 manifest) |sort -u >after
[[ $(wc -l <before) == 1 && $(wc -l <after) == 2 && $(wc -l <legal) == 9 ]]
comm -13 legal after >wrong
[[ ! -s wrong ]]
comm -23 legal after >remaining
echo "PASS 2 of 9 White replies after 32.Rh3 Nxh3"

#!/usr/bin/env bash
# Combine terminal proofs only. Generated streams must be rechecked even
# if every component had been replayed previously under another history.
set -euo pipefail
export LC_ALL=C
[[ $# -ge 2 && $(($#%2)) == 0 ]] || { echo 'usage: replay.sh TOOLS NEW_DIR [MANIFEST DAG_DIR]...' >&2;exit 2; }
w=$(realpath "$1")
d=$(cd "$(dirname "$0")" && pwd)
repo=$(realpath "$d/../../../../..")
more=()
for file in "${@:3}";do more+=("$(realpath -e "$file")");done
mkdir "$2";cd "$2"
root=$(cat "$d/../nh6/key")
k=${root}g7g5
base=${root:0:21}
[[ ${#root} == 69 && $base == xc2c4b7b5c4b5d7d6a2a4 ]]
g++ -O3 -std=c++23 -I"$repo" "$d/../census/tree.cpp" -o trees
g++ -O3 -std=c++23 -I"$repo" "$d/../../b6/reorder/successors.cpp" -o edges
zstd -qdc "$d/../nh6/route.zst" |./trees decode >siblings
zstd -qdc "$d/trees.zst" >gpu
"$w/check" <gpu |cmp - "$d/gpu.sign"
"$w/bits" <gpu |cmp - "$d/gpu.sign"
# The same positive sign supports opposite players on consecutive plies.
awk -v k="$k" 'index($1,k)!=1||$2!=1{exit 1}
  length($1)==89{print >"white";next}
  length($1)!=77&&length($1)!=85{exit 1}' "$d/gpu.sign"
awk -F'\t' 'length($1)!=89' gpu >black
cat siblings black >support
"$w/check" <support >signs
"$w/bits" <support |cmp - signs
awk '($2!=1 || length($1)%8!=5){exit 1}' signs
mkdir leaves
i=0
for f in "$d"/leaves/*;do
    ((i+=1))
    awk -v k="$k" 'index($1,k)!=1||$2!=(length($1)%8==5?1:-1){exit 1}
                   {print $1"\t1"} END{if(NR!=1)exit 1}' "$f/verify" >>manifest
    zstd -qdc "$f/win.zst" >"leaves/$i.dag"
    cat "$f/verify" >>expected
done
for v in verify-dag verify-dag-bits;do
    "$w/$v" leaves <manifest |cmp - expected
done
echo "$k" |./edges 1 |cut -f1 |sort |cmp - "$d/depth1"
for path in f1h3c8h3 g1h3c8h3 h2h4g5h4 h2h6f8h6;do
    echo "$k$path"
done |./edges 1 |cut -f1 |sort |cmp - "$d/depth3"
printf '%s\n' "$base" "${root:0:25}" "$root" "$k" >parents
cat parents "$d/depth1" "$d/depth3" >cases
"$w/join" --forest "$base" parents support forest manifest leaves "${more[@]}" <cases >coverage
cut -f1,2 coverage >included
"$w/verify-dag" forest <included >verified
"$w/verify-dag-bits" forest <included |cmp - verified
awk '$2!=1 && $2!=-1{exit 1} $2!=(length($1)%8==5?1:-1){exit 1}
    {print $1}' verified >won
awk '$2{print $1}' coverage |cmp - won
awk -v k="$k" '!$2{print $1 >"missing"}
    length($1)==77{n++;a+=$2}
    length($1)==85 && index($1,k"h2h4g5h4")==1{m++;b+=$2}
    END{print "Black wins at move 10",a,n;print "Black wins after 10.Rh4 gxh4",b,m}' coverage
if [[ $# == 2 ]];then
    cmp "$d/expected" verified
else
    # An additional strategy can replace a choice at a transposition.
    # Reject any regression in coverage even if the visit counts differ.
    awk 'FILENAME==ARGV[1]{p[$1]=$2;next} !($1 in p)||p[$1]!=$2{exit 1}' verified "$d/expected"
    awk -v k="$base" '$1==k&&$2==1{print "Verified Black win after 3.a4",$1}' verified
fi

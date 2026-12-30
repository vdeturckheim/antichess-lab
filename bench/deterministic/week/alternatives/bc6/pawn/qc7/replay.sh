#!/usr/bin/env bash
# Rebuild the Black strategies and enumerate replies at each denominator.
set -euo pipefail
export LC_ALL=C
unset JOIN_COUNTER JOIN_SKIP JOIN_LOG_SKIP JOIN_SELECT JOIN_MATERIAL JOIN_REOPEN
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2";cd "$2"
children(){ "$w/check" --positions |"$w/expand"|cut -f1|sort; }
check(){
    "$w/verify-dag" "$1" <"$1/manifest" >"$1/sign"
    "$w/verify-dag-bits" "$1" <"$1/manifest" |cmp - "$1/sign"
    awk '$2!=1||NF!=6{exit 1}' "$1/sign"
    awk '$2==1{print $1}' "$1/manifest" |cmp - <(cut -f1 "$1/sign")
}
mkdir add
for i in 0 1 2 3;do
    r="$d/rank$i"
    while read -r k;do
        echo "$k" >>roots
        children <<<"$k" |grep -Fx "${k}d8c7" >>q
        children <<<"${k}d8c7" >>legal
    done <"$r/roots"
    cat "$r/requests.tsv" >>requests
    zstd -qdc "$r/wins.zst" >>trees
    if ((i==1||i==2));then
        zstd -qdc "$r/extra.zst" >"add/$i.dag"
        cat "$r/sign" >>add/expected
    fi
done
sort roots |cmp - "$d/../others.keys"
sort legal |cmp - <(cut -f1 requests|sort)
[[ $(wc -l <legal) == 123 ]]
awk '$5==1{print $1}' requests|sort|cmp - <(cut -f1 trees|sort)
"$w/check" <trees >checked
"$w/bits" <trees|cmp - checked
awk '$2!=1{exit 1}END{if(NR!=118)exit 1}' checked
cut -f1,2 add/expected >add/manifest
check add
cmp add/sign add/expected
base=$(head -1 roots|cut -c1-65)
n=${base}g1e2d8c7
echo "${n}f2f4"|children|cmp - <(echo "${n}f2f4c7f4")
echo "${n}f2f4c7f4"|children|cmp - <(printf '%s\n' "${n}f2f4c7f4e2f4" "${n}f2f4c7f4e3f4")
tail -1 add/manifest|cut -f1|cmp - <(echo "${n}f2f4c7f4e2f4")
head -1 add/manifest|cut -f1|cmp - <(echo "${n}g2g3")
printf '%s\n' "${base}b1a3d8c7d2c3" "${base}d2c3d8c7b1a3" |"$w/check" --positions|cut -f2|sort -u >same
[[ $(wc -l <same) == 1 ]]
cut -f1 checked add/manifest >paths
cat roots legal >targets
JOIN_SELECT=1 "$w/join" --forest "$base" paths trees made add/manifest add <targets >manifest
cp manifest made/manifest
check made
awk 'length($1)==69' made/sign >wins
awk 'length($1)==77&&$2==0{print $1}' manifest|sort >pending
[[ $(wc -l <wins) == 3 && $(wc -l <pending) == 4 ]]
cat "$d/../black.sign" wins |cut -f1 |awk 'length==69'|sort -u >closed
children <<<"$base" >all
comm -23 all closed >remaining
[[ $(wc -l <closed) == 18 && $(wc -l <all) == 21 ]]
for f in wins pending remaining;do
   if [[ -e "$d/$f" ]];then cmp "$d/$f" "$f";fi
done
cat wins;cut -c66- pending
touch VERIFIED

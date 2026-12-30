#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIRECTORY' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
week=$(cd "$d/../.." && pwd)
repo=$(cd "$week/../../.." && pwd)
mkdir "$2"; cd "$2"
cc=("${CXX:-g++}" -std=c++23 -O3 -I"$repo" -I"$repo/bench/hard-search")
"${cc[@]}" "$d/funnel.cpp" -o funnel
for v in mail bits;do
    if [[ -n ${POLICY_BIN:-} ]];then ln -s "$POLICY_BIN/$v" "./$v"
    else "${cc[@]}" "$week/recovery/strike/nxh3/kd8/$v.cpp" -o "$v";fi
done
expand() { "$w/check" --positions | "$w/expand" |cut -f1 |sort; }
dual() {
    "$w/check" <"$1" >"$1.sign"
    "$w/bits" <"$1" |cmp - "$1.sign"
    awk '$2!=1||seen[$1]++{exit 1}' "$1.sign"
}
zstd -qdc "$d/trees.zst" >tree
dual tree
cmp tree.sign "$d/sign"
k=$(cut -f1 "$d/../ten4/live.gap")
other=${k/c4d5e6d5e4d5/e4d5e6d5c4d5}
[[ $k != "$other" && ${#k} == 165 ]]
printf '%s\n' "$k" "$other" |"$w/check" --positions >orders
test "$(cut -f2- orders|sort -u|wc -l)" = 1
goal=$(cat "$d/king")
for v in mail bits;do "./$v" "$goal" <"$d/khold.safe" |cmp - "$d/khold.mail";done
goal=${goal%e2e1k}
test "$(awk -v k="$goal" 'index($1,k)==1{print substr($1,length(k)+1)}' tree |sort|xargs)" = 'e2e1b e2e1n e2e1q e2e1r'
for tag in first second;do
    root=$k; [[ $tag == first ]] || root=$other
    mkdir "$tag";cd "$tag"
    sed "s/^$k/$root/" ../tree >library
    dual library
    echo "$root"|expand >black21
    awk 'length($1)==169{print $1}' library|sort >direct
    test "$(wc -l <black21)" = 11
    test "$(wc -l <direct)" = 6
    comm -23 black21 direct >left
    test "$(wc -l <left)" = 5
    sed 's/$/a1b1/' left |expand >black22
    awk 'length($1)==177{print $1}' library|sort >covered
    test "$(wc -l <black22)" = 54
    test "$(wc -l <covered)" = 49
    comm -23 black22 covered >rb8
    test "$(wc -l <rb8)" = 5
    sed 's/$/b1b8/' rb8|sort|cmp - <(expand <rb8)
    expand <rb8|expand >black23
    { echo "$goal";cat black23; } |../funnel >paths 2>rejected
    # Independently check the generated paths all the way to the promotion.
    # Every interior White node selects one legal move. Every Black node
    # must cover all of them. The supplied Black-23 list is checked too.
    awk 'length($1)<185||(length($1)-185)%8!=4{exit 1}
        {for(i=185;i<length($1);i+=4)print substr($1,1,i),substr($1,1,i+4)}' paths |sort -u >edges
    cut -d' ' -f1 edges|sort -u|expand >legal
    awk 'NR==FNR{all[$1]=1;count[substr($1,1,length($1)-4)]++;next}
        !($2 in all){exit 1}
        {n[$1]++} END{for(p in count)if(n[p]!=((length(p)-185)%8?count[p]:1))exit 1}' legal edges
    { cut -c1-185 paths|sort -u;cat rejected; }|sort|cmp - black23
    test "$(wc -l <paths)" = 70
    test "$(wc -l <rejected)" = 5
    cat paths |"$w/check" --positions |cut -f2|cut -d' ' -f1-4|sort -u >positions
    echo "$goal"|"$w/check" --positions |cut -f2|cut -d' ' -f1-4|cmp - positions
    : >leaves
    while read -r history;do
        sed -n "s/^$goal/$history/p" ../tree >>leaves
        for v in mail bits;do
            "../$v" "${history}e2e1k" <"$d/khold.safe"|cmp - "$d/khold.mail"
        done
    done <paths
    dual leaves
    { cut -f1 leaves;sed 's/$/e2e1k/' paths; }|sort |cmp - <(expand <paths)
    cut -c1-169 rejected|sort -u >open
    test "$(wc -l <open)" = 4
    echo "${root}a7a5"|cmp - <(comm -23 left open)
    cd ..
done
bash "$d/resolve.sh" "$w"

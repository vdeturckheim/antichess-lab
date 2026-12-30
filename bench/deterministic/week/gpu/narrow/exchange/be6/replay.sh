#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
unset JOIN_COUNTER JOIN_SKIP JOIN_LOG_SKIP JOIN_MATERIAL JOIN_REOPEN
[[ $# == 2 ]]||{ echo 'usage: replay.sh WEEK_BIN NEW_DIRECTORY' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2";cd "$2";mkdir data
i=0
for rank in "$d"/rank?;do
    for table in parents gpu;do
        [[ -e "$rank/$table.tsv" ]]||continue
        while read -r name key rest;do
            i=$((i+1))
            zstd -qdc "$rank/$name.zst" >"data/$i.dag"
        done <"$rank/$table.tsv"
        if [[ $table == parents ]];then cut -f2,8-12 "$rank/$table.tsv";else cut -f2-7 "$rank/$table.tsv";fi >>expected
    done
done
cut -f1,2 expected >data/manifest
check(){
    local dir=$1
    "$w/verify-dag" "$dir" <"$dir/manifest" >"$dir/sign"
    "$w/verify-dag-bits" "$dir" <"$dir/manifest" |cmp - "$dir/sign"
    awk 'NF!=6||$2!=1{exit 1}' "$dir/sign"
    cut -f1,2 "$dir/sign" |cmp - "$dir/manifest"
}
check data
cmp data/sign expected
zstd -qdc "$d/rank0/trees.zst" >trees
"$w/check" <trees >treechecks
"$w/bits" <trees |cmp - treechecks
cmp treechecks "$d/rank0/trees.sign"
awk '$2!=1{exit 1}END{if(NR!=11)exit 1}' treechecks
root=$(head -1 expected|cut -c1-133)
p="${root}c8e6d5e6e7e6"
q="${p}e2e3d4e3"
r="${q}f1a6b7a6"
children(){ echo "$1" |"$w/check" --positions |"$w/expand"|cut -f1|sort; }
children "${root}c8e6"|cmp - <(echo "${root}c8e6d5e6")
children "${root}c8e6d5e6"|cmp - <(printf '%s\n' "$p" "${root}c8e6d5e6f7e6")
children "${p}e2e3"|cmp - <(echo "$q")
children "${q}f1a6"|cmp - <(echo "$r")
children "$p" >first;children "$q" >second;children "$r" >third
[[ $(wc -l <first) == 15 && $(wc -l <second) == 13 && $(wc -l <third) == 12 ]]
cat first second third |sort >legal
{ cut -f1 expected treechecks;printf '%s\n' "${p}e2e3" "${q}f1a6"; }|sort|cmp - legal
JOIN_SELECT=1 "$w/join" "$root" legal trees leaf data/manifest data >gaps
test ! -s gaps
printf '%s\t1\n' "$root" >leaf/manifest
check leaf
cat leaf/sign
bash "$d/../connect.sh" "$w" complete leaf/1.dag
test -e complete/VERIFIED
cat leaf/sign complete/sign >results
if [[ -e "$d/results.tsv" ]];then cmp results "$d/results.tsv";fi
touch VERIFIED

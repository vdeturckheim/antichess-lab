#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_TOOLS NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir -- "$2"
cd "$2"
ff=xc2c4b7b5c4b5d7d6f2f4
first=g7g5f4g5b8c6b5c6
second=b8c6b5c6g7g5f4g5
zstd -qdc "$d/trees.zst" >raw
mkdir main alternate
for t in main alternate;do
    order=$first
    if [[ $t == alternate ]];then order=$second;fi
    (
        cd "$t"
        swap(){
            sed "s/^${ff}${first}/${ff}${order}/" "$1"
        }
        swap ../raw >trees
        for k in targets open manifest verified;do swap "$d/$k" >"$k";done
        "$w/check" <trees >signed
        "$w/bits" <trees |cmp - signed
        awk '$2!=1{exit 1}END{if(NR!=192)exit 1}' signed
        echo "${ff}${order}e7e6" |"$w/check" --positions|"$w/expand"|cut -f1|sort|cmp - <(sort targets)
        # Regenerate the ancestor, including the mandatory captures.
        "$w/join" "$ff" open trees partial >gaps
        [[ ! -f partial/1.dag ]]
        awk '$2!="missing"{exit 1}{print $1}' gaps |sort|cmp - <(sort open)
        "$w/join" --forest "$ff" open trees forest <targets |cmp - manifest
        "$w/verify-dag" forest <manifest |cmp - verified
        "$w/verify-dag-bits" forest <manifest |cmp - verified
        awk '$2==1{n++;s+=$4}END{if(n!=18 || s!=305084)exit 1}' verified
        awk '$2==0{print substr($1,42),$3}' manifest
    )
done

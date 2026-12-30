#!/usr/bin/env bash
# Keep promotion types separate, including underpromotion to a king.
set -euo pipefail
export LC_ALL=C
[[ $# == 4 && $2 =~ ^[0-3]$ ]]
w=$(realpath "$1");r=$2;owner=$(realpath "$3")
mkdir "$4";cd "$4"
echo xc2c4b8c6d1b3b7b5b3b5c6b4b5d7e8d7a2a4b4d5c4d5d7c6d5c6d8d2e1d2c8b7c6b7 >key
expand(){
    "$w/check" --positions |"$w/expand"|cut -f1|sort -u
}
probe(){
    "$w/check" --positions <"$1" |awk '$3!="b"{exit 1}{print $0"\t1"}' >"$1.jobs"
    SCOUT_POLICY=counter128 SCOUT_PARENTS=0 "$w/scout" "$owner" "$w/check" "$w/bits" "$1.run" "$2" <"$1.jobs" >"$1.log"
    if [[ -s $1.run/proofs.tsv ]];then
        "$w/check" <"$1.run/proofs.tsv" >"$1.sign"
        "$w/bits" <"$1.run/proofs.tsv" |cmp - "$1.sign"
    else :>"$1.sign";fi
}
expand <key >choices
expand <choices >all
awk -v r="$r" 'length($1)==78 && substr($1,70,4)!="a8d8" && substr($1,70,4)!="a8e8" && (n++%4)==r' all >roots
probe roots 96000,740000,5400000
awk 'FILENAME==ARGV[1]{s[$1]=1;next}!s[$1]' roots.sign roots >unknown
expand <unknown >tenth
expand <tenth >replies
wc -l roots roots.sign unknown tenth replies
if [[ -s replies ]];then
    probe replies 96000,530000,2900000
    cat roots.run/proofs.tsv replies.run/proofs.tsv >all.trees
    JOIN_COUNTER=1 JOIN_SELECT=1 "$w/join" --forest "$(cat key)" replies all.trees strategies <roots >manifest
    if awk '$2{x++}END{exit !x}' manifest;then
        "$w/verify-dag" strategies <manifest >wins
        "$w/verify-dag-bits" strategies <manifest |cmp - wins
        awk 'NF!=6||$2!=1{exit 1}' wins
        awk '$2{print $1}' manifest |cmp - <(cut -f1 wins)
    fi
    cut -c70- manifest
fi
touch COMPLETE

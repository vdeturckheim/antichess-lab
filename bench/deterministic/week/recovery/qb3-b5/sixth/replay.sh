#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C JOIN_SELECT=1 JOIN_COUNTER=1
unset JOIN_MATERIAL JOIN_REOPEN JOIN_SKIP JOIN_LOG_SKIP WDL WDL_PIECES
[[ $# == 2 ]]
w=$(realpath "$1")
d=$(cd "$(dirname "$0")" && pwd)
mkdir "$2";cd "$2"
b=xc2c4b8c6d1b3b7b5b3b5
a=xc2c4b8c6d1a4b7b5a4b5
base=${b}c6b4b5d7e8d7b1c3b4a2
tails=(c3a2e7e6a2b4 c3a2e7e6c4c5 a1a2a8b8a2a7b8b2a7c7d7c7c1b2d8d2e1d2 a1a2c8a6a2a6a8b8a6a7b8b2a7c7d8c7c1b2)
expand(){
    "$w/check" --positions |"$w/expand"|cut -f1|sort -u
}
for r in 0 1 2 3;do
    for p in "$b" "$a";do
        mkdir "$r.$p";cd "$r.$p"
        s=$d/$r
        sed "s/^$b/$p/" "$s/requests" >requests
        k=$(head -1 requests)
        [[ $k == ${base/#$b/$p}${tails[r]} ]]
        awk -v k="$k" 'index($1,k)!=1 || seen[$1]++{exit 1}' requests
        expand <requests |expand >graph
        zstd -qdc "$s/proofs.zst" |sed "s/^$b/$p/" >proofs
        "$w/check" <proofs >signs
        "$w/bits" <proofs|cmp - signs
        awk 'NR==FNR{a[$1]=1;next}!a[$1]||seen[$1]++{exit 1}' graph signs
        "$w/join" --forest "$k" graph proofs arms <requests >manifest
        sed "s/^$b/$p/" "$s/manifest" |cmp - manifest
        awk '$2{print $1}' manifest >expected
        if test -s expected;then
            "$w/verify-dag" arms <manifest >wins
            "$w/verify-dag-bits" arms <manifest|cmp - wins
            cut -f1 wins |cmp - expected
            awk '$2!=1||NF!=6{exit 1}' wins
        fi
        "$w/join" "$k" graph proofs plan >gaps
        awk 'FNR==1{if($2||$3!=n)exit 1}' n="$(wc -l <gaps)" manifest
        wc -l requests signs expected gaps
        cd ..
    done
done
touch COMPLETE

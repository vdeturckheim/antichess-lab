#!/usr/bin/env bash
# Recreate a finite search frontier and replay every positive result.
set -euo pipefail
export LC_ALL=C JOIN_COUNTER=1 JOIN_SELECT=1
unset JOIN_MATERIAL JOIN_REOPEN JOIN_SKIP JOIN_LOG_SKIP WDL WDL_PIECES
[[ $# == 2 ]]
w=$(realpath "$1")
d=$(cd "$(dirname "$0")" && pwd)
mkdir "$2";cd "$2"
echo xc2c4b8c6d1b3b7b5b3b5c6b4b5d7e8d7a2a4b4d5c4d5d7c6d5c6d8d2e1d2c8b7c6b7 >key
test "$(cat key)e7e5b7a8b" = "$(cat "$d/../king/d5.key")"
expand(){
    "$w/check" --positions |"$w/expand"|cut -f1|sort -u
}
expand <key |expand >all
awk 'length($1)==78 && substr($1,70,4)!="a8d8" && substr($1,70,4)!="a8e8"' all >targets
awk '{
    m=substr($1,70,4);t=substr($1,78)
    if(t!~/^[qrbnk]$/ || used[m,t]++)exit 1
    n[m]++
} END{if(NR!=75)exit 1;for(m in n)if(n[m]!=5)exit 1}' targets
check(){
    zstd -qdc "$s/$1.zst" >"$1"
    "$w/check" <"$1" >"$1.sign"
    "$w/bits" <"$1"|cmp - "$1.sign"
    if [[ $# == 2 ]];then
        awk 'NR==FNR{x[$1]=1;next}!x[$1]||seen[$1]++{exit 1}' "$2" "$1.sign"
    fi
}
for r in 0 1 2 3;do
    s=$d/$r
    mkdir "$r";cd "$r"
    awk -v r="$r" '(NR-1)%4==r' ../targets >roots
    check roots.run roots
    awk 'FILENAME==ARGV[1]{s[$1]=1;next}!s[$1]' roots.run.sign roots >unknown
    expand <unknown |expand >replies
    check replies.run replies
    awk 'FILENAME==ARGV[1]{s[$1]=$2;next}
        {m=substr($1,70,13);n[m]++;b[m]+=s[$1]==1;w[m]+=s[$1]==-1}
        END{for(m in n)print m,n[m],b[m],w[m],n[m]-b[m]-w[m]}' replies.run.sign replies |sort >scores
    awk 'FILENAME==ARGV[1] {if($2<=5&&!$4&&$5<=2)pick[$1]=1;next}
        FILENAME==ARGV[2]{s[$1];next}
        substr($1,70,13) in pick && !($1 in s)' scores replies.run.sign replies >gaps
    expand <gaps |expand >twelve
    check gpu twelve
    check cpu
    cut -d, -f1 "$s/measure.csv"|cmp - unknown
    cat replies twelve >graph
    zstd -qdc "$s/paths.zst"|"$w/join" --safe >>graph
    awk '!s[$1]++' cpu roots.run replies.run gpu >merged
    "$w/join" --forest "$(cat ../key)" graph merged arms <roots >manifest
    cmp manifest "$s/manifest"
    "$w/verify-dag" arms <manifest >wins
    "$w/verify-dag-bits" arms <manifest |cmp - wins
    awk '$2!=1||NF!=6{exit 1}' wins
    awk '$2{print $1}' manifest |cmp - <(cut -f1 wins)
    awk '$2!=1{exit 1}{print $1}' roots.run.sign|sort >initial
    cut -f1 wins|sort |cmp - initial
    wc -l roots replies twelve wins
    cd ..
done
awk '{m=substr($1,70,4);n[m]+=$2;if(!$2)g[m]=g[m]substr($1,78)}
     END{for(m in n) print m,n[m],g[m]}' {0,1,2,3}/manifest |sort >coverage
cat coverage
touch COMPLETE

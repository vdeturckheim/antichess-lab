#!/usr/bin/env bash
# Replay every exact prefix and every sign. Only a complete checked
# graph or a checked tree can close a move in a listed reply set.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo "usage: replay.sh WEEK_BIN WHITE_BIN NEW_DIR" >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1");white=$(realpath "$2")
mkdir "$3";cd "$3"
x=xc2c4b7b5c4b5d7d6a2a4b8c6b5c6g8h6g2g4h6g4d1c2g4f2c2h7h8h7e1f2h7h2h1h2g7g5h2h4g5h4f1h3c8h3g1h3d8b8h3g5b8b2g5f7b2c1f7d6c7d6
u=${x}a1a2c1d2b1d2
n=${x}b1c3c1c3d2c3
cw=${x}c6c7c1d2b1d2
cy=${x}c6c7c1b1a1b1
b=${cy}a8b8c7b8n
expand(){ printf '%s\n' "$@" |"$w/check" --positions |"$w/expand" |cut -f1 |sort; }
expand "$x" |grep -Fx -f <(printf '%s\n' "${x}a1a2" "${x}b1c3" "${x}c6c7") >bases
[[ $(wc -l <bases) == 3 ]]
for k in "$n" "$cw" "$cy" "${u}e8d7c6d7" "${b}a7a6b8a6";do
    expand "${k%????}" |cmp - <(echo "$k")
done
zstd -qdc "$d/trees.zst" >trees
"$w/combine" "$d/parents" trees >joined
cat trees joined >all
"$w/check" <all >trees.tsv
"$w/bits" <all |cmp - trees.tsv
cmp trees.tsv "$d/trees.tsv"
awk 'NF!=3||seen[$1]++{exit 1}END{if(NR!=106)exit 1}' trees.tsv
mkdir dag
both(){
    printf '%s\t1\n' "$1" >manifest
    "$white/verify" dag <manifest >signed
    "$white/verifybits" dag <manifest |cmp - signed
    awk -v k="$1" -v s="$2" 'NF!=6||$1!=k||$2!=s{exit 1}END{if(NR!=1)exit 1}' signed
    cat signed
}
for k in "${u}e8d7c6d7" "${b}e8d7" "${b}e8d8" "${b}a7a5";do
    zstd -qdc "$d/${k#$x}.zst" >dag/1.dag
    if [[ $k == "${u}e8d7c6d7" ]];then
        both "$k" -1 >>dags
        # Lift over the forced White capture. Both replayers start from
        # the earlier prefix, including the quiet ...Kd7 move.
        { echo c6d7;cat dag/1.dag; } >lift
        mv lift dag/1.dag
        both "${u}e8d7" 1 >parent
    else
        both "$k" 1 >>dags
    fi
done
cmp dags "$d/dags"
cat trees.tsv dags parent >results
roots=("${x}a1a2" "${x}b1c3" "${x}c6c7" "${x}a1a2c1d2" "$u" "$n" "${u}e7e5" "${n}d6d5" "${x}c6c7c1c7" "$cw" "$cy" "$b" "${b}a7a6b8a6")
counts=(2/3 2/3 0/3 1/2 2/14 3/14 13/21 12/21 5/16 12/14 12/14 10/11 3/9)
: >open
for i in "${!roots[@]}";do
    k=${roots[i]}
    expand "$k" >legal
    # For these cuts all checked children have the side to move winning.
    awk 'NR==FNR{a[$1]=$2;next} ($1 in a){if(a[$1]!=1)exit 1;print $1}' results legal >known
    count=$(wc -l <known)/$(wc -l <legal)
    [[ $count == "${counts[i]}" ]]
    printf '%s\t%s\n' "$k" "$count"
    comm -23 legal known >>open
done
cmp open "$d/gaps"
# For 17...Kd8 the pawn takes the king and Black must take the
# promoted piece. Replay the same tree under every actual prefix.
for stem in "$cw" "$cy";do
    r=${stem}e8d8
    printf '%s\n' "${r}c7d8"{b,k,n,q,r} >five
    expand "$r" |cmp - five
    while read -r k;do
        expand "$k" |cmp - <(echo "${k}a8d8")
    done <five
    awk -F'\t' -v n="${r}c7d8n" '
        NR==FNR{a[NR]=$1;next}
        $1==n{c++;for(i=1;i<=5;++i)print a[i]"\t"$2}
        END{if(c!=1)exit 1}' five all >promoted
    "$w/check" <promoted >promo.tsv
    "$w/bits" <promoted |cmp - promo.tsv
    awk 'NR==FNR{a[NR]=$1;next} $1!=a[FNR]||$2!=-1{exit 1}END{if(FNR!=5)exit 1}' five promo.tsv
    cat promo.tsv >>promotions.tsv
done
touch VERIFIED

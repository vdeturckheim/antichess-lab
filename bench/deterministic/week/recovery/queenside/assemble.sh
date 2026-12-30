#!/usr/bin/env bash
# Future proof assembly. Accept Black proofs for a subset of the eight
# QBN gaps. Never report a root win unless both verifiers agree.
set -euo pipefail
export LC_ALL=C
if [[ $# != 3 ]];then echo "usage: assemble.sh REPLAY_DIRECTORY NEW_PROOFS.tsv NEW_DIRECTORY" >&2;exit 1;fi
d=$(cd "$(dirname "$0")" && pwd)
r=$(realpath "$1")
b=${QUEENSIDE_BIN:-$r/bin}
input=$(realpath "$2")
mkdir -- "$3"
cd "$3"
cmp "$d/open.keys" "$r/QBN.open"
cat "$input" >candidates
if [[ -s candidates ]];then
    "$b/check" <candidates >verified
    "$b/bits" <candidates |cmp - verified
    awk 'NR==FNR{a[$1]=1;next} !a[$1] || $2!=1{exit 1}' "$d/open.keys" verified
fi
sort "$d/open.keys" >wanted
cut -f1 candidates |sort |comm -23 wanted - >remaining
cat "$r/QBN.tsv" candidates >leaves
"$b/combine" "$r/QBN.parents" leaves >formed
if [[ -s formed ]];then
    "$b/check" <formed >signs
    "$b/bits" <formed |cmp - signs
fi
awk '$1=="xc2c4b8c6d1a4"' formed >qa4.tsv
if [[ -s qa4.tsv ]];then
    "$b/check" <qa4.tsv >qa4.sign
    "$b/bits" <qa4.tsv |cmp - qa4.sign
    awk '$2!=1{exit 1} END{if(NR!=1)exit 1}' qa4.sign
    cat qa4.sign
else
    test -s remaining
    echo "2.Qa4 unresolved, $(wc -l <remaining) inputs left in QBN"
fi

#!/usr/bin/env bash
# Swap a king step with a pawn move, resetting the clock at a different ply.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: transpose.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
export LC_ALL=C
here=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$1")
mkdir "$2";cd "$2"
k=$(sed -n '2p' "$here/../../../../rh4/rooks")h8g8h4h2g3h2
quiet=f7f5c1g1h2g1b
target=${k}c3c2$quiet
kids(){ echo "$1"|"$week/check" --positions | "$week/expand"|cut -f1 |cut -c247- |sort; }
for m in a2a3 a2a4;do
    u=$k$m${quiet}c3c2
    v=$target$m
    printf '%s\n' "$u" "$v" |"$week/check" --positions >"$m.positions"
    awk -v m="$m" '
    NR==1{pos=$2 $3 $4; if($5!="-"||$6!=1)exit 1}
    NR==2{if($2 $3 $4!=pos||$6!=0||$5!=(m=="a2a4"?"a3":"-"))exit 1}
    END{if(NR!=2)exit 1}' "$m.positions"
    kids "$u" >"$m.old"
    kids "$v" |cmp - "$m.old"
done
zstd -dc "$here/../last/knight.zst" |awk -v u="${k}a2a3${quiet}c3c2h7g5" -v v="${target}a2a3h7g5" '
    $1==u{print v "\t" $2; n++}
    END{if(n!=1)exit 1}' >alias
for c in check bits;do
    "$week/$c" <alias >"$c.tsv"
done
cmp check.tsv bits.tsv
awk '$2!=-1{exit 1}END{if(NR!=1)exit 1}' check.tsv
zstd -dc "$here/c2.zst" >1.dag
for tag in original transferred;do
    k4=${k}a2a4${quiet}c3c2
    if [[ "$tag" == transferred ]];then k4=${target}a2a4;fi
    printf '%s\t1\n' "$k4" >"$tag.manifest"
    for c in verify-dag verify-dag-bits;do
        "$week/$c" . <"$tag.manifest" >"$tag.$c.tsv"
    done
    cmp "$tag.verify-dag.tsv" "$tag.verify-dag-bits.tsv"
    awk -v k="$k4" '$1!=k||$2!=1||NF!=6{exit 1}END{if(NR!=1)exit 1}' "$tag.verify-dag.tsv"
done
cat check.tsv original.verify-dag.tsv transferred.verify-dag.tsv

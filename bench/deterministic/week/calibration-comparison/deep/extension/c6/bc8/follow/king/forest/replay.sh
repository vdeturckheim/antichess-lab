#!/usr/bin/env bash
# A single White policy and a Black proof for every other first move.
set -euo pipefail
[[ $# == 4 ]] || { echo 'usage: replay.sh WEEK_BIN BLACK_DAG_BIN FOREST_BIN NEW_DIR' >&2;exit 2; }
here=$(cd "$(dirname "$0")"&&pwd)
week=$(realpath "$1")
black=$(realpath "$2")
forest=$(realpath "$3")
mkdir "$4";cd "$4"
bash "$here/keys.sh" "$week" input
mapfile -t roots <input/paths
zstd -dc "$here/white.zst" >white
for v in mail bits;do
    "$forest/$v" "${roots[@]}" <white >"white.$v"
    cmp "$here/white.stats" "white.$v"
done
cat white.bits
zstd -dc "$here/wins.zst" >wins
cut -f1 wins |cmp - input/losses
mkdir proofs
awk -F '\t' '
    FNR==NR {
        if(NF!=2 || $2=="")exit 1
        if(!seen[$2]++)key[$2]=$1
        paths[++n]=$1
        prefix[n]=key[$2]
        next
    }
    {
        if(NF!=2 || $2=="")exit 1
        p=substr($1,1,length($1)-4)
        j=++num[p]
        move[p,j]=substr($1,length($1)-3)
        tree[p,j]=$2
    }
    END {
        for(i=1;i<=n;i++){
            p=prefix[i]
            if(num[p]!=11)exit 1
            for(j=1;j<=11;j++){
                print paths[i] move[p,j] "\t1"
                f="proofs/" ++count ".dag"
                s=tree[p,j]
                gsub(/ /,"\n",s)
                print s >f
                close(f)
            }
        }
        if(count!=715)exit 1
    }
' input/boards wins >manifest
for v in verify verifybits;do
    "$black/$v" proofs <manifest >"$v.sign"
done
cmp verify.sign verifybits.sign
awk 'NF!=6||$2!=1||seen[$1]++{exit 1}
     END{if(NR!=715)exit 1;print NR,"verified Black wins across 65 histories"}' verify.sign

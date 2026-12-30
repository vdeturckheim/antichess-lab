#!/usr/bin/env bash
# Independently check the last rook capture and its incoming history.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
export LC_ALL=C
here=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$1")
mkdir "$2";cd "$2"
ng=$(sed -n '2p' "$here/../../../../rh4/rooks")h8g8h4g4g8g4a2a4g4a4c1h1a4h4h1h4h7g5
root=${ng}h4h2g3h2
kids(){ echo "$1" |"$week/check" --positions |"$week/expand" |cut -f1 |sort; }
[[ $(kids "${ng}h4h2") == "$root" ]]
kids "$root" >all
[[ $(wc -l <all) == 9 ]]
zstd -dc "$here/plan.zst" |awk -v r="$root" '
    index($1,r)!=1{exit 1}
    {a=substr($1,length(r)+1,4);b=substr($1,length(r)+5,4)}
    a=="c3d3"||a=="c3d2"{if(b!="g5e4")exit 1}
    a=="c3d4"{if(b!="e7e5")exit 1}
    a!="c3d2"&&a!="c3d3"&&a!="c3d4"{if(b!="g5e6")exit 1}
    {print r a}' |sort -u |cmp - all
echo "$root" |"$week/check" --positions |awk '$3!="w"{exit 1}END{if(NR!=1)exit 1}'
for k in c3b3 c3b4 c3c2 c3c4;do
    printf '%s\n' "$root${k}g5e6h5h6" "${root}h5h6g5e6$k" |"$week/check" --positions >"$k"
    awk 'NR==1{pos=$2 $3 $4 $5;if($6!=0)exit 1}
         NR==2{if(pos!=$2 $3 $4 $5||$6!=2)exit 1}
         END{if(NR!=2)exit 1}' "$k"
done
printf '%s\t1\n' "$root" >manifest
zstd -dc "$here/strategy.zst" >1.dag
for c in verify-dag verify-dag-bits;do
    "$week/$c" . <manifest >"$c.tsv"
    cmp "$c.tsv" "$here/sign"
done
awk -v k="$root" '$1!=k||$2!=-1||NF!=6{exit 1}END{if(NR!=1)exit 1}' "$here/sign"
echo 'Black wins after 32.Rh2 gxh2, covering all nine White moves.'

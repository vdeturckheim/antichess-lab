#!/usr/bin/env bash
# Check the whole strategy independently, with the actual 1.c4 history.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
export LC_ALL=C
here=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$1")
mkdir "$2";cd "$2"
ng=$(sed -n '2p' "$here/../../../../rh4/rooks")h8g8h4g4g8g4a2a4g4a4c1h1a4h4h1h4h7g5
root=${ng}h4h3g5h3
old=${ng}c3d3c8d7h4h3g5h3
new=${root}c3d3c8d7
kids(){ echo "$1" |"$week/check" --positions |"$week/expand" |cut -f1 |sort; }
[[ $(kids "${ng}h4h3") == "$root" ]]
printf '%s\n' "$old" "$new" |"$week/check" --positions >boards
awk 'NR==1{pos=$2 $3 $4 $5;if($6!=0)exit 1}
     NR==2{if(pos!=$2 $3 $4 $5||$6!=2)exit 1}
     END{if(NR!=2)exit 1}' boards
kids "$root" >all
[[ $(wc -l <all) == 9 ]]
zstd -dc "$here/plan.zst" |awk -v r="$root" '
    index($1,r)!=1{exit 1}
    {a=substr($1,length(r)+1,4);b=substr($1,length(r)+5,4)}
    a=="c3d3"{if(b!="c8d7")exit 1}
    a=="c3d4"{if(b!="e7e5")exit 1}
    a!="c3d3"&&a!="c3d4"{if(b!="g3g2")exit 1}
    {print r a}' |sort -u |cmp - all
echo "$root" |"$week/check" --positions |awk '$3!="w"{exit 1}END{if(NR!=1)exit 1}'
printf '%s\t1\n' "$root" >manifest
zstd -dc "$here/strategy.zst" >1.dag
for c in verify-dag verify-dag-bits;do
    "$week/$c" . <manifest >"$c.tsv"
    cmp "$c.tsv" "$here/sign"
done
awk -v k="$root" '$1!=k||$2!=-1||NF!=6{exit 1}END{if(NR!=1)exit 1}' "$here/sign"
echo 'Black wins after 32.Rh3 Nxh3, covering all nine White moves.'

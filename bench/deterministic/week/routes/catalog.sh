#!/usr/bin/env bash
# Emit plan, winner sought, ancestor, worker rank and full history.
set -euo pipefail
p=$(cd "$(dirname "$0")/.." && pwd)
base=xc2c4b7b5c4b5d7d6
awk -v root="${base}b5b6" '{
    rank=NR<=2?0:1
    print "bishop","white",root,rank,$1
    if(NR<=2){
        k=$1
        if(!sub(/g4f3g1f3a8a2a1a2/,"a8a2a1a2g4f3g1f3",k))exit 1
        print "bishop","white",root,rank,k
    }
}' "$p/bishop/six.tsv"
awk -v root="${base}b5b6a7b6" '{print "queen","white",root,0,$1}' "$p/b6/open.txt"
awk -v root="${base}a2a4" 'BEGIN{split("2 2 3 3 2 3 3 3",a)}
    {print "bh3","black",root,a[NR],$1}' "$p/a4/open.txt"
for move in f2f4 a2a3 b2b3 b2b4 b1a3 a2a4;do
    root=$base$move
    end=q
    case $move in
        f2f4) rank=3;end=qd7c8a8c8;;
        a2a3) rank=3;;
        b2b3) rank=1;;
        b2b4) rank=2;;
        b1a3) rank=0;;
        a2a4) rank=0;end=k;;
    esac
    echo "nc6-$move black $root $rank ${root}b8c6b5c6c8b7c6b7d8d7b7a8$end"
done
echo "g5-f2f4 black ${base}f2f4 2 ${base}f2f4b8c6b5c6c8b7c6b7g7g5f4g5"
cat "$p/routes/nc3.paths"

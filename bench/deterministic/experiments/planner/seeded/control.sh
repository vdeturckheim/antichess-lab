#!/usr/bin/env bash
# Deliberate near-root positive control. Strip the first move from a known
# winning strategy. Reconstruct the parent from one child in either color.
# This measures plumbing, not the rate of proof discovery on unseen positions.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
b=$(realpath "$1")
exe=$(realpath "$2")
mkdir -- "$3"
cd "$3"
gzip -dc "$p"/../tactics/{line,extension,closed}.tsv.gz >sources
"$b/check" <sources >signed
cut -f1 signed |"$b/check" --positions >positions
gawk -F'\t' '
    FILENAME==ARGV[1]{if($2==1&&$3>=100)keep[$1];next}
    FILENAME==ARGV[2]{split($2,f," ");side[$1]=f[2];next}
    ($1 in keep) && count[side[$1]]<32{
        if (!match($2,/^\{"outcome":"win","children":\[\{"move":"([a-h][1-8][a-h][1-8][nbrqk]?)","proof":/,m))exit 1
        print $1 m[1]"\t"substr($2,RLENGTH+1,length($2)-RLENGTH-3)
        print $1 >"keys"
        count[side[$1]]++
    }
' signed positions sources >children
BITS=17 bash "$p/import.sh" "$b" "$exe" children seeds
"$b/check" --positions <keys >targets
"$b/graft" children targets >direct
awk 'NR==FNR&&FILENAME==ARGV[1]{a[$1];next}!($1 in a)' direct keys >held
SLOTS=256 BISHOP_FILTER=0 bash "$p/run.sh" "$b" "$exe" seeds held trial
awk -F'[\t,]' 'FILENAME==ARGV[1]{split($2,f," ");side[$1]=f[2];next}
   FNR==1{next} $5!="unknown"&&$5!=1{exit 1}
   $5==1&&$2=="plain"{plain[$1];next}
   $5==1&&$2=="pool"&&$9>0&&$8>0{pooled[$1]}
   END{for(k in pooled)if(!(k in plain))g[side[k]]++;
       print "additional parent wins",g["w"]+0,"white",g["b"]+0,"black";
       if(!g["w"]||!g["b"])exit 1}' positions trial/result.csv
# Reject a valid pool of the wrong color before searching anything.
if TARGET_COLOR=white POOL="$PWD/seeds/black.bin" "$exe/solve" 256 18 6 0 invalid.json \
    <<<"$(head -1 targets|cut -f2)" >invalid.log 2>&1;then exit 1;fi
grep -qx 'pool size mismatch' invalid.log
echo PASS

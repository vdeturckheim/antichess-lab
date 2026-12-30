#!/usr/bin/env bash
# Full histories have no promotions before the signed roots in this sample.
set -euo pipefail
root=xc2c4b7b5c4b5d7d6a2a4b8c6b5c6g8h6g2g4h6g4d1c2g4f2c2h7h8h7e1f2h7h2h1h2c8d7
awk -v k="$root" 'index($1,k)!=1 || length($1)%8!=1 || NF!=2 || ($2!=1 && $2!=-1){exit 1}
{for(i=length(k);i<length($1);i+=4)print substr($1,1,i)}' bykey|sort -ur >prefixes
"$1/check" --positions <prefixes |"$1/expand"|cut -f1|sort -u >moves
awk '
BEGIN{OFS="\t"}
FILENAME=="bykey"{direct[$1]=$2;win[$1]=$2;next}
FILENAME=="moves"{k=substr($1,1,length($1)-4);children[k,++n[k]]=$1;next}
{
 k=$1
 # Resolve an already expanded parent only via all replies by the opponent
 # or one winning choice for the mover. Missing evidence stays unknown.
 side=length(k)%8==1?1:-1
 w=b=0;miss=""
 if(!n[k])exit 1
 for(i=1;i<=n[k];i++){
   child=children[k,i]
   if(win[child]==1)w++
   else if(win[child]==-1)b++
   else miss=miss " "substr(child,length(k)+1)
 }
 proof=(side==1&&w || w==n[k])?1:((side==-1&&b || b==n[k])?-1:0)
 if(proof&&direct[k]&&proof!=direct[k])exit 1
 if(proof)win[k]=proof
 print k,side,n[k],w,b,miss?substr(miss,2):"-",win[k]+0
}' bykey moves prefixes >audit

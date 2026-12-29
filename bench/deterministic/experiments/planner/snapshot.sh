#!/usr/bin/env bash
# Summarize one immutable historical checkpoint. See README for the schema.
set -euo pipefail
export LC_ALL=C
id=$1
cd "$2"
awk -v id="$id" -v wave="$(cat count)" 'BEGIN{FS="\t";OFS=","}
ARGIND==1{roots++}
ARGIND==2{seen[$1]=1}
ARGIND==3{fen[$1]=$2}
ARGIND==4{book++}
ARGIND==5{have[$1]=$2;grafted++}
ARGIND==6&&!seen[$1]{before++;if(have[$1]==1)pos++;else if(have[$1]==-1)neg++}
ARGIND==7&&!seen[$1]{after++;a[fen[$1]]=1}
END{print id,wave,roots,book,grafted,before,pos,neg,after,length(a)}' roots tried.txt positions.tsv book graft-signs plan.tsv augmented
t=$(awk '$1=="begin"&&$3>1798575893 {print $2;exit}' ../waves/log)
for i in "$t" "$((t+1))";do
  base=../waves/round.$i;[[ -f $base/COMPLETE ]]||continue
  awk -v id="$id" -v i=$i 'BEGIN{FS="\t";OFS=","}ARGIND==1{inc[$1];next}ARGIND==2{exact[$1];next}ARGIND==3{a[$1];next}ARGIND==4{results[$1]=$2;next} FNR==1{next}{split($0,m,",");k=m[1];t=(k in exact?"covered":(k in a?"keep":"blocked"));n[t,k]=1;s[t]+=m[13];ex[t]+=m[9];key[t]=1;if(!(k in inc))fail++}
  END{for(i1 in n){split(i1,q,SUBSEP);jobs[q[1]]++;wins[q[1]]+=results[q[2]]!= "unknown"}for(t in key)print id,i,t,jobs[t],wins[t],ex[t],s[t],fail+0}' plan.tsv graft-signs augmented "$base/search/status.tsv" "$base/search/attempts.csv" >&2; done

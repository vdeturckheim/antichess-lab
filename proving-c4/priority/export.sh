#!/usr/bin/env bash
# Long searches use a separate solver and array replay. Exclude probes
# with a zero bound on either side. They are outside the ranking problem.
set -euo pipefail
d=build/c4root
echo group,id,expanded,used,generated,hits,pn,dn,cut,visits,success
for color in W B;do
  awk -F'\t' -v d="$d" -v c="$color" -v a="$1" -v b="$2" '
    {
      p=d"/"a c"/"NR".csv"
      if ((getline row < p)!=1)exit 2
      close(p)
      split(row,x,",")
      if (x[9]==0 || x[10]==0) next
      y=-1
      if (b!="-") {
        f=d"/"b c"/"NR".csv"
        if((getline z<f)!=1)exit 3
        close(f)
        f=d"/"b c"/"NR".checked"
        y=((getline z<f)==1)
        close(f)
      }
      # At six plies White is to play. After seven it is Black.
      if ((length($1)==24 && c=="B") || (length($1)==28 && c=="W")) {tmp=x[9];x[9]=x[10];x[10]=tmp}
      print substr($1,17,4),c NR,x[3],x[4],x[5],x[6],x[9],x[10],x[11],x[12],y
    }' OFS=, "$d/$1$color.tsv"
done

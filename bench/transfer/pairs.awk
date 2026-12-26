BEGIN { FS=","; OFS="," }
NR==1 {next}
{
  x=$3; k=$4; o=substr(x,1,4)
  if (NR==2) {seed=$1; cap=$2}
  if (seed!=$1 || cap!=$2 || (k!=1&&k!=3) || seen[x,k]++ ||
      ($6!="win" && $6!="unknown") || ($6=="win" && $10<1) || NF!=10) bad=1
  outcomes[x,k]=($6=="win"); ms[x,k]=$7; order[x,k]=$5
  paths[x]=o
}
END {
  if (NR!=281 || bad) exit 1
  for(x in paths) {
    if (!seen[x,1] || !seen[x,3] || order[x,1]+order[x,3]!=3) exit 1
    o=paths[x]
    n[o]++
    for(i=0;i<=1;i++) {
      a=(i?o:"all")
      w=outcomes[x,1]; v=outcomes[x,3]
      both[a]+=w&&v; only1[a]+=w&&!v; only3[a]+=!w&&v; neither[a]+=!w&&!v
      if(w&&v) { t1[a]+=ms[x,1]; t3[a]+=ms[x,3] }
    }
  }
  print "opening","both","only1","only3","neither","common_ms1","common_ms3"
  split("c2c4 b1c3 g1f3 f2f4 h2h4 b2b4 h2h3 all",names," ")
  for(i=1;i<=8;i++){
    a=names[i];if(i!=8 && n[a]!=20) exit 1
    print a,both[a],only1[a],only3[a],neither[a],t1[a]+0,t3[a]+0
  }
}

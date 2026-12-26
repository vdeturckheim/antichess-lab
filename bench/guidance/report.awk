BEGIN { FS=OFS=","; split("plain root reset",m," ") }
NR==1 {next}
{
  if (NF!=10 || seen[$1,$2]++ || ($4!="unknown" && $4!="verified") ||
      ($4=="verified" && $8<1) || $3<1 || $6>$3) exitBad=1
  ids[$1]=1
  t[$1,$2]=$5
  win[$1,$2]=($4=="verified")
  evals[$2]+=$10
  if(NR==2)cap=$3
  if($3!=cap)exitBad=1
}
END{
  if(exitBad || NR!=3*length(ids)+1 || length(ids)==0 || evals["plain"]!=0) exit 1
  print "mode","tested","verified","gained","lost","total_us","common_us","evaluations"
  for(i=1;i<=3;i++){
    k=m[i];n=g=l=us=common=0
    for(j in ids){
      if(!seen[j,k]) exit 1
      n+=win[j,k]
      g+=win[j,k]&&!win[j,"plain"]
      l+=!win[j,k]&&win[j,"plain"]
      us+=t[j,k]
      if(win[j,"plain"] && win[j,"root"] && win[j,"reset"]) common+=t[j,k]
    }
    print k,length(ids),n,g,l,us,common,evals[k]
  }
}

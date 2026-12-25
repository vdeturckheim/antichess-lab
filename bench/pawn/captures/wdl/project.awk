# Aggregate ternary outcome pairs into win-set pairs, including zero rows.
# The two orientations together give both orders for an unequal pair.
function bits(s, i,k) {
  for(i=1;i<=5;i++) if(substr(s,i,1)=="W") k+=2^(i-1)
  return k+0
}
function name(k, i,s) {
  for(i=1;i<=5;i++)if(int(k/2^(i-1))%2)s=s substr("NBRQK",i,1)
  return k?s:"-"
}
BEGIN{FS=OFS=",";print "mask_a,mask_b,counts_2,counts_3,counts_4,counts_5,counts_6,decisive_2,decisive_3,decisive_4,decisive_5,decisive_6"}
FNR>1{
  l=bits($5);r=bits($6)
  if(l>r){k=l;l=r;r=k}
  count[l,r,$1]+=$4
  if(!index($5$6,"D"))exact[l,r,$1]+=$4
}
END{
  for(i=0;i<32;i++)for(j=i;j<32;j++){
    printf "%s,%s",name(i),name(j)
    for(k=2;k<=6;k++)printf ",%.0f",count[i,j,k]
    for(k=2;k<=6;k++)printf ",%.0f",exact[i,j,k]
    print ""
  }
}

# A promoted bishop stays on its color complex. Each bishop beyond
# one on its complex requires a missing black pawn. At most one rook
# is present in these exceptional diagrams.
BEGIN {FS=OFS=",";print "square,pieces,all,within_inventory,example"}
{
  n=p=b=w=0
  for(i=0;i<64;i++){
    c=substr($2,i+1,1)
    n+=(c!=".")
    p+=(c=="P")
    if(c=="B"){if((i+int(i/8))%2)b++;else w++}
  }
  if(!p || $2~/[NQK]/ || $2~/R.*R/ || n>15)exit 1
  all[$1,n]++
  if(p+(b?b-1:0)+(w?w-1:0)<=8){
    ok[$1,n]++
    if(!example[$1,n])example[$1,n]=$2
    if(n>10)exit 1
  }
}
END{for(i=27;i<=36;i++)for(n=1;n<=15;n++)if(all[i,n])
print i,n,all[i,n],ok[i,n]+0,example[i,n]}

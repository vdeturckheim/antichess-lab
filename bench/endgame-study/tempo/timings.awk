# Six rotations per method. Input is the raw output from measure.cu.
BEGIN {FS=","; print "material,method,min_s,median_s,max_s,median_GB_per_s"}
NR==1{next}
{
  if (!($1 in sizes)) materials[++m]=$1
  sizes[$1]=$2
  if (!($5 in methods)) {methods[$5]=1;order[++k]=$5}
  key=$1 SUBSEP $5
  if (++seen[key,$4]>1 || ++rounds[key,$3]>1 || $6<=0) failed=1
  j=++n[key]
  while(j>1 && seconds[key,j-1]>$6){seconds[key,j]=seconds[key,j-1];j--}
  seconds[key,j]=$6
}
END{
  if (failed || m!=4 || k!=6) exit 1
  for(i=1;i<=m;i++)for(t=1;t<=k;t++){
    key=materials[i] SUBSEP order[t]
    if(n[key]!=6)exit 1
    mid=(seconds[key,3]+seconds[key,4])/2
    printf "%s,%s,%.9f,%.9f,%.9f,%.4f\n",materials[i],order[t],seconds[key,1],mid,seconds[key,6],sizes[materials[i]]*1e-9/mid
  }
}

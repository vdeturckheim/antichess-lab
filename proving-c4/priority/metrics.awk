BEGIN{FS=","}
NR==1{next}
$4<0{next}
{n++; s[n]=$3; y[n]=$4; p[n]=-$5; h+=$4}
END{
  for(i=1;i<=n;i++) if(y[i])
    for(j=1;j<=n;j++) if(!y[j]){
      u+=(s[i]>s[j])+.5*(s[i]==s[j])
      v+=(p[i]>p[j])+.5*(p[i]==p[j])
      pairs++
    }
  if(!pairs)exit 1
  printf "%d trials, %d verified, AUC learned %.4f, smaller target proof number %.4f\n",n,h,u/pairs,v/pairs
}

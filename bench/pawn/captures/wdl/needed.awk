# Print decisive winning-set pairs that require at least six White men.
BEGIN{FS=OFS=",";for(i=0;i<32;i++){
 name[i]="";for(k=0;k<5;k++)if(int(i/2^k)%2)name[i]=name[i] substr("NBRQK",k+1,1)
 if(!i)name[i]="-"
}}
function mask(s, b,i){b=0;for(i=1;i<=5;i++)if(substr(s,i,1)=="W")b+=2^(i-1);return b}
NR>1 && !index($5 $6,"D"){a=mask($5);b=mask($6);seen[a,b]=seen[b,a]=1}
END{for(i=0;i<32;i++)for(j=i;j<32;j++)if(!seen[i,j])print name[i],name[j]}

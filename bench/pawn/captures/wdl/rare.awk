# Select draw-free six-White examples still needed after the targeted search.
BEGIN{FS=OFS=",";for(i=0;i<32;i++){
 name[i]="";for(k=0;k<5;k++)if(int(i/2^k)%2)name[i]=name[i] substr("NBRQK",k+1,1)
 if(!i)name[i]="-"
}}
NR==FNR{want[$1,$2]=1;next}
$1==6 && !index($5 $6,"D"){
  a=mask($5);b=mask($6);x=name[a<b?a:b];y=name[a<b?b:a]
  if((x,y) in want) print x,y,name[a],name[b],$7
}
function mask(s, b,i){b=0;for(i=1;i<=5;i++)if(substr(s,i,1)=="W")b+=2^(i-1);return b}

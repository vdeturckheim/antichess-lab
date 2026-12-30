BEGIN{FS="\t";OFS=",";print "slice,ceiling,requests,repeat_path,prior_position,repeat_any,expansions,repeat_expansions,signed,repeat_signed,deferred,deferred_x,deferred_signed,cheaper,cheaper_x,cheaper_signed,internal,shallow"}
function report(){if(!w)return
print w,cap,n,hist+0,pos+0,vis+0,x,z,sol+0,rep+0,m+0,cost+0,hit+0,eff+0,efx+0,efn+0,completed,small
for(k in pending){if(offered[k]<cap)offered[k]=cap;if(spent[k]<pending[k])spent[k]=pending[k]}
delete pending
n=hist=pos=vis=x=z=sol=rep=m=cost=hit=eff=efx=efn=0}
FNR==1{report();split(FILENAME,c,"/");w=c[1];s=w"/settings";getline limits<s;close(s);split(limits,q," ");cap=q[4];sub(/^.*,/, "",cap);cap+=0;
r=w"/rounds.tsv";completed=small=0;while((getline line<r)>0){split(line,a,"\t");completed+=a[7];small+=a[8]}close(r)}
{n++;x+=$8;sol+=($6!=0)
 if($1 in h)hist++;if($2 in b){vis++;z+=$8;rep+=($6!=0)}if(first[$2]&&first[$2]!=w)pos++;if(!first[$2])first[$2]=w;
 if($2 in offered && offered[$2]>=cap){m++;cost+=$8;hit+=($6!=0)}
 if($2 in spent && spent[$2]>=cap){eff++;efx+=$8;efn+=($6!=0)}
 if(!$6&&(!($2 in pending)||$7>pending[$2]))pending[$2]=$7
 h[$1]=w;b[$2]=w}
END{report()}

BEGIN{OFS="\t"}
function fail(reason){bad=1;print reason,$0 >"/dev/stderr";exit 1}
FILENAME==ARGV[1] {moves[$2]=$1;next}
FILENAME==ARGV[2] {if(NF!=3||$1 in sign||($2!=1&&$2!=-1)||$3<=0)fail("bad sign");sign[$1]=$2;next}
FILENAME==ARGV[3] || FILENAME==ARGV[4] {
 n=(FILENAME==ARGV[3]?1600000:12800000)
 if(NF!=1||!($1 in moves)||want[$1,n]++)fail("bad key")
 next
}
{
 k=$1;n=$2;p=$3;s=$5
 if(NF!=16||!want[k,n]||$6!=moves[k]||!(p==0||p==16)||$4!=p/4||!(s==0||s==1)||seen[k,n,p,s]++)fail("bad metric")
 if($10){
   if(n!=1600000||$10!=1||$9||(($7==0)+($8==0)!=1)||sign[k]!=($7==0?1:-1))fail("missing replay")
   accepted[k]++
 }
 if($9||$13||$7<=0||$8<=0||$7>=1000000000||$8>=1000000000)skip[k,n]=1
 else score[k,n,p]+=log($7/$8)/log(2)/2
}
END{
 if(bad)exit 1
 for(k in sign)if(!accepted[k])fail("unused sign")
 for(t in want){
    split(t,a,SUBSEP);k=a[1];n=a[2]
    for(p=0;p<=16;p+=16)for(s=0;s<2;s++)if(!seen[k,n,p,s])fail("missing metric")
    if(k in sign)flag=(sign[k]==1?"B":"W")
    else flag=skip[k,n]?"-":""
    flat=score[k,n,0];weighted=score[k,n,16]
    print n,k,moves[k],substr(k,10),(flag?flag:sprintf("%.5f",flat)),(flag?flag:sprintf("%.5f",weighted)),(flag?flag:sprintf("%.5f",(flat+weighted)/2))
 }
}

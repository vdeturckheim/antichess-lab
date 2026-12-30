BEGIN {OFS="\t"}
function fail(s) {bad=1;print "Error",s>"/dev/stderr";exit 1}
FILENAME==ARGV[1] {
    if(FNR==1) next
    label[$1]=$2
    baseline[$1,0]=$7
    baseline[$1,16]=$10
    next
}
FILENAME==ARGV[2] || FILENAME==ARGV[3] {
    if(NF!=1||($1 in cap)) fail("root list")
    order[++n]=$1
    cap[$1]=(FILENAME==ARGV[2]?38400000:32000000)
    next
}
FILENAME==ARGV[4] {
    if($2!=1&&$2!=-1)fail("sign")
    verified[$1]=$2; next
}
{
    k=$1; p=$3; s=$5
    if(NF!=16||!($1 in cap)||$2!=cap[k]||!(p==0||p==16)||$4!=p/4||!(s==0||s==1))fail("trial shape")
    if(seen[k,p,s]++)fail("duplicate trial")
    if((k in moves) && moves[k]!=$6)fail("move count")
    moves[k]=$6
    if($10){
        if($10!=1 || $9 || (($7==0)+($8==0)!=1) || verified[k]!=($7==0?1:-1))fail("unverified sign")
        win[k,p]=($7==0?"W":"B")
    }
    if($9||$13||$7<=0||$8<=0||$7>=1000000000||$8>=1000000000)invalid[k,p]=1
    else value[k,p]+=log($8/$7)/log(2)/2
    lead[k,p,s]=$15
}
END{
    if(bad)exit 1
    print "history","reference","slots","legal","flat_prior","flat","weighted_prior","weighted","flat_W","flat_B","weighted_W","weighted_B"
    for (i=1;i<=n;i++){
        k=order[i]
        printf "%s\t%s\t%d\t%d",k,((k in label)?label[k]:"-"),cap[k],moves[k]
        for(p=0;p<=16;p+=16){
            if(!seen[k,p,0]||!seen[k,p,1])fail("missing pair")
            score=win[k,p]?win[k,p]:(invalid[k,p]?"NA":sprintf("%.3f",value[k,p]))
            printf "\t%s\t%s",((k in label)?baseline[k,p]:"-"),score
        }
        for(p=0;p<=16;p+=16)for(s=0;s<2;s++)printf "\t%s",lead[k,p,s]
        print ""
    }
}

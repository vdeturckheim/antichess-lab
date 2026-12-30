# Fields in raw.tsv are described in README. Require both targeted searches
# in each cell. A sign in checked.tsv comes from two independent replays.
BEGIN {OFS="\t"}
function fail(s){print "error",s >"/dev/stderr"; bad=1;exit 1}
FILENAME==ARGV[1] {
    if($1 in kind)fail("duplicate root")
    order[++n]=$1; kind[$1]=$3; label[$1]=$2;next
}
FILENAME==ARGV[2] {
    if($2!=$2+0 || ($2!=1 && $2!=-1))fail("sign")
    verified[$1]=$2;next
}
{
    if(NF!=16 || !($1 in label) || ($5!=0 && $5!=1))fail("unexpected row")
    j=$1 SUBSEP $2 SUBSEP $3; t=j SUBSEP $5
    if(seen[t]++)fail("duplicate trial")
    if($4!=($3==16?4:0))fail("scale")
    if($1 in replies && replies[$1]!=$6)fail("move count")
    replies[$1]=$6
    if($10==1){
        z=($7==0?1:-1)
        if(verified[$1]!=z || ($9!=0) || (($7==0)+($8==0)!=1))fail("unreplayed result")
        if(label[$1]!="?" && label[$1]!=(z==1?"W":"B"))fail("contradiction")
        exact[j]=(z==1?"W":"B")
    }
    if($9 || $13 || $7<=0 || $8<=0 || $7>=1000000000 || $8>=1000000000)invalid[j]=1
    else ratio[j]+=log($8/$7)/log(2)/2
    chosen[t]=$15
    ++rows
}
END {
    if(bad)exit 1
    if(rows!=n*12)fail("trace length")
    print "history","label","set","legal","flat_160k","flat_1280k","flat_6400k","weighted_160k","weighted_1280k","weighted_6400k"
    split("160000 1280000 6400000",cap," ")
    for(i=1;i<=n;i++) {
        k=order[i]; printf "%s\t%s\t%s\t%d",k,label[k],kind[k],replies[k]
        for(p=0;p<=16;p+=16)for(b=1;b<=3;b++){
            j=k SUBSEP cap[b] SUBSEP p
            if(!seen[j,0] || !seen[j,1])fail("missing pair")
            printf "\t%s",(j in exact?exact[j]:(invalid[j]?"NA":sprintf("%.3f",ratio[j])))
        }
        print ""
    }
}

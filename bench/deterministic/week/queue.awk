# Inputs are completed repair attempts and the legal move groups from settle.
# A rank is an ownership boundary. A tiny gap count after a split earns
# another attempt. Old attempts decay so prices cannot permanently veto a line.
BEGIN {FS="\t"}
FILENAME==ARGV[4]{special[$1 "." $2]=1;next}
FILENAME==ARGV[2]{pn[$1]=$6;dn[$1]=$7;next}
FILENAME==ARGV[1] {
    id=$1 "." $2
    count[id]++
    last[id]=$10
    cost[id]=$6
    next
}
{
    key[$3]=$1
    # Also try the missing Black-to-play child. At a single remaining
    # reply either outcome closes the parent. Others can disprove a plan.
    if($1<=4 || spread)key[$4]=$1
    # Wide groups ordinarily offer only their parent. Keep one slot
    # available for an individual Black repair that has never been tried.
    # The quota disappears once every pending child has had a turn.
    if(!spread && ENVIRON["WORKERS"]+0>=4 && $1>4 && !count[$4 ".black"] &&
       (probe=="" || $1+0<width || ($1+0==width && $4<probe))){
        probe=$4
        width=$1+0
    }
}
function offer(k,c,   id,n,age,score,gate) {
    id=k "." c
    n=count[id]+0
    age=wave-last[id]
    gate=key[k]
    score=log(1+gate)*.86
    if(c=="white" && length(k)==25)score-=.47
    if(c=="black" && gate==1)score-=.65
    if(length(k)==29 && gate>1)score+=.4
    parent=substr(k,1,25)
    if(pn[parent]>0 && dn[parent]>0){
        bias=log((1+pn[parent])/(1+dn[parent]))
        if(bias>4)bias=4
        if(bias< -4)bias=-4
        score+=(c=="white"?1:-1)*.24*bias
    }
    if(n)score+=log(1+cost[id])*.52 + log(1+n)*.48 - .04*age
    if(!n)score+=.72
    # Explore untreated choices including wide replies at regular intervals.
    if(wave%5==0)score=2*log(1+n)+.15*score
    if(wave%7==0 && c=="black" && length(k)==25)score-=2.25
    if(n && age<2 && wave>1)score+=1.1
    # Increase Black coverage after a stall, periodically concentrate on
    # narrow cuts, then change the earlier plan instead of growing it.
    if(ENVIRON["PHASE"]=="black" && c=="black" && length(k)==25)score-=3.2
    if(ENVIRON["PHASE"]=="deep" && n && cost[id]<=4)score-=2.8
    if(ENVIRON["PHASE"]=="switch" && c=="white")score-=1.2
    # If no third move closed on day one, spend one wave in three on
    # explicit Black answers to the White continuations in wider groups.
    if(spread && length(k)==29 && gate>4 && c=="black")score-=12
    if(special[id] && (wave%4==1 || wave%11==0))score-=100
    print score,k,c,n,gate
}
END{
    if(probe!="")print -50,probe,"black",0,width
    for(k in key){offer(k,"black");offer(k,"white")}
}

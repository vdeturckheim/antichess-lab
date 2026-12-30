# For each candidate move, retain the full legal reply denominator.
# The goal is a win for the mover at the grandparent, so each reply
# needs +1. One -1 refutes the move. Missing evidence remains open.
BEGIN{FS=OFS="\t"}
FILENAME==ARGV[1]{
    if(NF!=3||($2!=1&&$2!=-1)||($1 in signed))exit 1
    signed[$1]=$2;size[$1]=$3
    next
}
FILENAME==ARGV[2]{
    if(NF<5 || $2<0 || $3<0)exit 1
    pn[$1]=$2;dn[$1]=$3
    next
}
{
    if(NF!=4 || index($2,$1)!=1)exit 1
    p=$2;k=$3
    roots[p]=$1;n[p]++
    if($4!="probe"){invalid[p]++;next}
    if(signed[k]==1){won[p]++;nodes[p]+=size[k];next}
    if(signed[k]==-1){fails[p]++;next}
    gaps[p]++;need[p]=need[p] " " k
    # Heuristic only. Missing, zero and malformed estimates get no bonus.
    if(dn[k]>0 && pn[k]>0)cost[p]+=((pn[k]+1)/(dn[k]+1))^.38
    else cost[p]+=2
}
END{
    for(p in roots){
        print roots[p],p,n[p],won[p]+0,fails[p]+0,gaps[p]+0,invalid[p]+0,cost[p]+0,nodes[p]+0
        if(fails[p]||invalid[p])continue
        split(need[p],a," ")
        for(i=1;i<=gaps[p];++i)print a[i],p,gaps[p],n[p],cost[p] >"pending.tsv"
    }
}

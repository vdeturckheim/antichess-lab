# Input rows must be grouped and sorted by ID, then control, guarded.
BEGIN{OFS="\t"}
{
    if (NF!=12 || ($2!="control" && $2!="guarded")) exit 1
    m=$2
    if(m=="control"){
        id=$1
        for(i=1;i<=NF;i++) old[i]=$i
    } else {
        if(id!=$1) exit 1
        changed+=old[8]!=$8
        if(old[8]!=0 && $8!=0 && old[8]!=$8) exit 1
        gained+=old[8]==0 && $8!=0
        lost+=old[8]!=0 && $8==0
        switched+=old[8]==0 && $8==0 && old[9]!=$9
        if(old[8]==0 && $8==0 && old[9]==$9 && $9!="-"){
            if($10!=old[10])exit 1
            same++
            same_total+=$10
            same_before+=old[11]
            same_after+=$11
        }
        if(old[12]>0 && old[8]==0) {
            trials++
            cost+=$7
            extra+=$8!=0
            before+=old[11]
            total_before+=old[10]
            after+=$11
            total_after+=$10
        }
    }
    n[m]++
    expn[m]+=$3
    seconds[m]+=$7
    trees[m]+=$5
    pending[m]+=$6
    won[m]+=$8==1
    lostGame[m]+=$8==-1
    holes[m]+=$8==0
    replies[m]+=$10
    covered[m]+=$11
    rejected[m]+=$12
}
END{
    print "variant","N","black","white","unresolved","covered","legal","trees","paths","blocked","expanded","seconds"
    for(i=0;i<2;i++) {
        m=i?"guarded":"control"
        print m,n[m],won[m],lostGame[m],holes[m],covered[m],replies[m],trees[m],pending[m],rejected[m],expn[m],sprintf("%.6f",seconds[m])
    }
    print "outcome_changes",changed+0,"new",gained+0,"lost",lost+0
    print "switched",switched+0,"same_move",same+0,"replies",same_total+0,"before",same_before+0,"after",same_after+0
    print "retry_count",trials+0,"extra_search_s",sprintf("%.6f",cost),"new_results",extra+0,"before",before+0,total_before+0,"after",after+0,total_after+0
}

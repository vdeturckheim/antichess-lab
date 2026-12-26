# First input = previous GPU estimates. Last input = active unsolved paths.
# Smaller pn favors a mover win. Normalize by dn and orient towards White.
FILENAME==ARGV[1] {
    if ($5==0 && $2>0 && $3>0 && $2<1000000000 && $3<1000000000) {
        key=$1
        balance[key] += log($2/$3)
        ++visits[key]
    }
    next
}
{
    k=$1; if(seen[$2$3$4$5$6":"$7]++)next
    # Balance first replies below the active seed.
    stem=substr(k,1,width ? width : 5)
    n=length(k)-length(stem)
    score=visits[k]?balance[k]/visits[k]:0
    if($3=="b")score=-score
    # Prefer likely White wins on White turns, and flag the hardest
    # defenses on Black turns. Retain exploration and both signs.
    weight=n*0.40+visits[k]*0.55+2*rand()
    if(turn%3==0)weight-=score*0.65
    if(turn%3==1)weight+=score*0.65
    if(turn%3==2)weight-=sqrt(score*score)*0.65
    print weight"\t"stem"\t"$0
}

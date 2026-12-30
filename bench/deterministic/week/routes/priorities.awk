# Reserve at most half the repair slots. Alternate lines even within one
# ancestor. Remaining slots continue the broad search and policy changes.
BEGIN { FS=OFS="\t" }
FILENAME==ARGV[1] {
    id=$1 "." $2
    n[id]++
    last[id]=$10
    next
}
{
    id=$2 "." $3
    # Recency eventually dominates route width.
    score=last[id]+.4*log(1+$5)
    print score,$2,$3,n[id]+0,$5
}

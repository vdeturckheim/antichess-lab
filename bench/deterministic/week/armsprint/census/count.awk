BEGIN{OFS="\t"}
{
    k=substr($1,18,4)
    n[k]++
    white[k]+=($2=="white")
    black[k]+=($2=="black")
    depth[k]+=(length($1)==25)
}
END{for(k in n)print k,n[k],white[k],black[k],depth[k]}

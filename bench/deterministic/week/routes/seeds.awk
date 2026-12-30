# Two proposed strategies may be nested. Alternate outermost and
# innermost goals, so a path occurs only once inside any given tree.
BEGIN {FS="\t"}
{
    if (NF!=5 || $2 in row)exit 1
    row[$2]=$0
    key[NR]=$2
}
END {
    for(i=1;i<=NR;i++){
        k=key[i]
        offer=1
        for(t in row)if(t!=k && (inner?index(t,k)==1:index(k,t)==1))offer=0
        if(offer)print row[k]
    }
}

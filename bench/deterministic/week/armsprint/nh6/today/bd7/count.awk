BEGIN{OFS="\t"}
FILENAME==ARGV[1]{if($2!=1&&$2!=-1)exit 1;known[$1]=$2;next}
{
    k=substr($1,1,length($1)-4)
    m=substr($1,length($1)-3)
    t[k]++
    if(known[$1]==1)w[k]++
    else if(known[$1]==-1)b[k]++
    else left[k]=left[k] " " m
}
END{for(k in t)print k,t[k],w[k]+0,b[k]+0,left[k]?substr(left[k],2):"-"}

# Compare Kd8 replay CSV and two graph snapshots. Count each ancestor once.
function parent(key){return substr(key,1,length(key)-(key~/[1-8]$/?4:5))}
FILENAME==ARGV[1] {
    split($0,row,",")
    k=row[1]
    cert[k]=(row[2]=="win"?1:-1)
    if(cert[k]==-1)witness[parent(k)]=1
    for(depth=1;length(k)>13;depth++){
        k=parent(k)
        if(!(k in layer)||layer[k]>depth)layer[k]=depth
    }
    next
}
FILENAME==ARGV[2] {
    if($1 in layer && $2==0)open[$1]=$3
    if($1 in cert && $2==0)previous[$1]=1
    next
}
$1 in cert && $2==cert[$1] && $1 in previous {matched++}
$1 in open && $2!=0 {
    changed[layer[$1]]++
    if($1 in witness && $2==1) direct++
    if(!minimum||length($1)<minimum)minimum=length($1)
    if(length($1)<=17) shallow++
}
END {
    print "input",length(cert),"matched",matched+0,"witnessed",direct+0,"shallow",shallow+0,"min",minimum+0
    for(i in changed)print "depth",i,changed[i]
}

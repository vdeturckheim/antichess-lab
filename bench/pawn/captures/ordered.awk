# Read small.csv, five.csv, six.csv, mixed.csv in that order.
function bits(s, n, i) {
    n=0
    for(i=1;i<=5;i++) if(index(s,substr("NBRQK",i,1))) n+=2^(i-1)
    return n
}
function flip(fen, f, ranks, i, j, s) {
    split(fen,f," ")
    split(f[1],ranks,"/")
    for(i=1;i<=8;i++) {
        if(i>1)s=s "/"
        for(j=length(ranks[i]);j>0;j--)s=s substr(ranks[i],j,1)
    }
    return s " b - - 0 1"
}
function put(l,r,n,fen, k) {
    k=bits(l)+32*bits(r)
    if(!mins[k] || mins[k]>n) {
        mins[k]=n
        rows[k]=k "," l "," r "," n "," fen
    }
}
FNR==1 {file++; next}
{
    n=file==1?$1:(file==2?5:6)
    l=$(NF-2);r=$(NF-1)
    put(l,r,n,$NF)
    put(r,l,n,flip($NF))
}
END {
    if(file!=4) exit 1
    print "code,left_wins,right_wins,minimum_white,fen"
    for(i=0;i<1024;i++) {
        if(!rows[i])exit 1
        print rows[i]
        count[mins[i]]++
    }
    if(count[2]!=9 || count[3]!=195 || count[4]!=167 || count[5]!=457 || count[6]!=196)exit 1
}

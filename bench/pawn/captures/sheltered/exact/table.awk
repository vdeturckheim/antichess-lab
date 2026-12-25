# Inputs: six.csv from six-alike enumeration, mixed.csv, extra.csv.
function bits(s,n,i) {
    for(i=1;i<=5;i++)if(index(s,substr("NBRQK",i,1)))n+=2^(i-1)
    return n+0
}
function flip(fen,f,r,i,j,s) {
    split(fen,f," ");split(f[1],r,"/")
    for(i=1;i<=8;i++){
        if(i>1)s=s "/"
        for(j=length(r[i]);j>0;j--)s=s substr(r[i],j,1)
    }
    return s " b - - 0 1"
}
function put(l,r,fen,k) {
    k=bits(l)+32*bits(r)
    if(!rows[k])rows[k]=k "," l "," r ",6," fen
}
FNR==1 { ++file; next }
file==1 && $3=="NBRQK" {next}
{
    l=$(NF-2); r=$(NF-1)
    put(l,r,$NF)
    put(r,l,flip($NF))
}
END{
    if(file!=3)exit 1
    print "code,left_wins,right_wins,white,fen"
    for(i=0;i<1024;i++)if(rows[i]){print rows[i];count++}
    if(count!=1018)exit 1
}

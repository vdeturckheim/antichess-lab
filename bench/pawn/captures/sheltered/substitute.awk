# First input is the unsheltered ordered lookup. Retain the 961 codes
# with no full destination. They are automatically free of captures.
function bits(s,n,i) {
    n=0
    for(i=1;i<=5;i++)if(index(s,substr("NBRQK",i,1)))n+=2^(i-1)
    return n
}
function flip(fen,f,r,i,j,s) {
    split(fen,f," ")
    split(f[1],r,"/")
    for(i=1;i<=8;i++){
        if(i>1)s=s "/"
        for(j=length(r[i]);j>0;j--)s=s substr(r[i],j,1)
    }
    return s " b - - 0 1"
}
function add(l,r,n,fen,k) {
    k=bits(l)+32*bits(r)
    if(!row[k]) {
        row[k]=k "," l "," r "," n "," fen
        size[k]=n
    }
}
FNR==1 {file++}
file==1 && FNR>1 && $2!="NBRQK" && $3!="NBRQK" {add($2,$3,$4,$5)}
file==2 {
    add($1,$2,5,$3)
    add($2,$1,5,flip($3))
    other=$1=="NBRQK"?$2:$1
    total[other]+=2
}
file==3 && FNR>1 {
    if(total[$1])exit 1
    add($3,$4,6,$5)
    add($4,$3,6,flip($5))
}
END{
    if(file!=3)exit 1
    print "code,left_wins,right_wins,minimum_white,fen"
    for(i=0;i<1024;i++){
        if(!row[i])exit 1
        print row[i]
        count[size[i]]++
    }
    if(count[2]!=4||count[3]!=159||count[4]!=145||count[5]!=504||count[6]!=212)exit 1
}

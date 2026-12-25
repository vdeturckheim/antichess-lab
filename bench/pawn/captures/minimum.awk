# Read pairs.csv, five.csv, six.csv and mixed.csv, in that order.
# Coverage at six is partial. Earlier rows exhaust their stated size.
function mask(i, s, j) {
    s=""
    for(j=1;j<=5;j++){
        if(i%2) s=s substr("NBRQK",j,1)
        i=int(i/2)
    }
    return s=="" ? "-" : s
}
FNR==1 { ++file; next }
{
    if(file==1 || file==3){ a=$2; b=$3 }
    else { a=$1; b=$2 }
    n=(file==1?$1:(file==2?5:6))
    if(file==4 && seen[a,b]) exit 1
    if(!seen[a,b] || n<seen[a,b]) {
        seen[a,b]=n
        table[a,b]=FILENAME
        sub(/^.*\//,"",table[a,b])
    }
}
END {
    if(file!=4)exit 1
    print "mask_a,mask_b,minimum_white,evidence"
    for(i=0;i<32;i++){
        for(j=i;j<32;j++){
            a=mask(i);b=mask(j)
            if(i==j && !seen[a,b])exit 1
            if(seen[a,b]) print a "," b "," seen[a,b] "," table[a,b]
            else print a "," b ",unknown,-"
        }
    }
}

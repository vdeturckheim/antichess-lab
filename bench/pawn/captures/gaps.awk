# awk -F, -f gaps.awk pairs.csv five.csv six.csv
function mask(i, v, j) {
    v=""
    for (j=1; j<=5; ++j) {
        if (i%2) v=v substr("NBRQK",j,1)
        i=int(i/2)
    }
    return v=="" ? "-" : v
}
FNR==1 { ++file; next }
file==1 { early[$2,$3]=1 }
file==2 { five[$1,$2]=1 }
file==3 { six[$2,$3]=1 }
END {
    if (file!=3) exit 1
    print "mask_a,mask_b,six_alike_witness"
    for (i=0;i<32;++i) {
        a=mask(i)
        for (j=i;j<32;++j) {
            b=mask(j)
            if (early[a,b] || five[a,b]) continue
            print a "," b "," (six[a,b] ? "yes" : "no")
        }
    }
}

# Compare unnormalized and reply-count adjusted scores. Exact or excluded
# cells are not treated as finite heuristic evidence.
BEGIN{OFS="\t"}
NR==1{for(i=5;i<=8;i++)name[i]=$i; next}
$3==38400000 && $4>=19 && $4<=22 {
    for(i=5;i<=8;i++){
        if($i=="NA" || $i=="B" || $i=="W" || $i=="-")continue
        x=$i+0
        if(normalize)x+=log(22/$4)/log(2)
        if($2=="B") bb[i,++nb[i]]=x
        if($2=="W") ww[i,++nw[i]]=x
        if($2=="?") candidate[i,$1]=x
    }
    if($2=="?") key[++n]=$1
}
END {
    print "column","B","W","ordered","pairs","B_max","W_min","target","score","above_B","above_W"
    for(i=5;i<=8;i++){
        if(!nb[i]||!nw[i])exit 1
        top=-100; base=100; wins=0
        for(j=1;j<=nb[i];j++){
            b=bb[i,j]
            if(b>top)top=b
            for(k=1;k<=nw[i];k++){
                w=ww[i,k]
                if(w<base)base=w
                wins+=(w>b?1:w==b?0.5:0)
            }
        }
        for(l=1;l<=n;l++){
            namekey=key[l]
            if(!((i,namekey) in candidate))continue
            x=candidate[i,namekey]; c=d=0
            for(k=1;k<=nb[i];k++)if(x>bb[i,k])c++
            for(k=1;k<=nw[i];k++)if(x>ww[i,k])d++
            print name[i],nb[i],nw[i],wins,nb[i]*nw[i],top,base,namekey,x,c,d
        }
    }
}

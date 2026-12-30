BEGIN{
    OFS="\t"
    print "column","W_count","B_count","W_beats_B","comparisons","target","target_beats_B","target_beats_W","W_min","B_max"
}
NR==1{for(i=5;i<=10;i++)name[i]=$i;next}
{
    for(i=5;i<=10;i++){
        if($3=="target")target[i]=$i
        if($4<19||$4>22||$i~/^(W|B|NA)$/)continue
        if(normalize) $i=$i+log(22/$4)/log(2)
        if($3=="public" && $2=="B")b[i,++nb[i]]=$i+0
        if(($3=="c4"||$3=="index") && $2=="W")w[i,++nw[i]]=$i+0
    }
}
END{
    for(i=5;i<=10;i++) {
        if(!nb[i]||!nw[i]||target[i]~/^(W|B|NA)$/||target[i]=="")exit 1
        m=100; M=-100; wins=a=c=0
        for(j=1;j<=nw[i];j++){
            if(w[i,j]<m)m=w[i,j]
            if(target[i]+0>w[i,j])a++
            for(k=1;k<=nb[i];k++)
                wins+=(w[i,j]>b[i,k]?1:w[i,j]==b[i,k]?0.5:0)
        }
        for(k=1;k<=nb[i];k++){
            if(b[i,k]>M)M=b[i,k]
            if(target[i]+0>b[i,k])c++
        }
        print name[i],nw[i],nb[i],wins,nw[i]*nb[i],target[i],c,a,m,M
    }
}

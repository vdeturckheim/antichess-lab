# Freeze the flat White-target choice. Follow one move by each side,
# also test the longer b4 offer and the pawn exchange after ...g6.
$2==38400000 && $3==0 && $4==0 {
    h=$1
    for(i=5;i<=NF;i++){
        split($i,node,"/")
        h=h node[1]
        if(i==6)first[$1]=h
        if(i==8)four[$1]=h
        if(i==14)last[$1]=h
    }
}
END{
    split("xc2c4b8c6 xc2c4c7c6 xc2c4g7g6 xc2c4c7c5 xf2f3d7d5 xc2c4g8h6 xe2e3b7b5",k," ")
    for(i=1;i<=7;i++){
        if(!(k[i] in first))exit 1
        if(i==1){
            if(!(k[i] in last))exit 1
            print last[k[i]]
        }
        print first[k[i]]
        if(k[i]=="xc2c4g7g6")print four[k[i]]
    }
}

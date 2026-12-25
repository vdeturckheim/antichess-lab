BEGIN{FS=OFS=",";print "white,winning,one_winning_move,only_one_destination,best_queen_draws,best_queen_loses"}
FNR>1 && index($5$6,"W"){
 i=$1; w[i]+=$4
 s=$5$6
 if(gsub(/W/,"",s)==1)only[i]+=$4
 if(!index($5,"W")||!index($6,"W"))dest[i]+=$4
 q=substr($5,4,1) substr($6,4,1)
 if(q=="LL")lose[i]+=$4
 else if(!index(q,"W"))draw[i]+=$4
}
END{for(i=2;i<=6;i++)if(w[i])printf "%d,%.0f,%.0f,%.0f,%.0f,%.0f\n",i,w[i],only[i],dest[i],draw[i],lose[i]}

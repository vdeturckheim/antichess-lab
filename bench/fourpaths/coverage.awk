BEGIN{FS="\t"}
FILENAME~/input.tsv$/{fen[$1]=$2;next}
FILENAME~/results.csv$/{
 split($0,t,",")
 if(t[2]=="win")old[fen[t[1]]]=1
 next
}
FNR>1{
 split($0,t,",")
 if(!fen[t[3]])exit 1
 n++;expansions+=t[6];worker+=t[10]
 if(t[4]=="win"){
   success++
   nodes+=t[5]
   solved[fen[t[3]]]=1
   if(!(fen[t[3]] in old))extra[fen[t[3]]]=1
 }
}
END{printf "%d trials, %d verified, %d distinct FENs, %d outside prior wins, %.0f expansions, %.2f worker seconds, %.0f nodes\n",n,success,length(solved),length(extra),expansions,worker,nodes}

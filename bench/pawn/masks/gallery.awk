# Use the least material, breaking ties in favor of decisive alternatives.
BEGIN { FS=","; types="NBRQK" }
NR>1 {
 k=0
 for (i=1;i<=5;i++) if (index($2,substr(types,i,1))) k+=2^(i-1)
 n=length($1)
 if (!(k in fewest)) fewest[k]=n
 if(n!=fewest[k])next
 count[k]+=$4
 line=$3
 draws=gsub(/D/,"",line)
 if(!(k in rec)||draws<best[k]){
   best[k]=draws
   rec[k]=$2 " | " n " | " $3 " | " $5
 }
}
END {
 print "| Only winning types | Minimum White men | NBRQK | FEN | Diagrams at minimum |"
 print "|---|---:|---|---|---:|"
 for(k=0;k<32;k++){
  if(!(k in rec))exit 1
  print "| " rec[k] " | " count[k] " |"
 }
}

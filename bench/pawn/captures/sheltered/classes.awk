function emit(w, depth, start,alphabet, i){
 if(!depth){print length(w) ? w : "-";return}
 for(i=start;i<=length(alphabet);i++) emit(w substr(alphabet,i,1),depth-1,i,alphabet)
}
BEGIN{
 for(n=0;n<=3;n++) emit("",n,1,"NBRQK")
 emit("",4,1,"NBK")
 for(i=1;i<=3;i++) {
  x=substr("NBK",i,1)
  print x x x "R"; print x x x "Q"
 }
}

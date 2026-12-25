# Each row counts both file orientations. Fixed points under swapping
# outcomes contribute one vector, all other pairs contribute two.
BEGIN {FS=OFS=",";print "draw_moves,ordered_vectors,diagrams"}
NR>1 {
  text=$5 $6
  nd=gsub(/D/,"",text)
  if(!seen[$2,$3]++) vectors[nd]+=1+($2!=$3)
  boards[nd]+=$4
}
END{for(i=0;i<=10;i++)print i,0+vectors[i],0+boards[i]}

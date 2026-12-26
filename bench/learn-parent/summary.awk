BEGIN { FS="," }
FNR==1 { next }
FILENAME==ARGV[1] {
  key=$1 SUBSEP $2
  if ($3=="learned") learned[key]=$8
  else hand[key]=$8
  setup[$3]+=$5
  issued[$3]+=$6
  searches[$3]+=$7
  hits[$3]+=$8
  seconds[$3]+=$9
  foldHits[$3,$2]+=$8
  next
}
$8 {
  if (!first[$1,$2,$3]++) {
    n=++nt[$3]
    while (n>1 && times[$3,n-1]>$7) { times[$3,n]=times[$3,n-1]; n-- }
    times[$3,n]=$7
  }
  won[$3,$4]=1
  ids[$4]=1
  for(j=1;j<=5;j++) if($7<=j*500000) partial[$3,j]++
}
END {
  for(i in learned){
    if(learned[i]>hand[i])a++
    else if(learned[i]<hand[i])b++
    else tie++
  }
  print "learned ahead,offer ahead,ties",a+0,b+0,tie+0
  for(i in ids) if(won["offer",i]&&won["learned",i]) shared++
  print "distinct union,intersection",length(ids),shared+0
  for(arm in hits){
    if(nt[arm]==15)print arm,"median time to first parent (us)",times[arm,8]
    print arm,"attempts,searches,hits,mean setup ms,wall s",issued[arm],searches[arm],hits[arm],setup[arm]/15000,seconds[arm]/1e6
    print "folds",foldHits[arm,0]+0,foldHits[arm,1]+0,foldHits[arm,2]+0,foldHits[arm,3]+0,foldHits[arm,4]+0
    print "cuts at 500 ms",partial[arm,1]+0,partial[arm,2]+0,partial[arm,3]+0,partial[arm,4]+0,partial[arm,5]+0
  }
}

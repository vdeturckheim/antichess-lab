# Input sorted by ascending missing replies, then descending checked replies.
# Rows: missing checked candidate_id. Here a candidate = 26-byte parent
# prefix plus one four-character White move. No promotions at that depth.
# A zero gap retires the entire parent. Keep the best and rotate another.
NF != 3 || length($3)!=30 {exit 2}
{
  p=substr($3,1,26)
  if ($1==0) solved[p]=1
  i=++count[p]
  candidate[p,i]=$3
}
END {
  for(p in count) if(!solved[p]) {
    print candidate[p,1]
    if(count[p]>1) print candidate[p,2+(wave%(count[p]-1))]
  }
}

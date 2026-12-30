set -euo pipefail
folder=$1
mkdir "$folder"
for t in 0 1;do
  (
    for n in 160000 1280000 6400000;do
      for p in 0 16; do
        awk -v p="$p" -v s="$t" -v n="$n" '{print $1,n,p,p==0?0:4,s}' "$2"
      done
    done >"$folder/$t.in"
    /usr/bin/time -f '%e %U %M' -o "$folder/$t.time" ./trace "$folder/$t.metrics" <"$folder/$t.in" >"$folder/$t.proofs"
  ) &
  ids[$t]=$!
done
wait "${ids[0]}"
wait "${ids[1]}"
cat "$folder"/*.metrics|sort -k1,1 -k2,2n -k3,3n -k5,5n >"$folder/metrics"

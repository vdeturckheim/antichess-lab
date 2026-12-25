#!/usr/bin/env bash
# Compare snapshots with independently checked rank traces. The extra
# six- and seven-piece controls can share a class but not a FEN.
set -euo pipefail
f=bench/seven
{
  printf 'material\tfen\tpublic\ttrace\n'
  cat build/seven/lane*/*.samples | sed 's/ *$//' | LC_ALL=C sort
} >"$f/results/samples.tsv"
for suite in results large;do
  if [[ $suite == large ]];then src=eight;else src=public;fi
  awk -F'\t' -v partial="${1:-}" -v src="$src" '
     NR==FNR { if (FNR>1 && (src=="eight"||length($1)<9)) expected[$1,$2]=$3;next }
     FNR==1 { next }
     { k=$1 SUBSEP $2; if(!(k in expected)||seen[k]++||expected[k]!=$3)exit 1
       split($4,a," ");sub(/^unclocked=/,"",a[2])
       if (a[1]!=$1 || a[2]!~/^(win|draw|loss)$/)exit 1
       if ($3=="unknown") gaps[a[2]]++
       else if ($3==a[2]) agree++
       else { print "mismatch",$1,$2,$3,a[2];exit 1 }
     }
     END { if(partial!="partial")for(k in expected)if(!(k in seen))exit 1
           print src,agree+0,"agreements. Unknown samples",gaps["win"]+0,"wins",gaps["draw"]+0,"draws",gaps["loss"]+0,"losses" }
  ' "$f/$src.tsv" "$f/$suite/samples.tsv"
done

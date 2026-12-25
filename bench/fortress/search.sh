#!/usr/bin/env bash
# Run on a clean build tree to repeat the promotion screen.
set -euo pipefail
d=build/fortress
f=bench/fortress
t=build/frontier
mkdir -p "$d/tests" "$t"
for file in escape immobile verify;do
 c++ -std=c++23 -O3 "$f/$file.cpp" -o "$d/$file"
done
c++ -std=c++23 -O3 bench/frontier/expand.cpp -o "$t/expand"
c++ -std=c++23 -O3 -DWIDE_DFPN bench/frontier/dag.cpp -o "$t/wide"
c++ -std=c++23 -O3 tests/replay.cpp -o build/replay
"$t/expand" <"$f/seeds.tsv" >"$d/inter.tsv"
"$t/expand" <"$d/inter.tsv" |awk -F'\t' '$1~/1b$/&&!seen[$2]++' >"$d/all.tsv"
: >"$d/pass"
i=0
while IFS=$'\t' read -r key fen;do
 i=$((i+1))
 "$d/immobile" "$fen" >"$d/tests/$i.bound" 2>/dev/null || { test "$?" = 2; continue; }
 "$d/escape" "$fen" 2000000 6 45 >"$d/tests/$i.moves" 2>"$d/tests/$i.stats" || { test "$?" = 2; continue; }
 echo "$i" >>"$d/pass"
done <"$d/all.tsv"
awk -F'\t' 'NR==FNR{i[$1]=1;next}FNR in i' "$d/pass" "$d/all.tsv" >"$d/candidates.tsv"
awk -F'\t' 'NR==FNR{i[substr($1,1,length($1)-5)]=1;next}$1 in i' "$d/candidates.tsv" "$d/inter.tsv" | "$t/expand" |awk -F'\t' '$1!~/1b$/' >"$d/promo.tsv"
export COMPACT="$t/wide"
for col in white black;do
 TARGET_COLOR=$col BLACK_DEPTH=52 bash bench/frontier/deep.sh "promote$col" 4000000 4 6 0 "$d/promo.tsv"
done
TARGET_COLOR=black BLACK_DEPTH=56 bash bench/frontier/deep.sh stopblack 3000000 4 6 0 "$f/defenses.tsv"
TARGET_COLOR=white BLACK_DEPTH=60 bash bench/frontier/deep.sh morepromo 65000000 4 6 0 "$f/more.tsv"
out=$d/out
mkdir -p $out
: >$out/manifest
while read -r n;do
 k=$(sed -n "${n}p" $d/all.tsv|cut -f1)
 cp "$d/tests/$n.moves" "$out/$n.moves"
 echo "$k $n.moves" >>$out/manifest
done <$d/pass
for s in promotewhite promoteblack morepromo stopblack;do
 for file in $t/$s/*.json;do
   [[ -s $file ]]||continue
   n=${file##*/}
   n=${n%.json}
   k=$(sed -n "${n}p" "$t/$s/input.tsv"|cut -f1)
   if ! grep -q "^$k " $out/manifest;then
     cp "$file" "$out/$s$n.json"
     echo "$k $s$n.json" >>$out/manifest
   fi
 done
done
$d/verify $out <$out/manifest >$d/draws
LC_ALL=C sort "$d/draws" |cmp - "$f/draws.tsv"

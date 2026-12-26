#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
cd "$(dirname "$0")/../.."
r=proving-c4/priority
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
tar xzf "$r/duel.tar.gz" -C "$d"
c++ -O3 -std=c++23 bench/frontier/expand.cpp -o "$d/expand"
s=bench/hard-search
c++ -O3 -std=c++23 "$s/check-dag.cpp" -o "$d/black"
sed -e 's/enemy == bool(p.side)/enemy == !bool(p.side)/' \
    -e 's/if (p.side) {/if (!p.side) {/' \
    -e 's/p.side ? "win" : "loss"/p.side ? "loss" : "win"/' \
    "$s/check-dag.cpp" >"$d/white.cpp"
c++ -O3 -std=c++23 -I"$s" "$d/white.cpp" -o "$d/white"
# check-d6.sh verifies the input FENs and move ordinals.
sed '8d' bench/c4root/d6.tsv | "$d/expand" >"$d/duel"
tail -3 "$d/duel" | "$d/expand" >"$d/slow"
for suite in duel slow;do
  n=0
  while IFS=$'\t' read -r key fen;do
    n=$((n+1))
    for color in W B;do
      file=$suite$color-$n.dag
      [[ -f $d/$file ]] || continue
      if [[ $color == W ]];then check=white;else check=black;fi
      outcome=$("$d/$check" "$fen" "$d/$file")
      case $suite$color in
        duelW|slowB) [[ $outcome == win,* ]];;
        *) [[ $outcome == loss,* ]];;
      esac
      echo "$file,$key,$outcome"
    done
  done <"$d/$suite"
done | sort >"$d/out"
cmp "$d/out" "$d/verified.csv"
awk -F, '{k[$1~/^duel/?"duel":"slow"]++} END{print k["duel"]+0,"six-ply and",k["slow"]+0,"seven-ply certificates verified"}' "$d/out"

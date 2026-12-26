#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
d=build/c4root
out=$d/${1:-base}
mkdir -p "$out"
touch "$out/overrides"
rm -f "$out"/root-*.json
awk -F'\t' '
  FILENAME==ARGV[1] {override[$1]=$2;next}
  {
    prefix="build/frontier/c4quad/"$3
    if ($3 in override) prefix=override[$3]
    file=prefix".csv"; if((getline line <file)!=1)exit 1;close(file)
    split(line,a,",")
    print $1"\t"$2"\t"(a[1]=="win"?prefix".json":"-")"\t"$3
  }' "$out/overrides" "$d/map" >"$out/rows"
while IFS=$'\t' read -r key fen file row;do
  if [[ $file != - ]];then
    res=$("$d/check" "$fen" "$file")
    [[ $res == win,* ]]
  fi
  printf '%s\t%s\t%s\n' "$key" "$fen" "$file"
done <"$out/rows" >"$out/pool"
awk -F'\t' '{m=substr($1,1,12);n[m]++;miss[m]+=($3=="-")}
  END{for(m in n)print substr(m,5,4),miss[m],n[m],m}' "$out/rows" |
  sort -k1,1 -k2,2n -k3,3nr >"$out/all"
awk '!seen[$1]++' "$out/all" >"$out/best"
cat "$out/best"
awk 'FILENAME==ARGV[1]{if($2>0)take[$4]=1;next}
     substr($1,1,12) in take && $(NF-1)=="-" && !seen[$NF]++{print $NF}' "$out/best" "$out/rows" >"$out/ids"
awk 'FILENAME==ARGV[1]{idx[$1]=1;next} FNR in idx{print FNR}' "$out/ids" "$d/four" >"$out/order"
awk 'FILENAME==ARGV[1]{idx[$1]=1;next} FNR in idx' "$out/ids" "$d/four" >"$out/focus"
"$d/propagate" "$d/two" "$out/root-" <"$out/pool" >"$out/next" 2>"$out/report"
i=0
while IFS=$'\t' read -r key fen;do
  i=$((i+1))
  file=$out/root-$i.json
  if [[ -s $file ]];then
    res=$("$d/check" "$fen" "$file")
    [[ $res == win,* ]]
    echo "$key,$res"
  fi
done <"$d/two" >"$out/verified"
cat "$out/verified"

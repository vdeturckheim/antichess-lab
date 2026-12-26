#!/usr/bin/env bash
# Assemble or replay every successful paired root proof, then minimize
# the union using only independently checked strategies.
set -euo pipefail
export LC_ALL=C
d=build/knight
s=bench/knight
fen='6n1/P3k3/8/2P2p2/3K4/7N/6PR/5B2 w - f6 0 26'
if [[ ! -x $d/check || ! -x $d/join ]];then "$s/white-dag.sh";fi
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
input=${1:-$s/ke4}
if [[ $input == --pack ]];then
  input=$d/ke4
  mkdir -p "$input"
  for name in paired-62000000 paired-pool-62000000;do
    cp "$d/$name/measurements.csv" "$input/$name.csv"
  done
  if [[ -s "$d/paired-242000000/measurements.csv" ]];then
    cp "$d/paired-242000000/measurements.csv" "$input/paired-242000000.csv"
  fi
  for csv in "$input"/paired*.csv;do
    folder=$(basename "$csv" .csv)
    awk -F, -v p="$folder/" '$10=="verified"{print p$1"-"$3"-1.dag"}' "$csv"
  done |sort >"$work/list"
  tar --owner=0 --group=0 --numeric-owner --mtime=@0 -C "$d" -cf - -T "$work/list" |gzip -n9 >"$input/proofs.tar.gz"
fi
tar -xzf "$input/proofs.tar.gz" -C "$work"
: >"$work/plan"
for csv in "$input"/paired*.csv;do
  folder=$(basename "$csv" .csv)
  awk -F, 'NR>1{if(++seen[$1,$3]!=1 || $1<1 || $1>16 || $3!~/^(bounded|baseline)$/)exit 1
    if(order[$1] && order[$1]!=$2)exit 1
    order[$1]=$2
  }END{if(NR!=33)exit 1}' "$csv"
  while IFS=, read -r id order method cap exp slots gen visits cuts status nodes positions choices height quiet time rss;do
    [[ $status == verified ]] || continue
    file="$work/$folder/$id-$method-1.dag"
    [[ $(head -1 "$file") == d4e4 ]]
    [[ $("$d/check" "$fen" "$file") == "win,$nodes,$positions,$choices,$height,$quiet" ]]
    echo "$file" >>"$work/plan"
  done <"$csv"
done
test -s "$work/plan"
"$d/join" "$fen" <"$work/plan" >"$d/k26.dag"
"$d/check" "$fen" "$d/k26.dag"
echo "$(wc -l <"$work/plan") verified"

#!/usr/bin/env bash
# Independent square-array check in four shards, capped at three workers.
# Set COLLECT=1 to assemble a run from finished checkpoint files.
set -euo pipefail
s=bench/hard-search
base=build/relax-64
mkdir -p "$base"
if [[ ${COLLECT:-0} != 1 ]];then
  c++ -std=c++23 -O3 "${ARCH_FLAGS:--mcpu=native}" "$s/relax.cpp" -o build/hard-relax
  {
    awk -F '\t' '{print $1"\t"$3}' "$s/short.tsv"
    cat build/hard-33/input.tsv
  } >"$base/input.tsv"
  run(){
    d=$base$1
    mkdir -p "$d"
    sed -n "$2" "$base/input.tsv" >"$d/part.tsv"
    build/hard-relax 64 "$d" <"$d/part.tsv" >"$d/results.csv"
  }
  run '' '1,300p' &
  a=$!
  run '-tail' '451,700p' &
  b=$!
  run '-mid' '301,450p'
  run '-last' '701,878p'
  wait "$a"
  wait "$b"
fi
{
  head -301 "$base/results.csv"
  sed -n '2,151p' "$base-mid/results.csv"
  sed -n '2,251p' "$base-tail/results.csv"
  sed -n '2,179p' "$base-last/results.csv"
} >"$base/all.csv"
{
  awk -F, 'NR>1{print $1","$3}' "$s/short.csv"
  awk -F, 'NR>1&&$2>0{print $1","$2}' "$s/screen33.csv"
  awk -F, 'NR>1{print $1","$2}' build/hard-64/results.csv
} |LC_ALL=C sort >"$base/expect"
awk -F, 'NR>1{print $1","$2}' "$base/all.csv"|LC_ALL=C sort >"$base/check"
diff "$base/expect" "$base/check"
test "$(wc -l <"$base/check"|tr -d ' ')" = 878
mkdir -p "$base/proofs"
i=0
while IFS=$'\t' read -r key fen;do
  ((++i))
  d=$base
  if ((i>700));then d=$base-last
  elif ((i>450));then d=$base-tail
  elif ((i>300));then d=$base-mid
  fi
  n=$(awk -F, -v id="$key" '$1==id{print $2}' "$base/check")
  if ((n>0));then
    test "$(build/replay "$fen" "$d/$key.json")" = "win,$n"
    if ((n>55));then cp "$d/$key.json" "$base/proofs/";fi
  fi
done <"$base/input.tsv"
awk -F, '$2>0{win++}END{print win,NR}' "$base/check"

#!/usr/bin/env bash
set -euo pipefail
r=bench/swiss
d=build/frontier
mkdir -p "$d"
adaptive(){
  TAG=$1 ROUNDS=$2 SLOTS=$3 WORKERS=$4 DEPTH=$5 SCALE=$6 SLACK=$7 bash bench/frontier/adaptive.sh "$r/$8.tsv"
}
case "$1" in
  c7|h7) tag=$1;;
  *) exit 1;;
esac
# Repeat the first four rounds from their checkpoints before expanding further.
adaptive z$tag 4 17000000 15 24 6 1 "$tag"
if [[ $tag == c7 ]];then
  adaptive nc6 8 12600000 8 23 7 2 nc6
  bash "$r/large.sh" c7
  adaptive white 14 12500000 14 22 8 2 white
  adaptive qxc7 9 13000000 10 23 5 1 qxc7
  for s in counter after ne7 deep finaln nking;do bash "$r/$s.sh";done
  adaptive fn 6 11000000 14 24 8 2 four
else
  bash "$r/large.sh" h7
  adaptive bc5 8 12600000 8 23 7 2 bc5
  TAG=bc5 ROUNDS=25 RESUME=9 SLOTS=9600000 DEPTH=24 SCALE=6 SLACK=1 WORKERS=10 bash bench/frontier/adaptive.sh "$r/bc5.tsv"
  bash "$r/retry.sh" bc5 1 12
  for s in late ra7;do bash "$r/$s.sh";done
  sed -n '4p' "$d/bc5/1.tsv" |"$d/bc5/expand" >"$d/bf.tsv"
  COMPACT=$d/freeze TARGET_COLOR=black MOVE_ORDER=9 CLOSED_BITS=21 BLACK_DEPTH=105 DISCOUNT=1 bash bench/frontier/deep.sh bf 190000000 5 6 1 "$d/bf.tsv"
fi
TAG=z$tag ROUNDS=10 RESUME=5 SLOTS=8500000 DEPTH=24 SCALE=6 SLACK=1 WORKERS=12 bash bench/frontier/adaptive.sh "$r/$tag.tsv"
bash "$r/measure.sh" "$tag"

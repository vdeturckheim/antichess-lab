#!/usr/bin/env bash
# Replay two direct White wins and both deeper choices. Recompute 3-man witnesses.
set -euo pipefail
umask 077
export LC_ALL=C JOIN_SELECT=1
p=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$p/../../../../../.." && pwd)
if [[ -n ${REPO_ROOT:-} ]]; then repo=$(realpath "$REPO_ROOT"); fi
w=$(realpath "$1")
b=$(realpath "$2")
out=$(realpath -m "$3")
mkdir "$out"
cd "$out"
(cd "$p" && sha256sum --quiet -c SHA256SUMS)
base=xc2c4b8c6d1c2f7f5c2f5b7b5f5b5d7d6b5c6d6d5c4d5d8d5c6e8d5g2e8f8
prefix=${base}g2h2f8g7h2f2e1f2
verify(){
  "$b/verify" "$1" <"$2" >"$1.sign"
  "$b/verifybits" "$1" <"$2" |cmp - "$1.sign"
  cmp "$1.sign" "$3"
}
for t in white black rb8 bf5;do
  gzip -dc "$p/$t.gz" >"$t.trees"
  "$w/check" <"$t.trees" >"$t.trees.sign"
  "$w/bits" <"$t.trees" |cmp - "$t.trees.sign"
done
for t in white black; do cmp "$t.trees.sign" "$p/$t.sign";done
mkdir direct promotion collector
for i in 1 2; do gzip -dc "$p/$i.gz" >"direct/$i.dag";done
verify direct "$p/manifest" "$p/sign"
gzip -dc "$p/promotion/proof.gz" >promotion/1.dag
verify promotion "$p/promotion/manifest" "$p/promotion/sign"
"${CXX:-g++}" -std=c++23 -march=native -O3 -I"$repo" "$p/collector/three.cpp" -o three
(cd collector && ../three <"$p/collector/input" >manifest)
cmp collector/manifest "$p/collector/manifest"
verify collector collector/manifest "$p/collector/sign"
"$w/check" <"$p/collector/refutations.tsv" >losses
"$w/bits" <"$p/collector/refutations.tsv" |cmp - losses
awk '$2 != -1{exit 1}{print $1}END{if(NR!=2)exit 1}' losses |cmp - <(awk '$2==0{print $1}' collector/manifest)
awk '$2!=1{exit 1}END{if(NR!=13)exit 1}' collector.sign
for item in 'rb8 a8b8 collector' 'bf5 c8f5 promotion';do
  read -r t move end <<< "$item"
  k=$prefix$move
  printf '%s\t1\n' "$k" >"$t.manifest"
  "$b/join" "$k" /dev/null "$t.trees" "$t" "$p/$end/manifest" "$end"
  verify "$t" "$t.manifest" "$p/$t.sign"
done
# Only direct children count towards coverage of each parent.
cover(){
  local root=$1 expected=$2 total=$3 name=$4
  shift 4
  echo "$root"|"$w/check" --positions|"$w/expand"|cut -f1|sort >"$name.legal"
  awk -v key="$root" 'index($1,key)==1 && length($1)==length(key)+4{
    if($2!=1)exit 1
    print $1
  }' "$@"|sort >"$name.covered"
  [[ $(wc -l <"$name.legal") == "$total" && $(wc -l <"$name.covered") == "$expected" ]]
  comm -13 "$name.legal" "$name.covered" |cmp - /dev/null
  comm -23 "$name.legal" "$name.covered" >"$name.open"
  echo "$name $expected/$total"
}
cover "$base" 2 5 first direct.sign
cover "${base}g2f1" 3 5 f1 black.trees.sign
cover "${base}g2f2" 5 6 f2 black.trees.sign
cover "${base}g2h2" 3 5 h2 black.trees.sign
cover "${base}g2f1e1f1" 18 20 kf1 white.trees.sign
cover "${base}g2f2e1f2" 8 20 kf2 white.trees.sign
cover "${base}g2h2h1h2" 14 20 rh2 white.trees.sign
cover "${base}g2h2f8g7" 2 3 qg7 white.trees.sign
cover "$prefix" 12 18 follow white.trees.sign rb8.sign bf5.sign
cat direct.sign rb8.sign bf5.sign
sha256sum direct/*.dag rb8/*.dag bf5/*.dag >COMPLETE

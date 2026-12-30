#!/usr/bin/env bash
# Recreate the initial split and the seven pilot searches with a fresh
# pilot build. Exact WDL inventory affects the proposals, never replay.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: WDL=... discover.sh PILOT_BUILD NEW_DIR' >&2; exit 1; }
: "${WDL:?absolute directories of antichess WDL tables}"
here=$(cd "$(dirname "$0")" && pwd)
bin=$(realpath "$1")
mkdir "$2";cd "$2"
export PILOT_SIGN=-1 PILOT_SIDE=black PILOT_PRUNE=6
while read -r label idx key side slots profile scale height other;do
  tag=$label.$idx
  WDL_PIECES=0 "$bin/white/shared/split" "$key" "$side" "$slots" "$profile" "$scale" "$height" "$tag.gaps" >"$tag.tsv" 2>"$tag.log"
done <"$here/split.tsv"
cat d3D.*.gaps >seven
cmp seven "$here/seven"
bash "$here/build.sh" "$bin" frontier
bash "$here/screen.sh" ./frontier seven session 4 7400000 14 4 1 >round.tsv
for n in 1 3 4 7;do
  k=$(cat "session/$n.key")
  [[ ! -s session/$n.gaps ]]
  "$bin/finish" "$k" "session/$n.plan" 75000000 "w$n"
  printf '%s\t1\n' "$k" >"w$n/manifest"
  for v in verify verifybits;do "$bin/black/$v" "w$n" <"w$n/manifest" >"w$n/$v";done
  cmp "w$n/verify" "w$n/verifybits"
  awk -v k="$k" 'NF!=6||$1!=k||$2!=-1{exit 1}END{if(NR!=1)exit 1}' "w$n/verify"
done

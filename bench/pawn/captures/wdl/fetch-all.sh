#!/usr/bin/env bash
# Cache the entire six-man 5-v-1 pawnless outcome family under build/.
# Public files are addressed only by names in the checked upstream list.
set -euo pipefail
export LC_ALL=C
d=build/ternary
base=https://tablebase.lichess.ovh/tables/antichess/6-pawnless
src=build/cross-check/all6.md5
echo "aa261200372843569fc0ac2fed23b785b5cc5ba5f4531cc6df90b8a8299d3328  $src" |sha256sum --status -c -
mkdir -p "$d/all"
awk '$2~/^[NBRQK]{5}v[NBRQK]\.stbw$/' "$src" >"$d/all.md5"
test "$(wc -l <"$d/all.md5")" -eq 630
while read -r hash file;do
  for dir in build/cross-check/tables6 build/cross-check/mixed "$d/extra";do
    if [[ ! -e "$d/all/$file" && -s "$dir/$file" ]];then
      ln "$dir/$file" "$d/all/$file"
    fi
  done
  if [[ ! -s "$d/all/$file" ]];then
    curl -fsS --max-time 90 --remove-on-error --retry 2 "$base/$file" -o "$d/all/$file"
    sleep 0.5
  fi
done <"$d/all.md5"
(cd "$d/all";md5sum --status -c ../all.md5)

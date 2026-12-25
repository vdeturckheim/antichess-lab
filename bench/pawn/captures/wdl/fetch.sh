#!/usr/bin/env bash
# Verify every selected filename against the pinned public manifest.
set -euo pipefail
r=bench/pawn/captures/wdl
d=build/ternary/extra
manifest=build/cross-check/all6.md5
echo "aa261200372843569fc0ac2fed23b785b5cc5ba5f4531cc6df90b8a8299d3328  $manifest"|sha256sum -c --status -
test "$(grep -Fxf "$r/extra.md5" "$manifest"|wc -l)" -eq 155
mkdir -p "$d"
base=https://tablebase.lichess.ovh/tables/antichess/6-pawnless
while read -r hash file;do
  if [[ ! -s $d/$file ]];then
    curl --fail --silent --show-error --remove-on-error --max-time 60 --retry 2 "$base/$file" -o "$d/$file"
    sleep 0.5
  fi
  echo "$hash  $d/$file" |md5sum --status -c -
done <"$r/extra.md5"

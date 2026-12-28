#!/usr/bin/env bash
set -euo pipefail
p=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
mkdir methods
printf '#!/bin/bash\necho "$3"\n' >attack
chmod +x attack
export RESIDENT_SLOTS=1800000000
touch fill-arena
expect=(180 450 257 120)
for i in {0..3};do
  echo "$i 1 0" >methods/$i
  call(){ bash "$p/govern.sh" 21 "$i" 120 estimates trees-joined/todo.tsv jitter; }
  [[ $(call) == "${expect[i]}" ]]
  [[ $(RESIDENT_SLOTS=960000000 call) == 120 ]]
done
rm fill-arena
i=1
[[ $(call) == 120 ]]
echo 'arena sizing passed'

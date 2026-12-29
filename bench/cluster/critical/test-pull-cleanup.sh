#!/usr/bin/env bash
set -euo pipefail
p=$(cd "$(dirname "$0")" && pwd)
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
cd "$t"
mkdir -p trees trees-joined pull
for f in latest.tsv trees-joined/children.tsv all.tsv trees/certificates.tsv;do
  echo original >"$f"
done
sha256sum latest.tsv trees-joined/children.tsv all.tsv trees/certificates.tsv >original
cd pull
cp "$p/run-pull.sh" .
printf '#!/bin/bash\necho candidate\n' >rank48
printf '#!/bin/bash\necho retained >merged/marker\nexit 124\n' >pool
chmod +x rank48 pool
# Simulate available resources independently of the test machine.
awk(){ if [[ ${2:-} == /proc/meminfo ]];then echo 50000000;else command awk "$@";fi; }
df(){ printf 'disk 0 0 50000000\n'; }
export -f awk df
now=$(date +%s)
HOSTS=unused bash "$p/pull.sh" 0 "$now" "$((now+301))" >log
grep -Fx 'status 124' log
test -f queue.????????/merged/marker
test -z "$(find queue.????????/private -type f -print -quit)"
cd ..
sha256sum -c original

#!/usr/bin/env bash
# Reuse the same rules and indexing. Widen the material and state guards
# only where both literal keys and the independent queues fit exactly.
set -euo pipefail
export LC_ALL=C
[[ $# == 1 ]] || { echo 'usage: build.sh NEW_DIRECTORY' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
export WEEK_DIR=${WEEK_DIR:-$(realpath "$d/../../../../..")}
export KD8_DIR=${KD8_DIR:-$WEEK_DIR/recovery/strike/nxh3/kd8}
mkdir -- "$1"
cd "$1"
mkdir -p src/compact
b="$d/../compact"
cp "$b/build.sh" src/compact/
for part in flat.inc compact/mail.inc compact/bits.inc;do
    awk '
        { if(sub(/<=8\);/,"<=12);"))++n
          sub(/eight men/,"twelve men")
          sub(/88 bits/,"128 bits")
          print }
        END{if(n!=1)exit 1}
    ' "$d/../$part" >"src/$part"
done
awk '
    {if(sub(/n>300000000/,"n>768000000"))++n;print}
    END{if(n!=1)exit 1}
' "$b/budget.inc" >src/compact/budget.inc
bash src/compact/build.sh bin

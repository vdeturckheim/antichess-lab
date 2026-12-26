#!/usr/bin/env bash
set -euo pipefail
mkdir -p build/knight
if [[ ${WGRAPH:-0} == 1 ]];then
  file=build/knight/graphjob.sh
  if [[ ! -x "$file" ]];then
    sed -e 's,d=build/hunt,d=build/knight,' -e 's/side == black/side == white/' \
        -e 's,build/contest/frozen,build/knight/solver,' \
        -e 's,build/check-dag,build/knight/check,' \
        bench/openhunt/wave.sh >"$file"
    chmod +x "$file"
  fi
  exec "$file" "$@"
fi
if [[ ! -x build/knight/job.sh ]];then
sed 's,d=build/hunt,d=build/knight,' bench/openhunt/wave.sh >build/knight/job.sh
chmod +x build/knight/job.sh
fi
exec build/knight/job.sh "$@"

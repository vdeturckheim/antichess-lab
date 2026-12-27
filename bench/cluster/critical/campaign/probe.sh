#!/usr/bin/env bash
# Probe the local study before the shared archive. Bypass an updating cache.
set -euo pipefail
exec 4>book/read.lock
if ! flock -sn 4 || [[ ! -e book/ready ]];then
  exec 4>&-
  exec ./probe.base "$@"
fi
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
./probe.base book "$2" "$d/local" >"$d/rest"
exec 4>&-
./probe.base "$@" <"$d/rest"
cat "$d/local" >>"$3"
echo "$(date +%s) $(wc -l <"$d/local") $(wc -l <"$d/rest")" >>library.hits

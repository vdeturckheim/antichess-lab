#!/usr/bin/env bash
# Include the next campaign's candidates without changing the previous bundle.
set -euo pipefail
export BA6=2
sed -e 's/{b,c}Black/{b,c,d}Black/' \
    -e 's@cGraph\*/\*.row@cGraph*/*.row "$d"/dGraph*/*.row@' \
    -e 's/\[kbc\]Graph/[kbcd]Graph/' \
    -e '/^  cat .*k\*.*row/a\  if [[ -s "$d/extra-roots" ]];then cat "$d/extra-roots";fi' \
    -e 's/\[kbcd\]Graph/([kbcd]Graph|knight)/' \
    bench/knight/join.sh |bash -s -- "$@"

#!/usr/bin/env bash
# Reuse the compiled program only. No prior node state is retained.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")/../.." && pwd)
[[ $# == 4 && $2 =~ ^[0-3]$ ]] || exit 2
w=$(realpath "$1");r=$2;prev=$(realpath "$3")
test -f "$prev/DONE"
mkdir "$4";cd "$4";ln -s "$prev/trace" trace
ulimit -c 0;ulimit -v 5000000
printf '%s\n' xc2c4b7b5c4b5{d7d6,e7e6,g7g6,c8a6} |awk -v r="$r" 'NR==r+1' >root
bash "$d/batch.sh" follow root 96000000
for target in 0 1;do
    f=follow/$target
    echo "$r follow $target $(cat "$f.time")" >>times
    cat "$f.metrics" >>raw
    cat "$f.path" >>paths
    cat "$f.proofs" >>proofs
done
bash "$d/extension/remaining/finish.sh" "$w"

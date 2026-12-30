#!/usr/bin/env bash
# Run inside a week state after at least one assigned CPU attempt and
# one sealed GPU slice. Extract portable timing and attempt rows only.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 && $2 =~ ^[1-9][0-9]*$ ]] || { echo 'usage: capture.sh INSTALL_LOG_DIR WAVE NEW_DIRECTORY' >&2;exit 2; }
d=$(realpath "$1")
[[ -s $d/time && -e $d/run/COMPLETE ]]
r=$(<routes.rank)
n=$(printf 'gpu/%07d' "$2")
test -e "$n/SEALED"
(cd "$n"; sha256sum --quiet --strict -c SHA256SUMS;sha256sum --quiet --strict -c summary.sha256)
mkdir "$3"
cp "$d/time" "$3/install.time"
cp "$n/rounds.tsv" "$3/gpu.tsv"
printf '%s\t%s\n' "$r" "$2" >"$3/worker"
awk -v rank="$r" 'FILENAME==ARGV[1]{if($1==rank)name[$2]=$4;next}
     $1 in name && !seen[$1]++ {print name[$1]"\t"$0;count++}
     END{if(!count||count!=length(name))exit 1}' "$d/run/assigned" history.tsv >"$3/first.tsv"
while read -r route key side effort sign size gaps nodes hits inserts wave cost;do
    p=$(printf 'cpu/%07d' "$wave")
    (cd "$p"; sha256sum --strict --quiet -c SHA256SUMS)
    grep -Fx "$(awk -v k="$route" '$1==k' "$3/first.tsv"|cut -f2-)" "$p/reports" >/dev/null
done <"$3/first.tsv"

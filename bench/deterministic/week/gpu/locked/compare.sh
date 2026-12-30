#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: compare.sh BUILD SEED_FILE NEW_DIRECTORY' >&2;exit 2; }
bin=$(realpath "$1")
input=$(realpath "$2")
mkdir "$3";cd "$3"
export OMP_NUM_THREADS=${OMP_NUM_THREADS:-4}
ulimit -c 0
printf 'trial\tbackend\tthreads\tsweeps\twhite_turn\tblack_turn\tpropagation_s\tprocess_s\tuser_s\tpeak_kib\texit\n' >times.tsv
i=0
for backend in cuda cpu cpu cuda;do
    ((++i))
    /usr/bin/time -o "$i.time" -f '%e\t%U\t%M\t%x' "$bin/propagate" "$backend" "$input" "$i.bin" >"$i.row" 2>"$i.log"
    cmp "$i.bin" 1.bin
    printf '%d\t%s\t%s\n' "$i" "$(cat "$i.row")" "$(cat "$i.time")" >>times.tsv
    if ((i>1));then rm "$i.bin";fi
done
sha256sum 1.bin >sha256
cat times.tsv
touch VERIFIED

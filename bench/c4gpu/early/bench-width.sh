#!/usr/bin/env bash
# From an idle GB10 worker directory, pass 192 registered key/FEN rows.
set -euo pipefail
export LC_ALL=C OMP_NUM_THREADS=2
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
head -n 192 "$1" >"$tmp/tasks"
test "$(wc -l <"$tmp/tasks")" -eq 192
test "$(cut -f1 "$tmp/tasks" | sort -u | wc -l)" -eq 192
split -l64 "$tmp/tasks" "$tmp/part"
mkdir "$tmp/small" "$tmp/wide"
for input in "$tmp/tasks" "$tmp"/part??;do
  d=small
  if [[ $input == "$tmp/tasks" ]]; then d=wide;fi
  PROOFS="$tmp/$d" SCORES="$input.score" /usr/bin/time -f '%e %M' \
    ./search 3000000 0 bands128 <"$input" >"$input.csv"
  tail -1 "$input.csv" | cut -d, -f1-8
done
diff -qr "$tmp/small" "$tmp/wide"
cat "$tmp"/part??.score >"$tmp/narrow"
paste "$tmp/narrow" "$tmp/tasks.score" | awk '
  NF!=10 || $1!=$6 || $5!=$10{bad++}
  $2!=$7 || $3!=$8{pn++}
  $4!=$9{work++}
  END{print "changed outcomes",bad+0,"estimates",pn+0,"work",work+0;exit (bad || NR!=192)}'
./lift.base "$tmp/wide" "$tmp/checked" "$tmp/tasks" <"$tmp/tasks"

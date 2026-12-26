#!/usr/bin/env bash
# Tasks contain numeric id, space and full FEN. All proofs target Black.
set -euo pipefail
tasks=$(realpath "${1:?tasks file}")
out=${2:-build/c4gpu}
cpu=$(realpath "${3:-/dev/null}")
seedargs=()
if (( $# >= 4 )); then
  seedargs=("$tasks")
  for p in "${@:4}"; do seedargs+=("$(realpath "$p")"); done
fi
cd "$out"
exec 9>lock
flock -n 9 || exit 1
touch done
mkdir -p wins
for ((r=1;r<=${PASSES:-1};r++));do
 d=$(printf 'pass%04d' "$r")
 [[ -f $d/complete ]] && continue
 [[ ! -f stop ]] || exit 0
 mkdir -p "$d"
 awk -v tasks="$tasks" 'FILENAME!=tasks{a[$1]=1;next}!($1 in a)' "$cpu" done "$tasks" >"$d/in"
 [[ -s $d/in ]] || break
 seed=$((${SEED:-379}+1927*r))
 echo "$r ${BITS:-24} ${WIDTH:-0} $seed ${BATCH:-64} ${ITERS:-16}" >"$d/config"
 printf "cache=%s funnel=%s tactical=%s\n" "${LEAVES_CACHE+on}" "${LEAVES_FUNNEL+on}" "${LEAVES_TACTICAL+on}" >>"$d/config"
 ./shoot "${BITS:-24}" "${WIDTH:-0}" "$seed" "${BATCH:-64}" "${ITERS:-16}" "$d" "${seedargs[@]}" <"$d/in" >"$d/csv" 2>"$d/err"
 shopt -s nullglob
 for f in "$d"/*.dag;do
   id=${f##*/};id=${id%.dag}
   if grep -q "^$id " done; then continue; fi
   fen=$(awk -v id="$id" '$1==id{sub(/^[0-9]+ /,"");print;exit}' "$tasks")
   result=$(./check "$fen" "$f")
   test "$result" = "$(cat "$d/$id.stats")"
   [[ "$fen" == *' b '* && "$result" == win,* || "$fen" == *' w '* && "$result" == loss,* ]]
   cp "$f" "wins/$id.tmp";mv "wins/$id.tmp" "wins/$id.dag"
   echo "$id $d $result" >>done
 done
 touch "$d/complete"
done

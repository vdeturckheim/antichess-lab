#!/usr/bin/env bash
# Lift one candidate attack through every legal reply. Source directories
# contain child proofs named by their concatenated UCI prefixes.
set -euo pipefail
line=$1 move=$2 out=$3
shift 3
d=build/frontier
f=bench/frontier
mkdir -p "$d/$out"
dest=$d/$out
sed -n "${line}p" "${ROOTS:-$f/critical.tsv}" >"$dest/root"
IFS=$'\t' read -r key fen <"$dest/root"
"$d/expand" <"$dest/root"|awk -v k="$key$move" '$1==k' >"$dest/attack"
test "$(wc -l <"$dest/attack")" -eq 1
"$d/expand" <"$dest/attack" >"$dest/defenses"
test -s "$dest/defenses"
{
 printf '{"outcome":"win","children":[{"move":"%s","proof":{"outcome":"loss","children":[' "$move"
 sep=
 while IFS=$'\t' read -r id child;do
   file=
   for suite in "$@";do
     if [[ -s "$d/$suite/$id.json" ]];then file="$d/$suite/$id.json";break;fi
   done
   if [[ -z "$file" ]];then echo "uncovered $id" >&2;exit 1;fi
   build/replay "$child" "$file" | grep -q '^win,'
   printf '%s{"move":"%s","proof":' "$sep" "${id#"$key$move"}"
   tr -d '\n' <"$file"
   printf '}'
   sep=,
 done <"$dest/defenses"
 printf ']}}]}\n'
} >"$dest/candidate"
build/replay "$fen" "$dest/candidate"
"$d/merge" "$fen" "$dest/candidate" >"$dest/$key.json"
build/replay "$fen" "$dest/$key.json"

#!/usr/bin/env bash
# Rebuild the complete 12...Kb5 counterstrategy after replay.sh succeeds.
set -euo pipefail
d=$(cd "$(dirname "$0")" && pwd)
v=$(realpath "$1")
c=$(realpath "$2")
cmp "$d/ladder.tsv" "$c/audit"
mkdir -- "$3"
cd "$3"
k=$(cut -f1 "$d/kb5.sign")
awk -v k="$k" 'index($1,k)==1' "$c/wins.tsv" >trees
# Keep input file indices stable. A zero skips a graph outside this subtree.
awk -v k="$k" 'BEGIN{OFS="\t"} {print $1,(index($1,k)==1)?1:0}' "$c/manifest" >leaves
unset JOIN_SELECT JOIN_COUNTER JOIN_REOPEN JOIN_MATERIAL
"$v/join" "$k" /dev/null trees joined leaves "$c/dag" >gaps
printf '%s\t1\n' "$k" >manifest
"$v/verify" joined <manifest >sign
"$v/verifybits" joined <manifest|cmp - sign
cmp "$d/kb5.sign" sign
cat sign

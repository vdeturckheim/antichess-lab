#!/usr/bin/env bash
# Build the next two-ply layer from completed steps only. Keep the older
# ancestor positions as composition targets, but never schedule them again.
set -euo pipefail
export LC_ALL=C
umask 077
b=$(realpath "$1")
source=$(realpath "$2")
mkdir -- "$3"
cd "$3"
touch MIGRATING
if [[ -f $source/inputs.sha256 ]];then (cd "$source";sha256sum --quiet -c inputs.sha256);fi
limit=${LIMIT:-64}
gaps=${GAPS:-3}
[[ $limit =~ ^[1-9][0-9]*$ && $gaps =~ ^[1-9][0-9]*$ ]]
cp "$source"/base.tsv prior
cp "$source"/tried.txt attempted
# initial is regenerated on restart. It is safe to omit it, since the
# planner will also recompose all parents from the full set of children.
i=1
while [[ -f $source/step.$i/COMPLETE ]];do
    d=$source/step.$i
    if [[ -e $d/records.sha256 ]];then (cd "$d";sha256sum --quiet -c records.sha256);fi
    cat "$d/fresh" >>prior
    cat "$d/tasks.txt" >>attempted
    i=$((i+1))
done
echo "$((i-1))" >through
"$b/frontier" "$source/roots" prior "$source/hints.tsv" >plan
awk -F'\t' -v limit="$limit" -v gaps="$gaps" '
  FILENAME==ARGV[1]{seen[$1];next}
  ($1 in seen) && $5<=gaps && ($4>0 || $5==1) && n<limit {print $1;n++}
' attempted plan >roots
[[ -s roots ]] || { echo "No attempted gaps within budget" >&2; exit 3; }
"$b/frontier" roots >next
cat "$source/positions.tsv" next |sort -u >positions.tsv
if [[ -s prior ]];then "$b/graft" prior positions.tsv >base.tsv;else : >base.tsv;fi
: >tried.txt
: >hints.tsv
if [[ -n ${FISH:-} ]];then
    "$b/check" --positions <roots |"$b/guide" "$FISH" "${NODES:-30000}" >hints.tsv
fi
wc -l roots positions.tsv base.tsv
touch followup PREPARED

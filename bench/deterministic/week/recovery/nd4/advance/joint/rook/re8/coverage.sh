#!/usr/bin/env bash
# Remove exact keys only after independent verification of the parent.
set -euo pipefail
export LC_ALL=C
[[ $# == 4 ]] || { echo 'usage: coverage.sh WEEK_BIN ROOK_CUT PARENTS_RUN NEW_DIR' >&2;exit 2; }
w=$(realpath "$1")
prior=$(realpath "$2")
proof=$(realpath "$3")
d=$(cd "$(dirname "$0")" && pwd)
[[ -f "$prior/COMPLETE" && -f "$proof/VERIFIED" ]]
mkdir "$4"
cd "$4"
for t in alternate parent;do
    for v in verify-dag verify-dag-bits;do
        cmp "$proof/$t/$v.tsv" "$d/$t.sign"
    done
done
echo "$(tail -1 "$d/digests")  $proof/parent/1.dag" |sha256sum -c -
awk 'NF!=6 || $2!=1 || seen[$1]++ {exit 1}{print $1}END{if(NR!=2)exit 1}' "$proof/parent/verify-dag.tsv" >settled
cut -d' ' -f1 "$d/parent.keys" |cmp - settled
sort -cu settled
sort -cu "$prior/gaps"
comm -12 "$prior/gaps" settled |cmp - settled
comm -23 "$prior/gaps" settled >gaps
"$w/check" --positions <gaps >positions
awk '{board[$2 FS $3 FS $4 FS $5]++;fen[$2 FS $3 FS $4 FS $5 FS $6 FS $7]++}
    END{print "OPEN",NR,length(board),length(fen)
        if(NR!=54 || length(board)!=22 || length(fen)!=24)exit 1}' positions
cmp gaps "$d/remaining"
touch COMPLETE

#!/usr/bin/env bash
# Called by replay.sh after the two verified subtrees have been rebuilt.
set -euo pipefail
export LC_ALL=C
unset JOIN_COUNTER JOIN_SKIP JOIN_LOG_SKIP JOIN_SELECT JOIN_MATERIAL JOIN_REOPEN
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
white=$(realpath "$2")
cd "$3"
c=c6/a.merged
h=nh6/merged
root=xc2c4b8c6
v=${root}b2b4c6b4d1a4b4a2a4a7
e=${v}a8a7a1a2a7a2c1b2a2b2e2e3
k=${e}b2d2e1d2
# Exactly the two alternatives on moves 4 and 7, and 12 shallow
# proofs starting after Black's eighth move. Exclude descendant searches.
gzip -dc "$d/../sweep.tsv.gz" | awk -v v="$v" -v e="$e" \
    '$1==v"a2c1" || $1==e"b2b1"' >trees
gzip -dc "$d/../dfpn.tsv.gz" | awk -v k="$k" \
    'index($1,k)==1 && length($1)==length(k)+4' >>trees
"$w/check" <trees >trees.signs
"$w/bits" <trees | cmp - trees.signs
awk '$2!=1{exit 1}END{if(NR!=14)exit 1}' trees.signs
for i in "$c" "$h"; do
    cmp "$i/verify.tsv" "$i/verifybits.tsv"
    cut -f1,2 "$i/verify.tsv" | cmp - "$i/manifest"
done
printf '%s\t1\n' "${k}c7c6" "${k}g8h6" | cmp - <(cat "$c/manifest" "$h/manifest")
cut -f1,2 trees.signs "$c/verify.tsv" "$h/verify.tsv" | sort >cuts
./edges <cuts | sort >route.tsv
# Independently enumerate the same replies from the mailbox positions.
cut -f1 route.tsv | sed 's/....$//' | sort -u >parents
[[ $(wc -l <parents) == 7 ]]
"$w/check" --positions <parents | "$w/expand" | cut -f1 | sort | cmp - <(cut -f1 route.tsv)
awk '$2=="verified"{print $1}' route.tsv | cmp - <(cut -f1 cuts)
awk '$2=="missing"{print $1}' route.tsv >open
printf '%s\n' "${k}b7b5" "${k}c7c5" | cmp - open
awk '{n[$2]++} END{if(NR!=24 || n["continue"]!=6 || n["verified"]!=16 || n["missing"]!=2)exit 1}' route.tsv
"$w/check" --positions <open >pending.tsv
# A partial proof is intentionally rejected by join. A successful exit,
# an invalid proof, a cycle or any other gap must fail this audit.
rc=0
"$white/join" "$root" /dev/null trees partial \
    "$c/manifest" "$c" "$h/manifest" "$h" >failures || rc=$?
[[ $rc == 2 && ! -e partial/1.dag ]]
awk -F '\t' '$2!="missing" || NF!=3{exit 1}{print $1"\t"$3}' failures | sort | cmp - pending.tsv
cat pending.tsv

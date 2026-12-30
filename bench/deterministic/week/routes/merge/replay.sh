#!/usr/bin/env bash
# No SQLite data or tablebase needed. Regenerate the complete cut first.
set -euo pipefail
export LC_ALL=C
unset JOIN_COUNTER JOIN_SELECT
[[ $# == 3 ]] || { echo "usage: replay.sh WEEK_TOOLS BIN NEW_DIR" >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$d/../..")
repo=$(realpath "$week/../../..")
w=$(realpath "$1")
b=$(realpath "$2")
mkdir "$3"
cd "$3"
x=$d/rank3
root=xc2c4b7b5c4b5d7d6d1c2
branch=${root}c8b7c2h7h8h7
e=${branch}e2e4
# Every live path ends with Black to move. The six keys fix all
# intervening Black choices, and White is free to play any legal move.
for m in f2f3h7h2h1h2b7f3e2f3 f2f3h7h2h1h2b7f3g1f3 g1f3h7h2h1h2b7f3e2f3 g1f3h7h2h1h2b7f3g2f3;do
    echo "$branch$m"
done >last4
awk -v k="$e" 'index($1,k)==1{print $1}' "$x/leaves" >egaps
[[ $(wc -l <egaps) == 2 ]]
sort egaps last4|cmp - "$x/pending"
"$b/siblings" "$root" parents <"$x/pending" |sort >expected
zstd -qdc "$x/proofs.zst"|"$b/trees" decode >proofs
"$w/check" <proofs >signs
"$w/bits" <proofs|cmp - signs
cut -f1 signs|sort|cmp - expected
sort signs|cmp - "$x/signed"
awk '$2!=1{exit 1}{s+=$3}END{if(NR!=129||s!=473834)exit 1}' signs
# Rebuild a working library and compile only the public paths. If the
# six gaps or sibling set are inconsistent this must fail.
"$w/book" replay.db add <proofs
awk '{print $1"\t0"}' "$x/pending" >graph
"$b/merge" replay.db "$root" black reconstructed graph >report
sort reconstructed/pending |cmp - "$x/pending"
"$w/check" <reconstructed/solved|sort|cmp - "$x/signed"
"$w/bits" <reconstructed/solved|sort|cmp - "$x/signed"
# Reject an illegal move and show that removing one proof creates a gap.
printf '%se1e8\t0\n' "$root" >bad
if "$b/merge" replay.db "$root" black illegal bad >/dev/null 2>&1;then exit 1;fi
awk 'NR!=1' proofs|"$w/book" minus.db add
"$b/merge" minus.db "$root" black missing graph >minus
[[ $(wc -l <missing/pending) == 7 ]]
# Complete the 5.e4 strategy with two DAGs. Check each graph as a
# standalone proof before joining and checking the parent.
g++ -O3 -std=c++23 -I"$repo" "$week/recovery/strike/ten-g3/pilot/ranks.cpp" -o ranks
mkdir pieces
for i in 1 2;do
    k=$(sed -n "${i}p" egaps)
    printf '%s\t1\n' "$k" >>manifest
    zstd -qdc "$x/child$i.zst"|./ranks decode black "$k" >"pieces/$i.dag"
done
for v in verify-dag verify-dag-bits;do
    "$w/$v" pieces <manifest|cmp - "$x/leaves"
done
awk -v k="$e" 'index($1,k)==1' proofs >inside
[[ $(wc -l <inside) == 109 ]]
"$w/join" "$e" manifest inside complete manifest pieces >missing-e4
[[ ! -s missing-e4 && -s complete/1.dag ]]
printf '%s\t1\n' "$e" >parent
for v in verify-dag verify-dag-bits;do
    "$w/$v" complete <parent|cmp - "$x/parent"
done
# Derive the remaining obligations again, with one whole DAG replacing
# all trees in the 5.e4 subtree.
"$b/siblings" "$root" later <last4|sort >final-expected
awk -v k="$e" 'index($1,k)!=1{print $1} END{print k}' signs|sort|cmp - final-expected
"$w/join" "$root" last4 proofs partial parent complete >residual
[[ ! -e partial/1.dag ]]
cut -f1 residual|sort|cmp - last4
echo "PASS 129 sibling trees, two DAGs, Black wins 5.e4, four histories still open"

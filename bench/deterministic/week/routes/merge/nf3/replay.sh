#!/usr/bin/env bash
# Offline replay only. No tables, SQL database, solver or GPU needed.
set -euo pipefail
export LC_ALL=C
unset JOIN_SELECT JOIN_COUNTER
[[ $# == 3 ]] || { echo 'usage: replay.sh WEEK_TOOLS MERGE_BIN NEW_DIR' >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$d/../../..")
repo=$(realpath "$week/../../..")
w=$(realpath "$1")
b=$(realpath "$2")
mkdir "$3"
cd "$3"
root=xc2c4b7b5c4b5d7d6d1c2c8b7c2h7h8h7g1f3
[[ $(wc -l <"$d/targets") == 16 ]]
"$b/siblings" "$root" parents <"$d/targets" | sort >expected
trees() {
    zstd -qdc "$d/$1.zst" | "$b/trees" decode >"$1"
    "$w/check" <"$1" >"$1.checked"
    "$w/bits" <"$1" | cmp - "$1.checked"
    awk -v n="$2" -v s="$3" '$2!=1{exit 1} {s-=$3} END{if(NR!=n || s!=0) exit 1}' "$1.checked"
}
trees support 310 222823
cut -f1 support.checked | sort | cmp - expected
trees f5 109 5302
# The manifest fixes the input history to every verifier.
g++ -O3 -std=c++23 -I"$repo" "$week/recovery/strike/ten-g3/pilot/ranks.cpp" -o ranks
mkdir pieces side
awk '{print $1"\t1"}' "$d/wins" >manifest
[[ $(wc -l <manifest) == 7 ]]
head -2 manifest | cut -f1 | cmp - <(head -2 "$d/targets")
for i in {1..7}; do
    key=$(sed -n "$i"p manifest | cut -f1)
    zstd -qdc "$d/$i.zst" | ./ranks decode black "$key" >"pieces/$i.dag"
    if (( i>2 )); then ln "pieces/$i.dag" "side/$((i-2)).dag"; fi
done
both() {
    for v in verify-dag verify-dag-bits; do
        "$w/$v" "$1" <"$2" | cmp - "$3"
    done
}
both pieces manifest "$d/wins"

# Ascend from the two move-16 wins to the highest completed branch.
na3=$root'h7h2h1h2b7f3e2f3b8c6b5c6e7e6h2h6g8h6b1a3'
head -2 manifest >top
"$w/join" "$na3" "$d/targets" support complete top pieces >holes
[[ ! -s holes && -s complete/1.dag ]]
printf '%s\t1\n' "$na3" >parent
both complete parent "$d/na3"

# Replace that entire branch with its single verified parent. Reject
# missing or surplus White replies, even if they fall outside that branch.
awk -v k="$na3" 'index($1,k)!=1' support >outside
tail -n +3 "$d/targets" >left
"$w/join" "$root" "$d/targets" outside pending parent complete >residual
[[ ! -e pending/1.dag ]]
cut -f1 residual | sort | cmp - <(sort left)
awk -v k="$root" 'index($1,k"h7h2h1h2b7f3e2f3")==1 {e++}
    index($1,k"h7h2h1h2b7f3g2f3")==1 {g++}
    END {if(e!=3 || g!=11 || NR!=14) exit 1}' residual

# A second, nested partial strategy. Use exactly the same strategy at
# transpositions and replay each completed move-17 branch independently.
tail -n +3 manifest >side.m
r=$(sed -n 9p "$d/targets")
[[ $r == "$root"h7h2h1h2b7f3g2f3b8c6b5c6e7e6h2h6g8h6b1a3d8c8a3b5c8a6b5c7a6c6c7a8c6f3e2f3e8d8a8c7d8c7b2b4 ]]
f=$r'f7f5'
export JOIN_SELECT=1
"$w/join" "$r" "$d/f5.paths" f5 attempt side.m side >missing
[[ ! -e attempt/1.dag && $(wc -l <missing) == 12 ]]
cmp missing "$d/f5.gaps"
echo "$f" | "$w/check" --positions | "$w/expand" | cut -f1 >choices
"$w/join" --forest "$r" "$d/f5.paths" f5 forest side.m side <choices >arms
awk -v f="$f" '($2==0 && $1==f"e1e2" && $3==9){e++;next}
    ($2==0 && $1==f"b4b5" && $3==12){b++;next}
    $2!=1||$3!=0 {exit 1}
    END{if(NR!=18 || e!=1 || b!=1) exit 1}' arms
"$w/verify-dag" forest <arms >accepted
"$w/verify-dag-bits" forest <arms | cmp - accepted
awk '$2!=1{exit 1}END{if(NR!=16)exit 1}' accepted
# The two orders reach the same board with a fresh clock after bxa6.
printf '%s\n' "$f"e1e2f5f4b4b5a7a6b5a6 "$f"b4b5f5f4e1e2a7a6b5a6 \
    | "$w/check" --positions | cut -f2 | sort -u >transposed
[[ $(wc -l <transposed) == 1 ]]
echo 'PASS Black wins 10.Na3. The 5.Nf3 plan has 14 pending positions.'
echo 'PASS 16/18 Black wins after 16...f5. 17.Ke2 and 17.b5 remain open.'

#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
zstd -dcq "$p/proofs.zst" >"$out/proofs"
zstd -dcq "$p/siblings.zst" >"$out/siblings"
zstd -dcq "$p/extension.zst" >"$out/extension"
for solver in check bits;do
    "$w/$solver" <"$out/proofs" |cmp - "$p/sign.tsv"
    "$w/$solver" <"$out/siblings" |cmp - "$p/siblings.sign"
    "$w/$solver" <"$out/extension" |cmp - "$p/extension.sign"
done
cat "$p/sign.tsv" "$p/siblings.sign" "$p/extension.sign" >"$out/sign"
awk '$2!=1 || seen[$1]++ {exit 1}
     {n+=$3}
     END{if(NR!=95 || n!=179758)exit 1; print NR,"trees",n,"nodes"}' "$out/sign"
g3=$(cat "$p/root")
a="${g3}g5d2"
b="${a}e1d2d7c6"
c="${b}a1a2c6b6"
d="${c}f1h3"
nc8="${b}a1a2g8e7e2e3c6b5c4b5c8a6b5a6h8b8f1b5b8b5d2c3b5b7a6b7e6e5b7a8be5e4a8e4e7c8"
awk -v k="$nc8" '$1==k && $2==1 && $3==65346 {found++} END {exit found!=1}' "$out/sign"
check_moves(){
    local key=$1
    shift
    printf '%s\n' "$key" |"$w/check" --positions |"$w/expand" |cut -f1 |sort >"$out/legal"
    awk 'NR==FNR {ok[$1]++;next} !ok[$1]' "$out/sign" "$out/legal" >"$out/missing"
    printf '%s\n' "$@" |sort |cmp - "$out/missing"
    printf '%s legal moves. The following replies remain outside the verified set.\n' "$(wc -l <"$out/legal")"
    cat "$out/missing"
}
check_moves "$a" "${a}e1d2"
check_moves "$b" "${b}a1a2"
check_moves "$c" "${c}f1h3"
check_moves "$d" "${d}b6b5" "${d}e6e5"
v14=${d}b6b5c4b5
v16=${v14}e6e5h3c8a8c8b5b6
v17=${v16}a7b6g1h3
check_moves "$v14" "${v14}e6e5"
check_moves "$v16" "${v16}a7b6"
check_moves "$v17" "${v17}c8f8" "${v17}g8e7"

#!/usr/bin/env bash
# Prepare an independent local checkpoint for the assigned eighth moves.
set -euo pipefail
export LC_ALL=C
umask 077
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
result=$(realpath "$2")
dest=$(realpath -m "$3")
rank=$4
root=xc2c4b8c6
q=d1c2f7f5c2f5b7b5f5b5d7d6b5c6d6d5c4d5d8d5
case $rank in
    0) moves=("${q}c6e8d5a2a1a2c8h3");;
    1) moves=("${q}c6e8d5a2a1a2e7e5" "${q}c6c7d5d2c1d2");;
    2) moves=("${q}c6e8d5a2a1a2g7g5");;
    3) moves=("${q}c6c7d5a2a1a2"{a8b8,c8a6,e8d7});;
    *) exit 2 ;;
esac
mkdir "$dest"
cd "$dest"
printf '%s\n' "${moves[@]}" >tracks
printf 'xc2c4b8c6%s\n' "${moves[@]}" |"$w/check" --positions >positions
"$w/book" checked.db check
bash "$p/share.sh" "$w" "$result" "$dest/checked.db"
for m in "${moves[@]}";do
    k=$root$m
    mkdir "$k"
    awk -v k="$k" 'index($1,k)==1{print $1,0}' "$result/searched" "$result/all.sign" |
        sort -u >"$k/black.plan"
done
touch PREPARED

#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIR' >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2"
cd "$2"
k=$(cat "$d/key")
test "$k" = xc2c4b8c6b2b4c6b4d1a4b4a2a4a7a8a7a1a2a7a2c1b2a2b2e2e3b2d2e1d2c7c5d2c3d8c7b1a3c7h2h1h2d7d5h2h7h8h7c4d5c5c4c3c4h7h3g1h3c8h3g2h3e8d8a3b1g8h6d5d6e7d6c4b4d8d7
moves(){
    printf '%s\n' "$1" | "$w/check" --positions | "$w/expand" | cut -f1 | sort
}
a=${k}f1a6b7a6
b=${k}b4c5d6c5
test "$(moves "${k}f1a6")" = "$a"
test "$(moves "${k}b4c5")" = "$b"
moves "$k" >legal20
moves "$a" >legal-a
moves "$b" >legal-b
test "$(wc -l <legal20)" = 21
test "$(wc -l <legal-a)" = 15
test "$(wc -l <legal-b)" = 13

zstd -qdc "$d/short.zst" >trees
for v in check bits;do "$w/$v" <trees >"$v.tsv";done
cmp check.tsv bits.tsv
awk -F '\t' 'NF!=3||$2!=1||++keys[$1]>1{bad=1} END{exit (bad||NR!=34)}' check.tsv
cut -f1 trees |cmp - <(cut -f1 check.tsv)
{
    grep -vE '(b4c5|f1a6)$' legal20
    grep -E '(b1c3|e3e4|b4a5)$' legal-a
    grep -v 'f1a6$' legal-b
} |sort |cmp - <(cut -f1 trees|sort)
grep -vE '(b1c3|e3e4|b4a5|b4c5|b4b5)$' legal-a >gaps
test "$(wc -l <gaps)" = 10

mkdir leaf cuts
zstd -qdc "$d/ba6.zst" >leaf/1.dag
test "$(head -1 leaf/1.dag)" = b7a6
printf '%s\t1\n' "${b}f1a6" >leaf/manifest
awk -v key="$b" 'index($1,key)==1' trees >siblings
"$w/join" "${k}b4c5" /dev/null siblings parent leaf/manifest leaf >missing
test ! -s missing
ln parent/1.dag cuts/1.dag
# Swapping Kc5 and Ba6 swaps the final recapture. Try the same
# continuation under that second history, then check every move.
{ echo d6c5; tail -n +2 leaf/1.dag; } >cuts/2.dag
zstd -qdc "$d/kb5.zst" >cuts/3.dag
printf '%s\t1\n' "${k}b4c5" "${a}b4c5" "${a}b4b5" >cuts/manifest
for v in verify-dag verify-dag-bits;do
    "$w/$v" cuts <cuts/manifest >"$v.tsv"
    cmp "$v.tsv" "$d/checked.tsv"
    cut -f1,2 "$v.tsv" |cmp - cuts/manifest
done
echo '20/21 White moves lose after 19...Kd7. After 20.Ba6 bxa6, 5/15 lose and ten remain open.'

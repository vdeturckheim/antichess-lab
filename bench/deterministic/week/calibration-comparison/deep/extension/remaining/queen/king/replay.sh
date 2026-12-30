#!/usr/bin/env bash
# Replay every checked history, regenerate the fixed continuation and count its holes.
set -euo pipefail
export LC_ALL=C
unset JOIN_COUNTER JOIN_SKIP JOIN_LOG_SKIP JOIN_SELECT JOIN_MATERIAL JOIN_REOPEN
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIRECTORY' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=$(cd "$d/../../../../../.." && pwd)
w=$(realpath "$1")
mkdir "$2";cd "$2"
white=${WHITE_DAG_BIN:-$w/white}
if [[ ! -x "$white/verifybits" ]];then
    white=$PWD/white-tools
    bash "$week/recovery/pawn/nh4/build.sh" "$w" "$white"
fi

# All positions below are exact prefixes from the ordinary initial board.
base=xc2c4b7b5c4b5d7d6g2g4c8g4d1c2g4e2e1e2
n=${base}b8d7
b=${n}c2c7d8c7a2a4c7c1b5b6
p=${b}a7b6
q=${b}c1b2b6a7
r=${q}a8a7a1a2
a=${r}a7a4a2a4
y=${a}b2d2e2d2
leaf=${p}g1f3c1b2h2h4b2d2b1d2a8a4a1a4g7g5h4g5h7h6h1h6h8h6g5h6f8h6a4a5h6d2e2d2b6a5f3e5d6e5f2f4e5f4

for f in stem replies follow; do
    zstd -qdc "$d/$f.zst" >"$f"
    "$w/check" <"$f" >"$f.tsv"
    "$w/bits" <"$f" |cmp - "$f.tsv"
    cmp "$f.tsv" "$d/$f.tsv"
    awk 'NF!=3||$2!=1||seen[$1]++{exit 1}' "$f.tsv"
done

mkdir seed
zstd -qdc "$d/f4.zst" >seed/1.dag
printf '%s\t1\n' "$leaf" >seed/manifest
printf '%s\n' "$leaf" "${p}g1f3c1b2h2h4a8a4a1a4b2d2b1d2" >plan
"$white/join" "$p" plan stem merged seed/manifest seed >missing
test ! -s missing
printf '%s\t1\n' "$p" >merged/manifest
for s in seed merged;do
    for v in verify verifybits;do
        "$white/$v" "$s" <"$s/manifest" >"$s/$v.tsv"
    done
    cmp "$s/verify.tsv" "$s/verifybits.tsv"
    cut -f1,2 "$s/verify.tsv" |cmp - "$s/manifest"
done
cat seed/verify.tsv merged/verify.tsv |cmp - "$d/results.tsv"

expand(){ "$w/check" --positions |"$w/expand" |cut -f1 |sort; }
echo "${n}c2c7" |expand |cmp - <(echo "${n}c2c7d8c7")
echo "${n}c2c7d8c7a2a4" |expand |cmp - <(echo "${n}c2c7d8c7a2a4c7c1")
{ echo "$p";cut -f1 replies.tsv; } |sort >settled
# Four outstanding replies on the spine are expanded at the next White choice.
printf '%s\n' "${b}c1b2" "${q}a8a7" "${r}a7a4" "${a}b2d2" |sort >continued
printf '%s\n' "$b" "$q" "$r" "$a" "$y" |expand >all
cat settled continued "$d/open" |sort |cmp - all
for k in "$b" "$q" "$r" "$a" "$y";do
    echo "$k" |expand >legal
    comm -12 settled legal >won
    printf '%s\t%s/%s\n' "$k" "$(wc -l <won)" "$(wc -l <legal)"
done
comm -12 legal "$d/open" |cmp - "$d/open"
printf '%s\n' "${y}d7b8g1f3" "${y}e7e6b1c3" "${y}e7e6g1f3" |expand >deeper
{ cut -f1 follow.tsv;cat "$d/follow-open"; } |sort |cmp - deeper
test "$(wc -l <follow.tsv)" = 48
test "$(wc -l <"$d/follow-open")" = 6
for k in "${y}d7b8g1f3" "${y}e7e6b1c3" "${y}e7e6g1f3";do
    echo "$k" |expand >legal
    comm -12 <(cut -f1 follow.tsv|sort) legal >won
    printf '%s\t%s/%s\n' "$k" "$(wc -l <won)" "$(wc -l <legal)"
done
bash "$d/a6/replay.sh" "$w" "$white" a6
touch VERIFIED

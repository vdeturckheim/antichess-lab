#!/usr/bin/env bash
# Verify each conditional White victory. The coverage rows deliberately overlap.
set -euo pipefail
export LC_ALL=C
unset JOIN_COUNTER JOIN_SKIP JOIN_LOG_SKIP JOIN_SELECT JOIN_MATERIAL JOIN_REOPEN
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=$(cd "$d/../../../../../../.." && pwd)
w=$(realpath "$1")
mkdir "$2";cd "$2"
white=${WHITE_DAG_BIN:-$w/white}
if [[ ! -x "$white/verifybits" ]];then
    white=$PWD/white-tools
    bash "$week/recovery/pawn/nh4/build.sh" "$w" "$white"
fi

# Exact prefixes through 12.Kxd2. The last four bytes are the most recent ply.
k=xc2c4b7b5c4b5d7d6g2g4c8g4d1c2g4e2e1e2b8d7c2c7d8c7a2a4c7c1b5b6c1b2b6a7a8a7a1a2a7a4a2a4b2d2e2d2
n=${k}d7b8g1f3
a=${n}g7g5f3g5
b=${a}h7h6g5f7e8f7h1g1
e=${k}e7e6g1f3
c=${e}g7g5f3g5
d1=${c}h7h6g5e6f7e6b1c3
d2=${c}h7h6g5f7e8f7h1g1
f=${k}g7g6g1f3
roots=("$n" "$a" "$b" "$e" "$c" "$d1" "$d2" "${k}g7g6f1e2" "$f" "${f}g6g5f3g5")

for s in base extra sibs follow;do
    from=$d
    [[ $s != follow ]] || from=$d/..
    zstd -qdc "$from/$s.zst" >"$s"
    "$w/check" <"$s" >"$s.tsv"
    "$w/bits" <"$s" |cmp - "$s.tsv"
    cmp "$s.tsv" "$from/$s.tsv"
    awk 'NF!=3||$2!=1||seen[$1]++{exit 1}' "$s.tsv"
done

# 16...e6. A single policy represents 23...Kxh6 after either 22...Kg7 or ...Kh7.
root=${b}e7e6
branch=${root}g1g8f7g8b1c3e6e5f1a6b8a6a4a6f8g7a6d6g7f6d6f6
mkdir seed other
zstd -qdc "$d/seed.zst" >seed/1.dag
ln seed/1.dag seed/2.dag
printf '%s\n' "${branch}g8g7f6h6g7h6" "${branch}g8h7f6h6h7h6" >plan
awk '{print $1"\t1"}' plan >seed/manifest
"$white/join" "$root" plan sibs merged seed/manifest seed >missing
test ! -s missing
printf '%s\t1\n' "$root" >merged/manifest
# Early ...e6 plus late ...Nb8 changes both clock and history. Require a new replay.
ln merged/1.dag other/1.dag
printf '%s\t1\n' "${d2}d7b8" >other/manifest
for s in seed merged other;do
    for v in verify verifybits;do
        "$white/$v" "$s" <"$s/manifest" >"$s/$v.tsv"
    done
    cmp "$s/verify.tsv" "$s/verifybits.tsv"
    cut -f1,2 "$s/verify.tsv" |cmp - "$s/manifest"
done
cat seed/verify.tsv merged/verify.tsv other/verify.tsv |cmp - "$d/results.tsv"

expand(){ "$w/check" --positions |"$w/expand" |cut -f1 |sort; }
for forced in "$a" "$c" "${f}g6g5f3g5" "${a}h7h6g5f7" "${a}h7h6g5f7e8f7";do
    echo "${forced%????}" |expand |cmp - <(echo "$forced")
done
echo "${c}h7h6" |expand |cmp - <(printf '%s\n' "${c}h7h6g5e6" "${c}h7h6g5f7")

# Only use the prior 13.Nf3 rows. Different White choices are separate experiments.
{
    awk -v p="$n" -v q="$e" 'index($1,p)==1||index($1,q)==1{print $1}' follow.tsv
    cut -f1 base.tsv extra.tsv merged/manifest other/manifest
} |sort >won
printf '%s\n' "${roots[@]}" |expand >all
comm -23 all won >missing
cat won missing |sort |cmp - all
for r in "${roots[@]}";do
    echo "$r" |expand >legal
    printf '%s\t%s\t%s\n' "$r" "$(comm -12 won legal |wc -l)" "$(wc -l <legal)"
done |tee coverage.tsv
cmp "$d/open" missing
cmp "$d/coverage.tsv" coverage.tsv
bash "$d/counters/replay.sh" "$w" counters
touch VERIFIED

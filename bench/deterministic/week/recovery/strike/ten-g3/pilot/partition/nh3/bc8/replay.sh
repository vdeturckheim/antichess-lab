#!/usr/bin/env bash
# Recreate both cuts and check the complete strategy, then count move 18.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIRECTORY' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
p=$(realpath "$d/../..")
repo=$(realpath "$p/../../../../../../../..")
w=$(realpath "$1")
mkdir "$2";cd "$2"
"${CXX:-g++}" -O3 -I"$repo" -std=c++23 "$p/partition.cpp" -o partition
root=$(cut -f1 "$d/../bb5.sign")
[[ $root == *g1h3h5h3g2h3e8d8a6b5 ]]
root=${root%a6b5}
key=${root}a6c8
zstd -qdc "$d/plan.zst" >plan
./partition "$root" black 420 4 <plan >all
awk -v k="$key" 'index($2,k)==1' all >jobs
cmp "$d/jobs" jobs
for trial in h3 r3 r5;do
    for i in {0..3};do
        r=rank$i
        src=$d/$r/$trial
        bash "$p/unpack.sh" "$src/index" "$src/archive.zst" "$trial/$r"
    done
done
cmp "$d/retry.tsv" "$d/rank2/sign"
cp "$d/retry.zst" r3/rank3/22.zst
printf '22\t%s\n' "$(cat "$d/retry.tsv")" >>r3/rank3/index
for n in 3 5;do
    read -r rank child sign mass < <(sed -n "${n}p" jobs)
    grep "^$child" plan |./partition "$child" black 24 4 >deep$n
    cmp deep$n "$d/deep$n"
    bash "$p/merge.sh" "$w" black "$child" "$sign" "deep$n" "r$n" "child$n" >>children.tsv
    r=h3/rank$rank
    test ! -f "$r/$n.zst"
    printf '%s\t%s\n' "$n" "$(cat "child$n/sign")" >>"$r/index"
    zstd -qc "child$n/parent/1.dag" >"$r/$n.zst"
done
bash "$p/merge.sh" "$w" black "$key" 1 jobs h3 complete >sign
bash "$d/../replay.sh" "$w" before >history
cat before/won <(cut -f1 sign) |sort -u >won
comm -23 before/legal won >open
cat won open |sort |cmp - before/legal
test "$(wc -l <won)" == 11
if [[ -e "$d/result.tsv" ]];then
    cmp "$d/result.tsv" sign
    cmp "$d/children.tsv" children.tsv
    cmp "$d/open" open
fi
cat sign
echo '11/15'
cat open
touch VERIFIED

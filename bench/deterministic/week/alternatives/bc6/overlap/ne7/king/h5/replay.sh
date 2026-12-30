#!/usr/bin/env bash
# Verify complete certificates first. Audit the table search separately.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIRECTORY' >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2"
white=${WHITE_DAG_BIN:-$w/white}
if [[ ! -x $white/verifybits ]]; then
    white=$(realpath "$2")/white
    bash "$d/../../../../../../recovery/pawn/nh4/build.sh" "$w" "$white"
fi
white=$(realpath "$white")
cd "$2"
moves(){ "$w/check" --positions | "$w/expand" | cut -f1 | sort; }
origin=$(awk '$1~/f8b4c2b4h8b8$/ {print $1}' "$d/../open.tsv")
[[ -n $origin ]]
root=$(cat "$d/root")
[[ $root == "${origin}a7b8kh7h5" ]]
p=${root}g3g4h5g4h2h3g4h3
target=${p}h1h3
n=$(("${#target}" + 4))
moves <<<"${root}g3g4" | cmp - <(echo "${root}g3g4h5g4")
moves <<<"${p%????}" | cmp - <(echo "$p")
moves <<<"$p" | cmp - <(printf '%s\n' "${p}g1h3" "$target")
moves <<<"$target" >legal
tail -n+2 "$d/pilot.tsv" | cut -f1 | sort | cmp - legal
[[ $(wc -l <legal) == 10 ]]
zstd -qdc "$d/other.zst" >other
"$w/check" <other >other.sign
"$w/bits" <other | cmp - other.sign
cmp other.sign "$d/other.tsv"
awk -v k="${origin}a7b8nf7e6" -v p="${p}g1h3" '
    $1==k && $2==1{++win;next}
    index($1,p)==1 && $2==-1{++loss;next}
    {exit 1}
    END{if (win!=1 || loss!=5) exit 1}' other.sign
mkdir dags
i=0
while read -r key sign rest; do
    [[ $sign == 1 ]]
    i=$((i+1))
    zstd -qdc "$d/$i.dag.zst" >"dags/$i.dag"
done <"$d/sign.tsv"
cut -f1,2 "$d/sign.tsv" >dags/manifest
for v in verify verifybits; do
    "$white/$v" dags <dags/manifest >dags/$v
    cmp dags/$v "$d/sign.tsv"
done
cut -f1 dags/verify | sort >verified
comm -23 legal verified >open
cmp open "$d/open"
echo "Verified White results after 28.Rxh3"
comm -12 legal verified
source "$d/plan.sh"
echo "Search-only plan contains $(wc -l <leaves) unexpanded table exits"
# A partial join must stop at the expected gap list. Exclude the
# earlier ...Ke6 certificate as that precedes this root.
unset JOIN_COUNTER JOIN_SKIP JOIN_LOG_SKIP JOIN_SELECT JOIN_MATERIAL JOIN_REOPEN
mkdir branch
tail -n+2 dags/manifest >branch/manifest
for ((j=2;j<=i;j++)); do
    ln "dags/$j.dag" "branch/$((j-1)).dag"
done
rc=0
"$white/join" "$root" /dev/null /dev/null trial branch/manifest branch >gaps || rc=$?
[[ $rc == 2 && ! -e trial/1.dag ]]
sort gaps | cmp - "$d/pending.tsv"

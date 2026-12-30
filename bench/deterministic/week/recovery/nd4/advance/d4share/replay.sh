#!/usr/bin/env bash
# Compare both donor directions and a recursive choice at each White branch.
# All outputs are private to a fresh directory. No node or book is trusted.
set -euo pipefail
export LC_ALL=C
umask 077
[[ $# == 2 || $# == 3 ]] || { echo "usage: replay.sh BIN NEW_OUTPUT [FROZEN_CUT]" >&2;exit 2; }
here=$(cd "$(dirname "$0")" && pwd)
repo=${REPO_ROOT:-$(cd "$here/../../../../../../.." && pwd)}
w=$(realpath "$1")
unset REPAIR_EXPORT PRIOR_GRAPH NOMINATIONS
root=xc2c4b8c6d2d4c6d4d1d4g7g5c1g5
mkdir "$2"
out=$(realpath "$2")
if [[ $# == 3 ]];then
    input=$(realpath "$3")
else
    input=$out/frozen
    mkdir "$input"
    for name in support.tsv gaps paths;do
        zstd -qdc "$here/$name.zst" >"$input/$name"
    done
fi
cd "$out"
"${CXX:-g++}" -std=c++23 -O3 -I"$repo" "$here/weave.cpp" -o weave
printf '%s\n' "${root}a7a6"{d4d7e8d7g5e7g8e7,g5e7g8e7d4d7e8d7} | "$w/check" --positions >pair
awk -F '\t' 'NF!=2 || $2!="r1bq1b1r/1ppknp1p/p7/8/2P5/8/PP2PPPP/RN2KBNR w - - 0 7"{exit 1} END{if(NR!=2)exit 1}' pair
./weave "$input" . >cuts.tsv
sort "$input/gaps" |cmp - <(sort baseline/gaps)
sort "$input/support.tsv" |cmp - <(sort baseline/support.tsv)
printf 'mode\twitnesses\tnodes\thistories\tFENs\trows\n' >summary.tsv
for mode in baseline queen bishop mixed;do
    (
        cd "$mode"
        "$w/check" <support.tsv >signs
        "$w/bits" <support.tsv |cmp - signs
        awk 'NF!=3||$2!=1||$3<1{exit 1}END{if(!NR)exit 1}' signs
        "$w/book" index.db add <support.tsv
        PRIOR_GRAPH="$PWD/paths" "$w/repair" index.db "$root" black 0 1 16 1 restored
        [[ ! -s restored/win.tsv ]]
        sort gaps|cmp - <(sort restored/gaps)
        "$w/check" --positions <gaps >positions
        # FEN is only for scheduling. Neither the quiet clock nor move
        # number is stripped. Keep every original history for verification.
        : >aliases.tsv
        awk -F '\t' 'NF!=2||seen[$1]++{exit 1}
            $2 in rep {print rep[$2]"\t"$1 >>"aliases.tsv";next}
            {rep[$2]=$1;print $1}' positions >queue
        [[ $(wc -l <positions) == $(wc -l <gaps) ]]
        cat queue <(cut -f2 aliases.tsv)|sort|cmp - <(sort gaps)
        printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$mode" "$(wc -l <signs)" \
            "$(awk '{n+=$3} END{print n}' signs)" "$(wc -l <gaps)" \
            "$(wc -l <queue)" "$(wc -l <paths)" >>../summary.tsv
    )
done
if [[ $# == 2 ]];then
    cmp "$here/summary.tsv" summary.tsv
    cmp "$here/cuts.tsv" cuts.tsv
fi
cat cuts.tsv summary.tsv
echo "OPEN"
touch COMPLETE

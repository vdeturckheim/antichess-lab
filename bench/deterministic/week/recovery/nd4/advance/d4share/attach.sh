#!/usr/bin/env bash
# Replay a batch of newly solved exact histories and attempt to transport
# them to the other gaps. The original book and plan are never modified.
set -euo pipefail
export LC_ALL=C
umask 077
[[ $# == 4 ]] || { echo 'usage: attach.sh BIN REPLAY_DIR ADDITIONS.tsv NEW_OUTPUT' >&2;exit 2; }
w=$(realpath "$1")
src=$(realpath "$2")
new=$(realpath "$3")
[[ -f $src/COMPLETE && -s $new ]]
mkdir "$4"
cd "$4"
unset REPAIR_EXPORT PRIOR_GRAPH NOMINATIONS
root=xc2c4b8c6d2d4c6d4d1d4g7g5c1g5
check(){
    "$w/check" <"$1" >"$2"
    "$w/bits" <"$1"|cmp - "$2"
}
p=$src/mixed
check "$p/support.tsv" support.signs
"$w/book" private.db add <"$p/support.tsv"
check "$new" additions.signs
awk 'FILENAME==ARGV[1]{allow[$1]=1;next}
    !($1 in allow)||seen[$1]++{exit 1}' "$p/gaps" additions.signs
"$w/book" private.db add <"$new"
"$w/book" private.db probe <"$p/gaps" >hits.tsv
check hits.tsv hits.signs
# A shared FEN is merely a chance to reuse a strategy. Verify every
# history independently, including those with a different repetition path.
PRIOR_GRAPH=$p/paths "$w/repair" private.db "$root" black 0 1 16 1 result
if [[ -s result/win.tsv ]];then
    check result/win.tsv result/sign
    awk -v k="$root" 'NF!=3 || $1!=k || ($2!=1 && $2!=-1){exit 1} END{if(NR!=1)exit 1}' result/sign
    gzip -nc result/win.tsv >verdict.gz
    cat result/sign
else
    "$w/check" --positions <result/gaps >positions
    awk -F '\t' '!seen[$2]++{print $1}' positions >queue
    printf 'OPEN\t%s\t%s\t%s\t%s\n' "$(wc -l <additions.signs)" \
        "$(wc -l <hits.signs)" "$(wc -l <result/gaps)" "$(wc -l <queue)"
fi
touch COMPLETE

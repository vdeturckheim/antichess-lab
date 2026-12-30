#!/usr/bin/env bash
# Run inside the fresh directory prepared by replay.sh.
set -euo pipefail
export LC_ALL=C
unset JOIN_SELECT JOIN_REOPEN JOIN_COUNTER JOIN_SKIP JOIN_LOG_SKIP JOIN_MATERIAL
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
week=$(cd "$d/../.." && pwd)
white=${WHITE_DAG_BIN:-$w/white}
if [[ ! -x $white/verifybits ]];then
    white=$PWD/white-tools
    bash "$week/recovery/pawn/nh4/build.sh" "$w" "$white"
fi
white=$(realpath "$white")
bash "$d/multi.sh" "$white" "$week"
mkdir king
zstd -dcq "$d/king.zst" >king/1.dag
{ cat "$d/king";sed 's/$/e2e1k/' first/paths second/paths; } >king/keys
test "$(wc -l <king/keys)" = 141
# Fail if a legal king promotion ends on a different board.
sed 's/f4e3e2e1k$/f4d2e2e1k/' "$d/king" >wrong
cat "$d/king" wrong |"$w/check" --positions >test.fen
test "$(cut -f2 test.fen|sort -u|wc -l)" = 2
cat "$d/king" wrong >mixed
for v in verify verifybits;do
    if "./multi-$v" king/1.dag <mixed >unexpected 2>"mixed.$v"; then exit 1;fi
done
run_pair(){
    local mode=$1 dir=$2
    local jobs=()
    for v in verify verifybits;do
        if [[ $mode == shared ]];then
            "./multi-$v" "$dir/1.dag" <"$dir/keys" >"$dir/$v.tsv" &
        else
            "$white/$v" "$dir" <"$dir/manifest" >"$dir/$v.tsv" &
        fi
        jobs+=("$!")
    done
    for pid in "${jobs[@]}";do wait "$pid";done
    cmp "$dir/verify.tsv" "$dir/verifybits.tsv"
}
run_pair shared king
cut -f1 king/verify.tsv |cmp - king/keys
head -n1 king/verify.tsv|cmp - "$d/king.sign"
awk -F '\t' 'NF!=6||$2!=1{exit 1} END{if(NR!=141)exit 1}' king/verify.tsv
echo 'All 140 king promotion histories and the discovery prefix passed both checks.'
# Build the actual parent with the ordinary joiner. The generated stream
# is only a proposal until both ordinary checkers accept both histories.
root=$(head -n1 orders|cut -f1)a7a5
other=$(tail -n1 orders|cut -f1)a7a5
grep "^$root" first/paths >a5.paths
grep -h "^$root" first/library first/leaves >a5.trees
printf '%s\t1\n' "$(cat "$d/king")" >king/manifest
"$white/join" "$root" a5.paths a5.trees a5 king/manifest king >a5.pending
test ! -s a5.pending
test -s a5/1.dag
ln a5/1.dag a5/2.dag
printf '%s\t1\n' "$root" "$other" >a5/manifest
run_pair ordinary a5
{ cat "$d/a5.sign";sed "s/^$root/$other/" "$d/a5.sign"; } >expected
cmp a5/verify.tsv expected
cut -f1,2 a5/verify.tsv|cmp - a5/manifest
echo '21...a5 loses on both capture orders. Seven verified White wins and four unresolved choices after 21.dxe6.'

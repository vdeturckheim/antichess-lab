#!/usr/bin/env bash
# Replay certificates first. The schedule comparison is optional and slower.
set -euo pipefail
export LC_ALL=C JOIN_SELECT=1 JOIN_COUNTER=1
unset JOIN_MATERIAL JOIN_REOPEN JOIN_SKIP JOIN_LOG_SKIP WDL WDL_PIECES
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2"
cd "$2"
mkdir dag
zstd -qdc "$p/forest.zst" |awk -F '\t' '
    NF!=2 || seen[$1]++ || $2 !~ /^[a-h1-8qnrkb ]+$/ {exit 1}
    {f="dag/"NR".dag"; gsub(/ /,"\n",$2);print $2 >f;close(f);print $1"\t1"}
    END{if(NR!=72)exit 1}' >roots
"$w/verify-dag" dag <roots >sign
"$w/verify-dag-bits" dag <roots |cmp - sign
cmp "$p/sign" sign
dual(){
    "$w/check" <"$1" >"$1.sign"
    "$w/bits" <"$1" |cmp - "$1.sign"
}
if "$w/verify-dag" dag --unfold 1 <roots >rejected 2>reason;then exit 1;fi
grep -qx 'unfold limit' reason
"$w/verify-dag" dag --unfold 100000 <roots >unfolded
dual unfolded
cut -f1-3 sign |cmp - unfolded.sign
cp "$p/composed" .
dual composed
cmp "$p/composed.sign" composed.sign
bash "$p/../../bridge/replay-runs.sh" "$w" "$p/runs" 8914 5569 checked
cp checked/batches batches
awk '!s[$1]++' unfolded composed batches >library
dual library
"$w/book" test.db add <library
"$w/book" test.db check
cut -f1 library |"$w/book" test.db probe >roundtrip
dual roundtrip
cut -f1,2 library.sign >wanted
cut -f1,2 roundtrip.sign |cmp - wanted
key=$(cut -f1 "$p/live.gap")
alt=$(cut -f1 "$p/turn2.gap")
x=${key:0:77}
children(){ "$w/check" --positions |"$w/expand"|cut -f1 |sort -u; }
# Regenerate all choices at each reported fork. Each line in 'sign'
# starts at Black to play and each reply in 'composed' at White to play.
split(){
    local root=$1 total=$2 covered=$3 list=$4
    echo "$root"|children >legal
    awk '$2!=1{exit 1}{print $1}' "$list"|sort -u >solved
    comm -12 legal solved >hits
    [[ $(wc -l <legal) == "$total" && $(wc -l <hits) == "$covered" ]]
    echo "${root:77} $covered/$total"
    comm -23 legal solved >open
}
split "${key:0:89}" 24 23 sign
echo "${key:0:93}"|cmp - open
split "${key:0:97}" 24 23 sign
echo "${key:0:101}"|cmp - open
split "${key:0:129}" 20 19 sign
echo "${key:0:133}"|cmp - open
split "${alt:0:145}" 5 4 sign
echo "${alt:0:150}"|cmp - open
split "${key:0:101}" 24 10 composed.sign
split "${key:0:125}" 17 11 composed.sign
head -68 roots >live.roots
cp roots turn2.roots
for route in live turn2;do
    # Either pawn can take the knight. The other must take on move 15.
    { cut -f1 "$p/$route.gap"; echo "${key:0:105}e4d5e6d5c4d5"; } >graph
    "$w/join" "$x" graph /dev/null "$route" "$route.roots" dag >"$route.pending"
    [[ ! -e "$route/1.dag" ]]
    cmp "$p/$route.gap" "$route.pending"
done
[[ ${3:-} == compare ]] || exit 0
zstd -qdc "$p/known.zst" >known
zstd -qdc "$p/paths.zst" >paths
dual known
[[ $(wc -l <known.sign) == 56595 && $(wc -l <paths) == 287154 ]]
"$w/join" "$x" paths known flat >flat.gap
cmp "$p/baseline.gap" flat.gap
export JOIN_MATERIAL=1
"$w/join" "$x" paths known mat >mat.gap
cmp "$p/mat.gap" mat.gap
export JOIN_REOPEN=1
"$w/join" "$x" paths known unfiltered >unfiltered.gap
cmp "$p/mat.gap" unfiltered.gap
export JOIN_SKIP="$p/skip.fen"
"$w/join" "$x" paths known ranked >ranked.gap
cmp "$p/live.gap" ranked.gap
cut -f1 "$p/manifest" |"$w/join" --forest "$x" paths known cuts >manifest
cmp "$p/manifest" manifest
"$w/verify-dag" cuts <manifest >first
"$w/verify-dag-bits" cuts <manifest |cmp - first
head -68 sign |cmp - first

#!/usr/bin/env bash
# Rebuild and replay from public files. No table, private cache or GPU.
set -euo pipefail
export LC_ALL=C
unset JOIN_SELECT JOIN_COUNTER
[[ $# == 3 ]] || { echo 'usage: replay.sh WEEK_TOOLS MERGE_BIN NEW_DIR' >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
b=$(realpath "$2")
mkdir "$3"
cd "$3"
bash "$d/build.sh" "$w" guarded

r8=$(sed -n 8p "$d/../targets")
r9=$(sed -n 9p "$d/../targets")
start=$r8'c7b7g2f1b7c8f1g2'
guarded/test "$start"
# Check the actual history, including the rejection of an attempted return.
if echo "$start"c8b7 | "$w/check" --positions >bad 2>error; then exit 1; fi
grep -q 'prefix repetition' error
"$w/jobs/split" "$start" black 21100000 13 5 6 control.open >control.tsv 2>control.log
guarded/split "$start" black 21100000 13 5 6 guarded.open >new.tsv 2>guarded.log
[[ ! -s control.tsv && $(wc -l <control.open) == 68 ]]
awk -v k="$start"c8b7 'index($1,k)!=1 {exit 1}' control.open
cmp guarded.open "$d/a6.pending"
"$w/check" <new.tsv >new.checked
"$w/bits" <new.tsv | cmp - new.checked
awk -v k="$start"a7a6 'index($1,k)!=1 || $2!=1 {exit 1}
    {s+=$3} END {if(NR!=150 || s!=10899)exit 1}' new.checked
echo 'PASS repeat control and 150 checked Black trees'

# Keep the preceding census of 14 gaps and the five smaller f5
# components tied to the exact same inputs.
bash "$d/../replay.sh" "$w" "$b" base
both() {
    "$w/verify-dag" "$1" <"$2" >"$3"
    "$w/verify-dag-bits" "$1" <"$2" | cmp - "$3"
}
mkdir extra twins
i=0
for name in pd23-9 u8-1 u8-3; do
    i=$((i+1))
    key=$(sed -n "$i"p "$d/wins" | cut -f1)
    printf '%s\t1\n' "$key" >>manifest
    zstd -qdc "$d/$name.zst" | base/ranks decode black "$key" >"extra/$i.dag"
done
both extra manifest verified
cmp verified "$d/wins"

# Target 8. Collect already proved siblings at move 17, the new
# decisions at move 18, and Black's strategy found by the modified split.
zstd -qdc "$d/u8.zst" | "$b/trees" decode >initial
"$w/check" <initial >initial.checked
"$w/bits" <initial | cmp - initial.checked
awk '$2!=1 {exit 1} END {if(NR!=24)exit 1}' initial.checked
cat initial new.tsv >sources
cat "$d/u8.paths" guarded.open >graph
for n in 17 18 19; do
    case $n in
        17) k=$r8'c7b7'; count=14; done_n=11 ;;
        18) k=$r8'c7b7g2f1b7c8'; count=17; done_n=15 ;;
        19) k=$start'a7a6'; count=14; done_n=7 ;;
    esac
    echo "$k" | "$w/check" --positions | "$w/expand" | cut -f1 >choices
    "$w/join" --forest "$r8" graph sources "arms$n" manifest extra <choices >"args$n"
    both "arms$n" "args$n" "accepted$n"
    [[ $(wc -l <choices) == "$count" && $(wc -l <"accepted$n") == "$done_n" ]]
    awk '$2!=1{exit 1}' "accepted$n"
done

# Target 9. Black plays ...e4. White has only fxe4. Prefix the
# corresponding Black move and check every reply at both histories.
{ echo e5e4; cat extra/1.dag; } >twins/1.dag
ln twins/1.dag twins/2.dag
awk '{print $1"\t1"}' "$d/a3" >pair
both twins pair pair.sign
cmp pair.sign "$d/a3"
head -1 manifest | cut -f1 | cmp - <(sed -n '9p' base/missing | cut -f1)
head -1 manifest >additional
export JOIN_SELECT=1
"$w/join" "$r9" "$d/../f5.paths" base/f5 revised base/side.m base/side additional extra >remaining
[[ ! -e revised/1.dag && $(wc -l <remaining) == 11 ]]
sed '9d' base/missing | cmp - remaining
echo 'PASS 11/14, 15/17 and 7/14 Black wins on target 8'
echo 'PASS target 9 Black wins after 22.a3 in both orders, 11 unresolved positions'

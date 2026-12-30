#!/usr/bin/env bash
# Rebuild both representations and leave a checked book import.
set -euo pipefail
umask 077
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
b=$(realpath "$2")
report=$(realpath "$3")
dest=$(realpath -m "$4")
mkdir "$dest"
cd "$dest"
(cd "$report";sha256sum --quiet -c COMPLETE)
root=xc2c4b8c6d1c2f7f5c2f5b7b5f5b5d7d6b5c6d6d5c4d5d8d5c6e8d5a2
line=${root}a1a2
printf '%s\t1\n' "$root" |cmp - "$p/manifest"
dual(){
    "$w/check" <"$1" >"$1.sign"
    "$w/bits" <"$1" |cmp - "$1.sign"
}
bash "$p/../nc3/replay.sh" "$w" nc3
awk -v k="$line" 'index($1,k)==1&&length($1)==length(k)+4&&$1!=k"c8h3"' "$report/all" >other
cat other nc3/bh3.tsv >answers
dual answers
echo "$line" |"$w/check" --positions |"$w/expand" |cut -f1 |sort >legal
awk '$2!=1{exit 1}{print $1}END{if(NR!=20)exit 1}' answers.sign |sort |cmp - legal
printf '%s\n' "$line" "$root" >parents
"$w/combine" parents answers >joined
dual joined
printf '%s\t1\t806096\n%s\t-1\t806095\n' "$root" "$line" |cmp - joined.sign
cat nc3/bh3.tsv joined >all
dual all
JOIN_SELECT=1 "$b/join" "$root" /dev/null answers proof
cmp proof/1.dag "$p/1.dag"
for verifier in verify verifybits;do
    "$b/$verifier" proof <"$p/manifest" |cmp - "$p/full.sign"
done
# Omitting the new bishop refutation must leave precisely that gap.
rc=0
JOIN_SELECT=1 "$b/join" "$root" /dev/null other incomplete >gaps || rc=$?
[[ $rc == 2 && ! -e incomplete/1.dag ]]
echo "${line}c8h3" |cmp - <(cut -f1 gaps)
sha256sum all all.sign proof/1.dag answers.sign >COMPLETE
cat all.sign "$p/full.sign"

#!/usr/bin/env bash
# Input is the full-history compact replay directory made by replay.sh.
set -euo pipefail
[[ $# == 3 ]] || { echo 'usage: kc6.sh WHITE_CHECKERS COMPACT_REPLAY NEW_DIRECTORY' >&2;exit 2; }
export LC_ALL=C
here=$(cd "$(dirname "$0")"&&pwd)
w=$(realpath "$1")
in=$(realpath "$2")
mkdir "$3";cd "$3"
root=$(cat "$here/anchor")f2f4g5f4h2h4e8d7b4b5d7c6
printf '%s\t1\n' "$root" >parent.manifest
awk -v k="$root" 'index($1,k)==1' "$in/all" >known
mkdir child
for i in 1 2;do zstd -dc "$here/kc6-$i.zst" >child/$i.dag;done
for v in verify verifybits;do
    /usr/bin/time -f "%e\t%M" -o "child.$v.time" "$w/$v" child <"$here/kc6.manifest" >"child.$v.tsv"
    cmp "child.$v.tsv" "$here/kc6.tsv"
done
: >empty
if "$w/join" "$root" empty known minus >missing 2>reason; then
    echo "unexpected proof without the two graph proofs" >&2;exit 1
fi
cut -f1 missing|sort >gaps
cut -f1 "$here/kc6.manifest"|sort|cmp - gaps
/usr/bin/time -f "%e\t%M" -o join.time "$w/join" "$root" empty known parent "$here/kc6.manifest" child >uncovered
[[ ! -s uncovered ]]
for v in verify verifybits;do
    /usr/bin/time -f "%e\t%M" -o "parent.$v.time" "$w/$v" parent <parent.manifest >"parent.$v.tsv"
    awk -v k="$root" '$1!=k || $2!=1 || NF!=6{exit 1} END{if(NR!=1)exit 1}' "parent.$v.tsv"
done
cmp parent.verify.tsv parent.verifybits.tsv
cat parent.verify.tsv

#!/usr/bin/env bash
# Rebuild the parent from one graph proof and its smaller compact siblings.
set -euo pipefail
[[ $# == 3 ]] || { echo 'usage: replay.sh WHITE_CHECKERS WEEK_BIN NEW_DIRECTORY' >&2;exit 2; }
export LC_ALL=C
here=$(cd "$(dirname "$0")"&&pwd)
w=$(realpath "$1")
bin=$(realpath "$2")
mkdir "$3";cd "$3"
p=$(cat "$here/../qb3/anchor")d1b3c7e6b3e6f7e6
q=${p}b4b5
k=${q}a8d8
printf '%s\t1\n' "$k" >child.manifest
printf '%s\t1\n' "$p" >parent.manifest
mkdir child
zstd -dc "$here/strategy.zst" >child/1.dag
for v in verify verifybits;do
    /usr/bin/time -f '%e\t%M' -o "child.$v.time" "$w/$v" child <child.manifest >"child.$v.tsv"
    cmp "child.$v.tsv" "$here/child.tsv"
done
zstd -dc "$here/../qb3/wins.zst" >raw
bash "$here/../qb3/assemble.sh" "$bin" raw earlier >/dev/null
awk -v k="$q" 'index($1,k)==1&&length($1)==length(k)+4' earlier/selected >known
[[ $(wc -l <known) == 16 ]]
cut -f1 known >siblings
# With the compact trees alone we must encounter 12...Rd8.
: >empty
if "$w/join" "$p" empty known minus >missing 2>reason; then
    echo "unexpected proof without Rd8" >&2;exit 1
fi
grep -q -F -- "$k" missing
/usr/bin/time -f '%e\t%M' -o join.time "$w/join" "$p" empty known parent child.manifest child >gaps
[[ ! -s gaps ]]
for v in verify verifybits;do
    /usr/bin/time -f '%e\t%M' -o "parent.$v.time" "$w/$v" parent <parent.manifest >"parent.$v.tsv"
    cmp "parent.$v.tsv" "$here/parent.tsv"
done
cat parent.verify.tsv

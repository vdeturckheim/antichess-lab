#!/usr/bin/env bash
# CPU-only integration test using the two move orders uncovered by the search.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
b=$(realpath "$1")
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cd "$tmp"
a=xc2c4b7b5c4b5d7d6a2a3
ep=${a}a7a5
ordinary=${a}a7a6
printf '%s\n' "$ordinary" "$ep" >roots
"$b/canonical" <roots >canonical
test "$(cut -f2 canonical|sort -u|wc -l)" == 1
printf '%sb5a6\n' "$ordinary" "$ep" >children
"$b/check" --positions <children >targets
gzip -dc "$p/shortcut/ordinary.tsv.gz" >proof
"$b/graft" proof targets >moved
head -1 moved >one
"$b/book" pool.db add <one
"$b/book" pool.db probe <children >both
"$b/check" <both >check
"$b/bits" <both |cmp - check
awk '$2!=-1 || $3!=100927{exit 1}END{if(NR!=2)exit 1}' check
# Any malformed row rolls back the whole transaction.
cat one >batch;printf '%s\t{}\n' "$a" >>batch
if "$b/book" other.db add <batch;then exit 1;fi
"$b/book" other.db probe <children >bad
test ! -s bad
"$b/book" pool.db check
touch index hints
cp roots seed
LEDGER=$tmp/pool.db "$b/tree" </dev/null
awk '$2!=1{exit 1}END{if(NR!=2)exit 1}' roots.tsv
test "$(wc -l <boundary.tsv)" == 2
mkdir lane
bash "$p/validate.sh" "$b" "$tmp" lane
test -e VERIFIED
sort replay/final |awk 'length($1)==25'|cmp - "$p/shortcut/twins.sign"
# Exercise the CPU join and the GPU/CPU boundary with different signs.
mkdir joined
(cd joined
 echo "$a" >parent
 "$b/settle" ../pool.db parent
 grep -q "$(printf '\t0\t27\t2\t0\t25$')" roots.tsv
 "$b/check" <evidence.tsv|sort|cmp - "$p/shortcut/twins.sign")
"$b/repair" pool.db "$ep" white 0 1000 16 4102444800 repair
"$b/bits" <repair/win.tsv |cmp - <(head -1 "$p/shortcut/twins.sign")
# Nominate one legal edge at a White decision. Only a compatible stored
# proof can make this selection into a signed answer.
echo "${ep}b5a6" >choice
NOMINATIONS=choice "$b/repair" pool.db "$ep" white 0 1000 16 4102444800 selected
"$b/bits" <selected/win.tsv |cmp - <(head -1 "$p/shortcut/twins.sign")
NOMINATIONS=choice "$b/repair" empty.db "$ep" white 0 1000 16 4102444800 unresolved
test ! -s unresolved/win.tsv
if NOMINATIONS=choice "$b/repair" pool.db "$ep" black 0 1000 16 4102444800 wrong;then exit 1;fi
# Seven visits to the same root saturate the deterministic profiles.
# The next job must use a new move and cannot inherit a value from it.
printf '%s\t7\n' "$a" >saturated
PRIOR_GRAPH=saturated "$b/repair" empty.db "$a" black 1 10000 16 4102444800 fresh 2>fresh.trace
awk -v k="$a" '$1==k || index($1,k)!=1{exit 1}END{if(NR!=1)exit 1}' fresh.trace
test ! -s fresh/win.tsv
# Invent a candidate sign for a forced child. It can steer the search,
# but cannot pass the proof export with an empty database.
mkdir missing
(cd missing
 echo "$ep" >seed
 printf '%sb5a6\t-1\n' "$ep" >index
 touch hints
 env -u LEDGER "$b/tree" </dev/null
 test -s boundary.tsv
 if bash "$p/validate.sh" "$b" "$PWD" ../lane;then exit 1;fi
 test ! -e VERIFIED)
echo PASS

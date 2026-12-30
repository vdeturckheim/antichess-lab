#!/usr/bin/env bash
# Use one bounded arena. Every candidate must also pass both CPU checkers.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cd "$tmp"
dual(){
    "$w/check" <"$1" >"$1.sign"
    "$w/bits" <"$1" |cmp - "$1.sign"
}
cat "$p"/../bridge/knight/*/knight41/keys.tsv |cut -f1|sort >quarter
cat "$p"/../bridge/match/A/keys.tsv |cut -f1 >sample
cat quarter sample >jobs
"$w/cut" 512000 0 black 65536 zero <jobs
"$w/cut" 512000 8 black 65536 positive <jobs
cmp zero/roots positive/roots
dual positive/roots
dual positive/proved
[[ ! -s zero/proved && -s positive/gaps ]]
# The zero-depth variant gives back exactly the unresolved jobs.
cut -f1 zero/roots zero/gaps |sort|cmp - <(sort jobs)
"$w/cut" 512000 8 white 65536 reverse <jobs
cmp reverse/roots positive/roots
if [[ -s reverse/proved ]];then dual reverse/proved;fi
# Overflows cannot create a fragment or a root verdict.
"$w/cut" 512000 8 black 1 tiny <quarter
[[ ! -s tiny/proved && ! -s tiny/roots ]]
awk 'NR>1&&$4>1{n++}END{if(!n)exit 1}' tiny/run.tsv
if "$w/cut" 10000 8 black 2000 duplicate < <(cat jobs jobs) 2>/dev/null;then exit 1;fi
if "$w/cut" 10000 8 black 2000 repeat <<<xg1f3g8f6f3g1f6g8 2>/dev/null;then exit 1;fi
if "$w/cut" 10000 8 black 2000 illegal <<<xe2e6 2>/dev/null;then exit 1;fi
if "$w/cut" 10000 8 black 2000 zero <jobs 2>/dev/null;then exit 1;fi
echo "PASS root equivalence, descendant replay, overflows and malformed inputs"

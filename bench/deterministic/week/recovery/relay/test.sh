#!/usr/bin/env bash
# Reuse the miniature rook-order proof. No network or prior book required.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
r=${RELAY_BIN:-$w/relay}
mkdir "$2"
cd "$2"
bash "$d/../strike/two-rooks.sh" "$w" fixture >/dev/null
head -1 fixture/pair |"$w/book" donor add
"$w/book" target check
key=$(tail -1 fixture/pair|cut -f1)
p=${key%f1h3}
printf '%s\t%s\n' "$p" "$key" >cut
"$r" ask target cut >want
"$r" mine donor <want >answers
"$r" match target cut <answers >direct 2>stats
grep -q "^R"$'\t'"$key"$'\t1\t9\tgap$' stats
# Copy only a strict interior. Rebuild the winning move immediately above it.
printf '%s\t%s\n' "${key}e6e5" "${key}e6e5" >inner
"$r" ask target inner |"$r" mine donor >small
"$r" match target cut <small >hits 2>proof
grep -q "^I"$'\t'"${key}e6e5"$'\t-1\t8\tchild$' proof
grep -q "^P"$'\t'"$key"$'\t1\t9\tgap$' proof
"$w/check" <hits >sign
"$w/bits" <hits|cmp - sign
[[ $(wc -l <sign) == 2 ]]
# The other knight recapture is missing. The parent cannot be a loss yet.
if grep -q "^$p"$'\t' sign;then exit 1;fi
"$w/book" target add <hits
"$r" match target cut <small >again
[[ ! -s again ]]
if head -c 33 want |"$r" mine donor >/dev/null 2>&1;then exit 1;fi
if head -c -1 small |"$r" match target cut >/dev/null 2>&1;then exit 1;fi
bad=xc2c4b8c6g1f3c6b8f3g1
# A repeated ancestor with the same side to move is inadmissible.
printf '%s\t%s\n' "$bad" "$bad" >repeated
if "$r" ask target repeated >/dev/null 2>&1;then exit 1;fi
echo "Relay checks passed"

#!/usr/bin/env bash
# Recover the proof for 18...Nh4 without a book, network or tablebase.
set -euo pipefail
export LC_ALL=C
unset D5_NO_SHARE BISHOP_FILTER
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
bin=$(realpath "$2")
mkdir "$3"
cd "$3"
k=$(cut -f1 "$p/manifest")
"$bin/shared/split" "$k" white 136000000 13 10 10 missing >siblings
[[ $(wc -l <missing) == 1 ]]
"$w/check" <siblings >siblings.sign
"$w/bits" <siblings |cmp - siblings.sign

dual() {
    "$bin/verify" "$1" <"$1/manifest" >"$1/signed"
    "$bin/verifybits" "$1" <"$1/manifest" |cmp - "$1/signed"
}
mkdir ending
printf '%s\t1\n' "$(cat missing)" >ending/manifest
"$bin/split" "$(cat missing)" 98000000 13 10 >ending/1.dag
dual ending
JOIN_SELECT=1 "$bin/join" "$k" /dev/null siblings complete ending/manifest ending
cp "$p/manifest" complete/
dual complete
cmp "$p/1.dag" complete/1.dag
cmp "$p/signed" complete/signed
cat complete/signed

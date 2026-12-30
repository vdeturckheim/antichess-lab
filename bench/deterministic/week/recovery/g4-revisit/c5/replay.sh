#!/usr/bin/env bash
# Replay one or both full histories. No WDL, search engine or GPU needed.
set -euo pipefail
export LC_ALL=C
if (( $# < 2 || $# > 3 )); then echo "usage: $0 WEEK_BIN NEW_OUT [b|d|both]" >&2; exit 1; fi
w=$(realpath "$1")
d=$(cd "$(dirname "$0")" && pwd)
(cd "$d" && sha256sum --quiet -c SHA256SUMS)
mkdir "$2"
cd "$2"
case ${3:-both} in
  b) rows=1 ;;
  d) rows=2 ;;
  both) rows="1 2" ;;
  *) exit 2 ;;
esac
zstd -qdc "$d/strategy.zst" >suffix
[[ -s suffix ]]
: >manifest
n=0
for row in $rows;do
    ((++n))
    read -r root take < <(sed -n "${row}p" "$d/roots")
    printf '%s\t1\n' "$root" >>manifest
    { echo "$take"; cat suffix; } >"$n.dag"
done
"$w/verify-dag" . <manifest >array.sign
"$w/verify-dag-bits" . <manifest >bits.sign
cmp bits.sign array.sign
awk -v n="$n" 'NF!=6 || $2!=1 {exit 1} END {if(NR!=n)exit 1}' array.sign
cut -f1 manifest |cmp - <(cut -f1 array.sign)
if (( n==2 )); then
    [[ $(cut -f2- array.sign |sort -u |wc -l) == 1 ]]
fi
# The first capture depends on the route taken. Both independent checkers
# must reject the certificate when the other header is substituted.
case $rows in
    2) wrong=1 ;;
    *) wrong=2 ;;
esac
awk -v n="$wrong" 'NR==n{print $1 "\t1"}' "$d/roots" >mismatch
for verifier in verify-dag verify-dag-bits;do
    if "$w/$verifier" . <mismatch >bad.out 2>"bad-$verifier.log";then
        echo "accepted a mismatched capture" >&2
        exit 1
    fi
done
cat array.sign

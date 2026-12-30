#!/usr/bin/env bash
# Recover a complete White certificate in a different move order.
set -euo pipefail
umask 077
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
b=$(realpath "$2")
dir=$(realpath -m "$3")
mkdir "$dir"
cd "$dir"
for n in original swapped separate;do
    gzip -dc "$p/transfer/$n.gz" >"$n"
    "$w/check" <"$n" >"$n.sign"
    "$w/bits" <"$n"|cmp - "$n.sign"
    [[ $(wc -l <"$n.sign") == 1 ]]
done
read -r k s count <swapped.sign
[[ $k == *d5g2e8c8a8c8f1g2c7c6 && $s == 1 && $count == 6022 ]]
printf '%s\t1\t6984\n' "$k" |cmp - separate.sign
from=${k%e8c8a8c8f1g2c7c6}f1g2c7c6
printf '%s\t1\t6024\n' "$from" |cmp - original.sign
echo "$from"e8c8a8c8 |"$w/check" --positions|cut -f2 >fen
echo "$k" |"$w/check" --positions|cut -f2|cmp - fen
printf '%s\t1\n' "$k" >manifest
for n in original swapped;do
    JOIN_SELECT=1 "$b/join" "$k" /dev/null "$n" "$n.proof"
    "$b/verify" "$n.proof" <manifest >"$n.result"
    "$b/verifybits" "$n.proof" <manifest |cmp - "$n.result"
done
cmp original.proof/1.dag swapped.proof/1.dag
cat original.result

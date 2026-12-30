#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
white=$(realpath "$2")
mkdir "$3"
cd "$3"
zstd -dcq "$p/1.zst" >1.dag
ln 1.dag 2.dag
head -2 1.dag |cmp - <(printf 'b1d2\nf1g2\n')
for t in verify verifybits;do
    "$white/$t" . <"$p/manifest" |cmp - "$p/sign"
done
q=xc2c4b8c6d1b3c6b4b3b4d7d5c4d5d8d5b4b7d5g2b7a8g2h2a8c8h2f2e1f2g7g5h1h7h8h7c8e8h7h2
printf '%s\t1\n' "${q}e8f7h2f2f7f8f2e2f8e7e2d2" "${q}e8f8h2f2f8f7f2e2f7e7e2d2" |cmp - "$p/manifest"
while read -r key yes;do
    echo "${key}b1d2" |"$w/check" --positions|"$w/expand"|cut -f1 |cmp - <(echo "${key}b1d2g8e7")
    echo "${key%????}" |"$w/check" --positions|"$w/expand"|cut -f1 |sort >legal
    printf '%s\n' "${key%????}"{e2d2,e2e7,g8e7}|sort|cmp - legal
done <"$p/manifest"
echo "Both histories verified. 14.Nxd2 Nxe7 15.Bg2 wins after 13...Rxd2."

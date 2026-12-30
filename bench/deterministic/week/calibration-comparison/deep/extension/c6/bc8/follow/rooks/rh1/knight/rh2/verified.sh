#!/usr/bin/env bash
# Check the full result of connect.sh independently and offline.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: verified.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
export LC_ALL=C
here=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$1")
mkdir "$2";cd "$2"
x=$(sed -n '2p' "$here/../../../../rh4/rooks")h8g8h4g4g8g4
kids(){ echo "$1" |"$week/check" --positions |"$week/expand" |cut -f1 |sort; }
[[ $(kids "${x%????}") == "$x" && $(kids "$x"|wc -l) == 19 ]]
zstd -dc "$here/connected.zst" >1.dag
sha256sum --quiet -c "$here/connected.sha256"
printf '%s\t1\n' "$x" >manifest
for c in verify-dag verify-dag-bits;do
    "$week/$c" . <manifest >"$c.tsv"
    cmp "$c.tsv" "$here/connected.sign"
done
awk -v k="$x" '$1!=k||$2!=-1||NF!=6{exit 1}END{if(NR!=1)exit 1}' "$here/connected.sign"
echo 'Black wins after 28.Rg4 Rxg4 against all 19 replies.'

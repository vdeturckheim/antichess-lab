#!/usr/bin/env bash
# Verify all 18 White continuations under 29.a4 f5 from the 1.c4 c6 opening.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: a4.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
export LC_ALL=C
here=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$1")
mkdir "$2";cd "$2"
root=$(sed -n '2p' "$here/../../../../rh4/rooks")h8g8h4h2g3h2a2a4
kids(){ echo "$1" |"$week/check" --positions |"$week/expand" |cut -f1 |sort; }
[[ $(kids "${root%????????}") == "${root%????}" ]]
kids "${root%????}" |grep -Fx "$root" >/dev/null
[[ $(kids "${root}f7f5"|wc -l) == 18 ]]
[[ $(kids "${root}f7f5c1g1h2g1b"|wc -l) == 10 ]]
printf '%s\t1\n' "$root" >manifest
zstd -dc "$here/a4.zst" >1.dag
[[ $(head -1 1.dag) == f7f5 ]]
for c in verify-dag verify-dag-bits;do
    "$week/$c" . <manifest >"$c.tsv"
    cmp "$c.tsv" "$here/a4.sign"
done
awk -v k="$root" '$1!=k||$2!=1||NF!=6{exit 1}END{if(NR!=1)exit 1}' "$here/a4.sign"
echo 'Black wins after 28.Rh2 gxh2 29.a4 by playing 29...f5.'

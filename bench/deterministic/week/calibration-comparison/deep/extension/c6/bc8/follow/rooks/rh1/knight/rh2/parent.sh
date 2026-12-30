#!/usr/bin/env bash
# Both verifiers read the complete 1.c4 history, independently of any tables.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: parent.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
export LC_ALL=C
here=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$1")
mkdir "$2";cd "$2"
base=$(sed -n '2p' "$here/../../../../rh4/rooks")h8g8h4g4g8g4a2a4g4a4c1h1
ng=${base}a4h4h1h4h7g5
kids(){ echo "$1" |"$week/check" --positions |"$week/expand" |cut -f1 |sort; }
[[ $(kids "${base}a4h4") == "${base}a4h4h1h4" ]]
[[ $(kids "$ng" |wc -l) == 19 ]]
zstd -dc "$here/parent.zst" >1.dag
sha256sum --quiet -c "$here/parent.sha256"
printf '%s\n' a4h4 h7g5 |cmp - <(head -2 1.dag)
printf '%s\t1\n' "$base" >manifest
for c in verify-dag verify-dag-bits;do
    "$week/$c" . <manifest >"$c.tsv"
    cmp "$c.tsv" "$here/parent.sign"
done
awk -v k="$base" '$1!=k||$2!=1||NF!=6{exit 1}END{if(NR!=1)exit 1}' "$here/parent.sign"
echo 'Black wins after 30.Rh1 via 30...Rh4 31.Rxh4 Ng5 against all 19 replies.'

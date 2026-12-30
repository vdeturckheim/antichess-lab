#!/usr/bin/env bash
# One table-free strategy for every White reply after 32...Nf3.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
export LC_ALL=C
here=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$1")
mkdir "$2";cd "$2"
k=$(sed -n '2p' "$here/../../../../rh4/rooks")h8g8h4g4g8g4a2a4g4a4c1h1a4h4h1h4h7g5h4h1g5f3
kids(){ echo "$1" |"$week/check" --positions |"$week/expand" |cut -f1 |sort; }
[[ $(kids "$k"|wc -l) == 19 ]]
[[ $(kids "${k}h1g1") == "${k}h1g1f3g1" ]]
[[ $(kids "${k}h1h4") == "${k}h1h4f3h4" ]]
[[ $(kids "${k}h1e1") == "${k}h1e1f3e1" ]]
printf '%s\n' "${k}h1h2f3h2" "${k}h1h2g3h2" |cmp - <(kids "${k}h1h2")
# The four returns to f3 give identical boards and clocks after 34.Kd2.
for square in e1 g1 h2 h4;do
    echo "${k}h1${square}f3${square}c3d2${square}f3"
done >pairs
"$week/check" --positions <pairs >boards
[[ $(wc -l <boards) == 4 && $(cut -f2- boards |sort -u |wc -l) == 1 ]]
[[ $(kids "${k}h1e1f3e1c3d3") == "${k}h1e1f3e1c3d3e1d3" ]]
echo "$k" |"$week/check" --positions |awk '$3!="w"{exit 1}END{if(NR!=1)exit 1}'
printf '%s\t1\n' "$k" >manifest
zstd -dc "$here/strategy.zst" >1.dag
for t in verify-dag verify-dag-bits;do
    "$week/$t" . <manifest >"$t.tsv"
    cmp "$t.tsv" "$here/sign"
done
awk -v k="$k" '$1!=k||$2!=-1||NF!=6{exit 1}END{if(NR!=1)exit 1}' "$here/sign"
echo 'Black wins after all 19 replies to 32...Nf3.'

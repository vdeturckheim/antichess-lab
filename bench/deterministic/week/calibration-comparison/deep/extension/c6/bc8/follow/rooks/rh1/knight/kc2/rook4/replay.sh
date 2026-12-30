#!/usr/bin/env bash
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
export LC_ALL=C
here=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$1")
mkdir "$2";cd "$2"
unset JOIN_SELECT JOIN_COUNTER JOIN_SKIP JOIN_REOPEN JOIN_LOG_SKIP
zstd -dc "$here/trees.zst" >trees
for c in check bits;do
    "$week/$c" <trees >"$c.tsv"
    cmp "$c.tsv" "$here/verified.tsv"
done
awk 'NF!=3||$2!=1||a[$1]++{exit 1}END{if(NR!=154)exit 1}' check.tsv
r=$(sed -n '3p' "$here/../../../../../rh4/rooks")
base=${r%d2c2f4c1a1c1}
awk '$2==14300000{print $1}' "$here/screen.tsv" >groups
while read -r tail;do
    echo "$base$tail"|"$week/check" --positions|"$week/expand"|cut -f1
done <groups|sort >children
cut -f1 check.tsv |sort >known
comm -23 children known |cmp - "$here/open.keys"
[[ $(wc -l <children) == 180 ]]
k=${base}d2c3f4c1a1c1g3g2c1f1g2f1kh5h6
printf '%s\t1\n' "${k}h8g8c3d4" >manifest
cp "$here/last.dag" 1.dag
awk -v k="${k}h8g8" 'index($1,k)==1' trees >nine
[[ $(wc -l <nine) == 9 ]]
"$week/join" "$k" /dev/null nine joined manifest . >gaps
[[ ! -s gaps && $(head -1 joined/1.dag) == h8g8 ]]
printf '%s\t1\n' "$k" >joined/manifest
for c in verify-dag verify-dag-bits;do
    "$week/$c" . <manifest >"$c.last"
    cmp "$c.last" "$here/last.sign"
    "$week/$c" joined <joined/manifest >"$c.root"
done
cmp verify-dag.root verify-dag-bits.root
awk '$2!=1||NF!=6{exit 1}END{if(NR!=1)exit 1}' verify-dag.root
mkdir direct
cp "$here/direct.dag" direct/1.dag
for c in verify-dag verify-dag-bits;do
    "$week/$c" direct <joined/manifest >"$c.direct"
    cmp "$c.direct" "$here/direct.sign"
done
cmp verify-dag.root "$here/root.sign"
cat verify-dag.root

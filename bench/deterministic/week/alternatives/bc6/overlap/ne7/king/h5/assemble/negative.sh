#!/usr/bin/env bash
# A proof from the wrong reply must fail, even if someone changes its label.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: negative.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
here=$(cd "$(dirname "$0")" && pwd)
d=$(realpath "$here/..")
w=$(realpath "$1")
mkdir "$2";cd "$2"
mkdir input
sed -n '2p' "$d/sign.tsv" >input/sign
zstd -qdc "$d/2.dag.zst" >input/1.dag
for name in wrong-key wrong-board;do
    if [[ $name == wrong-board ]];then
        sed -i 's/e5e4\t/f7g6\t/' input/sign
        grep -Eq 'f7g6[[:space:]]' input/sign
    fi
    if bash "$here/assemble.sh" "$w" "$name" input >"$name.out" 2>"$name.err";then
        echo "unexpected acceptance of $name" >&2;exit 1
    fi
    cmp "$name/open" <(grep 'f7g6$' "$d/open")
    [[ ! -e $name/joined/1.dag ]]
done
[[ ! -e wrong-key/kg6.manifest && -e wrong-board/kg6.verify ]]
echo 'Rejected both an unrelated history and a relabeled move stream.'

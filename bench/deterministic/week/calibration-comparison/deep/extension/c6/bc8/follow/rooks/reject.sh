#!/usr/bin/env bash
# Confirm that each checker rejects a naive prefix-only substitution.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: reject.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
export LC_ALL=C
here=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$1")
mkdir "$2";cd "$2"
r=$(sed -n '2p' "$here/../rh4/rooks")h8g8h4g4g8g4
a=${r}a2a4g4a4c3c2
b=${r}c3c2h7g5a2a4
zstd -dc "$here/proofs.zst" |awk -F '\t' -v a="$a" '$1==a {print}' >good
[[ $(wc -l <good) == 1 ]]
sed "s/^$a/$b/" good >wrong
for t in check bits;do
    "$week/$t" <good >"$t.valid"
    if "$week/$t" <wrong >"$t.invalid" 2>"$t.err";then
        echo "$t accepted an invalid copy" >&2
        exit 1
    fi
    [[ -s $t.err && ! -s $t.invalid ]]
done
echo 'Both checkers rejected the original first move under the second history.'

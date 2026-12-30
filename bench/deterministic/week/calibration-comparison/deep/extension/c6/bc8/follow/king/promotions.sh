#!/usr/bin/env bash
# Recheck the complete path through every promotion at 29...hxg1.
set -euo pipefail
[[ $# == 4 ]]||{ echo 'usage: promotions.sh WEEK_BIN BLACK_DAG_BIN POLICY_BIN NEW_DIR' >&2;exit 2; }
export LC_ALL=C
here=$(cd "$(dirname "$0")"&&pwd)
week=$(realpath "$1")
black=$(realpath "$2")
policy=$(realpath "$3")
mkdir "$4";cd "$4"
base=$(cat "$here/root")
pre=${base%h2g1ba1g1b7a6g1g6h7g6}
[[ $pre != "$base" ]]
echo "$pre" |"$week/check" --positions|"$week/expand"|cut -f1|sort >moves
printf '%sh2g1%s\n' "$pre" b "$pre" k "$pre" n "$pre" q "$pre" r |cmp - moves
zstd -dc "$here/white.zst" >white
while read -r move;do
    tag=${move: -1}
    key=${move}a1g1b7a6g1g6h7g6
    echo "$key" |"$week/check" --positions|cut -f2 >"$tag.fen"
    cmp b.fen "$tag.fen"
    for f in manifest wins.tsv;do
        sed "s/^$base/$key/" "$here/$f" >"$tag.$f"
    done
    for v in verify verifybits;do
        "$black/$v" "$here/wins" <"$tag.manifest" |cmp - "$tag.wins.tsv"
    done
    for v in mail bits;do
        "$policy/$v" "$key" <white |cmp - "$here/white.stats"
    done
    echo "$tag passed"
done <moves

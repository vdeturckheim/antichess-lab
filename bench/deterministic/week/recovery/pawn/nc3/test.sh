#!/usr/bin/env bash
# A missing White strategy or a duplicate under another legal reply must fail.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
mkdir "$tmp/nc3"
cp "$p/keys.sh" "$p/replay.sh" "$tmp/nc3/"
ln -s "$p/../nonh5.gz" "$tmp/nonh5.gz"
for bad in missing repeated; do
    if [[ $bad == missing ]]; then
        gzip -dc "$p/moves.gz" |sed '1d' |gzip -n >"$tmp/nc3/moves.gz"
    else
        gzip -dc "$p/moves.gz" |sed '1d;2p' |gzip -n >"$tmp/nc3/moves.gz"
    fi
    if bash "$tmp/nc3/replay.sh" "$w" "$tmp/$bad" 2>"$tmp/error"; then
        echo "Accepted $bad input" >&2
        exit 1
    fi
    [[ ! -e "$tmp/$bad/bh3.tsv" ]]
done
bash "$p/replay.sh" "$w" "$tmp/good"

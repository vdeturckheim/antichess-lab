#!/usr/bin/env bash
# Verify the full Black choice set at move 30, and connect the verified
# outcomes to each earlier king history with two separate rule engines.
set -euo pipefail
[[ $# == 4 ]]||{ echo 'usage: replay.sh WEEK_BIN FOREST_BIN JOIN_BIN NEW_DIR' >&2;exit 2; }
here=$(cd "$(dirname "$0")"&&pwd)
bin=$(realpath "$1")
forest=$(realpath "$2")
join=$(realpath "$3")
mkdir "$4";cd "$4"
bash "$here/../guard/replay.sh" "$bin" "$forest" h6
# The h6 replay has regenerated all move-30 endpoints through input/.
ln -s h6/input keys
mapfile -t king <keys/forest/paths
zstd -dc "$here/../../king/forest/white.zst" >king.moves
for v in mail bits;do
    "$forest/$v" "${king[@]}" <king.moves >"king.$v"
    cmp "king.$v" "$here/../../king/forest/white.stats"
done
cat king.mail
: >verified
while read -r rank;do
    [[ $rank == 7 || $rank == 8 ]]
    base=b$rank
    mapfile -t paths <"keys/$base.h5"
    zstd -dc "$here/$base.zst" >"$base.moves"
    for v in mail bits;do
        "$forest/$v" "${paths[@]}" <"$base.moves" >"$base.$v"
        cmp "$base.$v" "$here/$base.stats"
    done
    cat "$base.bits"
    cat "keys/$base.king" "keys/$base.h5" "keys/$base.h6" >"$base.leaves"
    root=$(cat "keys/$base")
    for v in connect connectbits;do
        "$join/$v" "$root" <"$base.leaves" >"$base.$v"
        if sed '1d' "$base.leaves" |"$join/$v" "$root" >negative 2>&1;then
            echo "accepted an incomplete leaf set" >&2
            exit 1
        fi
        grep -q 'uncovered Black move' negative
    done
    cmp "$base.connect" "$base.connectbits"
    cat "$base.connect"
    echo "$root" >>verified
done <"$here/covered"
[[ -s verified ]]

#!/usr/bin/env bash
# Substitute for rank48 in the registered Kd8 queue only.
set -euo pipefail
dir=$(dirname "$0")
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
limit=$4
[[ $limit =~ ^[1-9][0-9]*$ ]]
: >"$tmp/near"
# Optional priority for positions that complete a registered sibling set.
# These keys may follow a different move order, so return the registered key.
if [[ -x $dir/last && -f $dir/last.enabled ]];then
    cap=$((limit<64?limit:64))
    if ! LEVERAGE_EDGES="$PWD/last-edges.tsv" LEVERAGE_SHALLOW=1 timeout 4 \
         "$dir/last" "$1" "$2" "$3" "$cap" 0 >"$tmp/near";then
        : >"$tmp/near"
        rm -f last-edges.tsv
    fi
fi
: >"$tmp/extra"
if ! "$dir/rank48.base" "$@" >"$tmp/base";then
    : >"$tmp/base"
fi
if (( $(wc -l <"$tmp/base") < limit ));then
    # Re-read only on underfill. Discard partial output on a refresh race.
    if ! WIDE_EXIT=1 "$dir/forced-rank" "$@" >"$tmp/extra";then
        : >"$tmp/extra"
    fi
fi
awk -F'\t' -v cap="$limit" '
    NF==2 && !keys[$1]++ && !fen[$2]++ {
        print
        if(++n==cap) exit
    }
    END{if(!n)exit 4}
' "$tmp/near" "$tmp/base" "$tmp/extra"

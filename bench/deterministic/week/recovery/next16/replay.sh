#!/usr/bin/env bash
# Rebuild each alternative independently. Combining their unresolved moves
# would count two mutually exclusive Black choices against the same obligation.
set -euo pipefail
export LC_ALL=C
unset JOIN_SELECT JOIN_COUNTER JOIN_MATERIAL JOIN_REOPEN JOIN_SKIP JOIN_LOG_SKIP WDL WDL_PIECES
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIR' >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2"
cd "$2"
a=xc2c4b8c6d1a4
b=xc2c4b8c6d1b3
pa=${a}b7b5a4b5
pb=${b}b7b5b3b5
printf '%s\n' "$pa" "$pb" | "$w/check" --positions >common
test "$(cut -f2- common | sort -u | wc -l)" = 1
gzip -dc "$d/../../alternatives/qa4/black.tsv.gz" |
    awk -v a="$a" '$1==a"b7b5a4a7" || $1==a"b7b5c4b5"' >a4.seed
test "$(wc -l <a4.seed)" = 2
for name in queen knight; do
    if [[ $name == queen ]]; then
        file=pin13
        n=15
        printf '%s\n' "${pb}c6b4b5d7d8d7"{b1c3,b1a3,g2g4,f2f4,d2d4,a2a4} >expected
    else
        file=knight
        n=7
        echo "${pb}c6b4b5d7b4a2a1a2" >expected
    fi
    cmp expected "$d/$name.open"
    zstd -qdc "$d/$file.zst" >"b3.$name"
    cp "$d/$name.open" "b3.$name.open"
    cat a4.seed >"a4.$name"
    sed -n "s/^$pb/$pa/p" "b3.$name" >>"a4.$name"
    sed "s/^$pb/$pa/" "b3.$name.open" >"a4.$name.open"
    for side in b3 a4; do
        s=$side.$name
        root=$b
        count=$n
        if [[ $side == a4 ]]; then root=$a; count=$((n+1)); fi
        "$w/check" <"$s" >"$s.sign"
        "$w/bits" <"$s" | cmp - "$s.sign"
        awk -v root="$root" -v n="$count" '
            index($1,root)!=1 || $2!=1 {exit 1}
            END {if(NR!=n) exit 1}
        ' "$s.sign"
        if [[ $side == b3 ]]; then cmp "$s.sign" "$d/$file.sign"; fi
        JOIN_SELECT=1 "$w/join" "$root" "$s.open" "$s" "$s.dir" >"$s.gaps"
        test ! -e "$s.dir/1.dag"
        awk '$2!="missing"{exit 1}{print $1}' "$s.gaps" | sort >"$s.raw"
        sort "$s.open" | cmp - "$s.raw"
        printf '%s  %s validated Black wins, %s unresolved\n' "$s" "$count" "$(wc -l <"$s.raw")"
    done
done

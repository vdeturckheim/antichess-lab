#!/usr/bin/env bash
# Verify the promotion branches and the safety policy on the earlier line.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
strike=$(cd "$p/../../../.." && pwd)
repo=$(cd "$strike/../../../../.." && pwd)
tools=$(realpath "$1")
mkdir "$2"
cd "$2"
cc=("${CXX:-g++}" -std=c++23 -O3 -I"$repo" -I"$repo/bench/hard-search")
for v in mail bits;do
    "${cc[@]}" "$strike/nxh3/kd8/$v.cpp" -o "$v"
    cfg=()
    if [[ $v == bits ]];then cfg=(-DBITBOARD);fi
    "${cc[@]}" "${cfg[@]}" "$strike/../forcing/g4/rh3/siblings.cpp" -o "path-$v"
done
k=$(cat "$p/root")
[[ $k == *a2a3a5a4b2b3c4b3a1a2b3a2d2d4a2b1be2e4b1e4 ]]
[[ $(cat "$p/gap2white.seed") == "${k}d4d5e4d5f1g2d5g2g1h3g2h3e7e6h3e6" ]]
# White chooses 20.Ra2 and 21.d4. All Black choices must be checked
# including en passant and promotion to a non-royal king.
for pawn in b3 b4;do
    prefix=${k%b2b3c4b3*}b2${pawn}c4b3
    last=${prefix}a1a2b3a2d2d4a2b1be2e4b1e4
    final=${last}d4d5e4d5f1g2d5g2g1h3g2h3e7e6h3e6
    for v in mail bits;do
        "./path-$v" "$prefix" "$final" >"$v.edges"
        "./$v" "$last" <"$p/gap2white.policy" |cmp - "$p/gap2white.bits"
        if "./$v" "$last" </dev/null 2>/dev/null;then exit 1;fi
    done
    cmp mail.edges bits.edges
    awk '$1=="white"{print $2}' mail.edges |sort >needed
    : >sign
    n=0
    for promo in k n q r;do
        ((++n))
        sed "s/b2b3c4b3/b2${pawn}c4b3/" "$p/$promo.sign" >>sign
        zstd -qdc "$p/$promo.zst" >"$n.dag"
    done
    cut -f1 sign |cmp - needed
    awk '$2!=1{exit 1}END{if(NR!=4)exit 1}' sign
    cut -f1,2 sign >manifest
    for v in verify verifybits;do "$tools/white/$v" . <manifest|cmp - sign;done
    echo "White can avoid defeat after 19.$pawn cxb3"
done
(
    root=$(cat "$p/earlier.key")
    [[ ${#root} == 113 && $k == "$root"* ]]
    zstd -dcq "$p/earlier.zst" >early
    for v in mail bits;do
        "./$v" "$root" <early >"$v.count" &
        jobs+=("$!")
    done
    for j in "${jobs[@]}";do wait "$j";done
    for v in mail bits;do cmp "$v.count" "$p/earlier.stats";done
    cat "$p/earlier.stats"
)

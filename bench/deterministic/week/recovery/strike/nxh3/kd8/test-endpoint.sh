#!/usr/bin/env bash
# No tables, search or external data. Each checker must fail on its own.
set -euo pipefail
export LC_ALL=C
[[ $# == 1 ]] || { echo 'usage: test-endpoint.sh POLICY_BIN' >&2;exit 2; }
v=$(realpath "$1")
d=$(cd "$(dirname "$0")" && pwd)
root=$(cat "$d/bishop.key")
walk=$(cat "$d/quiet.moves")
[[ ${#walk} == 396 ]]
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cd "$tmp"
for n in 40 41 42 96 127 192;do head -c "$n" /dev/zero >"$n";done
{ printf '\377';cat 40; } >bad
reject(){
    local file=$1
    shift
    if "$tool" "$@" <"$file" >result 2>error;then
        echo "unexpected acceptance by $tool" >&2
        exit 1
    else
        [[ $? == 1 && ! -s result && -s error ]]
    fi
}
for tool in "$v/mail" "$v/bits";do
    # Two bishops on opposite colors, Black on c1 and White on c2.
    # Neither can capture. Cycles in either policy prove safety.
    "$tool" "$root" black <41 >result
    grep -Fxq 'states 74 choices 41 white_moves 289 terminals 0' result
    "$tool" "$root" <96 >result
    grep -Fxq 'states 167 choices 96 black_moves 623 terminals 0' result
    reject bad "$root" black
    reject 40 "$root" black
    reject 42 "$root" black
    reject 41 "$root"
    reject 96 "$root" black
    reject 41 "$root" invalid
    reject 41 "xa1a8${root:5}" black
    reject 41 "${root%?}" black

    # The same board with a four-ply return before the first decision
    # is a repeated prefix endpoint. Also check an interior repetition.
    reject 41 "${root}c1d2c2d3d2c1d3c2" black
    reject 127 "${root}c1d2c2d3d2c1d3c2c1d2" black

    # A one-ply path reaches the exact same board as the 99 quiet plies.
    # The project rejects quiet-clock risk at 99. Ply 98 is still valid.
    "$tool" "${root}c1d2" black <127 >result
    grep -Fxq 'states 223 choices 127 white_moves 840 terminals 0' result
    "$tool" "${root}${walk:0:392}" black <192 >result
    grep -Fxq 'states 351 choices 192 white_moves 1391 terminals 0' result
    reject 127 "${root}$walk" black
    echo "${tool##*/} passed cyclic policies and history controls"
done

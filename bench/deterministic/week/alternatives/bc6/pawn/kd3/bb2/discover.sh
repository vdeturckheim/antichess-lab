#!/usr/bin/env bash
# Re-test the scout choices. These are proposals. replay.sh verifies the
# independently completed certificates without using external tables.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: WDL=... discover.sh PILOT_BUILD NEW_DIR' >&2; exit 2; }
here=$(cd "$(dirname "$0")" && pwd)
base=$(cd "$here/.." && pwd)
bin=$(realpath "$1")
mkdir "$2";cd "$2"
export PILOT_SIDE=black
bash "$base/build.sh" "$bin" frontier
run(){
    local group=$1 prune=$2
    shift 2
    awk -v k="$group" '$1==k{print $3}' "$here/search.tsv" >"$group.keys"
    PILOT_PRUNE=$prune bash "$base/screen.sh" ./frontier "$group.keys" "$group" "$@" >"$group.tsv"
}
run nk 5 4 6200000 14 4 3
run nEp 5 5 13500000 14 4 4
run g25o 5 5 8500000 14 4 3
run g25e 5 5 8500000 14 4 3

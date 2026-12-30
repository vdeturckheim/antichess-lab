#!/usr/bin/env bash
# The short Black win from ../test.sh, recovered from a White search.
set -euo pipefail
export LC_ALL=C PILOT_PRUNE=6 RAYON_NUM_THREADS=1
unset D5_NO_SHARE PILOT_MERGE PILOT_DEFER_MISSING PILOT_RESET_DEPTH \
      PILOT_RESUME_PREFIX PILOT_RESUME_MOVES
[[ $# == 2 ]] || { echo 'usage: test.sh PILOT_BUILD NEW_DIRECTORY' >&2; exit 2; }
: "${WDL:?Set WDL to a nonempty antichess table directory}"
d=$(cd "$(dirname "$0")" && pwd)
bin=$(realpath "$1")
mkdir "$2"
out=$(realpath "$2")
bash "$d/build.sh" "$bin" "$out/counter"
root=$(cut -c1-97 "$d/../../../../forcing/g4/key")f1h3
run() {
    local key=$1 side_sign=$2 goal_sign=$3 name=$4 stats=$5
    local path=$out/$name
    PILOT_SIDE=white PILOT_SIGN=$side_sign "$out/counter" "$key" 4 4096 14 0 \
        >"$path.plan" 2>"$path.search"
    awk 'NR==1 && ($6!=0 || $7!=0){exit 1} END{if(NR!=2)exit 1}' "$path.search"
    printf '%s\n' "${root}e6d5h3c8f7f5c8f5g7g6f5g6f8h6d2h6d5c4a3c4e7e5c4e5c7c6e5c6" | cmp - "$path.plan"
    PILOT_SIDE=black PILOT_SIGN=$goal_sign "$bin/finish" "$key" "$path.plan" 1000 "$path" >"$path.finish"
    printf '%s\t1\n' "$key" >"$path/manifest"
    printf '%s\t%s\t%s\n' "$key" "$goal_sign" "$stats" >"$path/expected"
    for v in verify verifybits; do
        "$bin/black/$v" "$path" <"$path/manifest" | cmp - "$path/expected"
    done
    cat "$path/expected"
}
run "$root" -1 1 full $'15\t15\t7\t14'
run "${root}e6d5" 1 -1 child $'14\t14\t6\t13'
tail -n +2 "$out/full/1.dag" | cmp - "$out/child/1.dag"
# Neither hitting a tiny slot cap nor a win for the search target
# authorizes extracting a strategy for the opponent.
reject() {
    if PILOT_SIDE=$1 PILOT_SIGN=$2 "$out/counter" "$root" 4 "$3" 14 0 \
            >"$out/$4.plan" 2>"$out/$4.search"; then exit 1; fi
    [[ ! -s "$out/$4.plan" ]]
    grep -qx 'no counter proposal' "$out/$4.search"
}
reject white -1 4 limited
reject black 1 4096 favorable
awk 'NR==1 && !($1>0 && $2>0){exit 1}' "$out/limited.search"
awk 'NR==1 && !($1==0 && $2>0){exit 1}' "$out/favorable.search"

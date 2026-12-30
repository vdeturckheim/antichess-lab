#!/usr/bin/env bash
set -euo pipefail
[[ $# == 4 && ($1 == control || $1 == donor) ]] || {
    echo 'usage: WDL=... finish.sh control|donor PILOT_BIN WHITE_BIN NEW_DIRECTORY' >&2
    exit 2
}
: "${WDL:?supply the colon-separated directories containing WDL and DTZ tables}"
d=$(cd "$(dirname "$0")" && pwd)
p=$(realpath -e "$2")
v=$(realpath -e "$3")
mkdir -- "$4"
o=$(realpath -e "$4")
root=$(awk 'NR==1{print $1}' "$d/white.sign")
zstd -qdc "$d/draft.zst" >"$o/draft"
unset PILOT_RESUME_MOVES PILOT_DONOR_KEY PILOT_DONOR_MOVES
if [[ $1 == donor ]]; then
    zstd -qdc "$d/../rc8/extra/f8.zst" >"$o/donor.dag"
    export PILOT_DONOR_KEY="${root%e7f8}a7a6b1d1e7f8" PILOT_DONOR_MOVES="$o/donor.dag"
fi
export PILOT_SIDE=white PILOT_SIGN=1 WDL_PIECES=6 PILOT_PRUNE=6
export PILOT_MERGE=first PILOT_DEFER_MISSING=1 PILOT_RESET_DEPTH=32
/usr/bin/time -f '%e %U %M %x' -o "$o/time" \
    "$p/finish-small" "$root" "$o/draft" 103000000 "$o/stream" >"$o/stats"
printf '%s\t1\n' "$root" >"$o/manifest"
"$v/verify" "$o/stream" <"$o/manifest" >"$o/verified"
"${WHITE_BITS:-$v/verifybits}" "$o/stream" <"$o/manifest" |cmp - "$o/verified"
cat "$o/stats" "$o/verified"

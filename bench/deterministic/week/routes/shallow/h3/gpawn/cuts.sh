#!/usr/bin/env bash
# Optional. Run after replay.sh. No holes are assumed won.
set -euo pipefail
export LC_ALL=C
w=$(realpath "$1")
cd "$2"
k=$(tail -1 keys)
g=${k}g7g5
f=${g}f2f4g5f4
pawn=${f}g4g5
for path in h5 e5;do
    case "$path" in
        h5) t=${pawn}h7h5g5h6f8a8; id=na3; last=e1f2;;
        e5) t=${pawn}e7e5; id=g6; last=d2d3;;
    esac
    awk -F'\t' -v g="$g" -v f="$f" -v t="$t" '
      function child(k){return index($1,k)==1 && length($1)==length(k)+4}
      child(g)||child(f)||child(t)' trees >"$path.trees"
    "$w/join" "$g" /dev/null "$path.trees" "$path-cut" \
        kf2.main/manifest kf2.main "$id.main/manifest" "$id.main" >"$path.gaps"
    [[ ! -f $path-cut/1.dag ]]
    awk -F'\t' '$2!="missing"{exit 1}{print $1}' "$path.gaps" |sort | \
        cmp - <(printf '%s\n' "${g}e1d1" "${g}f2f3" "$t$last" |sort)
    printf '%s\n' "$path cut matches all three expected gaps."
done

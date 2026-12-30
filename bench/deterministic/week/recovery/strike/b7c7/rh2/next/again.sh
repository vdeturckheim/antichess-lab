#!/usr/bin/env bash
# Rebuild one of the seven strategies, or the three small supporting lines.
set -euo pipefail
export LC_ALL=C WDL_PIECES=0 QUIET=16
unset D5_NO_SHARE JOIN_SELECT JOIN_COUNTER PREFIX_ABLATION
(($#==4)) || { echo "usage: again.sh BIN EMIT LABEL NEW_DIR" >&2;exit 2; }
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
emit=$(realpath "$2")
label=$3
case "$label" in b2b4|e2e3|e2e4|f8e8|f8f1|f8f7|f8h8|f1c1|e7g5|e7f7) ;; *) exit 2;; esac
mkdir -- "$4"
cd -- "$4"
root=$(cut -f1 "$p/$label.sign")
i=0
while read -r tag key cap profile scale;do
    [[ $tag == "$label" ]] || continue
    i=$((i+1))
    "$emit" "$key" "$cap" "$profile" "$scale" >"$i.dag" 2>>search.log
    printf '%s\t1\n' "$key" >>input
done <"$p/plan.tsv"
((i>0))
"$w/verify-dag" . <input >leaves
"$w/verify-dag-bits" . <input |cmp - leaves
if ((i>1));then
    "$w/join" "$root" input /dev/null built input . >missing
    [[ ! -s missing ]]
    dir=built
else
    dir=.
fi
printf '%s\t1\n' "$root" >manifest
"$w/verify-dag" "$dir" <manifest >sign
"$w/verify-dag-bits" "$dir" <manifest |cmp - sign
cmp "$p/$label.sign" sign
zstd -qdc "$p/$label.zst" |cmp - "$dir/1.dag"
echo "$label verified and reproduced"

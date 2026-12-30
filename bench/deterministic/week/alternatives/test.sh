#!/usr/bin/env bash
# Offline supervisor and collector regressions, including resume after STOP.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
t=$(mktemp -d)
trap 'rm -rf -- "$t"' EXIT
cd "$t"
bash "$p/tally.sh" "$w" "$t/base"
echo '15 0 7 683351'|cmp - base/counts
test "$(wc -l <base/missing)" == 7
if bash "$p/tally.sh" "$w" "$t/duplicate" "$p/a3/proof.gz" 2>invalid;then exit 1;fi
grep -q 'duplicate key' invalid
test ! -f duplicate/COMPLETE
export MAX_CYCLES=1 USE_GPU=0 STEPS=1 MIN_RAM_KB=0 MIN_FREE_KB=0
run(){
    bash "$p/supervise.sh" "$w" "$t" "$t/work" 0 "$(( $(date +%s)+180 ))"
}
run
root=work/xc2c4b8c6g2g4
test "$(wc -l <"$root/timeline")" == 1
test -s "$root/black.plan"
touch work/STOP
run
test "$(wc -l <"$root/timeline")" == 1
rm work/STOP
run
test "$(wc -l <"$root/timeline")" == 2
"$w/book" "$root/cache.db" check
test ! -e "$root/verdict.gz"
echo 'PASS legal denominator, independent replay, duplicate rejection, halt and resume'

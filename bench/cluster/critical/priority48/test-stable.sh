#!/usr/bin/env bash
set -euo pipefail
src=$(cd "$(dirname "$0")" && pwd)
d=$(mktemp -d)
trap 'rm -rf -- "$d"' EXIT
cd "$d"
g++ -std=c++20 -Wall -Wextra -O3 "$src/stable.cpp" -o rank48
cat >rank48.inner <<'SCRIPT'
#!/usr/bin/env bash
set -euo pipefail
if [[ -e fresh ]];then
    printf 'x\tB\n' >status.tsv
    printf 'x\tB\n' >todo.tsv
    cp status.tsv latest.tsv
fi
# The inner reader must see only the prior pair, even during republication.
test "$3" == tried && test "$4" == 384 && test "$5" == 96
if (echo no >"$1") 2>/dev/null;then exit 1;fi
if (echo no >"$2") 2>/dev/null;then exit 1;fi
cat "$1" "$2"
SCRIPT
chmod +x rank48.inner
run(){ ./rank48 latest.tsv todo.tsv tried 384 96; }
printf 'x\tA\n' >expected
printf 'x\tB\n' >new
cp expected status.tsv
cp expected todo.tsv
sleep .05
cp expected latest.tsv
touch fresh
run |cmp - <(cat expected expected)
rm fresh
# A writer truncates todo, then replaces status, then copies status to latest.
printf 'x\tC' >todo.tsv
(
  sleep .25
  printf 'x\tC\n' >status.tsv
  cp status.tsv todo.tsv
  sleep .1
  cp status.tsv latest.tsv
) &
pid=$!
run >result
wait "$pid"
cmp result <(cat status.tsv todo.tsv)
# An invalid incomplete row cannot be passed through on timeout.
printf 'x\tD' >todo.tsv
sleep .05
cp status.tsv latest.tsv
if run >result;then exit 1;else [[ $? == 3 ]];fi
test ! -s result
echo PASS

#!/usr/bin/env bash
# From a fresh directory immediately below a GB10 worker.
set -euo pipefail
umask 077
repo=$(realpath "$1")
p=$repo/bench/cluster/cache
test ! -e cursor && test ! -e index.bin && test ! -e snapshot
cp "$p"/{install,round,loop}.sh .
flags=(-mcpu=native -O3 -std=c++20 -I"$repo")
for src in build exchange mirror catalog stage;do
    g++ "${flags[@]}" "$p/$src.cpp" -pthread -lrdmacm -o "$src-tool"
done
mv build-tool build
mv exchange-tool exchange
g++ "${flags[@]}" "$repo/bench/c4gpu/early/perfpressure/bridges.cpp" -o bridges
mkdir snapshot private baseline
files=(../trees-joined/{todo,status,children}.tsv)
stat -c '%s %y' "${files[@]}" >before
cp "${files[@]}" snapshot
stat -c '%s %y' "${files[@]}" >after
cmp before after
for input in snapshot/*.tsv;do
    [[ -s $input && $(tail -c1 "$input"|wc -l) == 1 ]]
done
./bridges snapshot 8 >buckets
cat snapshot/todo.tsv open-*.tsv >targets
cp ../all.tsv all.tsv
/usr/bin/time -f '%e %M' -o time ./build all.tsv ../trees/certificates.tsv >stats
head -c "$(cat cursor)" ../trees/certificates.tsv >private/certificates.tsv
cp ../trees-joined/lift.memo baseline/
OMP_NUM_THREADS=2 ../lift.base private baseline ../seed <all.tsv 2>base.log

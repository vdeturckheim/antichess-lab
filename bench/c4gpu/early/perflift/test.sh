#!/usr/bin/env bash
# Run on Linux with GCC, OpenMP and libcrypto.so.3.
set -euo pipefail
ulimit -c 0
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
repo=${REPO_ROOT:-$(cd "$p/../../../.." && pwd)}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
flags=(-std=c++20 -O3 -I"$repo" -I"$p/.." -fopenmp)
if [[ $(uname -m) == aarch64 ]];then flags+=(-mcpu=native);fi
if [[ ${SANITIZE:-0} == 1 ]];then
    flags+=(-O1 -g -fsanitize=address,undefined -fno-sanitize-recover=all -fno-omit-frame-pointer)
fi
build(){
    "${CXX:-g++}" "${flags[@]}" -DLIFT_MAPPED -DLIFT_MEMO "$1" -l:libcrypto.so.3 -o "$2"
}
build "$p/../lift.cpp" ref
build "$p/lift-fast.cpp" fast
"${CXX:-g++}" -std=c++20 -O2 -I"$repo" "$p/cases.cpp" -o cases
"${CXX:-g++}" -std=c++20 -O2 "$repo/tests/replay.cpp" -o replay
mkdir trees
./cases >seed
cp seed all.tsv
head -1 seed >>all.tsv
./ref trees joined seed <all.tsv
mv joined original
./fast trees joined seed <all.tsv
diff -qr --exclude=lift.memo original joined
wc -l joined/{children,todo,status}.tsv
for uci in d5e6 d4e3 a7a8{n,b,r,q,k} h2h1{n,b,r,q,k} a7b8k;do
    grep -Fq "$uci"$'\t' joined/children.tsv
done
mv joined generated
# Mandatory capture leads to a terminal child. The first path owns a join.
# Include an alias whose own path is unrelated and a second parent at clock 99.
printf 'x\t8/8/8/8/8/2p5/1P6/8 w - - 0 1\n' >seed
cat seed >all.tsv
printf 'xa\t8/8/8/8/8/2p5/1P6/8 w - - 0 1\n' >>all.tsv
printf 'xb\t8/8/8/8/8/2p5/1P6/8 w - - 99 1\n' >>all.tsv
printf 'xb2c3\t8/8/8/8/8/2P5/8/8 b - - 0 1\n' >>all.tsv
for bin in ref fast;do
    printf 'xb2c3\t{"outcome":"win","children":[]}\npartial' >trees/certificates.tsv
    printf '{"outcome":"win","children":[]}\n' >trees/xb2c3.json
    ./"$bin" trees joined seed <all.tsv 2>cold
    grep -Fq 'cannot lift xb draw risk' cold
    test ! -e trees/xb2c3.json
    test "$(wc -l <trees/certificates.tsv)" = 2
    test ! -e joined/xb.json
    test ! -e joined/xa.json
    ./replay "$(cut -f2 seed)" joined/x.json | grep -Fx loss,2
    ./"$bin" trees joined seed <all.tsv 2>warm
    grep -Fq 'memo hits 1 replays 0' warm
    mv joined "$bin.out"
done
diff -qr --exclude=lift.memo ref.out fast.out
reject(){
    for bin in ref fast;do
        if ./"$bin" trees "$bin.out" seed <"$1" 2>log;then
            echo "unexpected success $bin"
            exit 1
        fi
        grep -Fq "$2" log
    done
}
sed '2s/^xa/x/;2s/0 1$/1 1/' all.tsv >ambiguous
reject ambiguous 'ambiguous key'
sed '2s/^xa/xz/' all.tsv >invalid
reject invalid 'bad key'
sed -i '2s/win/loss/' trees/certificates.tsv
reject all.tsv 'wrong terminal result'
echo 'Differential tests and independent replay passed.'
bash "$p/joins.sh"

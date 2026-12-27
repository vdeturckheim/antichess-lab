#!/usr/bin/env bash
# Small one-core prefetch sweep, run on a private frozen snapshot only.
set -euo pipefail
export LC_ALL=C OMP_THREAD_LIMIT=1
p=$(cd "$(dirname "$0")" && pwd)
repo=${REPO_ROOT:-$(cd "$p/../../../.." && pwd)}
src=$(realpath "${1:?frozen worker directory}")
rounds=${2:-1}
[[ $rounds =~ ^[1-9][0-9]*$ ]] || exit 2
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
mkdir trees
cp "$src"/{seed,all.tsv} .
cp "$src/trees/certificates.tsv" trees/
sha256sum seed all.tsv trees/certificates.tsv >&2
flags=(-std=c++20 -O3 -fopenmp -I"$repo" -I"$p/.." -DLIFT_MAPPED -DLIFT_MEMO)
if [[ $(uname -m) == aarch64 ]];then flags+=(-mcpu=native);fi
build(){
    sed -e '1i #include <chrono>' \
        -e "s/constexpr int window=16;/constexpr int window=$1;/" \
        -e '/^ exception_ptr failure;/i const auto start=chrono::steady_clock::now();' \
        -e '/^ if(failure)rethrow_exception(failure);/a cerr<<"expansion "<<chrono::duration<double>(chrono::steady_clock::now()-start).count()<<endl;' \
        "$p/lift-fast.cpp" >tuned.cpp
    grep -Fq "constexpr int window=$1;" tuned.cpp
    "${CXX:-g++}" "${flags[@]}" tuned.cpp -l:libcrypto.so.3 -o "probe-$1"
}
echo 'sample,phase,window,expand_s,wall_s,user_s,system_s,rss_kib'
sample=0
run(){
    local width=$1 phase=$2
    ((++sample))
    if [[ -d $width.out ]];then mv "$width.out" joined;fi
    /usr/bin/time -f '%e,%U,%S,%M' -o measure "./probe-$width" trees joined seed <all.tsv 2>log
    mv joined "$width.out"
    if [[ $width != 16 ]];then diff -qr --exclude=lift.memo 16.out "$width.out" >&2;fi
    seconds=$(awk '$1=="expansion"{print $2}' log)
    [[ -n $seconds ]] || exit 1
    echo "$sample,$phase,$width,$seconds,$(cat measure)"
}
for width in 16 1 4 8 32;do
    build "$width"
    run "$width" cold
done
for ((n=1;n<=rounds;++n));do
    for width in 1 4 8 16 32 32 16 8 4 1;do run "$width" warm;done
done

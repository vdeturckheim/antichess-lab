#!/usr/bin/env bash
# From repo root. Build into a NEW scratch directory. Does not run or replace a worker.
set -euo pipefail
here=$(realpath "$(dirname "$0")")
out=$(realpath -m "$1")
mode=$2
case $mode in full|mini|mini-baseline|mini-overflow|retry) ;; *) echo "need full, mini, mini-baseline, mini-overflow or retry" >&2; exit 2;; esac
mkdir "$out"
build=$(mktemp -d "$out/build.XXXXXX")
trap 'rm -rf "$build"' EXIT
d=bench/cluster/critical
mkdir -p "$build/$d" "$build/bench/c4gpu/early" "$build/tests"
cp -r src "$build/"
cp tests/{batch.cu,replay.cpp} "$build/tests/"
cp "$d"/{service.hpp,build-service.sh} "$build/$d/"
cp bench/c4gpu/early/build.sh "$build/bench/c4gpu/early/"
cd "$build"
if [[ $mode == mini* ]];then
  sed -i -e 's/constexpr int capacity = 480;/constexpr int capacity = 48;/' \
         -e 's/constexpr size_t arena = 1800000000;/constexpr size_t arena = 12000000;/' tests/batch.cu
  grep -q 'constexpr int capacity = 48;' tests/batch.cu
  grep -q 'constexpr size_t arena = 12000000;' tests/batch.cu
fi
if [[ $mode == retry ]];then
  sed -i -e 's/constexpr int capacity = 480;/constexpr int capacity = 32;/' \
         -e 's/constexpr size_t arena = 1800000000;/constexpr size_t arena = 320000000;/' tests/batch.cu
  grep -q 'constexpr int capacity = 32;' tests/batch.cu
  grep -q 'constexpr size_t arena = 320000000;' tests/batch.cu
fi
if [[ $mode == mini-overflow ]];then
  sed -i 's/-DBATCH_PROOF_CAP=131072/-DBATCH_PROOF_CAP=4/' "$d/build-service.sh"
  grep -q -- '-DBATCH_PROOF_CAP=4 ' "$d/build-service.sh"
fi
if [[ $mode != mini-baseline ]];then
  sed -i '/unsigned short count = 0;/a\  unsigned short winner = 0;' src/tree.hpp
  sed -n '/^template <Backend Policy = Backend::tickets, class Group,/,/^}$/p' src/gpu.cu >original.cuh
  {
    echo 'static_assert(sizeof(Node) == 20);'
    cat "$here/memo.cuh"
    sed -e '/unsigned best = cap, choices = 0;/a\
    if (std::is_same_v<Cache, std::nullptr_t> \&\& n.winner) {\
      firstBest = n.first + (n.winner \& 255u) - 1;\
      choices = n.winner >> 8;\
      best = priority<Policy>(tree[firstBest], depth + parity);\
    } else' \
        -e '/^      propagate(tree, parent);$/c\
      if constexpr (std::is_same_v<Cache, std::nullptr_t>)\
        summarize<Policy>(tree, parent, depth + parity);\
      else\
        propagate(tree, parent);' original.cuh
  } >modified.cuh
  sed -i -e '/^template <Backend Policy = Backend::tickets, class Group,/r modified.cuh' \
         -e '/^template <Backend Policy = Backend::tickets, class Group,/,/^}$/d' src/gpu.cu
  [[ $(grep -c '^ticketRound(' src/gpu.cu) == 1 ]]
  grep -Fq 'std::nullptr_t> && n.winner' src/gpu.cu
  grep -Fq 'summarize<Policy>' src/gpu.cu
  grep -Fq 'unsigned short winner' src/tree.hpp
fi
FRONTIER_FULL=1 bash "$d/build-service.sh"
cp build/frontier/request "$out/request"
cp build/frontier/server "$out/server.$mode"
echo "Built $out/server.$mode"

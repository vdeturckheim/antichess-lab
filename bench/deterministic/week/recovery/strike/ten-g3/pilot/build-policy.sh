#!/usr/bin/env bash
# Build the optional safety proposal generator. The independent checkers
# use neither the endgame files nor the proposal generator.
set -euo pipefail
export LC_ALL=C
[[ $# == 1 ]]
p=$(cd "$(dirname "$0")" && pwd)
nx=$p/../../nxh3
repo=$(cd "$p/../../../../../../.." && pwd)
leaf=$repo/bench/cluster/leaf
mkdir "$1"
cd "$1"
cp "$leaf/Cargo.toml" "$leaf/Cargo.lock" .
# A policy that ignores the quiet clock cannot assume that a blessed
# loss remains safe after a single reversible move. Use unclocked labels
# only for move ordering. All safety claims must reach replay.
cat "$nx/cache.rs" "$leaf/guide.rs" |awk '
    /Ok\(Wdl::Win\) =>/ {sub(/Wdl::Win/, "Wdl::Win | Wdl::CursedWin"); ++win}
    /Ok\(Wdl::Loss\) =>/ {sub(/Wdl::Loss/, "Wdl::Loss | Wdl::BlessedLoss"); ++loss}
    /Tablebase::<Antichess>::new\(\)/ {
        sub(/Tablebase::<Antichess>::new\(\)/, "Tablebase::<Antichess>::with_filesystem(Arc::new(Cache{disk:OsFilesystem::new(),left:Mutex::new(512*1024*1024)}))")
        ++cache
    }
    {print}
    END {if (win!=1 || loss!=1 || cache!=1) exit 1}
' >guide.rs
cargo build --locked --release -j1 --target-dir "$PWD/target"
cc=("${CXX:-g++}" -O3 -std=c++23 -I"$repo" -I"$repo/bench/hard-search")
"${cc[@]}" -DSMALL_ORBITS "$nx/propose.cpp" target/release/libleaf_guide.a -ldl -pthread -o propose
for v in bits mail;do "${cc[@]}" "$nx/kd8/$v.cpp" -o "$v";done

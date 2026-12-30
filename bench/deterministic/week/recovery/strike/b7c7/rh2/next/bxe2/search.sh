#!/usr/bin/env bash
# Rebuild the White proof from its root. The external tables only
# discourage selected branches. Independent replay consumes none.
set -euo pipefail
export LC_ALL=C
unset D5_NO_SHARE
[[ $# == 2 ]] || { echo "usage: search.sh WHITE_BIN NEW_DIRECTORY" >&2; exit 1; }
: "${WDL:?set WDL to the local antichess table directories}"
p=$(cd "$(dirname "$0")" && pwd)
week=$(cd "$p/../../../../../.." && pwd)
repo=$(cd "$week/../../.." && pwd)
v=$(realpath "$1")
mkdir -- "$2"
cd -- "$2"
# During proposal only, classify cursed wins and blessed losses without
# the clock. Both checkers independently enforce the move counter.
leaf="$repo/bench/cluster/leaf"
mkdir native
cp "$leaf/"{Cargo.toml,Cargo.lock} native/
cat "$p/../../../../nxh3/cache.rs" "$leaf/guide.rs" | \
sed -e 's/Ok(Wdl::Win) =>/Ok(Wdl::Win) | Ok(Wdl::CursedWin) =>/' \
    -e 's/Ok(Wdl::Loss) =>/Ok(Wdl::Loss) | Ok(Wdl::BlessedLoss) =>/' \
    -e "s/Tablebase::<Antichess>::new()/Tablebase::<Antichess>::with_filesystem(Arc::new(Cache{disk:OsFilesystem::new(),left:Mutex::new(512*1024*1024)}))/" >native/guide.rs
cargo build --locked --release -j1 --manifest-path native/Cargo.toml --target-dir "$PWD/build"
lib="$PWD/build/release/libleaf_guide.a"
"${CXX:-g++}" -std=c++23 -O3 -march=native -DDFPN_WDL -I"$repo" -I"$repo/bench/hard-search" \
    -I"$week/bridge" -I"$v/shared" "$v/shared/shared.cpp" "$lib" -ldl -pthread -o split
root=$(head -1 "$p/manifest"|cut -f1)
k=${root}g1e2
printf '%s\n' "$k"{a7a5,c7c5,e7c6,e7c8,e7d5,e7f5} >simple
printf '%s\n' "$k"{a7a6,c7c6,e7g6,e7g8,g5g4} >other
jobs=${JOBS:-1}
[[ $jobs =~ ^[1-4]$ ]] || exit 2
round() {
    local in=$1 out=$2
    mkdir "$out"
    export WDL_PIECES=$3 SLOTS=$4 PROFILE=$5 SCALE=$6 HEIGHT=$7
    export out
    xargs -r -P"$jobs" -I% bash -c '
        ./split "$1" white "$SLOTS" "$PROFILE" "$SCALE" "$HEIGHT" "$out/$1.gaps" \
            >"$out/$1.tsv" 2>"$out/$1.log"
    ' _ % <"$in"
    cat "$out/"*.tsv >>trees
    cat "$out/"*.gaps >"$out/next"
}
round simple first 0 10000000 13 7 3
test ! -s first/next
round other second 4 46000000 16 4 2
for next in third fourth; do
    if [[ $next == third ]]; then from=second; scale=5; else from=third; scale=9; fi
    [[ -s $from/next ]] || break
    round "$from/next" "$next" 4 35000000 13 "$scale" 2
done
"$v/join" "$root" /dev/null trees proof >gaps
zstd -qdc "$p/white.zst" |cmp - proof/1.dag
ln proof/1.dag proof/2.dag
for program in verify verifybits; do
    "$v/$program" proof <"$p/manifest" |cmp - "$p/sign.tsv"
done

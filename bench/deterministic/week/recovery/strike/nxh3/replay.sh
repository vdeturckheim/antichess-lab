#!/usr/bin/env bash
# Verify five replies without search or tablebase access. Optionally
# regenerate all five from finite DFPN and the seed-guided WDL proposal.
set -euo pipefail
export LC_ALL=C
[[ $# == 1 || ( $# == 2 && $2 == --regenerate ) ]] || { echo "usage: replay.sh NEW_DIRECTORY [--regenerate]" >&2;exit 1; }
d=$(cd "$(dirname "$0")" && pwd)
repo=${F3_REPO:-$(realpath "$d/../../../../../..")}
f3=${NXH3_F3:-$(realpath "$d/../f3")}
week="$repo/bench/deterministic/week"
mkdir -- "$1"
cd "$1"
base=$(cat "$d/root")
[[ ${#base} == 149 && ${base:129} == f2f3b3f3g2f3h8h3g1h3 ]]
bd7=${base}c8d7h3f2
kd8=${base}e7d8h3f2
cc=(c++ -std=c++23 -O3 -I"$repo")
for name in white-mail white-bits;do "${cc[@]}" "$f3/$name.cpp" -o "$name";done
verify(){
    ./white-mail "$1" <"$2" >"$2.stats"
    ./white-bits "$1" <"$2" |cmp - "$2.stats"
    printf '%s ' "$2"
    cat "$2.stats"
}
for name in bd7 kd8;do
    zstd -qdc "$d/$name-c5.zst" >"$name-c5"
    verify "${!name}c7c5" "$name-c5"
done
bash "$week/shortcut/build.sh" bin
zstd -qdc "$d/wins.zst" >trees
bin/check <trees >sign
bin/bits <trees |cmp - sign
printf '%s\t1\t13\n' "${bd7}d7c6" "${kd8}c8a6" "${kd8}c8b7" |cmp - sign
echo 'three 13-node White wins'
if [[ ${2:-} == --regenerate ]];then
    : "${WDL:?set WDL to the local antichess .stbw and .gtbw directories}"
    while read -r key _;do
        bin/split "$key" white 2800000 13 4 3 gaps >>generated 2>>generator.log
        test ! -s gaps
    done <sign
    cmp trees generated
    leaf="$repo/bench/cluster/leaf"
    mkdir native
    cp "$leaf/Cargo.lock" "$leaf/Cargo.toml" native/
    # Private adaptation draws a distinction between clocks and geometric
    # reachability. Treat cursed wins as wins and blessed losses as losses
    # while proposing an invariant that ignores the move counter.
    cat "$d/cache.rs" "$leaf/guide.rs" |sed '
      s/Ok(Wdl::Win) =>/Ok(Wdl::CursedWin) | Ok(Wdl::Win) =>/
      s/Ok(Wdl::Loss) =>/Ok(Wdl::BlessedLoss) | Ok(Wdl::Loss) =>/
      s/Tablebase::<Antichess>::new()/Tablebase::<Antichess>::with_filesystem(Arc::new(Cache{disk:OsFilesystem::new(),left:Mutex::new(512*1024*1024)}))/
    ' >native/guide.rs
    cargo build --locked --release -j1 --manifest-path native/Cargo.toml --target-dir "$PWD/target"
    "${cc[@]}" "$d/propose.cpp" target/release/libleaf_guide.a -ldl -pthread -o propose
    for name in bd7 kd8;do
        key="${!name}c7c5"
        zstd -qdc "$d/$name-c5.keys.zst" >"$name.keys"
        ./propose "$key" "$name.keys" 6000000 15 /dev/null >"$name.new"
        cmp "$name-c5" "$name.new"
    done
    head -c 1000 kd8-c5 >prefix
    ./propose "${kd8}c7c5" kd8.keys 6000000 15 prefix >continued
    cmp continued kd8-c5
fi

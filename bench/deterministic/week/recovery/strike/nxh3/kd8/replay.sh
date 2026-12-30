#!/usr/bin/env bash
# Independent replay needs neither WDL files nor a search executable.
set -euo pipefail
export LC_ALL=C
[[ $# == 1 || ( $# == 2 && $2 == --regenerate ) ]] || { echo "usage: replay.sh NEW_DIRECTORY [--regenerate]" >&2;exit 1; }
d=$(cd "$(dirname "$0")" && pwd)
repo=${F3_REPO:-$(realpath "$d/../../../../../../..")}
week="$repo/bench/deterministic/week"
root=$(cat "$d/root")
[[ $root == "$(cat "$d/../root")e7d8h3f2" ]]
mkdir -- "$1"
cd "$1"
cc=(c++ -std=c++23 -O3 -I"$repo")
zstd -qdc "$d/policy.zst" >policy
for verifier in mail bits;do
    "${cc[@]}" "$d/$verifier.cpp" -o "$verifier"
    "./$verifier" "$root" <policy >"$verifier.stats"
    if "./$verifier" "$root" </dev/null 2>/dev/null;then exit 1;fi
done
cmp mail.stats bits.stats
cmp mail.stats "$d/stats"
cat mail.stats
# Both of these positions are legal Black replies represented in the
# verified policy. Check each alternate route from the initial position.
"${cc[@]}" "$d/twins.cpp" -o pair-mail
"${cc[@]}" -DBITBOARD "$d/twins.cpp" -o pair-bits
./pair-mail "$root" >transpositions.tsv
./pair-bits "$root" |cmp - transpositions.tsv
if [[ ${2:-} == --regenerate ]];then
    : "${WDL:?set WDL to the local antichess .stbw and .gtbw directories}"
    leaf="$repo/bench/cluster/leaf"
    cargo build --locked --release -j1 --manifest-path "$leaf/Cargo.toml" --target-dir "$PWD/target"
    lib="$PWD/target/release/libleaf_guide.a"
    unset D5_NO_SHARE
    bash "$week/shortcut/build.sh" jobs
    bash "$week/alternatives/d5/build.sh" jobs shared
    "${cc[@]}" -DDFPN_WDL -I"$repo/bench/hard-search" -I"$week/bridge" -Ishared "$d/seed.cpp" "$lib" -ldl -pthread -o seed
    WDL_PIECES=4 ./seed "$root" >seed.keys
    zstd -qdc "$d/seeds.zst" |cmp - seed.keys
    mkdir native
    cp "$leaf/Cargo.lock" "$leaf/Cargo.toml" native/
    cat "$d/../cache.rs" "$leaf/guide.rs" |sed '
      s/Ok(Wdl::Win) =>/Ok(Wdl::CursedWin) | Ok(Wdl::Win) =>/
      s/Ok(Wdl::Loss) =>/Ok(Wdl::BlessedLoss) | Ok(Wdl::Loss) =>/
      s/Tablebase::<Antichess>::new()/Tablebase::<Antichess>::with_filesystem(Arc::new(Cache{disk:OsFilesystem::new(),left:Mutex::new(512*1024*1024)}))/
    ' >native/guide.rs
    cargo build --locked --release -j1 --manifest-path native/Cargo.toml --target-dir "$PWD/target"
    "${cc[@]}" -DSMALL_ORBITS "$d/../propose.cpp" "$lib" -ldl -pthread -o propose
    ./propose "$root" seed.keys 70000000 15 "${PREFIX_FILE:-/dev/null}" >generated
    cmp generated policy
fi

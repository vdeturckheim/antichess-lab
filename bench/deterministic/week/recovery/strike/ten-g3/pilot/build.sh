#!/usr/bin/env bash
# A fresh build needs neither a search cluster nor prior CUDA binaries.
set -euo pipefail
export LC_ALL=C
[[ $# == 1 ]] || { echo "usage: build.sh NEW_DIRECTORY" >&2; exit 1; }
p=$(cd "$(dirname "$0")" && pwd)
week=$(cd "$p/../../../.." && pwd)
repo=$(cd "$week/../../.." && pwd)
mkdir -- "$1"
out=$(realpath "$1")
leaf="$repo/bench/cluster/leaf"
case ${PILOT_CACHE:-0} in
    0) ;;
    1)
        # A bounded immutable file cache. Keep the Rust WDL labels and
        # DTZ rounding exactly as provided by the ordinary leaf guide.
        mkdir "$out/leaf"
        cp "$leaf/Cargo.lock" "$leaf/Cargo.toml" "$out/leaf/"
        cat "$p/../../nxh3/cache.rs" "$leaf/guide.rs" |awk '
            /Tablebase::<Antichess>::new\(\)/ {
                sub(/Tablebase::<Antichess>::new\(\)/, "Tablebase::<Antichess>::with_filesystem(Arc::new(Cache{disk:OsFilesystem::new(),left:Mutex::new(512*1024*1024)}))")
                ++hits
            }
            {print}
            END {if (hits != 1) exit 1}
        ' >"$out/leaf/guide.rs"
        leaf="$out/leaf"
        ;;
    *) echo "PILOT_CACHE must be 0 or 1" >&2; exit 1 ;;
esac
cargo build --locked --release -j1 --manifest-path "$leaf/Cargo.toml" \
    --target-dir "$out/cargo"
CERT_NODES=2000000 bash "$week/shortcut/build.sh" "$out/jobs"
bash "$week/recovery/pawn/nh4/build.sh" "$out" "$out/white"
bash "$p/make.sh" "$out"

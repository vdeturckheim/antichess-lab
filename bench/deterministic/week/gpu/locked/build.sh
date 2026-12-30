#!/usr/bin/env bash
# Build in a new directory without changing the production guide.
set -euo pipefail
[[ $# == 1 ]] || exit 2
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$d/../..")
repo=$(realpath "$week/../../..")
mkdir "$1";cd "$1"
leaf=$repo/bench/cluster/leaf
mkdir cached
cp "$leaf"/Cargo.{toml,lock} cached/
{
    sed 's/n > 20\*1024\*1024/n > 1024*1024*1024/' "$week/recovery/strike/nxh3/cache.rs"
    sed 's/Tablebase::<Antichess>::new()/Tablebase::<Antichess>::with_filesystem(Arc::new(Cache{disk:OsFilesystem::new(),left:Mutex::new(3072*1024*1024)}))/' "$leaf/guide.rs"
} >cached/guide.rs
grep -q '3072\*1024' cached/guide.rs
mode=${LOCK_LAYER:-45}
[[ "$mode" =~ ^(45|34|35)$ ]] || exit 2
for target in seed warm;do
    source=$leaf
    if [[ $target == warm ]];then source=$PWD/cached;fi
    cargo build -j2 --release --locked --manifest-path "$source/Cargo.toml" --target-dir "$PWD/rust-$target"
    "${CXX:-g++}" -fopenmp -Wall -Wextra -O3 -march=native -std=c++23 -DLOCK_LAYER="$mode" -I"$repo" \
        "$d/seed.cpp" "rust-$target/release/libleaf_guide.a" -ldl -lpthread -o "$target"
done
if cmp -s seed warm;then echo "expected distinct guide builds" >&2;exit 1;fi
"${CXX:-g++}" -std=c++23 -O3 -march=native -DLOCK_LAYER="$mode" -I"$repo" "$d/validate.cpp" \
    rust-seed/release/libleaf_guide.a -ldl -pthread -o validate
"${NVCC:-nvcc}" -arch="${CUDA_ARCH:-sm_121}" -std=c++20 -O3 -Xcompiler=-fopenmp,-march=native \
    -DLOCK_LAYER="$mode" -I"$repo" "$d/propagate.cu" -o propagate

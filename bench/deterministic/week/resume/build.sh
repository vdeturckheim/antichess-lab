#!/usr/bin/env bash
# Build a private variant of the current week planner. Never modify the input.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
p=$(realpath "$here/..")
out=$(realpath -m "$1")
mkdir -p "$out"
src=$(mktemp "$out/generated.XXXXXX.cpp")
trap 'rm -f "$src"' EXIT
sed -e '/^#include "book.hpp"/a#include "continuation.hpp"' \
    -e '/^    unsigned create(string k,unsigned parent)/,/^    }$/s/^        return id;/        continuation::state.restore(n);\n        return id;/' \
    -e '/^    size_t plan(const Path /a\        continuation::state.startBatch();' \
    -e '/^            auto notation=fen(s.board,s.clock,s.fullmove);/i\            if(continuation::state.reuse(n,ledger::identity(s.board))) {bubble(id);continue;}' \
    -e '/^                    n.estimate(max(1u,p),max(1u,d),e);/a\                    if(n.key==k)continuation::state.remember(k,p,d,e,slots);' \
    -e '/^    tree.load();/i\    continuation::state.open();' \
    -e '/^    tree.exportIntermediate();/a\    continuation::state.finish(tree.nodes);' "$p/tree.cpp" >"$src"
for hook in open restore startBatch reuse remember finish;do
    [[ $(grep -Fc "continuation::state.$hook(" "$src") == 1 ]] || {
        echo "missing or ambiguous integration point $hook" >&2;exit 1
    }
done
inc=()
if [[ -n ${SQLITE_INCLUDE:-} ]];then inc+=(-I"$SQLITE_INCLUDE");fi
"${CXX:-g++}" -std=c++23 -O3 -DNDEBUG -march=native -I"$p" -I"$here" "${inc[@]}" "$src" \
    -l:libsqlite3.so.0 -lzstd -o "$out/tree.new"
"${CXX:-g++}" -std=c++23 -O3 -DNDEBUG -march=native "${inc[@]}" "$here/preload.cpp" \
    -l:libsqlite3.so.0 -lzstd -o "$out/preload.new"
mv -T "$out/preload.new" "$out/preload"
mv -T "$out/tree.new" "$out/tree"

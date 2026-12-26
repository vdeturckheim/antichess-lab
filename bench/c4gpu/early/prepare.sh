#!/usr/bin/env bash
# Generate the path sets from the post-15.e5 FEN. Run after build.sh.
set -euo pipefail
cd "$(dirname "$0")"
[[ ! -e all.tsv ]] || { echo "use a fresh directory for preparation" >&2;exit 1; }
./expand <root.tsv >one
./expand <one >two
cat root.tsv one two >direct
grep -E '^x(b8c6b5c6|c8a6b5a6)[[:space:]]' two >p2
./expand <p2 >p3
./expand <p3 >p4
grep -E '^x(b8c6b5c6(a8b8|c8d7|c8b7)|c8a6b5a6a8a6)' p4 >hard4
./expand <hard4 >hard5
cat p2 p3 hard4 hard5 >wave1
grep '^xc8a6b5a6a8a6f1a6b8a6' hard5 >expected
grep -E '^xb8c6b5c6(a8b8b2b8|c8b7c6b7|c8d7c6d7)' hard4 >>expected
cmp seed expected
./expand <seed >f1
./expand <f1 >f2
./expand <f2 >f3
cat direct wave1 seed f1 f2 f3 >all.tsv

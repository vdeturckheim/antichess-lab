#!/usr/bin/env bash
# Rediscover the White win after 25...f5 with only pre-existing child
# strategies from the previous archive. No prior proof of this root.
set -euo pipefail
export LC_ALL=C
s=bench/knight
d=build/knight
root='6n1/P3k3/8/2P2p2/3K4/7N/6PR/5B2 w - f6 0 26'
start='rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1'
prefix='c2c4 b7b5 c4b5 e7e6 b1c3 d7d5 c3d5 d8d5 d1c2 d5d2 e1d2 g8e7 c2c7 b8d7 c7a7 a8a7 b2b4 a7a2 a1a2 c8a6 b5a6 g7g5 f2f4 g5f4 e2e3 f4e3 d2e3 e6e5 e3d2 e5e4 a2c2 d7c5 b4c5 f8g7 c2c3 g7c3 d2c3 e4e3 c1e3 h7h6 e3h6 h8h6 a6a7 h6h2 h1h2 e7g8 g1h3 e8e7 c3d4 f7f5'
if [[ ${REBUILD:-1} == 1 ]];then
  "$s/white-dag.sh"
  WHITE_BUILD_ONLY=1 "$s/white-pool.sh"
  "$s/harvest-build.sh"
  "$s/bounded.sh"
fi
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
awk -F'\t' -v p="$prefix d4e4 " -v d="$tmp/" \
    '$2=="white" && index($4,p)==1{print d$1,$4}' \
    "$s/ba6/certificates.tsv" >"$tmp/list"
test "$(wc -l <"$tmp/list")" = 535
cut -d' ' -f1 "$tmp/list"|sed 's@^.*/\([^/]*/[^/]*\)$@\1@' >"$tmp/files"
tar -xzf "$s/ba6/proofs.tar.gz" -C "$tmp" -T "$tmp/files"
"$d/pack-white" "$start" 19 "$tmp/index" <"$tmp/list"
for method in harvest bounded;do
  f="$tmp/$method"
  WHITE_POOL="$tmp/index" "$d/$method" 6200000 21 593 1 1 1 "$f" \
    <<<"$root" >"$f.out" 2>"$f.log"
  echo "$method"
  cat "$f.log"
  if [[ $(head -1 "$f.out") == "$f-1.dag" ]];then
    "$d/check" "$root" "$f-1.dag"
    cp "$f-1.dag" "$d/mini-$method.dag"
  else
    echo unresolved
    [[ $method == harvest ]]
  fi
done

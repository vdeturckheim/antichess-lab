#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "${1:?path to native week tools}")
white=$(realpath "${2:?path to White DAG verifiers}")
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
q=$(cat "$d/../root")
k=${q}d7e8e2g1e8d8
a=${k}g8f6h1g1
n=${a}f6g8d8c7
test "$(cat "$d/root")" = "$k"
zstd -qdc "$d/proofs.zst" >"$t/trees"
for c in check bits;do
  "$w/$c" <"$t/trees" >"$t/$c"
  cmp "$t/$c" "$d/signs.tsv"
done
i=0
for move in c8a6 c8e6;do
  i=$((i+1))
  printf '%s\t1\n' "${n}$move" >>"$t/manifest"
  zstd -qdc "$d/$move.zst" >"$t/$i.dag"
done
for c in verify verifybits;do
  "$white/$c" "$t" <"$t/manifest" >"$t/$c"
  cmp "$t/$c" "$d/dags.tsv"
done
cat "$t/check" "$t/verify" >"$t/results"
# Count only exactly matched descendants of the current prefix.
assert_gaps() {
  local key=$1
  shift
  echo "$key"|"$w/check" --positions|"$w/expand"|cut -f1|sort >"$t/expected"
  awk -v r="$key" 'index($1,r)==1 && length($1)==length(r)+4 {if($2!=1)exit 1;print $1}' "$t/results" >"$t/found"
  for x in "$@";do echo "${key}$x" >>"$t/found";done
  sort "$t/found" |cmp - "$t/expected"
}
assert_gaps "${k}g8f6" h1g1
assert_gaps "$a" f6g8
assert_gaps "$n" c8h3 a8b8
echo 'All full histories passed both checkers. The three partial frontiers have 1, 1 and 2 gaps.'

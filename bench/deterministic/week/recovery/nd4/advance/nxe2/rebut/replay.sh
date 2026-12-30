#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "${1:?native week tools}")
white=$(realpath "${2:?White DAG verifiers}")
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
mkdir "$t/all" "$t/rest"
zstd -dcq "$d/proofs.tar.zst" |tar -xf - -C "$t/all"
k="$(cat "$d/../followup/root")g8f6h1g1f6g8d8c7"
{
  printf '%s\t1\n' "${k}a8b8" "${k}a8b8"
  for m in e7e6 e7e5 g7g6 h7h5 a8c8 a8d8 a8e8 a7a5 a8b8;do
    printf '%s\t1\n' "${k}c8h3g2h3$m"
  done
} |cmp - "$d/manifest"
head -n1 "$t/all/1.dag"|grep -qx c7c8
head -n1 "$t/all/2.dag"|grep -qx c7e7
for ((i=2;i<=11;i++));do ln "$t/all/$i.dag" "$t/rest/$((i-1)).dag";done
for p in verify verifybits;do
  {
    head -n1 "$d/manifest" |"$white/$p" "$t/all"
    tail -n +2 "$d/manifest" |"$white/$p" "$t/rest"
  } >"$t/$p"
  cmp "$d/sign.tsv" "$t/$p"
done
assert_gaps(){
  local key=$1
  shift
  echo "$key"|"$w/check" --positions|"$w/expand"|cut -f1|sort >"$t/legal"
  awk -v k="$key" 'index($1,k)==1 && length($1)==length(k)+4 {if($2!=1)exit 1; print $1}' "$t/combined"|sort -u >"$t/covered"
  for m in "$@";do echo "$key$m" >>"$t/covered";done
  sort "$t/covered" |cmp - "$t/legal"
}
f="$d/../followup"
cat "$t/verify" "$f/signs.tsv" "$f/dags.tsv" >"$t/combined"
assert_gaps "$k" c8h3
assert_gaps "${k}c8h3g2h3" a7a6 g7g5 h7h6 g8f6 g8h6
echo 'Verified both White wins against ...Rb8 and nine wins in the ...Bh3 line.'

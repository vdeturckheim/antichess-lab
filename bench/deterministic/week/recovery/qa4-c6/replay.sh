#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "${1:?week tools}")
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
q=xc2c4b8c6d1a4d7d5a4c6b7c6c4d5d8d5g2g4
test "$q" = "$(cat "$d/root")"
a=${q}d5a2a1a2c8g4a2a7
zstd -qdc "$d/proofs.zst" > "$t/all"
for tool in check bits;do
  "$w/$tool" <"$t/all" >"$t/$tool"
  cmp "$t/$tool" "$d/signs.tsv"
done
awk -v q="$q" '
  index($1,q)!=1||seen[$1]++ {exit 1}
  $1==q"d5d2c1d2" && $2==-1 {a++}
  $1==q"d5h1h2h4" && $2==-1 {b++}
  END{if(NR!=192||a!=1||b!=1)exit 1}
' "$t/check"
zstd -dcq "$d/early.zst" >"$t/extra"
"$w/check" <"$t/extra" >"$t/white"
"$w/bits" <"$t/extra" |cmp - "$t/white"
cmp "$t/white" "$d/early.tsv"
awk -v k="${q}c8g4e1d1" 'index($1,k)!=1||$2!=1||length($1)%8!=1{exit 1}
    {s+=$3} END{if(NR!=14||s!=6268)exit 1}' "$t/white"
assert_gap(){
  local root=$1 expected=$2
  shift 2
  echo "$root" |"$w/check" --positions|"$w/expand"|cut -f1|sort >"$t/allmoves"
  awk -v k="$root" 'index($1,k)==1 && length($1)==length(k)+4{if($2!=1)exit 1;print $1}' "$t/check" >"$t/proved"
  test "$(wc -l <"$t/proved")" = "$expected"
  for move in "$@";do echo "$root$move" >>"$t/proved";done
  sort "$t/proved"|cmp - "$t/allmoves"
}
assert_gap "${q}c8g4" 13 a2a3 a2a4 b1a3 b1c3 b2b3 e1d1
cut -c42- "$d/bishopfirst.open"|cmp - <(printf '%s\n' a2a3 a2a4 b1a3 b1c3 b2b3 e1d1)
assert_gap "${a}a8a7" 8 b1a3 b2b3 b2b4 d2d3 e1d1 f2f3 f2f4 g1f3 h2h4
"$w/book" "$t/book.db" add <"$t/all"
for route in king bishop rook;do
  case "$route" in
    king) key=${q}c8g4e1d1; n=1;;
    bishop) key=${a}g4e2a7a8; n=1;;
    rook) key=${a}a8a7; n=40;;
  esac
  awk -v root="$key" 'index($1,root)==1{print $1,0}' "$d/$route.open" "$t/check" >"$t/plan"
  PRIOR_GRAPH="$t/plan" "$w/repair" "$t/book.db" "$key" black 0 1 16 1 "$t/$route"
  test ! -s "$t/$route/win.tsv"
  test "$(wc -l <"$t/$route/gaps")" = "$n"
  sort "$t/$route/gaps"|cmp - "$d/$route.open"
done
echo 'Verified 192 trees, two White refutations and the remaining Black obligations.'

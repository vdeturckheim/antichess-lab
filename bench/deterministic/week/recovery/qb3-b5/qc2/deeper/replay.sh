#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: replay.sh WEEK_BIN PILOT_BIN NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
pilot=$(realpath "$2")
mkdir "$3"
cd "$3"
# Attach these trees to the same eight histories as the earlier audit.
bash "$d/../replay.sh" "$w" prior
zstd -qdc "$d/trees.zst" >trees
"$w/check" <trees >checked
cmp checked "$d/sign"
"$w/bits" <trees |cmp - checked
sourcekey=$(head -n1 prior/moves12)
awk -v k="$sourcekey" '
  index($1,k)!=1 || $2!=1 || seen[$1]++ {exit 1}
  /d2c[23]h8h2h1h2g6g5c1g5f8h6h2h6\t/ {black++;next}
  {white++}
  END {if(black!=2||white!=38)exit 1;print black " Black wins and " white " White wins"}
' checked
n=0
while read -r key;do
    n=$((n+1))
    sed "s/^$sourcekey/$key/" trees >"trees.$n"
    sed "s/^$sourcekey/$key/" checked >"sign.$n"
    for checker in check bits;do
        "$w/$checker" <"trees.$n" |cmp - "sign.$n"
    done
done <prior/moves12
test "$n" = 8
bash "$d/dag.sh" "$d" "$pilot" prior
# Check compulsory recaptures, positions shared across the king routes
# and exact denominators. No game value is assigned to uncovered moves.
children() { echo "$1" |"$w/check" --positions|"$w/expand"|cut -f1|sort; }
for king in c2 c3;do
    root=${sourcekey}d2${king}h8h2h1h2
    q=${root}g6g5c1g5f8h6
    printf "$q%s\n" g5e7 g5h6 h2h6|cmp - <(children "$q")
    echo "${q}h2h6e7e6h6e6"|cmp - <(children "${q}h2h6e7e6")
    echo "${q}g5e7e8e7"|cmp - <(children "${q}g5e7")
    echo "${q}g5e7e8e7h2h6"|cmp - <(children "${q}g5e7e8e7")
    test "$(children "${q}g5e7e8e7h2h6"|wc -l)" = 18
    test "$(children "${q}g5h6"|wc -l)" = 12
    g=${root}f8h6c1h6g6g5h6g5
    children "$g" >choices
    : >lines
    for m in e8d7 e8d8 e8f7 e8f8;do
        grep -qx "$g$m" choices
        echo "${g}${m}g5e7" |cmp - <(children "$g$m")
        echo "${g}${m}g5e7${m:2}e7" |cmp - <(children "${g}${m}g5e7")
        echo "${g}${m}g5e7${m:2}e7" >>lines
    done
    test "$("$w/check" --positions <lines |cut -f2- |sort -u|wc -l)" = 1
done

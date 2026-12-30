#!/usr/bin/env bash
# Every signed result is replayed at its own history. Gaps are scheduling
# inputs, never victories or draws.
set -euo pipefail
export LC_ALL=C JOIN_SELECT=1
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
out=$(realpath -m "$2")
mkdir "$out"
cd "$out"
(cd "$p" && sha256sum --quiet -c SHA256SUMS)
king=xc2c4b8c6d1c2f7f5c2f5b7b5f5b5c6b4b5d7e8d7
a=${king}b1a3
c=${king}b1c3
e6=${a}b4a2a1a2e7e6
qg5=${e6}a2a1f8a3b2a3d8g5
qh4=${e6}c4c5f8c5b2b3c5a3a2a3d8h4a3a7a8a7
kxe7=${qh4}c1a3h4h2h1h2a7a3h2h7a3b3h7g7g8e7g7e7d7e7
dual(){
  "$w/check" <"$1" >"$1.sign"
  "$w/bits" <"$1" |cmp - "$1.sign"
}
for t in snapshot evidence; do
    zstd -qdc "$p/$t.zst" >"$t"
    dual "$t"
    cmp "$t.sign" "$p/$t.sign"
done
# Compose only the ancestors from the selected decision points. In
# particular 8.b4 also needs every answer to ...Bxb4.
{
    echo "${e6}b2b4"
    echo "${e6}b2b4f8b4"
    for x in g2g4 f2f3; do
      echo "$qg5$x"
      echo "$qg5${x}g5d2"
    done
} |sort >parents
"$w/combine" parents evidence >extra
dual extra
cat evidence.sign extra.sign|sort >all.sign
cover(){
    local base=$1 want=$2 label=$3
    echo "$base" |"$w/check" --positions |"$w/expand"|cut -f1|sort >"$label.legal"
    awk -v k="$base" 'index($1,k)==1 && length($1)==length(k)+4{
       if($2!=1)exit 1
       print $1
    }' "${4:-all.sign}"|sort >"$label.covered"
    comm -13 "$label.legal" "$label.covered" |cmp - /dev/null
    comm -23 "$label.legal" "$label.covered" >"$label.open"
    got="$(wc -l <"$label.covered")/$(wc -l <"$label.legal")"
    echo "$label $got"
    [[ "$got" == "$want" ]]
}
rx=xc2c4b8c6d1c2f7f5c2f5b7b5f5b5c6b4b5d7b4a2a1a2
cover "${rx}c8d7a2a7a8a7" 7/18 bishop snapshot.sign
cover "${rx}d8d7a2a7a8a7" 3/18 queen snapshot.sign
cover "${rx}e8d7a2a7a8a7" 5/18 king snapshot.sign
cover "${c}b4a2" 1/2 nc3
cover "$e6" 18/20 e6
cover "${e6}c4c5f8c5" 19/20 c5
cover "$qg5" 16/18 qg5
cover "$qh4" 14/15 qh4
cover "$kxe7" 8/11 kxe7
# No verdict is issued for the unclosed 6.Na3 strategy.
rc=0
"$w/join" "$a" "$p/choices" evidence partial >gaps || rc=$?
[[ ($rc == 0 || $rc == 2) && ! -e partial/1.dag && -s gaps ]]
cmp gaps "$p/gaps.tsv"
wc -l gaps
sha256sum evidence.sign extra.sign snapshot.sign gaps >COMPLETE

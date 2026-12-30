#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
root=$(realpath "$p/../../../../../../../../..")
w=$(realpath "$1")
mkdir "$2"
cd "$2"
cat "$p/cut.tsv" "$p/other.tsv" >all
"$w/check" <all >sign
"$w/bits" <all |cmp - sign
awk 'NF!=3||$2!=1||$3<=0||seen[$1]++ {exit 1}
     END{if(NR!=18)exit 1}' sign
cut -f1 sign |"$w/check" --positions >positions
awk '$3!="b"{exit 1} END{if(NR!=18)exit 1}' positions
cut -f1 "$p/cut.tsv" >known
[[ $(wc -l <known) == 10 ]]
for engine in squares bits;do
    args=()
    if [[ $engine == bits ]];then args+=(-DUSE_BITS);fi
    "${CXX:-g++}" -std=c++23 -O2 -I"$root" "${args[@]}" \
        "$p/../material/nonloss.cpp" -o "$engine"
    "./$engine" f7 <known >"$engine.log"
    if "./$engine" f8 <known >/dev/null 2>&1;then exit 1;fi
done
cmp squares.log bits.log
echo 'ddc8cc7a12e21c5c5c16da61c830e6f09a81d9dcf4ba053d4354dfc0585855d9  squares.log' |sha256sum -c -
awk '/^win$/{w++} /^terminal$/{t++} /^bishop$/{b++}
    END{if(w!=10||t!=253||b!=43||NR!=755)exit 1}' squares.log
q=xc2c4b8c6d1b3c6b4b3b4d7d5c4d5d8d5b4b7d5g2b7a8g2h2a8c8h2f2e1f2g7g5h1h7h8h7c8e8h7h2e8f7h2f2
# Count the non-loss only for this exact 12.Qxg8.
head -1 squares.log|cut -f1 |cmp - <(echo "${q}f7g8")
{ cut -f1 "$p/other.tsv";echo "${q}f7g8"; } |sort >covered
only(){
    echo "$1" |"$w/check" --positions|"$w/expand"|cut -f1|sort >legal
    [[ $(wc -l <legal) == 4 ]]
    comm -23 legal covered >open
    echo "$1$2"|cmp - open
}
only "$q" f7f8
only "${q}f7f8f2e2" f8e7
only "${q}f7f8f2e2f8e7e2d2" b1d2
echo "After 11.Qxf7 Rxf2 only 12.Qxf8 remains outside Black's non-loss set."

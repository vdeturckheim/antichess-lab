#!/usr/bin/env bash
# Bind all sibling wins to the exact 11.Qxf8 route, then verify its bound.
set -euo pipefail
export LC_ALL=C
(($#==2)) || { echo "usage: replay.sh BIN NEW_DIR" >&2;exit 2; }
p=$(cd "$(dirname "$0")" && pwd)
repo=${REPO_ROOT:-$(cd "$p/../../../../../../../../.." && pwd)}
w=$(realpath "$1")
mkdir -- "$2"
cd -- "$2"
"$w/check" <"$p/cut.tsv" >wins
"$w/bits" <"$p/cut.tsv" |cmp - wins
awk 'NF!=3||$2!=1||$3<=0||seen[$1]++{exit 1}{print $1}
    END{if(NR!=10)exit 1}' wins >known
"$w/check" --positions <known >positions
cut -f1 positions |cmp - known
awk '$3!="b"{exit 1} END{if(NR!=10)exit 1}' positions
compiler=("${CXX:-g++}" -std=c++23 -O2 -I"$repo" "$p/../material/nonloss.cpp")
"${compiler[@]}" -o squares
"${compiler[@]}" -DUSE_BITS -o bits
for engine in squares bits;do
    "./$engine" f8 <known >"$engine.log"
    head -9 known >bad
    if "./$engine" f8 <bad >/dev/null 2>&1;then exit 1;fi
    echo x >>bad
    if "./$engine" f8 <bad >/dev/null 2>&1;then exit 1;fi
done
cmp squares.log bits.log
echo '3eb18cce55a87919f1811ba6ec52f6e407e2fa20bee065bf1dd968d7ccb241d9  squares.log' |sha256sum -c -
awk '/^win$/{w++} /^terminal$/{t++} /^bishop$/{b++}
    END{if(w!=10||t!=253||b!=43||NR!=755)exit 1}' squares.log
echo "Black can prevent a White win after 11.Qxf8 Rxf2 12.Qxg8."

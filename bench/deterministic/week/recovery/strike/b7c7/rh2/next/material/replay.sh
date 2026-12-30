#!/usr/bin/env bash
# This wrapper is the verification entry point. nonloss.cpp alone trusts
# its leaf allowlist. Recreate that allowlist only after both engines agree.
set -euo pipefail
export LC_ALL=C
(($#==2)) || { echo "usage: replay.sh BIN NEW_DIR" >&2;exit 2; }
p=$(cd "$(dirname "$0")" && pwd)
repo=${REPO_ROOT:-$(cd "$p/../../../../../../../../.." && pwd)}
w=$(realpath "$1")
mkdir -- "$2"
cd -- "$2"
bash "$p/../replay.sh" "$w" earlier

# These three complete streams were already checked by the parent.
# Replay each separately to derive the actual outcome of the exact input.
for label in R12 e7f7 e7g5;do
    if [[ $label == R12 ]];then
        dir=earlier/R12
    else
        mkdir "$label"
        zstd -qdc "$p/../$label.zst" >"$label/1.dag"
        dir=$label
    fi
    awk 'NR!=1||$2!=1{exit 1}{print $1 "\t1"} END{if(NR!=1)exit 1}' \
        "$p/../$label.sign" >manifest
    "$w/verify-dag" "$dir" <manifest >actual
    "$w/verify-dag-bits" "$dir" <manifest |cmp - actual
    cmp actual "$p/../$label.sign"
    cut -f1-3 actual >>wins
done
"$w/check" <"$p/cut.tsv" >json
"$w/bits" <"$p/cut.tsv" |cmp - json
cat json >>wins
# Positive signs mean the player to move wins. Require Black to move
# independently from both the prefix FEN and the two strategy traversals.
awk 'NF!=3||$2!=1||$3<=0||seen[$1]++{exit 1}{print $1}
    END{if(NR!=13)exit 1}' wins >known
"$w/check" --positions <known >positions
cut -f1 positions |cmp - known
awk '$3!="b"{exit 1} END{if(NR!=13)exit 1}' positions

compiler=("${CXX:-g++}" -std=c++23 -O2 -I"$repo" "$p/nonloss.cpp")
"${compiler[@]}" -o squares
"${compiler[@]}" -DUSE_BITS -o bits
for engine in squares bits;do
    "./$engine" <known >"$engine.log"
    # Missing, substituted, or duplicated proof histories must all fail.
    head -12 known >bad
    if "./$engine" <bad >/dev/null 2>&1;then exit 1;fi
    echo x >>bad
    if "./$engine" <bad >/dev/null 2>&1;then exit 1;fi
    { head -12 known;head -1 known; } >bad
    if "./$engine" <bad >/dev/null 2>&1;then exit 1;fi
done
cmp squares.log bits.log
echo '35194325f18304e9ca0ed889cc7205575c10c4669a21573a1170cf5c14687fdb  squares.log' |sha256sum -c -
awk '/^win$/{w++} /^terminal$/{t++} /^bishop$/{b++}
    END{if(w!=13||t!=253||b!=43||NR!=763)exit 1}' squares.log
echo "Black can prevent a White win after 11.Qxe7. Black win versus draw remains unresolved."

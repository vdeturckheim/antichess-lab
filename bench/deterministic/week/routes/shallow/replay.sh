#!/usr/bin/env bash
# Independent replay from every original move history, with no live database.
set -euo pipefail
export LC_ALL=C
unset JOIN_SELECT JOIN_COUNTER
[[ $# == 2 ]] || { echo "usage: replay.sh WEEK_TOOLS NEW_DIRECTORY" >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$d/../..")
repo=$(realpath "$week/../../..")
w=$(realpath "$1")
mkdir "$2"
cd "$2"
g++ -std=c++23 -O3 -I"$repo" "$week/armsprint/census/tree.cpp" -o decoder
x=xc2c4b7b5c4b5d7d6d1a4
a=${x}b8a6a4a6
b=${x}c8a6a4a6
c=${x}b8c6
zstd -qdc "$d/trees.zst" | ./decoder decode >bundle
cat bundle >all
# Switch the move order only after both the knight and bishop are gone.
# Both engines will check the entire new prefix.
sed -n "s/^${a}c8a6b5a6/${b}b8a6b5a6/p" bundle >>all
sed -n "s/^${x}b8a6b5a6c8a6a4a6a8b8a6d6/${x}c8a6b5a6b8a6a4a6a8b8a6d6/p" bundle >>all
"$w/check" <all >signs
"$w/bits" <all |cmp - signs
awk '$2!=1{exit 1}' signs
: >counts
: >missing
children(){
    echo "$1" | "$w/check" --positions | "$w/expand" | cut -f1
}
inspect(){
    local k=$1 tag=$2
    "$w/join" "$k" /dev/null all "$tag" >"$tag.holes"
    cat "$tag.holes" >>missing
}
cover(){
    local k=$1 parent=$2 tag=$3
    children "$parent" >"$tag.input"
    "$w/join" --forest "$k" /dev/null all "$tag" <"$tag.input" >"$tag.manifest"
    "$w/verify-dag" "$tag" <"$tag.manifest" >"$tag.check"
    "$w/verify-dag-bits" "$tag" <"$tag.manifest" |cmp - "$tag.check"
    awk -v id="$tag" 'FILENAME==ARGV[1]{if ($2!=1)exit 1;won[$1]=1;next}
        {if($2!=($1 in won))exit 1;n+=$2}
        END{print id,n,FNR}' "$tag.check" "$tag.manifest" >>counts
}
inspect "${x}b8a6" Na6
inspect "${x}c8a6" Ba6
inspect "$c" Nc6
for k in "$a" "$b";do
    case $k in
        "$a") k2=${k}c8a6b5a6d8b8; label=Na6 ;;
        "$b") k2=${k}b8a6b5a6d8b8; label=Ba6 ;;
    esac
    cover "$k" "$k2" "$label-6"
    cover "$k" "${k2}b2b3b8b3a2b3e8d7" "$label-8"
done
for i in Na6 Ba6;do
    case $i in
        Na6) row=${x}b8a6; other=c8a6 ;;
        Ba6) row=${x}c8a6; other=b8a6 ;;
    esac
    cover "$row" "${row}b5a6${other}a4e8d8e8" "$i-Qxe8"
    cover "$row" "${row}b5a6${other}a4a6a8b8" "$i-Qxa6"
    cover "$row" "${row}b5a6${other}a4a6a8b8a6d6c7d6" "$i-7"
    cover "$row" "${row}b5a6${other}a4a6a8b8a6d6c7d6b2b4b8b4c1b2b4b2" "$i-9"
done
cover "$c" "$c" Nc6-4
cover "$c" "${c}b5c6g8h6a4a7a8a7" Nc6-6
while read -r tag move;do
    cover "$c" "$move" "$tag"
done <"$d/thirteen"
cat counts
cmp "$d/expected" counts
cmp "$d/open.tsv" missing
cmp "$d/expected.sign" signs
echo "PASS array and bitboard"

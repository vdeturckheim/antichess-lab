#!/usr/bin/env bash
# Check every Black counter and the two exact holes on the chosen lines.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
w=$(realpath "$1")
d=$(cd "$(dirname "$0")" && pwd)
mkdir "$2";cd "$2"
root=xc2c4b8c6b2b4c6b4d1a4b4a2a4a7a8a7a1a2a7a2c1b2a2b2e2e3b2d2e1d2c7c5d2c3d8c7
n=${root}b1a3c7h2
b=${root}c3b4c7h2
knight=${n}h1h2b7b5
king=${b}h1h2c5b4h2h7h8h7
moves(){
    printf '%s\n' "$1" |"$w/check" --positions |"$w/expand" |cut -f1 |sort
}
legal(){
    local k=$1
    moves "${k%????}" |grep -Fx "$k" >/dev/null
}
# At Black turns only the selected move needs to be legal.
for k in "$n" "$b" "$knight" "${b}h1h2c5b4" "$king";do legal "$k";done
# At White turns enumerate all moves. Include both choices against ...Qxh2.
moves "$root" >ten
test "$(wc -l <ten)" = 21
grep -Fx "${n%????}" ten >/dev/null
grep -Fx "${b%????}" ten >/dev/null
moves "$n" |cmp - <(printf '%s\n' "${n}h1h2")
moves "$b" |cmp - <(printf '%s\n' "${b}b4c5" "${b}h1h2")
moves "${b}h1h2c5b4" |cmp - <(printf '%s\n' "${b}h1h2c5b4h2h7")
moves "$knight" >twelve
moves "$king" >thirteen
test "$(wc -l <twelve)" = 3
test "$(wc -l <thirteen)" = 14
printf '%s\n' "${knight}a3b5" "${king}c4c5" >open
grep -Fx "${knight}a3b5" twelve >/dev/null
grep -Fx "${king}c4c5" thirteen >/dev/null
{
    grep -Fvx -e "${n%????}" -e "${b%????}" ten
    printf '%s\n' "${b}b4c5"
    grep -Fvx "${knight}a3b5" twelve
    grep -Fvx "${king}c4c5" thirteen
} |sort >expected
mkdir cuts
# Each @ line binds exactly one move stream to its full history.
zstd -qdc "$d/strategies.zst" |awk '
    /^@/ {
        if (index($0,"\t")||++n>35) exit 1
        if (out) close(out)
        out="cuts/" n ".dag"
        print substr($0,2) "\t1"
        next
    }
    !out {exit 1}
    {print >out}
    END {if(n!=35)exit 1}
' >cuts/manifest
cut -f1 cuts/manifest |sort |cmp - expected
for tool in verify-dag verify-dag-bits;do
    "$w/$tool" cuts <cuts/manifest >"$tool.tsv"
    cut -f1,2 "$tool.tsv" |cmp - cuts/manifest
    cmp "$d/checked.tsv" "$tool.tsv"
done
cat open

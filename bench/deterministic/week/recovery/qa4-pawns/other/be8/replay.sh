#!/usr/bin/env bash
# Lift an independently checked White safety strategy through a forced line.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIR' >&2;exit 1; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
week=$(realpath "$d/../../../..")
repo=$(realpath "$week/../../..")
src="$week/recovery/strike/nxh3/kd8"
mkdir "$2";cd "$2"
end=$(head -1 "$d/../open")
base=xc2c4b8c6d1a4d7d5a4c6b7c6c4d5d8d5g2g4c8g4b2b3g4e2e1e2d5b3a2b3
root=${base}a8c8a1a7c8a8a7c7e8d7c7c6d7c6b3b4a8a5b4a5g8f6b1a3f6g4
[[ $end == ${root}a3b5g4f2e2f2c6b5f1b5e7e6c1a3f8a3b5e8 ]]
cc=("${CXX:-c++}" -std=c++23 -O3 -I"$repo")
"${cc[@]}" "$week/bridge/deviations.cpp" -o array
"${cc[@]}" -DBITBOARD "$week/bridge/deviations.cpp" -o independent
./array white "$root" "$end" >needed
./independent white "$root" "$end" |cmp - needed
test "$(wc -l <needed)" = 10
for tool in array independent;do
    if "./$tool" white "$root" "${end%?}" >/dev/null 2>&1;then exit 1;fi
done
for i in 117 125 133;do echo "${end:0:i}";done |"$w/check" --positions |"$w/expand" |cut -f1|sort >all
test "$(wc -l <all)" = 13
for r in 0 1 2 3;do
    awk -v r="$r" '(NR-1)%4==r' all |cmp - "$d/$r/selected"
    zstd -qdc "$d/$r/wins.zst" >>trees
done
"$w/check" <trees >signs
"$w/bits" <trees |cmp - signs
awk 'NF!=3||$2!=1{exit 1}{print $1}' signs |sort |cmp - needed
awk '{print substr($1,118),$2,$3}' signs
for i in 93 101 109;do echo "${end:0:i}";done |"$w/check" --positions |"$w/expand"|cut -f1|sort >earlier
test "$(wc -l <earlier)" = 69
for r in 0 1 2 3;do
    zstd -qdc "$d/$r/early.zst" >>support
done
"$w/check" <support >prior
"$w/bits" <support |cmp - prior
awk 'NR==FNR{legal[$1]=1;next}
    !($1 in legal) || seen[$1]++ || NF!=3 || $2!=1{exit 1}
    {n[length($1)]++}
    END{if(n[97]!=10 || n[105]!=4 || n[113]!=11)exit 1}' earlier prior
if [[ ${CHECK_PREFIX_ONLY:-0} == 1 ]];then
    echo 'Checked all ten deviations. The safety certificate is still required.'
    exit 0
fi
zstd -qdc "$d/policy.zst" >policy
jobs=()
for tool in mail bits;do
    "${cc[@]}" "$src/$tool.cpp" -o "$tool"
    if "./$tool" "$end" </dev/null >/dev/null 2>&1;then exit 1;fi
    ( "./$tool" "$end" <policy >"$tool.stats"; cmp "$tool.stats" "$d/stats" ) &
    jobs+=("$!")
done
ok=1
for j in "${jobs[@]}";do wait "$j" || ok=0;done
[[ $ok == 1 ]]
cat mail.stats
echo "White can avoid defeat after 14...Ng4."
touch COMPLETE

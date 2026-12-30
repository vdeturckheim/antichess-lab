#!/usr/bin/env bash
# Check the equivalence of two routes to one obligation.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: replay.sh WHITE_DAG_TOOLS WEEK_BIN NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
p=$(realpath "$d/../../../..")
repo=$(realpath "$p/../../..")
u=$(realpath "$1")
w=$(realpath "$2")
mkdir -- "$3"
cd "$3"
x=xc2c4b7b5c4b5d7d6d1c2c8b7c2h7h8h7f2f3h7h2h1h2b7f3e2f3b8c6b5c6d8c8f1a6c8a6h2h8a6a2h8g8a2b1
a=${x}a1a7a8a7
f=${x}g8f8b1b2
endA=${a}g8f8b1b2c1b2e8f8b2g7f8g7
endF=${f}c1b2e8f8a1a7a8a7b2g7f8g7
printf '%s\n' "$endA" "$endF" |"$w/check" --positions >routes
[[ $(cut -f2 routes|sort -u|wc -l) == 1 ]]
printf '%s\n' "$a" "$f" |cmp - "$d/initial"
cc=(g++ -O3 -std=c++23 -I"$repo")
for i in copy bits;do
    flags=()
    if [[ $i == bits ]];then flags=(-DBITBOARD);fi
    "${cc[@]}" "${flags[@]}" "$p/recovery/forcing/g4/rh3/siblings.cpp" -o "path-$i"
    ./path-"$i" "$a" "$endA" >"a-$i"
    ./path-"$i" "$f" "$endF" >"f-$i"
done
cmp a-copy a-bits
cmp f-copy f-bits
awk '$1=="white"{print $2}' a-copy |sort >needed
printf '%s\n' "${a}g8f8"{b1c1,e8f8} |cmp - needed
if grep -q '^white' f-copy;then exit 1;fi
"${cc[@]}" "$p/b6/reorder/successors.cpp" -o successors
./successors -1 <"$d/initial" >turn13
cut -f1 turn13 |./successors 1 >opp
cut -f1 opp |./successors -1 >turn14
cut -f1 turn14 |./successors 1 >opp14
cat opp turn14 opp14 >inputs
[[ $(wc -l <inputs) == 342 ]]
for r in 0 1 2 3;do
    awk -v r="$r" '(NR-1)%4==r' inputs >"rank$r"
    zstd -qdc "$d/$r.zst" >"proofs$r"
    awk -F'\t' 'FILENAME==ARGV[1]{ok[$1]=1;next}!($1 in ok){exit 1}' "rank$r" "proofs$r"
done
cat proofs{0..3} >raw
"$w/check" <raw >signed
"$w/bits" <raw |cmp - signed
[[ $(wc -l <signed) == 208 ]]
cut -f1 turn13 opp turn14 >parents
"$w/combine" parents raw >lifted
"$w/check" <lifted >derived
"$w/bits" <lifted |cmp - derived
cat signed derived |awk -v k="${a}g8f8e8f8" '$1==k&&$2==1{seen=1} END{exit !seen}'
echo 'Two full histories give the same position. Both move generators agree on the off-path replies.'
"${cc[@]}" "$p/recovery/strike/ten-g3/pilot/ranks.cpp" -o ranks
key=${a}g8f8b1c1
echo "${key}f8f7" |cmp - "$d/rx.key"
mkdir rx full
zstd -qdc "$d/rx.zst" |./ranks decode white "${key}f8f7" >rx/1.dag 2>rx.pack
cmp rx.pack "$d/rx.pack"
{ echo f8f7;cat rx/1.dag; } >full/1.dag
printf '%s\t1\n' "${key}f8f7" >rx/manifest
printf '%s\t1\n' "$key" >full/manifest
for part in rx full;do
    "$u/verify" "$part" <"$part/manifest" >"$part/sign"
    "$u/verifybits" "$part" <"$part/manifest"|cmp - "$part/sign"
done
cmp rx/sign "$d/rx.sig"
awk -v k="$key" '$1!=k||$2!=1||$4!=4893094||NR!=1{exit 1}END{if(NR!=1)exit 1}' full/sign
cat full/sign
echo 'All Black alternatives along both paths to move 16 have been checked.'
# Compare coverage of the eleven moves at the new root.
echo "$endA" |./successors -1 >first
cut -f1 first |./successors 1 >second
cut -f1 second |./successors -1 >third
[[ $(wc -l <first) == 11 && $(wc -l <second) == 220 && $(wc -l <third) == 2373 ]]
for r in 0 1 2 3;do
    : >"later$r"
    for file in second third;do
        awk -v r="$r" '(NR-1)%4==r' "$file" >>"later$r"
    done
    zstd -qdc "$d/$r.second.zst" >"new$r"
    awk -F'\t' 'FILENAME==ARGV[1]{ok[$1]=1;next}!($1 in ok){exit 1}' "later$r" "new$r"
done
cat new{0..3} >more
"$w/check" <more >checked
"$w/bits" <more |cmp - checked
[[ $(wc -l <checked) == 551 ]]
cut -f1 first second >allparents
"$w/combine" allparents more >extra
"$w/check" <extra >extra.checked
"$w/bits" <extra |cmp - extra.checked
awk -F'\t' 'FILENAME==ARGV[1]{k[$1]=$2;next}
            ($1 in k)&&k[$1]!=$2{exit 1}
            !($1 in k){print}' checked extra.checked >added
[[ ! -s added ]]
awk -F'\t' 'FILENAME==ARGV[1]{p[$1]=$5;next}
    $1 in p{if($2!=1)exit 1; n[p[$1]]++}
    END{for(k in n)print substr(k,length(k)-3),n[k]}' second checked |sort >counts
cmp counts "$d/counts"
awk '{s+=$2}END{if(s!=61||NR!=11)exit 1}' counts
echo '61 of 220 Black responses are verified White wins. All eleven parent moves remain open.'

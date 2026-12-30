#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2"
cd "$2"
q=xc2c4b8c6d1c2f7f5c2f5b7b5f5b5c6b4b5d7e8d7b1c3b4a2c3a2e7e6c4c5f8c5
gzip -dc "$d/../support.gz" >baseline
"$w/check" <baseline >baseline.sign
"$w/bits" <baseline |cmp - baseline.sign
gzip -dc "$d/../f3.gz" >1.dag
printf '%s\t1\n' "${q}f2f3" >mf
"$w/verify-dag" . <mf >f3.sign
"$w/verify-dag-bits" . <mf |cmp - f3.sign
cmp "$d/../f3.sign" f3.sign
zstd -qdc "$d/g1h3.zst" "$d/h2h4.zst" >new
"$w/check" <new >new.sign
"$w/bits" <new |cmp - new.sign
printf '%s\t1\t357909\n%s\t1\t346561\n' "${q}g1h3" "${q}h2h4"|cmp - new.sign
echo "$q"|"$w/check" --positions|"$w/expand"|cut -f1|sort >legal
[[ $(wc -l <legal) == 18 ]]
awk -v q="$q" 'index($1,q)==1 && length($1)==length(q)+4{
    if($2!=1)exit 1
    print $1
}' baseline.sign f3.sign new.sign|sort -u >closed
comm -13 legal closed |cmp - /dev/null
[[ $(wc -l <closed) == 14 ]]
comm -23 legal closed >open
printf "$q%s\n" b2b3 d2d4 e1d1 e2e3 |cmp - open
cat new.sign
echo '14/18 after 8...Bxc5'
cat open

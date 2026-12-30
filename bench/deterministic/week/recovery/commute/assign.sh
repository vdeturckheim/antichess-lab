#!/usr/bin/env bash
# Split the six shared boards and the 21.Bxd2 decision without
# allocating duplicate searches to the thirteen incoming histories.
set -euo pipefail
export LC_ALL=C
umask 077
[[ $# == 3 && $3 =~ ^[0-3]$ ]]
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2"
cd "$2"
ka=$p/../strike/ten-g3/e5/ka5
[[ $(wc -l <"$p/open.keys") == 6 ]]
cat "$p/open.keys" >all
printf '%sg3g4a5b4c3b4h8d8g4g5e7g6e3e4d8d2c1d2\n' "$(cat "$ka/root")" >>all
"$w/check" --positions <all >positions
awk '$3!="b" || substr($1,1,9)!="xc2c4b8c6" || seen[$2 FS $3 FS $4 FS $5]++ {exit 1}
     END{if(NR!=7)exit 1}' positions
case "$3" in
    0) sed -n '1p' all >assigned ;;
    1) sed -n '2,3p' all >assigned ;;
    2) sed -n '4,6p' all >assigned ;;
    3) sed -n '7p' all >assigned ;;
esac
cut -c10- assigned >tracks
if [[ $3 == 3 ]];then
    zstd -qdc "$ka/counters.zst" >source
else
    gzip -dc "$p/black.tsv.gz" "$p/white.tsv.gz" >source
fi
"$w/check" <source >sign
"$w/bits" <source |cmp - sign
"$w/book" checked.db add <source
"$w/book" checked.db check
while read -r key;do
    mkdir "$key"
    # Seed both directions with the same legal descendants. Only an
    # actual replay can transfer an outcome from a different history.
    awk -v k="$key" 'BEGIN{print k,0} index($1,k)==1{print $1,0}' sign >"$key/black.plan"
    cp "$key/black.plan" "$key/white.plan"
    PRIOR_GRAPH="$key/black.plan" "$w/repair" checked.db "$key" black 0 1 16 \
        "$(($(date +%s)+90))" "$key/initial"
    cat "$key/initial/report"
done <assigned
touch PREPARED

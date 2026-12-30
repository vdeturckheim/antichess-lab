#!/usr/bin/env bash
# Combine only replayed results. A White win eliminates a candidate
# defense. A Black win after 1.c4 requires the complete reply set.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
out=$(realpath -m "$2")
shift 2
mkdir "$out"
cd "$out"
bash "$p/knight.sh" "$w" "$out/initial.gz" >baseline
gzip -dc initial.gz >all
for f in "$@";do
    [[ $f == /* && -f $f ]]
    gzip -dc "$f" >extra
    [[ $(wc -l <extra) == 1 ]]
    cat extra >>all
    rm extra
done
"$w/check" <all >signs
"$w/bits" <all |cmp - signs
echo xc2c4b8c6 |"$w/check" --positions|"$w/expand" |cut -f1|sort >legal
awk 'FILENAME==ARGV[1]{legal[$1];next}
     !($1 in legal)||seen[$1]++ {exit 1}
     {n+=$3;b+=($2>0);wh+=($2<0)}
     END{if(length(legal)!=22)exit 1;print b,wh,length(legal)-b-wh,n}' legal signs >counts
cut -f1 signs |sort >covered
comm -23 legal covered >missing
printf '%s\n' xc2c4b8c6 xc2c4 >parents
"$w/combine" parents all >assembled
read -r black white unknown nodes <counts
echo "Black wins $black of 22, White wins $white, unknown $unknown, checked nodes $nodes"
if ((black==22 || white>0));then
    "$w/check" <assembled >results
    "$w/bits" <assembled|cmp - results
    if ((black==22));then
        printf '%s\n' 'xc2c4 1' 'xc2c4b8c6 -1' >expected
    else
        echo 'xc2c4b8c6 1' >expected
    fi
    awk '{print $1,$2}' results|sort|cmp - expected
    cat results
else
    test ! -s assembled
fi
gzip -n all
touch COMPLETE

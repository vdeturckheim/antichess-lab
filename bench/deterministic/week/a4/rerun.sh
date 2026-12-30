#!/usr/bin/env bash
# Regenerate the chosen proof pieces. Reassembly may also use saved outputs.
set -euo pipefail
export LC_ALL=C
unset DISCOUNT ORDER_MOVE
d=$(cd "$(dirname "$0")" && pwd)
if [[ $# != 1 ]]; then
    echo "usage: rerun.sh fresh-directory" >&2
    exit 2
fi
mkdir -- "$1"
out=$(cd "$1" && pwd)
if [[ -z ${A4_BIN:-} ]]; then
    bash "$d/../shortcut/build.sh" "$out/bin"
fi
bin=${A4_BIN:-$out/bin}
cd "$out"
mkdir work
while read -r name key side cap profile scale depth; do
    mkdir -p "work/${name%/*}"
    if [[ -n ${A4_CACHE:-} ]]; then
        cp "$A4_CACHE/$name.w" "work/$name.w"
    else
        "$bin/split" "$key" "$side" "$cap" "$profile" "$scale" "$depth" \
            "work/$name.open" > "work/$name.w" 2>"work/$name.csv"
    fi
    cat "work/$name.w"
done < "$d/plan" > all

# Duplicate the 13.f3 continuation under the en passant 13.f4 history.
awk -F'\t' 'length($1)==117' work/t10/{47..69}.w |
    sed 's/e5e4f2f3e4f3/e5e4f2f4e4f3/' >> all
# 13.Nc2 Ke6 14.f3 and 13.f3 Ke6 14.Nc2 transpose.
sed 's/a8c8a3c2f7e6f2f3/a8c8f2f3f7e6a3c2/' work/t19/8.w >> all

awk -F'\t' '!seen[$1]++' all > pieces
awk -F'\t' '{
    k=$1
    while (length(k)>25) {
        k=substr(k,1,length(k)-(k~/[1-8]$/?4:5))
        print k
    }
}' pieces | sort -u > ancestors
"$bin/combine" ancestors pieces > joined
gzip -dc "$d/closed.tsv.gz" > expected
cut -f1 expected > wanted
awk -F'\t' 'NR==FNR{want[$1];next} ($1 in want)&&!seen[$1]++' \
    wanted joined pieces | sort -k1,1 > actual
sort -k1,1 expected | cmp - actual
A4_BIN="$bin" bash "$d/verify.sh"

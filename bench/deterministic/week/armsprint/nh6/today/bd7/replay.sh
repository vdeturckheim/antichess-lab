#!/usr/bin/env bash
# Exact full-prefix replay. No tablebase or worker state required.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
v=$(realpath "$2")
mkdir -- "$3"
cd "$3"
zstd -dc "$d/trees.zst" >small
cut -f1 small |sort -cu
"$w/check" <small >signed
"$w/bits" <small |cmp - signed
cmp signed "$d/trees.sign"
cut -f1 small |cmp - <(cut -f1 signed)
zstd -dc "$d/split.csv.zst" |cut -d, -f1 |sort -u >runs
comm -23 <(cut -f1 signed) runs >unaccounted
[[ ! -s unaccounted ]]
cut -f1,2 signed >sign
while read -r id color;do
    [[ "$id" =~ ^[A-Za-z0-9]+$ ]]
    src="$d/$id"
    mkdir "$id"
    zstd -dc "$src/win.zst" >"$id/1.dag"
    key=$(cut -f1 "$src/sign")
    printf '%s\t1\n' "$key" >"$id/key"
    case "$color" in
        white) m=$v/verify;b=$v/verifybits;;
        black) m=$w/verify-dag;b=$w/verify-dag-bits;;
        *) exit 2;;
    esac
    "$m" "$id" <"$id/key" >"$id/result"
    "$b" "$id" <"$id/key" |cmp - "$id/result"
    cmp "$id/result" "$src/sign"
    # All included direct roots are after a Black move.
    awk -v k="$key" -v c="$color" 'NF!=6||$1!=k||length(k)%8!=1||$2!=(c=="white"?1:-1){exit 1}END{if(NR!=1)exit 1}' "$id/result"
    cut -f1,2 "$id/result" >>sign
done <"$d/graphs"
sort -k1,1 sign >bykey
cut -f1 bykey|sort -cu
cat "$d/parents" |"$w/check" --positions |"$w/expand" |cut -f1 |sort -u >legal
# Every recorded outcome has to be one of the legal replies counted here.
comm -23 <(cut -f1 bykey) legal >outside
[[ ! -s outside ]]
awk -f "$d/count.awk" bykey legal |sort >counts
cmp "$d/coverage.tsv" counts
bash "$d/audit.sh" "$w"
cmp "$d/ladder.tsv" audit
wc -l small bykey counts

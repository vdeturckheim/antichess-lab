#!/usr/bin/env bash
# Replay each input from its full history before propagating any outcome.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
prior=$(realpath "$d/../bd7")
v=$(realpath "$2")
w=$(realpath "$1")
mkdir -- "$3"
cd "$3"
mkdir dag
export d prior v
zstd -qdc "$prior/trees.zst" |awk 'NR==FNR{a[$1]++;next}($1 in a)' "$d/borrowed.sign" - >borrowed
zstd -qdc "$d/small.zst" >small
for s in borrowed small;do
    "$w/check" <"$s" >"$s.result"
    "$w/bits" <"$s" |cmp - "$s.result"
    cmp "$d/$s.sign" "$s.result"
    cut -f1 "$s"|cmp - <(cut -f1 "$s.result")
done
cat borrowed small >trees.tsv
cat borrowed.result small.result >json.sign
awk 'FILENAME==ARGV[1]{if($2==1)keep[$1]=1;next} $1 in keep' json.sign trees.tsv >wins.tsv
nl -w1 -s' ' "$d/graphs" >numbered
cat "$d/transfer.sign" |cut -f1 |awk 'NF!=1{exit 1}{print NR+11,"QB5",$1}' >>numbered
[[ $(wc -l <numbered) == 13 ]]
run_one(){
    set -euo pipefail
    local i=$1 name=$2 src="$d/$2"
    if [[ "$name" == Ad8c8 ]];then src="$prior/$name";fi
    local k=${3:-$(cut -f1 "$src/sign")}
    printf '%s\t1\n' "$k" >"$i.key"
    mkdir "work$i"
    zstd -qdc "$src/win.zst" >"work$i/1.dag"
    "$v/verify" "work$i" <"$i.key" >"$i.sign"
    "$v/verifybits" "work$i" <"$i.key"|cmp - "$i.sign"
    awk -v k="$k" 'NF!=6||$1!=k||$2!=1{exit 1}END{if(NR!=1)exit 1}' "$i.sign"
    if [[ $i -le 11 ]];then cmp "$src/sign" "$i.sign";fi
    mv "work$i/1.dag" "dag/$i.dag"
}
export -f run_one
xargs -r -P "${JOBS:-2}" -L1 bash -c 'run_one "$@"' _ <numbered
cat 12.sign 13.sign|cmp - "$d/transfer.sign"
for i in $(seq 1 13);do cat "$i.key";done >manifest
cut -f1,2 json.sign [0-9]*.sign |sort >bykey
cut -f1 bykey|sort -cu
bash "$prior/audit.sh" "$w"
cmp "$d/ladder.tsv" audit
awk -F'\t' 'length($1)==93&&$2==-1&&$3==21&&$4==20&&$5==0&&$6=="d8b8"&&$7==0{print;ok++}END{if(ok!=1)exit 1}' audit

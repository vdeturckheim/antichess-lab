#!/usr/bin/env bash
# Offline regeneration and two independent full-history DAG checks.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
k3=$p/../k3
repo=$(cd "$p/../../../../.." && pwd)
bin=$(realpath "$1")
w=$(mktemp -d)
trap 'rm -rf "$w"' EXIT
cd "$w"
cc=("${CXX:-g++}" -O3 -I"$repo" -std=c++23)
"${cc[@]}" "$p/path.cpp" -o path
"${cc[@]}" "$p/audit.cpp" -o audit
"${cc[@]}" "$repo/bench/hard-search/join-dag.cpp" -o join
ln -s "$bin/check" check
verify(){
    ./path "$1" "$2" >result
    ./audit "$1" "$2" |cmp - result
    if [[ $# == 3 ]];then cmp result "$3";fi
}
root=$(cut -f1 "$p/g4.signs")
leaf=$(cat "$k3/prefix.txt")
point=$(cut -f1 "$p/point.signs")
verify "$leaf" "$k3/top.dag" "$p/leaf.signs"
gzip -dc "$p/siblings.tsv.gz" >pool
bash "$p/join.sh" "$w" "$root" "$leaf" "$k3/top.dag" pool first
verify "$root" first/strategy.dag "$p/g4.signs"
[[ $(wc -l <first/needed) == 102 ]]
./check <"$p/f6.tsv" >signed
awk -F'\t' -v point="$point" 'index($1,point"f7f6")!=1 || length($1)!=182{exit 1}
    {f=NR".json";print $2 >f;print f,"f7f6",substr($1,178)}' "$p/f6.tsv" >manifest
for name in f6 f6q;do
    key=$(cat "$k3/$name.txt")
    [[ $key == "${point}f7f6b7b8"? ]]
    verify "$key" "$k3/$name.dag"
    cp "$k3/$name.dag" "$name.dag"
    echo "$name.dag f7f6 ${key:177}" >>manifest
done
fen(){ echo "$1"|./check --positions|cut -f2; }
./join "$(fen "$point")" <manifest >point.dag
verify "$point" point.dag "$p/point.signs"
bash "$p/join.sh" "$w" "$root" "$point" point.dag pool second
verify "$root" second/strategy.dag "$p/shorter.signs"
printf 'first/strategy.dag\nsecond/strategy.dag\n'|./join "$(fen "$root")" >union.dag
verify "$root" union.dag "$p/union.signs"
gzip -dc "$p/union.dag.gz" |cmp - union.dag
for edit in '1d' '1s/.*/a1a1/' '$d' '$a a1a1';do
    sed "$edit" union.dag >bad
    for tool in path audit;do
        if "./$tool" "$root" bad >/dev/null 2>&1;then exit 1;fi
    done
done
# Regenerate coverage. Include only keys whose actual proofs passed above.
gzip -dc "$p"/{prefix,ba16}.tsv.gz |./check >known
cat "$p/union.signs" >>known
gap(){
    echo "$1" >position
    "$bin/frontier" position |awk -F'\t' -v board="$1" -v n="$2" -v gaps="$3" '
        FILENAME==ARGV[1]{if($2==1)s[$1]=1;next}
        length($1)==length(board)+4{
            total++;if(!($1 in s)){print substr($1,length(board)+1);m++}
        }
        END{if(total!=n||m!=gaps)exit 1}' known - |sort
}
base=${root:0:65}
gap "$base" 28 2 |cmp - <(printf 'f1a6\nh2h6\n')
gap "${root:0:73}" 21 1 |grep -x f1a6
gap "${base}f1a6c8a6h2h6g8h6" 17 1 |grep -x b2b3
printf '%s\n' "${base}f1a6c8a6h2h6g8h6" "${base}h2h6g8h6f1a6c8a6" |./check --positions >transposed
[[ $(cut -f2 transposed |sort -u |wc -l) == 1 ]]
cat "$p/union.signs"
echo PASS

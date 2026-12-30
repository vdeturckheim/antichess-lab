#!/usr/bin/env bash
# Verify a partial opening bound. No tablebase and no GPU required.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: replay.sh WEEK_TOOLS WHITE_TOOLS NEW_DIRECTORY' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$d/../../..")
repo=$(realpath "$week/../../..")
w=$(realpath "$1")
white=$(realpath "$2")
mkdir "$3";cd "$3"
cc=("${CXX:-g++}" -std=c++23 -O3 -I"$repo" -I"$repo/bench/hard-search")
for engine in bits mail;do
    opts=()
    if [[ $engine == bits ]];then opts=(-DUSE_BITS);fi
    "${cc[@]}" "${opts[@]}" "$d/cover.cpp" -o "cover-$engine"
    "./cover-$engine" >"leaves-$engine"
    "${cc[@]}" "$week/recovery/strike/nxh3/kd8/$engine.cpp" -o "$engine"
done
cmp leaves-bits leaves-mail
for label in tree d5 f7 safety root;do
    awk -v t="$label" '$1==t{print $2}' leaves-mail >"$label.keys"
done
# Reuse only actions, always at the new history. The new trees are
# available from one move order. No proof key is trusted after transfer.
gzip -dc "$d/../queens.tsv.gz" >previous
cat "$d/a3" "$d/kf2" >additional
awk -F'\t' 'BEGIN{OFS=FS}
    FILENAME==ARGV[1]{a[$1]=$2;next}
    FILENAME==ARGV[2]{k=substr($1,86);if(k in b)exit 1;b[k]=$2;next}
    {t=($1 in a)?a[$1]:b[substr($1,86)];if(!length(t))exit 1;print $1,t}' previous additional tree.keys >trees
"$w/check" <trees >sign
"$w/bits" <trees |cmp - sign
awk '$2!=1 || NF!=3{exit 1}{print $1}' sign|cmp - tree.keys
mkdir graphs
i=0
for label in d5 f7;do
    [[ $(wc -l <"$label.keys") == 4 ]]
    zstd -qdc "$d/$label/win.zst" >"$label.dag"
    while read -r k;do
        ((i+=1))
        ln "$label.dag" "graphs/$i.dag"
        printf '%s\t1\n' "$k" >>manifest
        awk -v k="$k" 'BEGIN{OFS="\t"}NF!=6||$2!=1{exit 1}{$1=k;print}END{if(NR!=1)exit 1}' "$d/$label/verify" >>expected
    done <"$label.keys"
done
"$white/verify" graphs <manifest |cmp - expected
"$white/verifybits" graphs <manifest |cmp - expected
[[ $(wc -l <safety.keys) == 4 && $(wc -l <root.keys) == 2 ]]
while read -r k;do
    for engine in mail bits;do
        "./$engine" "$k" <"$d/safety/policy" |cmp - "$d/safety/stats"
    done
done <safety.keys
awk '{print $1}' leaves-mail |sort |uniq -c
awk '{print $1,"White non-loss"}' root.keys

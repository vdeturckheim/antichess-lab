#!/usr/bin/env bash
# Recheck the archived races and independent parent compositions.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]]
w=$(realpath "$1")
d=$(cd "$(dirname "$0")" && pwd)
mkdir "$2";cd "$2"
base=$PWD
bash "$d/../../../../alternatives/sweep/build.sh" "$base/fold"
printf 'rank\tjobs\tcpu_s\tgpu_s\tcpu_expanded\tgpu_expanded\tcpu_trees\tcpu_deferred\tfirst\tfirst_trees\tsecond\tsecond_trees\tlast\tsolved\n' >results.tsv
for r in 0 1 2 3;do
    (
        f=$d/data/$r
        mkdir "$r";cd "$r"
        awk -v r="$r" '(NR-1)%4==r' "$d/queue" >keys
        cut -d, -f1 "$f/search.csv"|cmp - keys
        cut -f1 "$f/scores.tsv"|cmp - keys
        awk 'NF!=11||$5!=0||$6!=48600000||$11!=0{exit 1}' "$f/scores.tsv"
        for name in cpu gpu;do
            awk -v count="$(wc -l <keys)" 'NF!=5||$1!=count||$2||$3||$4||$5<=0{exit 1}
                 END{if(NR!=1)exit 1}' "$f/$name.tsv"
        done
        zstd -qdc "$f/cpu.zst" >partial
        zstd -qdc "$f/gaps.zst" >deferred
        "$w/check" <partial >signs
        "$w/bits" <partial|cmp - signs
        # Every direct CPU target deferred, even when split trees were saved.
        awk 'FILENAME==ARGV[1]{todo[$1]=1;next}
             $1 in todo{exit 1}' keys signs
        read -r expanded trees left < <(awk -F, '{n+=$2;t+=$4;g+=$5}END{printf "%.0f %d %d\n",n,t,g}' "$f/search.csv")
        [[ $(wc -l <signs) == "$trees" && $(wc -l <deferred) == "$left" ]]
        bash "$d/branches.sh" "$w" . batch "$r" "$base/fold" replay
        bash "$d/last.sh" "$w" . batch "$r" end replay
        cut -d' ' -f2 "$f/cases" |cmp - <(cut -d, -f1 "$f/trace")
        cut -d' ' -f2 "$f/cases" |cmp - <(cut -f1 "$f/last.scores")
        printf '%d\t%d\t%s\t%s\t%s\t%s\t%d\t%d' "$r" "$(wc -l <keys)" \
         "$(cut -f5 "$f/cpu.tsv")" "$(cut -f5 "$f/gpu.tsv")" "$expanded" "$(awk 'NR==2{print $5}' "$f/rounds.tsv")" "$trees" "$left" >totals
        for file in batch/{children1,leaves1,children2,leaves2} end/{todo,solved};do
            printf '\t%d' "$(wc -l <"$file")" >>totals
        done
        echo >>totals
        cat totals >>"$base/results.tsv"
    )
done
cat results.tsv

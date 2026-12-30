#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]]
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
archive=$(realpath "$2")
mkdir "$3";cd "$3"
for wave in 44 46;do
    (
        mkdir "$wave";cd "$wave"
        q=$archive/$wave
        read -r epoch mode policy _ <"$q/dispatch"
        mkdir history new
        for f in "$q"/past/*.gz;do
            i=${f##*/}
            past=history/round.${i%.gz}.saved
            mkdir -p "$past/gpu"
            cp "$q/dispatch" "$past/"
            gzip -dc "$f" >"$past/gpu/scores.tsv"
            echo done >"$past/gpu/COMPLETE"
        done
        gzip -dc "$q/all.gz" >all
        head -300 all >old.keys
        bash "$d/select.sh" history "$wave" "$mode" "$epoch" new <all >new.keys
        cmp new/selection "$q/selection"
        cmp new/dispatch "$q/dispatch"
        for arm in old new;do
            gzip -dc "$q/$arm/keys.gz"|cmp - "$arm.keys"
            [[ $(sort -u "$arm.keys"|wc -l) == 300 ]]
            "$w/check" --positions <"$arm.keys" >fen
            gzip -dc "$q/$arm/proofs.gz" >trees
            : >sign
            if [[ -s trees ]];then
                "$w/check" <trees >sign
                "$w/bits" <trees |cmp - sign
            fi
            awk -v arm="$arm" -v wave="$wave" -v side="${mode:0:1}" '
                FILENAME==ARGV[1]{target[$1]=($3==side?1:-1);next}
                !($1 in target)||seen[$1]++{exit 1}
                {n++;hits+=target[$1]==$2;nodes+=$3}
                END{print wave,arm,n+0,hits+0,nodes+0}' fen sign
            [[ $(wc -l <sign) == $(awk 'NR==2{print $3}' "$q/$arm/COMPLETE") ]]
        done
    )
done

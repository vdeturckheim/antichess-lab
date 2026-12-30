#!/usr/bin/env bash
# Two independent replays with the exact assignments regenerated from the board.
set -euo pipefail
export LC_ALL=C
w=$(realpath "${1:?week binaries}")
d=$(cd "$(dirname "$0")" && pwd)
mkdir "$2";cd "$2"
for batch in switch gxf4;do
    mkdir "$batch";cd "$batch"
    b=$d/$batch
    if [[ $batch == gxf4 ]];then
        head -1 "$d/remaining" >roots
    else
        for width in 61 69 77 85 93 101 109 117;do
            head -1 "$d/remaining"|cut -c1-"$width"
        done >roots
    fi
    "$w/check" --positions <roots |"$w/expand" |cut -f1 |sort -u >choices
    "$w/check" --positions <choices |"$w/expand" |cut -f1 |sort -u >responses
    for r in 0 1 2 3;do
        awk -v r="$r" '(NR-1)%4==r' responses >assigned
        cut -f1 "$b/$r/scores.tsv"|sort |cmp - assigned
        if [[ $batch == gxf4 ]];then
            cut -f1 "$b/$r/stats" |cmp - assigned
        fi
        zstd -qdc "$b/$r/trees.zst" >part
        "$w/check" <part >replay
        "$w/bits" <part |cmp - replay
        cmp replay "$b/$r/signs"
        awk '$5!=0{print $1,$5}' "$b/$r/scores.tsv" |sort >pred
        awk '{print $1,$2}' replay |sort |cmp - pred
        cat part >>trees
        cat replay >>signs
    done
    awk 'FNR==NR{if(s[$1]++ || ($2!=1&&$2!=-1))exit 1;a[$1]=$2;next}
         {m=substr($1,1,length($1)-4);n[m]++;b[m]+=(a[$1]==1);w[m]+=(a[$1]==-1)}
         END{for(m in n)print m,n[m],b[m],w[m],n[m]-b[m]-w[m]}' signs responses |sort >coverage
    cut -d' ' -f1 coverage|cmp - choices
    awk '$2==1' signs >black
    awk 'NR==FNR{if($2==1)ok[$1]=1;next}$1 in ok' signs trees >wins
    awk '$4==0{print $1}' coverage >candidates
    awk 'FILENAME==ARGV[1]{ok[$1]=1;next}FILENAME==ARGV[2]{s[$1]=1;next}
         (substr($1,1,length($1)-4) in ok)&&!($1 in s)' candidates signs responses >missing
    awk -v label="$batch" '{b+=$3;w+=$4;u+=$5;elim+=($4!=0);done+=($2==$3)}
        END{print label,NR,b,w,u,elim,done}' coverage
    cd ..
done
touch COMPLETE

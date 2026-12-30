#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
t=$(mktemp -d)
trap 'rm -rf -- "$t"' EXIT
cd "$t"
bash "$p/seed.sh" "$w"|cut -f1 >opening
bash "$p/../singles/select.sh" "$w" >deep
for mode in opening deep;do
    r=0
    for a in A B C D;do
        d=$p/data/$a/$mode
        (cd "$d";sha256sum -c --quiet --strict SHA256SUMS)
        awk -v r="$r" '(NR-1)%4==r' "$mode"|sort >assigned
        r=$((r+1))
        for lane in cpu cuda;do
            f=$d/cpu.metrics
            col=2
            if [[ $lane == cuda ]];then f=$d/cuda.scores;col=5;fi
            cut -f1 "$f"|sort|cmp - assigned
            awk -v c="$col" '$c!=0{print $1,$c}' "$f"|sort >pred
            gzip -dc "$d/$lane.gz" >proofs
            if [[ -s proofs ]];then
                "$w/check" <proofs >signs
                "$w/bits" <proofs |cmp - signs
                awk '{print $1,$2}' signs|sort|cmp - pred
            else test ! -s pred;fi
            cat pred >>"$mode.$lane"
        done
    done
    echo "$mode"
    awk 'FILENAME==ARGV[1]{k=substr($1,1,length($1)-4);p[$1]=k;total[k]++;next}
        !($1 in p) || (($1 in sign) && sign[$1]!=$2){exit 1}
        FILENAME==ARGV[2]{cpu[p[$1]]++;sign[$1]=$2;next}
        {gpu[p[$1]]++;sign[$1]=$2}
        END{
            for(h in sign){black[p[h]]+=(sign[h]==1);white[p[h]]+=(sign[h]==-1)}
            for(k in total)print k,total[k],cpu[k]+0,gpu[k]+0,black[k]+0,white[k]+0,total[k]-black[k]-white[k]}' \
        "$mode" "$mode.cpu" "$mode.cuda" |sort >"$mode.stats"
    if [[ $mode == opening ]];then cat "$mode.stats";fi
    awk '{for(i=2;i<=7;i++)s[i]+=$i}
        END{print "total",s[2],s[3],s[4],s[5],s[6],s[7]}' "$mode.stats"
done

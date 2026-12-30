#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
cd "$d"
awk -F'\t' '
    FILENAME==ARGV[1] {
        if(NF!=7||$2!=1||length($1)<=238||seen[substr($1,239)]++)exit 1
        states+=$4;choices+=$5;used++;next
    }
    {
        if(NF!=15||$7!~/^[0-9]+$/)exit 1
        ex+=$9
        count[$6]++
        if($6=="verified"){
           win[$2]++
           if($14)guided++
        }
    }
    END{
        for(k in seen)if(win[k]!=1)exit 1
        if(used!=66 || count["verified"]!=67 || count["incomplete"]!=1 || count["open"]!=29)exit 1
        printf "components\t%d\ninput_states\t%d\ninput_decisions\t%d\n",used,states,choices
        printf "attempts\t%d\nverified\t%d\nwith_hints_verified\t%d\npilot_expansions\t%d\n",NR-used,count["verified"],guided,ex
    }
' components.tsv jobs/*.runs.tsv
awk -F'\t' 'NF!=10{exit 1}
    {t+=$8;if($6=="plan"){n++;u+=$8};if($9>m)m=$9}
    END{if(n!=97)exit 1;printf "pilot_user_s\t%.2f\nrecorded_user_s\t%.2f\nmax_recorded_KiB\t%d\n",u,t,m}' jobs/*.times.tsv

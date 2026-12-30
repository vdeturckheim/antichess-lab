#!/usr/bin/env bash
# Rank scheduling hints only. Never edit the proposal or assign a sign.
# INPUT is the full ordered stream of unique history keys.
set -euo pipefail
export LC_ALL=C
[[ $# == 5 ]]
track=$1 wave=$2 mode=$3 epoch=$4 dest=$5
[[ $wave =~ ^[1-9][0-9]*$ && $mode =~ ^(black|white)$ && $epoch =~ ^[a-zA-Z0-9._-]+$ ]]
# The supervisor uses a four-policy cycle, starting at counter128.
policies=(counter128 bands128 material128 negamax128)
policy=${policies[(wave-1)%4]}
tag="$epoch $mode $policy 96000,640000,4100000"
printf '%s\n' "$tag" >"$dest/dispatch"
old=(/dev/null)
for ((prev=wave-4; prev>0 && prev>=wave-64; prev-=4));do
    for dir in "$track"/round."$prev".*;do
        [[ -s $dir/gpu/COMPLETE && -s $dir/gpu/scores.tsv && -s $dir/dispatch ]] || continue
        [[ $(<"$dir/dispatch") == "$tag" ]] || continue
        old+=("$dir/gpu/scores.tsv")
    done
done
# Reserve up to 30 of the 300 slots for recently missed candidates,
# preferring the oldest last attempt. Fill either side from the other.
gawk -v stats="$dest/selection" '
    FILENAME!="-" {
        if(NF==11 && $5==0 && $11==0 && !($1 in prior))prior[$1]=ARGIND
        next
    }
    {
        n++
        if($1 in prior){
            if(n<=300)before++
            if(nr[prior[$1]]<300)repeat[prior[$1],++nr[prior[$1]]]=$1
        } else if(f<300)fresh[++f]=$1
    }
    END{
        for(i=1;i<=f && i<=270;i++)print fresh[i]
        count=i-1
        for(j=ARGC-2;j>0 && count<300;j--)
            for(k=1;k<=nr[j] && count<300;k++){
                print repeat[j,k]
                count++;after++
            }
        for(;i<=f && count<300;i++){print fresh[i];count++}
        print n+0,count+0,before+0,after+0 >stats
    }
' "${old[@]}" -

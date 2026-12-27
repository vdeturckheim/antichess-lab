#!/usr/bin/env bash
# Run on rank zero in the finished series directory.
set -euo pipefail
test "$(wc -l <data.csv)" = 17
files=(sign[0-9]*)
test "${#files[@]}" = 16
awk 'FNR==1{f++}
    NF!=2 || $2 !~ /^-?[01]$/ || seen[f,$1]++ {exit 1}
    $2 && sign[$1] && sign[$1]!=$2{exit 1}
    $2{sign[$1]=$2; counts[$1]++}
    END{
        for(i in seen) n++
        if(n!=16*768)exit 1
        for(i in counts){common+=(counts[i]==16);any++}
        print "common",common,"union",any
    }' "${files[@]}"
awk -F, 'NR==1{next}
    NF!=20 || ($9+$10+$11+$12)*$3 != 768 {exit 1}
    {k=$1"/"$2"/"$3;width[k]=$3;n[k]++;s[k]+=$5;v[k]+=$6+$7;replay+=$5-$4}
    $2!="solo"{m[$1]++;r[$1]+=($17+$18+$19)/3;b[$1]+=$20}
    END{
        for(k in n) print k,n[k],s[k]/n[k],v[k]/s[k],s["tcp/solo/" width[k]]*n[k]/s[k]/n["tcp/solo/" width[k]]
        for(k in m)print k,"mean RTT us",r[k]/m[k],"Gb/s",b[k]/m[k]
        print "mean merge and replay s",replay/(NR-1)
    }' data.csv

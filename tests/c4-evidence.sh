#!/usr/bin/env bash
# Audit the frozen paper tables without invoking a search engine.
set -euo pipefail
export LC_ALL=C
cd "$(dirname "$0")/.."
r=bench/c4root
gzip -dc "$r/plus/trials.csv.gz" | awk -F, '
  function expect(run,n,w,e) {
    if (total[run]!=n || won[run]!=w || expanded[run]!=e) bad=1
    printf "%s %d trials, %d wins, %.0f expansions\n",run,total[run],won[run],expanded[run]
  }
  NR==1 {if(NF!=16 || $16!="imports") bad=1;next}
  {
    if(NF!=16 || $2!=++total[$1] || $3!~/^c2c4/) bad=1
    won[$1]+=($4=="win")
    expanded[$1]+=$6
    if($1=="plus") {key[$2]=$3;solved[$2]=($4=="win")}
    if($1=="shared") {
      imports+=$16
      if($3!=key[$2] || ($4=="win" && !solved[$2])) bad=1
    }
  }
  END {
    expect("tri",397,120,4416792874)
    expect("quad",3890,1716,11181509217)
    expect("plus",59,8,4598486893)
    expect("shared",59,5,4673331909)
    if(bad || imports!=484615)exit 1
  }'
awk '
  FILENAME==ARGV[1]{key[FNR]=$1;next}
  FNR==1{next}
  {
    if(split($0,a,",")!=14 || a[1]!=++n || a[2]!=key[n])bad=1
    sum+=a[5]
    if(a[2]=="c2c4b7b5c4b5d7d6f2f3") {
      if(a[3]!="win" || a[4]!=480713)bad=1
    }else if(a[3]!="unknown")bad=1
  }
  END{if(bad || n!=11 || sum!=4385129182)exit 1;printf "d6 %d trials, %.0f expansions\n",n,sum}
' "$r/d6.tsv" "$r/d6.csv"
bash "$r/check.sh"
bash "$r/check-d6.sh"

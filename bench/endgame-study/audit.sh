#!/usr/bin/env bash
# Rebuild the conclusions using only the published data and standard tools.
# To regenerate the three derived files, pass CLOCK_RESULTS CENSUS_RESULTS write.
set -euo pipefail
export LC_ALL=C
src=bench/endgame-study
out=${1:-$src/results}
census=${2:-bench/five/results}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
compile() {
  rustc -O --edition=2021 "$src/$1.rs" -o "$tmp/$1"
}
compile aggregate
compile five-report
compile ceiling
compile fresh
compile quiet
gzip -dc "$out/four-clocks.csv.gz" >"$tmp/four.csv"
"$tmp/aggregate" data/pawnless-4.csv "$tmp/four.csv" | diff - "$out/four-summary.csv"
for set in five extra; do
  dir="$tmp/$set/results"
  mkdir -p "$dir"
  gzip -dc "$out/$set-clocks.csv.gz" >"$tmp/$set.csv"
  gzip -dc "$out/$set-decisions.csv.gz" >"$tmp/$set-moves.csv"
  "$tmp/five-report" "$out/$set-unclocked.csv" "$tmp/$set.csv" "$tmp/$set-moves.csv" | diff - "$out/$set-summary.csv"
  awk -v dir="$dir" -F, '
    NR==1{header=$0;next}
    $1!~/^[NBRQK]+v[NBRQK]+$/{exit 1}
    {f=dir "/" $1 ".csv";if(!seen[$1]++)print header >>f;print >>f;close(f)}
  ' "$tmp/$set.csv"
  awk -v dir="$dir" -F, '
    NR==1{next}
    $1!~/^[NBRQK]+v[NBRQK]+$/{exit 1}
    {f=dir "/" $1 ".raw";print >>f;close(f)}
  ' "$out/$set-unclocked.csv"
  awk -v dir="$dir" '
    $2!~/^[NBRQK]+v[NBRQK]+\.i16$/||length($1)!=64||seen[$2]++{exit 1}
    {sub(/\.i16$/,"",$2);f=dir "/" $2 ".sha256";print $1 >f;close(f)}
  ' "$out/$set-raw.sha256"
done
awk -F, 'NR==FNR{if($1=="NBBKvK"){n[$3,$2]=$4;m[$3,$2]=$5}next}
$1=="NBBKvK"&&(($2=="w"&&$3=="win")||($2=="b"&&$3=="loss")){r=int((100-$4+($2=="b"))/2);if(n[$2,r]+0 != $5-$6||m[$2,r]+0!=$11)bad++;c++}
END{print "NBBKvK comparisons=" c,"errors=" bad+0;if(c!=200||bad)exit 1}' "$out/longest-summary.csv" "$tmp/five.csv"
"$tmp/ceiling" "$tmp/four.csv" "$tmp/five.csv" "$tmp/extra.csv" >"$tmp/five-delay.csv"
"$tmp/fresh" "$census" "$tmp/five" "$tmp/extra" "$out/subsets.csv" >"$tmp/five-fresh.csv"
"$tmp/quiet" "$census/results.csv" "$tmp/five.csv" "$tmp/extra.csv" "$out/bbkk-levels.csv" >"$tmp/five-quiet.csv"
awk -F, '
  NR==FNR {if(FNR>1&&$6>144&&$6>m[$1])m[$1]=$6;next}
  FNR==1{next}
  seen[$1]++ || m[$1]!=$2 || $3<=0 || $4<$8 || $8<$12 || $12!=144 {exit 1}
  $4>144 || $8>144 {if($1!="NKKvRK"||$4!=162||$8!=152)exit 1;found++}
  END{for(c in m)if(!(c in seen))exit 1;if(found!=1)exit 1}
' "$census/results.csv" "$out/preserve.csv"
awk -F, '
  NR==FNR{if(FNR>1)for(h=0;h<100;h++)if($1>100-h)lost[$1%2,h]+=$2;next}
  $1=="NBKvK"&&$3==($2=="w"?"win":"loss"){if(lost[$2=="b",$4]+0!=$6)exit 1;rows++}
  END{if(rows!=200)exit 1}
' "$out/threshold.csv" "$tmp/four.csv"
awk -F, 'FNR==1{next}
  $1!=FNR-1{exit 1}
  {if($2+$3)last_wdl=$1;if($4+$5)last_dtm=$1;w+=$2;b+=$3}
  END{if(last_wdl!=112||last_dtm!=134||FNR!=136||w!=275483964||b!=145681152)exit 1}
' "$out/envelope.csv"
awk -F, 'FNR==1{next}
  $1!=FNR+142{exit 1}
  {must=$2+$4;tie=$3+$5}
  $1==144&&(must!=2080||tie!=65336){exit 1}
  $1==152&&(must||tie!=5888){exit 1}
  $1==161&&(must||tie!=24){exit 1}
  END{if(FNR!=20||must+tie)exit 1}
' "$out/policies.csv"
for f in five-delay.csv five-fresh.csv five-quiet.csv; do
  if [[ ${3:-} == write ]]; then
    cp "$tmp/$f" "$out/$f"
  else
    diff "$tmp/$f" "$out/$f"
  fi
done

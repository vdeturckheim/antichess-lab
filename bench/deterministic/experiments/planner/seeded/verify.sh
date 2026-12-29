#!/usr/bin/env bash
# Public replay of one witness per distinct signed key across the D runs.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
b=$(realpath "$1")
exe=$(realpath "$2")
w=$(mktemp -d)
trap 'rm -rf "$w"' EXIT
cd "$w"
gzip -dc "$p/results/witnesses.tsv.gz" >proofs
"$b/check" <proofs >signs
"$exe/audit" <proofs |cmp - signs
awk '{n+=$3}END{if(NR!=51 || n!=301481)exit 1}' signs
gzip -dc "$p/results/paired.csv.gz" >metrics
awk -F'[\t,]' '
  FILENAME==ARGV[1]{s[$1]=$2;next}
  FNR==1{next}
  {
    if(NF!=13||($4!="plain"&&$4!="pool")||$12!=0)exit 1
    if($7!="unknown"){if(!($3 in s)||$7!=s[$3])exit 1;found[$3]=1}
    k=$1 SUBSEP $3
    if((k SUBSEP $4) in done)exit 1
    done[k,$4]=$7
    if($1=="held-2m"&&$2!=0)exit 1
    if($2==0){if((k in held)&&held[k]!=$7)exit 1;held[k]=$7}
    records[k]=1
  }
  END{
    if(length(found)!=51||length(records)!=495)exit 1
    for(i in records)if(!((i SUBSEP "plain") in done)||!((i SUBSEP "pool") in done))exit 1
  }' signs metrics
echo PASS

#!/usr/bin/env bash
# Emit a White strategy frontier for 6.Kxd2. A question mark is an
# outstanding subproblem, and cannot be submitted as proof.
set -euo pipefail
old=bench/openhunt/results0
new=${1:-bench/qxd2/results}
awk -F'\t' '
BEGIN{p="c2c4 b7b5 c4b5 e7e6 b1c3 d7d5 c3d5 d8d5 d1c2 d5d2 e1d2 "}
$2=="white"&&index($4,p)==1 {
  suffix=substr($4,length(p)+1)
  n=split(suffix,a," ")
  if(n==2&&a[1]!="b8c6"&&a[1]!="g8e7"){
    if(!used[a[1]]||used[a[1]]>$3){used[a[1]]=$3;line[a[1]]="results0/"$1" "suffix}
  }
  if($1=="nc6.json")line[a[1]]="results/"$1" "suffix
  if(a[1]=="g8e7"&&a[2]=="c2c7"&&n==3)line[a[1]a[3]]="results/"$1" "suffix
}
END{
  for(i in line)print line[i]
  print "? g8e7 c2c7 b8d7"
}' "$old/certificates.tsv" "$new/certificates.tsv" |LC_ALL=C sort

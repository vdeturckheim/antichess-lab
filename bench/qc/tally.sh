#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
awk -F'\t' '
function add(p,w,k, a,b){
 if(p=="")exit 1
 split(p,a," ");b=a[1]" "a[2]
 if(p in wins && wins[p]!=w)exit 1
 wins[p]=w;boards[b]=1
 if(!(b in old))more[b]=1
 count++;first[substr(k,1,4)]++
}
/^winner\t/ {next}
FILENAME~/input.tsv$/{fen[$1]=$2;next}
FILENAME~/results.csv$/{
 split($0,t,",")
 if(t[2]=="win"||t[2]=="loss"){
 split(fen[t[1]],a," ");old[a[1]" "a[2]]=1}
 next
}
FILENAME~/comparison.tsv$/{add($4,$1,$3);next}
FNR>1{
 split($0,t,",")
 if(t[4]=="win"){
 split(fen[t[3]],a," ");add(fen[t[3]],a[2]=="w"?"white":"black",t[3])}
}
END{print count,"proofs",length(wins),"FENs",length(boards),"boards with turn",length(more),"outside earlier boards"
for(k in first)print k,first[k]}' bench/frontier/results/{almost,children,deeper,deeper3,depth2,endnet,ext,focused,highpromotion,layered,minor,openings,residual2,rook,split,third}/{input.tsv,results.csv} bench/openhunt/results{0,1}/comparison.tsv bench/{fourpaths,qc}/{input.tsv,trials.csv}

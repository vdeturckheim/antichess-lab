#!/usr/bin/env bash
# Choose White moves, cover every Black move, replay the result independently.
set -euo pipefail
d=build/knight
s=bench/qxd2
start='rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1'
base='c2c4 b7b5 c4b5 e7e6 b1c3 d7d5 c3d5 d8d5 d1c2 d5d2 e1d2'
mkdir -p "$d/results0" "$d/results"
if [[ ! -x "$d/white" ]];then
  sed -e 's/p.side ? 1 : legal(p).count/p.side ? legal(p).count : 1/' \
      -e 's/p.side ? "win" : "loss"/p.side ? "loss" : "win"/' \
      -e 's/if (p.side) {/if (!p.side) {/' \
      bench/hard-search/paths.cpp |
    c++ -x c++ -Ibench/hard-search -O3 -std=c++23 - -o "$d/white"
fi
if [[ ! -f "$d/prev" ]];then
  tar -xzf bench/openhunt/results0/proofs.tar.gz -C "$d/results0"
  tar -xzf "$s/results/proofs.tar.gz" -C "$d/results"
  "$s/frontier.sh" >"$d/prev"
fi
root=$base
if (( $# ));then root+=" $*";fi
fen=$(build/paths fen "$start" $root)
{
  awk -v d="$d/" -v b="$base" '$1!="?"{f=$1;sub(/^[^ ]+ /,"");print d f,b,$0}' "$d/prev"
  cat "$d"/k*/*.row
  if (( ${BA6:-0} >= 1 ));then
    candidates=("$d"/bGraph*/*.row)
    if [[ ${BA6:-0} == 2 ]];then
      candidates+=("$d"/cGraph*/*.row)
      candidates+=("$d"/{b,c}Black*/*.row)
    fi
    if compgen -G "$d/*.alias" >/dev/null;then
      awk -F'\t' 'FILENAME~/\.alias$/ {b[$1,++n[$1]]=$2;next}
        FILENAME~/Black/{sub(/^[^ ]+ /,"! " )}
        NF{print;f=$0;sub(/ .*/,"",f);p=substr($0,length(f)+2);
           q=p;while(length(q)){if(q in n)for(i=1;i<=n[q];i++)print f" "b[q,i]substr(p,length(q)+1)
             if(!sub(/ [^ ]+$/,"",q))break}}' "$d"/*.alias "${candidates[@]}"
    else
      cat "${candidates[@]}"
    fi
  fi
} |awk -v p="$root " '($1=="!"||$1~/\.json$/||$1~/[kbc]Graph[^/]*\/.*\.dag$/){file=$1;sub(/^[^ ]+ /,"");if(index($0,p)==1)print file,substr($0,length(p)+1)}' |
  "$d/white" select "$fen" >"$d/plan"
rm -f "$d/joined.dag"
if grep '^?' "$d/plan";then exit 0;fi
"$d/join" "$fen" <"$d/plan" >"$d/joined.dag"
"$d/check" "$fen" "$d/joined.dag"

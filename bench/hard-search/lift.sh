#!/usr/bin/env bash
# Recompute the remaining b4 frontier from checked fragment paths.
# Build final JSON only for fully covered, replayable strategies.
set -euo pipefail
s=bench/hard-search
root=$(sed -n 5p tests/harder.fen)
pre=(c7c5 b4c5 a7a5 c5c6 b8c6)
export LC_ALL=C
for key in ${KEYS:-c1a3 d2d3 g2g3};do
  fen=$(build/paths fen "$root" "${pre[@]}" "$key")
  base=build/focus-$key
  mode=transfer
  if [[ $key == g2g3 ]];then mode=forced-transfer;fi
  {
    cat build/runs/5-*.row
    if compgen -G "build/connected-*/*.row" >/dev/null;then cat build/connected-*/*.row;fi
    if [[ -s build/relay17/3.row ]]; then cat build/relay17/*.row;fi
    # The forced exf3 / gxh2 capture pair can arrive by four move orders.
    # Request identical obligations even when only one ordering was searched.
    awk '{$1="?";print}' "$s/stage18todo.lines"
    for set in bishop knight queen focus* four* stage*;do
      for dir in build/split-$set;do
        if compgen -G "$dir/*.row" >/dev/null;then cat "$dir"/*.row;fi
        if [[ -s $dir/inputs ]];then
          awk '$2==5{$1="";$2="?";sub(/^ /,"");print}' "$dir/inputs"
        fi
      done
    done
    for label in b4-f3 b4-g3;do
      grep -q '^win,' "build/contest/dag-$label.replay"
      awk -v key="$label" '$1==key{$1="";$2="build/contest/dag-"key".json";sub(/^ /,"");print}' "$s/contest.lines"
    done
  } |awk -v key="$key" '$7==key{
    if(key=="c1a3" && ($8!="a5a4" || $10!="g8e7"))next
    if(key=="d2d3" && $12!="g8e7")next
    if(key=="g2g3" && $9=="c1a3" && $15=="b1b5" && $16!="c6a7")next
    if(key=="c1a3" && $11=="d2d3" && $13=="b1d2" && $15=="a1b1" && $17=="b1b7" && NF>=18 && $18!="b8b7")next
    # Force selected guided continuations while searching their gaps.
    if(key=="g2g3" && $20=="h7h6" && $21=="g4g5" && $22!="e7g5")next
    if(key=="c1a3" && $11=="d2d4" && $15=="d4g7" && ($17=="g7f8" || $17=="g7f7") && NF>=18 && $18!="e1f2")next
    if(key=="c1a3" && $11=="d2d4" && $15=="d4a4" && $17=="a4d7" && $18!="e1f1")next
    if(key=="d2d3" && $13=="g1f3" && $19=="b1c3" && $21=="e2e3" && $22!="d5e3")next
    if(key=="d2d3" && $13=="f2f3" && $19=="b1c3"){
      if($21=="a1c1" && $22!="c3e1")next
      if(($21=="e1f2"||$21=="e1d1") && $22!="g8g2")next
      if($21=="e1d2" && $22!="c3d2")next
    }
    if(key=="c1a3" && $13=="d3d4" && $21=="b1d2" && $22=="e1f2" && ($23=="g1f3"||$23=="d2f3") && NF>=24 && $24!="f2g2")next
    if(key=="c1a3" && $15=="d4g7" && $17=="g7f8" && ($19=="f8e7"||$19=="f8f7") && NF>=22){
      if($21=="b1c3" && $22!="f2g1")next
      if($19=="f8e7" && $21=="g1f3" && $22!="f2f3")next
    }
    if(key=="c1a3" && $15=="d4a4" && $17=="a4d7" && $21=="e7f7" && NF>=22 && $22!="e8f7")next
    if(key=="d2d3" && $13=="g2g3" && $27=="e7f7" && NF>=28 && $28!="f1f2")next
    if(key=="d2d3" && $13=="g2g3" && $29=="f7h7" && NF>=30 && $30!="h8h7")next
    if(key=="c1a3" && $22=="d8c7" && ($23=="d1f3" || $23=="d1g4")){
      if(NF>=24 && $24!="c7c2")next
      if(NF>=26 && $26!="c2b1")next
    }
    if(key=="c1a3" && $19=="f8e8" && $20=="h8e8" && $21=="g1f3" && NF>=22 && $22!="f2e2")next
    if(key=="d2d3" && $13=="f2f3" && $21=="e1d2" && $23=="a2a3" && NF>=24 && $24!="d2d3")next
    if(key=="c1a3" && $27=="f3e5" && $29=="g2b7" && NF>=30 && $30!="c8b7")next
    if(key=="d2d3" && $13=="g1f3"){
      if($19=="b1a3" && $23=="a1b1" && NF>=24 && $24!="f4e2")next
      if($29=="h7g6" && NF>=30 && $30!="f7g6")next
      if($29=="h7g6" && $31=="a1b1" && NF>=32 && $32!="g2h2")next
      if($29=="h7c2" && NF>=30 && $30!="g2h2")next
    }
    if(key=="c1a3" && $15=="d4d7" && $17=="d7a4" && NF>=18 && $18!="e1f1")next
    if(key=="c1a3" && $29=="g2b7" && $33=="f1f8" && NF>=34 && $34!="h8f8")next
    if(key=="c1a3" && $22=="d8c7" && ($23=="d1f3" || $23=="d1g4") && NF>=28 && $28!="b1e1")next
    if(key=="c1a3" && $19=="a4a8" && $21=="a8b7" && NF>=22 && $22!="f2g2")next
    printf "%s",$1; for(i=8;i<=NF;++i)printf " %s",$i;print ""
  }' |build/paths "$mode" "$fen" >"$base.candidates"
  if compgen -G "build/split-ban*/*.ban" >/dev/null;then
    awk -v key="$key" '$7==key{printf "!";for(i=8;i<=NF;i++)printf " %s",$i;print ""}' build/split-ban*/*.ban >>"$base.candidates"
  fi
  # Public tablebase hints only guide which Black paths to explore.
  # Like a failed search, these are never evidence for an accepted proof.
  awk -v key="$key" '$7==key{printf "!";for(i=8;i<=NF;i++)printf " %s",$i;print ""}' "$s/advice.lines" >>"$base.candidates"
  if [[ $key == c1a3 ]];then
    # Counterproofs also transfer at equal turn, EP and quiet count.
    # Restrict the output to negative search hints only.
    awk '$1=="!"{$1="blocked";print;next}{$1="?";print}' "$base.candidates" |
      build/paths transfer "$fen" |
      awk '$1=="blocked"{$1="!";print}' >"$base.blocks"
    cat "$base.blocks" >>"$base.candidates"
  fi
  build/paths select "$fen" <"$base.candidates" >"$base.plan"
  awk -v pre="5 ${pre[*]} $key" '$1=="?"{$1=pre;print}' "$base.plan" >"$base.todo"
  wc -l "$base.todo" "$base.plan"
  if [[ ! -s $base.todo ]];then
    if grep -q '\.dag ' "$base.plan";then
      build/join-dag "$fen" <"$base.plan" >"$base.part"
      build/check-dag "$fen" "$base.part" |tee "$base.replay"
      mv "$base.part" "$base.dag"
      continue
    fi
    build/paths join "$fen" <"$base.plan" >"$base.part"
    build/replay "$fen" "$base.part" |tee "$base.replay"
    mv "$base.part" "$base.json"
  fi
done

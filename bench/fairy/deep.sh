#!/usr/bin/env bash
# One process per distinct gap. Keep the immutable PV list across restarts.
set -euo pipefail
id=$1;shift
fen="$*"
export TARGET_COLOR=white RESET_LAYER=1 REPACK=1 DAG_ONLY=1 CLOSED_BITS=19
unset POOL WDL_MODEL
d="${OUT:?}/$id"
mkdir -p "$d"
export FAIRY_PV="$d/hints"
awk '/^info depth .* multipv .* pv /{n=$7;sub(/^.* pv /,"");p[n]=$0}
    /^bestmove /{best=$2}
    END{if(!best || !p[1])exit 1;print best;for(i=1;i<=5;i++)if(p[i])print p[i]}' "${PV_DIR:?}/pv$id" >"$d/hints"
# A final PV can end during forced captures. Retain the longest earlier main line too.
awk '/^info depth .* multipv 1 .* pv /{sub(/^.* pv /,"");if(NF>n){n=NF;p=$0}}END{if(n)print p}' "$PV_DIR/pv$id" >>"$d/hints"
for ((r=1;r<=60;r++));do
  [[ ! -e "$OUT/STOP" && ! -s "$d/verified.dag" ]] || break
  export MOVE_ORDER=$((27+31*r)) DISCOUNT=$((1+r%3)) BLACK_DEPTH=$((22+r%12))
  export DAG_OUT="$d/$r.tmp"
  rm -f "$DAG_OUT"
  "${SOLVER:?}" "${CAP:-30000000}" 21 6 2 "$d/$r.json" <<<"$fen" >"$d/$r.csv" 2>"$d/$r.log"
  if [[ -s $DAG_OUT ]];then
    "${CHECK:?}" "$fen" "$DAG_OUT" >"$d/$r.replay"
    grep -q '^win,' "$d/$r.replay"
    mv "$DAG_OUT" "$d/verified.dag"
  fi
done

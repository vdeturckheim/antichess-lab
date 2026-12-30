#!/usr/bin/env bash
# Repeat a CPU attempt or send an archived set of keys to a running scout.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
case "$1" in
  cpu)
    # trial.sh cpu WHITE_BIN BATCH INDEX NEW_DIR
    [[ $# == 5 ]]
    white=$(realpath "$2")
    read -r batch i key side slots profile scale height rest < <(
      awk -F'\t' -v b="$3" -v i="$4" '$1==b && $2==i' "$d/data/cpu.tsv")
    mkdir "$5";cd "$5"
    WDL_PIECES=0 /usr/bin/time -f '%e %M %x' -o time \
      "$white/shared/split" "$key" "$side" "$slots" "$profile" "$scale" "$height" gaps >trees 2>log
    cat log time
    ;;
  gpu)
    # trial.sh gpu WEEK_BIN OWNER_DIRECTORY BATCH NEW_DIR
    [[ $# == 5 ]]
    w=$(realpath "$2")
    case "$4" in
      primary) export SCOUT_POLICY=counter128;sign=1;;
      second|newarms|depth|pivs|k14) export SCOUT_POLICY=negamax128;sign=-1;;
      *) exit 1;;
    esac
    export SCOUT_PARENTS=0
    caps=$(tail -n+2 "$d/data/$4.tsv" |cut -f2 |paste -sd, -)
    zstd -dcq "$d/data/$4.scores.zst"|cut -f1|sort -u |
      "$w/check" --positions|awk -v sign="$sign" '$3!="b"{exit 1}{print $0"\t"sign}' |
      "$w/scout" "$3" "$w/check" "$w/bits" "$5" "$caps"
    ;;
  *) exit 1;;
esac

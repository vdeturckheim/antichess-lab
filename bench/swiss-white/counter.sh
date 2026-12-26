#!/usr/bin/env bash
set -euo pipefail
source bench/swiss-white/common
readpaths(){ for i;do sed -n "${i}p" "$d/sw7/list" |cut -d' ' -f2-;done; }
case "$1" in
 8) readpaths 91 61 1 7 4 5 9 10 |while read -r p;do kids "$p";done|MOVE_ORDER=0 DEPTH=18 "$wave" sw8 24000000 19 8 2 black;;
 9) readpaths 91 61 1 7 4 5 9 10 142 143 144 145 146 147 148 149 150 151 152 153 154 155|MOVE_ORDER=9 "$wave" sw9 163000000 22 6 0 white;;
esac

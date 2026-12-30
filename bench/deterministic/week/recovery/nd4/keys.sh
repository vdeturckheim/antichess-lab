#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
w=$(realpath "$1")
step(){ "$w/check" --positions |"$w/expand" |cut -f1; }
k=xc2c4b8c6
case $2 in
    0) echo "${k}d1c2f7f5c2f5b7b5f5b5c6d4" |step |step |step ;;
    1) printf '%s\n' "${k}c4c5"{c6a5,c6b4,c6b8,c6e5,b7b6c5b6c7b6,d7d6c5d6d8d6} |step ;;
    2) printf '%s\n' "${k}d2d4c6d4d1d4"{b7b5,d7d5,g7g5,g7g6,g8h6} |step |step ;;
    3) m=${k}b2b4c6b4d1c2b4a2;printf '%s\n' "${m}"{a1a2,c2h7h8h7a1a2h7h2h1h2,c2h7h8h7a1a2h7h2a2a7} |step ;;
    *) exit 1;;
esac

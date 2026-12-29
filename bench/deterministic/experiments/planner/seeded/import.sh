#!/usr/bin/env bash
# Split checked strategy trees by winner, independent of which side moves.
set -euo pipefail
export LC_ALL=C
b=$(realpath "$1")
exe=$(realpath "$2")
book=$(realpath "$3")
mkdir -- "$4"
cd "$4"
umask 077
"$b/check" <"$book" >checked
cut -f1 checked |"$b/check" --positions >positions
mkdir trees
awk -F'\t' '
  FILENAME==ARGV[1]{s[$1]=$2;next}
  FILENAME==ARGV[2]{fen[$1]=$2;next}
  {
    if ($1 in seen || !($1 in s) || !($1 in fen) || NF!=2) exit 1
    seen[$1]=1
    split(fen[$1],f," ")
    color=((f[2]=="b")== (s[$1]==1))?"black":"white"
    path="trees/"NR
    print $2 >path
    close(path)
    print path"\t"fen[$1] >color
  }
' checked positions "$book"
"$exe/import" "${BITS:-21}" black.bin <black
"$exe/import" "${BITS:-21}" white.bin white <white
wc -l black white

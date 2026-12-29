#!/usr/bin/env bash
# From a completed cohort working directory. Preserve the checked union
# independent of arm, plus per-arm proof counts, sizes and search effort.
set -euo pipefail
export LC_ALL=C
b=$(realpath "$1")
exe=$(realpath "$2")
mkdir -- "$3"
awk -F'[\t,]' 'FILENAME==ARGV[1]{have[$1];next}
    FNR==1{if(!header++)print "sample,direct,"$0;split(FILENAME,x,"/");next}
    {print x[1]","($1 in have?1:0)","$0}' direct trial-{j39,bishop,close}/result.csv held-2m/result.csv \
    |gzip -nc >"$3/paired.csv.gz"
awk -F'\t' '!seen[$1]++' {trial-j39,trial-bishop,trial-close,held-2m}/{plain,pool}.tsv >union.tsv
"$b/check" <union.tsv >union.signs
"$exe/audit" <union.tsv |cmp - union.signs
gzip -nc union.tsv >"$3/witnesses.tsv.gz"
sha256sum <direct |cut -d' ' -f1 >"$3/direct.sha256"
cp source.sha256 "$3/"

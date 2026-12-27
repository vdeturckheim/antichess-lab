#!/usr/bin/env bash
# Snapshot shallow, replayable results from a worker into a new directory.
set -euo pipefail
export LC_ALL=C
out=$1
mkdir "$out"
cp latest.tsv "$out/status"
awk -F'\t' 'length($1)==25 && $2 {print $1,$2,$6}' "$out/status" |sort >"$out/list"
while read -r key sign file;do
  if [[ $file != *"#"* ]];then
    [[ $file == */"$key.json" ]]
    printf '%s\t' "$key"
    tr -d '\n' <"$file"
    echo
  fi
done <"$out/list" >"$out/joins"
awk 'FILENAME==ARGV[1]{if($3~/#/)want[$1]=1;next} $1 in want{print;delete want[$1]} END{if(length(want))exit 1}' "$out/list" trees/certificates.tsv >"$out/direct"
sort "$out/direct" "$out/joins" >"$out/proofs"
./audit <"$out/proofs" >"$out/check"
diff -u <(cut -d' ' -f1,2 "$out/list") <(awk '{print $1,$2}' "$out/check")
gzip -n -c "$out/proofs" >"$out/proofs.tsv.gz"
awk '{s+=$3}END{print NR,s}' "$out/check"

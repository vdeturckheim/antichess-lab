#!/usr/bin/env bash
# Survey an explicit list of opening histories. No value is inferred from
# a proof number, a rejected search or an unvisited response.
set -euo pipefail
export LC_ALL=C
w=$(realpath "$1")
db=$(realpath "$2")
input=$(realpath "$3")
dest=$(realpath -m "$4")
mkdir "$dest"
cd "$dest"
[[ -s $input ]]
sort -u "$input" >keys
n=${JOBS:-3}
split -n "r/$n" -d keys batch.
printf '%s %s %s %s\n' "${CAP:-480000}" "${PROFILE:-16}" "${SCALE:-4}" "${TARGET:-1}" >settings
# Create an empty WAL before parallel readers on a fresh database.
# Two concurrent journal mode changes can otherwise fail at startup.
if [[ ! -s $db ]];then "$w/book" "$db" add </dev/null;fi
export w db
printf '%s\n' batch.* |xargs -P"$n" -n1 bash -ec '
    read -r cap profile scale target <settings
    "$w/survey" "$db" "$cap" "$profile" "$scale" "$target" <"$1" >"$1.results" 2>"$1.raw"' _
cat batch.*.raw |sort >metrics.tsv
cut -f1 metrics.tsv |cmp - keys
cat batch.*.results >proofs.tsv
awk 'NF!=8 || $2!~/^(-1|0|1)$/{exit 1} $2 {print $1,$2}' metrics.tsv >expected
if [[ -s proofs.tsv ]];then
    "$w/check" <proofs.tsv >signs
    "$w/bits" <proofs.tsv|cmp - signs
    awk '{print $1,$2}' signs |sort|cmp - expected
    "$w/book" "$db" add <proofs.tsv
else
    test ! -s expected
fi
awk '{n+=$5;t+=$6;c+=($7=="cache");r+=($7=="replay");u+=!$2}
    END{print NR,c,r,u,n,t}' metrics.tsv >counts
cat counts
gzip -n proofs.tsv
rm -f batch.*
sha256sum keys settings counts metrics.tsv proofs.tsv.gz >SHA256SUMS
touch COMPLETE

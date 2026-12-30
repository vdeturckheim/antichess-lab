#!/usr/bin/env bash
# Initialize a new worker from a frozen proof lane, leaving it intact.
set -euo pipefail
umask 077
export LC_ALL=C
src=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
lane=$(realpath "$2/d6-48")
out=$(realpath -m "$3")
mkdir "$out"
cd "$out"
cut -f1 "$lane/seed" >seed
for i in {1..15};do
    before=$(stat -c '%i %s %y' "$lane/latest.tsv")
    cp --reflink=auto "$lane/latest.tsv" input.copy
    if [[ $before == "$(stat -c '%i %s %y' "$lane/latest.tsv")" && -s input.copy && $(tail -c1 input.copy|wc -l) == 1 ]];then
        stable=yes
        break
    fi
    sleep 1
done
[[ ${stable:-no} == yes ]]
awk -F'\t' 'NF!=7{exit 1} length($1)<=93 && $2!=0 {print $1"\t"$2}' input.copy >index
awk 'length($1)<=77 && !$5 && NF==5{print $1,$2,$3,$4}' "$lane/estimates" >hints
[[ -s seed && -s index && -s hints ]]
bash "$src/monitor/capture.sh" "$w/monitor" "$lane" captures
(cd captures/latest;sha256sum --quiet --strict -c SHA256SUMS)
"$w/book" pool.db add <captures/latest/proofs.tsv
gzip -dc captures/latest/support.tsv.gz |"$w/book" pool.db add
"$w/book" pool.db check
mkdir start
(
    cd start
    "$w/settle" ../pool.db ../seed
    "$w/check" <evidence.tsv >signs
    "$w/bits" <evidence.tsv |cmp - signs
    "$w/book" ../pool.db add <evidence.tsv
    awk 'FILENAME==ARGV[1]{seen[$1]=$2;next}
        !($1 in seen) || ($2 && seen[$1]!=$2){exit 1}' status.tsv ../captures/latest/status.tsv
    zstd -q --rm evidence.tsv
    sha256sum ./* >../manifest
    mv ../manifest SHA256SUMS
    touch COMPLETE
)
ln -s start current

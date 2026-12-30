#!/usr/bin/env bash
# Regenerate the thirteen transferred strategies and the five refutations.
# All inputs are public. The script runs only in a temporary directory.
set -euo pipefail
export LC_ALL=C
unset OPEN_ONLY RETARGET DISCOUNT ORDER_MOVE
p=$(cd "$(dirname "$0")" && pwd)
bin=$(realpath "$1")
jobs=${JOBS_DIR:-$bin/jobs}
jobs=$(realpath "$jobs")
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cd "$tmp"
confirm(){
    "$bin/check" <"$1" >"$1.signs"
    "$bin/bits" <"$1"|cmp - "$1.signs"
}
gzip -dc "$p/proofs.tsv.gz" >reference
gzip -dc "$p/donors.tsv.gz" >donors
confirm reference
confirm donors
cut -f1-3 "$p/results.tsv" |cmp - reference.signs
"$bin/book" scratch.db add <donors
RETARGET=1 "$bin/cross" "$p/seeds" scratch.db >transferred 2>transfers.log
confirm transferred
OPEN_ONLY=1 "$bin/lift" "$p/seeds" scratch.db <transferred >direct 2>pending
awk 'NF==5&&$4==1&&length($1)==57{print $5}' pending |sort -u >gaps
"$bin/finish" 260000 <gaps >filled 2>repair.log
confirm filled
cat transferred filled|OPEN_ONLY=1 "$bin/lift" "$p/seeds" scratch.db >parents 2>results
confirm parents
awk 'length($1)==53' parents >gains
# Repeat the side-to-move scouts for the remaining seventh moves.
awk '$2=="scout"||$2=="unresolved"{print $1}' "$p/children" |
    "$bin/finish" 2600000 >additional 2>additional.log
confirm additional
# A single winning reply overturns an otherwise expensive defence.
stem=$(head -1 "$p/pair" |cut -c1-41)
for args in 'g1e2 10000000 14 4 3' 'e1e2 23500000 16 6 4' 'f1e2 15000000 14 4 3';do
    read -r move cap profile scale height <<<"$args"
    key=${stem}${move}d8b8
    echo "$key" >>parents6
    "$jobs/split" "${key}d1a4" white "$cap" "$profile" "$scale" "$height" open >>qa4
done
confirm qa4
"$jobs/combine" parents6 qa4 >refutations
echo "${stem}g1e2f7f5" |"$bin/finish" 2900000 >>refutations
"$jobs/split" "${stem}e1e2h7h6" white 4600000 16 6 3 open >>refutations
confirm refutations
awk 'FILENAME==ARGV[1]{if($4!="prior")want[$1]++;next}$1 in want' \
    "$p/results.tsv" reference |sort >expected
cat gains additional refutations |sort >found
cmp -s expected found || { echo "Different strategy or result" >&2;exit 1; }
echo "Reproduced $(wc -l <found) checked strategies, including $(wc -l <refutations) refutations."

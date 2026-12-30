#!/usr/bin/env bash
# Install independently replayed support. The last rename enables dispatch
# only after the local ledger is able to reconstruct every known sibling.
set -euo pipefail
umask 077
export LC_ALL=C
p=$(cd "$(dirname "$0")/.." && pwd)
w=$(realpath "$1")
rank=$2
[[ $rank =~ ^[0-3]$ && ! -e routes.rank ]]
tmp=$(mktemp -d .routes.XXXXXXXX)
trap 'rm -rf -- "$tmp"' EXIT
gzip -dc "$p/a4/closed.tsv.gz" "$p/bishop/proofs.tsv.gz" "$p/b6/siblings.tsv.gz" \
    "$p"/reply/cohort/{A,B,C,D}/all.tsv.gz "$p/routes/"{nc3,b4-e6-f3}.tsv.gz >"$tmp/support"
"$w/check" <"$tmp/support" >"$tmp/signs"
"$w/bits" <"$tmp/support" |cmp - "$tmp/signs"
[[ $(wc -l <"$tmp/signs") == 2233 ]]
"$w/book" pool.db add <"$tmp/support"
bash "$p/routes/catalog.sh" >"$tmp/catalog"
if [[ -e catalog ]];then cmp catalog "$tmp/catalog";else mv -T "$tmp/catalog" catalog;fi
bash "$p/routes/refresh.sh" "$w" "$PWD" "$rank"
printf '%s\n' "$rank" >"$tmp/rank"
mv -T "$tmp/rank" routes.rank
cat routes.current/routes.tsv

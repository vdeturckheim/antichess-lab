#!/usr/bin/env bash
# Regenerate the full-set census and selected six-man witnesses.
set -euo pipefail
cd "$(dirname "$0")/../../../.."
export LC_ALL=C
src=bench/pawn/captures/sheltered
d=build/cross-check
export work="$d/sheltered-reproduction"
export CARGO_TARGET_DIR="$d/shelter-bin"
mkdir -p "$work"
(cd "$d/tables"; md5sum -c ../manifest.md5 >/dev/null)
(cd "$d/tables6"; md5sum -c ../manifest6.md5 >/dev/null)
(cd "$d/mixed"; md5sum -c ../mixed.md5 >/dev/null)
cargo build --release --locked --manifest-path "$src/Cargo.toml"
"$CARGO_TARGET_DIR/release/ordered" "$d/tables" "$d/tables6" "$d/mixed" "$src/ordered.csv"
if [[ ${1:-} == --ordered ]];then exit 0;fi
awk -f "$src/classes.awk" |
  awk 'length($1)<4 || /^(BBBB|NBBB|NBBK)$/ {for(i=1;i<=3;i++)print $1,i}' |
  xargs -P "${JOBS:-1}" -n2 bash -c '
    set -eu
    tag=$work/$1-$2
    off=$1
    if [[ $off == - ]];then off="";fi
    "$CARGO_TARGET_DIR/release/sheltered" build/cross-check "$off" "$2" >"$tag.csv" 2>"$tag.log"' _
# The complete two-to-four scans must have no full destination.
for f in "$work"/--*.csv "$work"/?-*.csv "$work"/??-*.csv;do test ! -s "$f";done
grep -h '^row ' "$work"/???-*.log |cut -c5- |sort >"$work/five.csv"
test "$(wc -l <"$work/five.csv")" -eq 1250
gzip -dc "$src/five.csv.gz" | cmp - "$work/five.csv"
awk -F, 'NR==FNR{found[$1=="NBRQK"?$2:$1]=1;next}
  $1==6&&!found[$4]++{print $4 ",NBRQK," $6 "," $7 "," $8}' "$work/five.csv" \
  "$work"/{BBBB,NBBB,NBBK}-*.csv |sort >"$work/add.csv"
"$CARGO_TARGET_DIR/release/prefix" "$d" <"$work/add.csv" >"$work/six.txt"
{ echo "mask_a,mask_b,left_wins,right_wins,fen"; grep , "$work/six.txt"; } | cmp - "$src/six.csv"
grep -v , "$work/six.txt" >"$work/six.uci"
gzip -dc "$src/six.uci.gz" | cmp - "$work/six.uci"
awk -F, -f "$src/substitute.awk" "$src/../ordered.csv" "$work/five.csv" "$src/six.csv" | cmp - "$src/ordered.csv"
awk -F, -f "$src/full.awk" "$work/five.csv" "$src/../ordered.csv" "$src/ordered.csv" |cmp - "$src/full.csv"

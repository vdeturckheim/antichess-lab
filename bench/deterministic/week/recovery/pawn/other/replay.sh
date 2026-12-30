#!/usr/bin/env bash
# Verify the batches on the two Black replies still in play after 7.Qxe8.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
q=$(realpath "$2")
dst=$(realpath -m "$3")
(cd "$q";sha256sum -c --quiet COMPLETE)
(cd "$p";sha256sum -c --quiet SHA256SUMS)
mkdir "$dst"
cd "$dst"
for n in alternates{,B,C};do
    gzip -dc "$p/$n.keys.gz" >keys
    "$w/check" --positions <keys >/dev/null
    gzip -dc "$p/$n.gz" |cut -f1 >seen
    awk 'FILENAME==ARGV[1]{s[$1];next}!($1 in s){exit 1}' keys seen
done
gzip -nc "$q/all" >win.gz
d=$p/../later
bash "$p/../merge.sh" "$w" report "$d"/{directA,e5,g5,whiteK.tsv,retry,moves,kd8front,deeperKd}.gz \
    win.gz "$p"/alternates{,B,C}.gz
cmp report/coverage "$p/coverage"
awk '{n+=$3}END{print NR,n;if(NR!=7830||n!=6647086)exit 1}' report/all.sign

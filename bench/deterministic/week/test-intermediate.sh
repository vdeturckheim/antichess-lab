#!/usr/bin/env bash
# CPU-only tests of optional cuts, missing cache entries and false claims.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
b=$(realpath "$1")
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cd "$tmp"
mkdir lane
gzip -dc "$p/gpu/secondary.parents.tsv.gz" |
    awk -F'\t' 'index($2,"{\"outcome\":\"loss\"")==1 && !seen++' >one
test "$(wc -l <one)" == 1
"$b/book" pool.db add <one
leaf=$(cut -f1 one)
target=$(sed -E 's/[a-h][1-8][a-h][1-8][nbrqk]?$//' <<<"$leaf")
run(){
    bash "$p/validate.sh" "$b" "$tmp" "$tmp/lane"
}
for d in good empty wrong-leaf wrong-parent mandatory;do
    mkdir "$d"
    touch "$d"/{boundary,claims,intermediate}.tsv
done
printf 'xc2c4\t1\txc2c4b7b5\t-1\n' >empty/intermediate.tsv
(cd empty;run;test ! -e VERIFIED;test -s replay/deferred.tsv)
printf '%s\t1\t%s\t1\n' "$target" "$leaf" >wrong-leaf/intermediate.tsv
printf '%s\t-1\t%s\t-1\n' "$target" "$leaf" >wrong-parent/intermediate.tsv
printf '%s\t-1\n' "$leaf" >mandatory/boundary.tsv
printf '%s\t-1\n' "$target" >mandatory/claims.tsv
for d in wrong-leaf wrong-parent mandatory;do
    (cd "$d";if run;then exit 1;fi;test ! -e VERIFIED)
done
cat empty/intermediate.tsv >good/intermediate.tsv
printf '%s\t1\t%s\t-1\n' "$target" "$leaf" >>good/intermediate.tsv
(cd good
 run
 test -f VERIFIED
 printf '%s\t1\n' "$target"|cmp - replay/confirmed.tsv
 test -s replay/deferred.tsv
 printf '%s\n' "$target" |"$b/book" "$tmp/pool.db" probe |"$b/bits" |
     awk '$2!=1{exit 1}END{if(NR!=1)exit 1}')
echo "PASS intermediate cuts"

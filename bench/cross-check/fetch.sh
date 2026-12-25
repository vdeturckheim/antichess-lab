#!/usr/bin/env bash
# Cache only public static files, with one request in flight at a time.
# Reruns reuse complete files. Keep the cache under ignored build/.
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p build/cross-check/tables
cd build/cross-check
url=https://tablebase.lichess.ovh/tables/antichess/2-3-4-5-pawnless
expected=0c930115ee328441c8aba9c273ad89bac9cbe67b07014a8a7982d284d9490758
if [[ ! -s manifest.md5 ]]; then
  curl -fsS --remove-on-error --max-time 60 \
    "$url/2-3-4-5-pawnless.stbw.md5" -o manifest.md5
fi
[[ "$(sha256sum manifest.md5 | cut -d' ' -f1)" == "$expected" ]]
export LC_ALL=C
cd tables
shopt -s nullglob
existing=(*.stbw)
: >../current.md5
if (( ${#existing[@]} )); then md5sum "${existing[@]}" >../current.md5; fi
awk 'FILENAME==ARGV[1] {have[$2]=$1;next}
     $2~/^[NBRQK]+v[NBRQK]+\.stbw$/ && have[$2]!=$1 {print length($2),$2}' \
    ../current.md5 ../manifest.md5 | sort -n -k1,1 -k2,2 |
  awk -v url="$url" '{print "url = \"" url "/" $2 "\"\noutput = \"" $2 "\""}' >../pending.cfg
if [[ -s ../pending.cfg ]]; then
  curl --fail-early --remove-on-error --max-time 45 --rate 2/s \
    --retry 2 --retry-delay 10 -fsS -K ../pending.cfg
fi
md5sum -c ../manifest.md5 >../validated.txt
test "$(wc -l <../validated.txt)" -eq 1260
echo 'Verified the 1,260 public outcome files'

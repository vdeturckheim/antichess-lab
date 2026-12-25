#!/usr/bin/env bash
# Cache only public static files, with one request in flight at a time.
# Reruns reuse complete files. Keep the cache under ignored build/.
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p build/cross-check
cd build/cross-check
export LC_ALL=C
base=https://tablebase.lichess.ovh/tables/antichess
case "${1:-}" in
  --promotions|--capture-pairs)
    part=6-pawnless
    expected=aa261200372843569fc0ac2fed23b785b5cc5ba5f4531cc6df90b8a8299d3328
    list=all6.md5
    tables=tables6
    validated=validated6.txt
    count=25
    if [[ $1 == --capture-pairs ]]; then
      tables=mixed
      validated=mixed.validated
      count=130
    fi
    ;;
  "")
    part=2-3-4-5-pawnless
    expected=0c930115ee328441c8aba9c273ad89bac9cbe67b07014a8a7982d284d9490758
    list=manifest.md5
    tables=tables
    validated=validated.txt
    count=1260
    ;;
  *) echo 'usage: bash bench/cross-check/fetch.sh [--promotions|--capture-pairs]' >&2; exit 1 ;;
esac
url="$base/$part"
if [[ ! -s "$list" ]]; then
  curl -fsS --remove-on-error --max-time 60 \
    "$url/$part.stbw.md5" -o "$list"
fi
[[ "$(sha256sum "$list" | cut -d' ' -f1)" == "$expected" ]]
mkdir -p "$tables"
if [[ "$tables" == tables6 ]]; then
  grep -E ' (NNNNN|BBBBB|RRRRR|QQQQQ|KKKKK)v[NBRQK]\.stbw$' "$list" >manifest6.md5
  test "$(wc -l <manifest6.md5)" -eq 25
  list=manifest6.md5
elif [[ "$tables" == mixed ]]; then
  grep -E ' (RBBBN|KRBBN|KBBBN|KBBNN|KBNNN|KKBBN|KKBNN|KKKBN|BBBNN|BBNNN|KKNNN|KKBBB|KKKNN|KKKBB|BBBBN|[KRQ]BBBB|[BKRQ]NNNN|KKKK[NBRQ])v[NBRQK]\.stbw$' "$list" >mixed.md5
  test "$(wc -l <mixed.md5)" -eq 130
  list=mixed.md5
fi
cd "$tables"
shopt -s nullglob
existing=(*.stbw)
: >"../$tables.current"
if (( ${#existing[@]} )); then md5sum "${existing[@]}" >"../$tables.current"; fi
awk 'FILENAME==ARGV[1] {have[$2]=$1;next}
     $2~/^[NBRQK]+v[NBRQK]+\.stbw$/ && have[$2]!=$1 {print length($2),$2}' \
    "../$tables.current" "../$list" | sort -n -k1,1 -k2,2 |
  awk -v url="$url" '{print "url = \"" url "/" $2 "\"\noutput = \"" $2 "\""}' >"../$tables.cfg"
if [[ -s "../$tables.cfg" ]]; then
  curl --fail-early --remove-on-error --max-time 45 --rate 2/s \
    --retry 2 --retry-delay 10 -fsS -K "../$tables.cfg"
fi
md5sum -c "../$list" >"../$validated"
test "$(wc -l <"../$validated")" -eq "$count"
echo "Verified $count public outcome files"

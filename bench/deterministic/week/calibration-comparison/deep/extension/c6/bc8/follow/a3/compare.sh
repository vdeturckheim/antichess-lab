#!/usr/bin/env bash
# Compare serial and concurrent completion/replay with the same seed.
set -euo pipefail
[[ $# == 4 ]] || { echo 'usage: compare.sh GUARD_BIN BULK_BIN CHECKERS NEW_DIR' >&2;exit 2; }
: "${WDL:?set WDL to table paths}"
here=$(cd "$(dirname "$0")"&&pwd)
guard=$(realpath "$1")
bulk=$(realpath "$2")
checks=$(realpath "$3")
mkdir "$4";cd "$4"
export LC_ALL=C WDL_PIECES=6 PILOT_PRUNE=6 PILOT_SIDE=white PILOT_SIGN=1 BULK_CAP=18900000 POLICY_STATES=21500000
unset BULK_PREFIX
k=$(bash "$here/keys.sh"|awk '$1=="ng5"{print $2}')
"$guard/guarded" "$k" 4 22700000 14 4 >seed 2>guard.log
/usr/bin/time -f '%e %M' -o generate.time "$bulk/propose" "$k" seed >serial 2>generate.log
zstd -dc "$here/ng5.zst"|cmp - serial
for t in bits mail;do
    /usr/bin/time -f '%e %M' -o "$t.time" "$checks/$t" "$k" <serial >"$t.stats"
    cmp "$t.stats" "$here/ng5.stats"
done
/usr/bin/time -f '%e %M' -o parallel.time bash "$here/pipeline.sh" "$bulk" "$checks" "$k" seed parallel >parallel.stats
cmp "$here/ng5.stats" parallel.stats
cmp serial parallel/verified.moves
awk '{t+=$1}END{print "serial_s",t}' generate.time bits.time mail.time
awk '{print "concurrent_s",$1}' parallel.time

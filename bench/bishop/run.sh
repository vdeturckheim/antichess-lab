#!/usr/bin/env bash
set -euo pipefail
source bench/bishop/common
"$s/build.sh"
for name in initial:{1,2} fork:{3,4} shared:{5,6} critical:{7,8} sac:{9,10} side sprint:12 rescue:{14,15} h8:{17,18} promotion:{19,20} rook:{21..23} attack:{24,25} double:{27..29} king:30 last:{32,33} decide:{36,37} knight:{38,39} quiet:{40,41} access:{42,43} c6:{44..46};do
  IFS=: read -r script num <<<"$name"
  "$s/$script.sh" "$num"
done
"$s/pack.sh"
"$s/joined.sh"
"$s/replay.sh"

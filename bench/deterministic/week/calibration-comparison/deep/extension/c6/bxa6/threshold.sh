#!/usr/bin/env bash
# Same limits per target, alternating order across the two targets.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: threshold.sh PILOT_BIN NEW_DIRECTORY' >&2;exit 2; }
export LC_ALL=C
here=$(cd "$(dirname "$0")"&&pwd)
week=${WEEK_DIR:-$(cd "$here/../../../../.."&&pwd)}
pilot=$week/recovery/strike/ten-g3/pilot
bin=$(realpath "$1")
mkdir "$2";cd "$2"
export PILOT_SIDE=white PILOT_SIGN=1 PILOT_MERGE=first PILOT_DEFER_MISSING=1
export WDL_PIECES=5 PILOT_PRUNE=5
p=$(cat "$here/anchor")a7a6b5a6a8a6f1a6
printf 'reply\tcut\texpanded\tused\tstates\tchoices\tlongest\tpilot_s\tfinish_s\tarray_s\tbits_s\twall_s\tRSS_KiB\n' >timing.tsv
for pair in d7e8.4 d7e8.3 d7d6.3 d7d6.4;do
    m=${pair%.*};cut=${pair#*.}
    bash "$pilot/run.sh" "$bin" "$p$m" "$pair" "$cut" 8900000 6500000 14 4 >"$pair.sign"
    printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\n" "$m" "$cut" \
      "$(head -1 "$pair/pilot.log"|cut -f3,4)" "$(cut -f4-6 "$pair.sign")" \
      "$(cut -f1 "$pair"/{pilot,finish,verify,verifybits}.time |paste -sd $'\t' -)" \
      "$(cat "$pair/seconds")" "$(awk '$2>m{m=$2}END{print m}' "$pair"/*.time)" >>timing.tsv
    (cd "$pair/verified" && sha256sum 1.dag) |awk -v k="$pair" '{print k "\t" $1}' >>digests
done
if [[ -e "$here/digests" ]];then cmp digests "$here/digests";fi
cat timing.tsv

#!/usr/bin/env bash
# Optional. The default replay uses only packaged graph streams.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: regenerate.sh PILOT_BIN NEW_DIRECTORY' >&2;exit 2; }
export LC_ALL=C
here=$(cd "$(dirname "$0")"&&pwd)
week=${WEEK_DIR:-$(cd "$here/../../../../.."&&pwd)}
pilot=$week/recovery/strike/ten-g3/pilot
bin=$(realpath "$1")
mkdir "$2";cd "$2"
export PILOT_SIDE=white PILOT_SIGN=1 PILOT_MERGE=first PILOT_DEFER_MISSING=1
export WDL_PIECES=5 PILOT_PRUNE=5
while read -r tag key cut slots steps remaining;do
    [[ $tag != file ]]||continue
    bash "$pilot/run.sh" "$bin" "$key" "$tag" "$cut" "$slots" "$steps" 14 4
    zstd -dc "$here/$tag.plan.zst"|cmp - "$tag/plan"
    zstd -dc "$here/$tag.zst"|cmp - "$tag/verified/1.dag"
done <"$here/pilots.tsv"

#!/usr/bin/env bash
# Initialize with prepare.sh. A STOP file pauses after the current attempt.
set -euo pipefail
p=$(cd "$(dirname "$0")" && pwd)
base=$(realpath "$3")
[[ -e $base/PREPARED && -s $base/tracks && -x $1/cut ]]
export RECOVER=1 SHARED_BOOK=1 TRACK_FILE=$base/tracks
exec bash "$p/../alternatives/supervise.sh" "$@"

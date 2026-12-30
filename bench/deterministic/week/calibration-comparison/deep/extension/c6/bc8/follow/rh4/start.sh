#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")"&&pwd)
k=$(bash "$here/../a3/start.sh")
[[ $k == *g3g2 ]]
echo "${k%g3g2}f8h6"

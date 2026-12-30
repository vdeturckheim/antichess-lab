#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")"&&pwd)
k=$(bash "$here/../rise/roots.sh" ne8|sed -n 8p)
echo "${k}f3f4e5f4g2g3f4g3h1h4g3g2"

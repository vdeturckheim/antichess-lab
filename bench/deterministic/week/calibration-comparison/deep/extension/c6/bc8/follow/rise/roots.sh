#!/usr/bin/env bash
# Deterministic root order for each joint safety stream.
set -euo pipefail
here=$(cd "$(dirname "$0")"&&pwd)
base=$(cat "$here/../../anchor")a6c8d7c8g1h3
case ${1:-} in
ne4)
    for m in c8d7 c8d8 c8b7 c8b8 c8c7 e7e6 f8h6;do
        echo "${base}f6e4f3e4e6e5h1h2$m"
    done ;;
ne8)
    for m in c8b8 c8d7 c8c7 c8b7 f8h6 f7f6 f7f5 e6e5;do
        echo "${base}f6e8h3g5e8f6g5h7f6h7h4h5$m"
    done ;;
*) exit 2 ;;
esac

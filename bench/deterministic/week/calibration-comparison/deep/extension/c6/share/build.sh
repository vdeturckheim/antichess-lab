#!/usr/bin/env bash
set -euo pipefail
[[ $# == 1 ]] || { echo 'usage: build.sh OUT_DIRECTORY' >&2;exit 2; }
here=$(cd "$(dirname "$0")"&&pwd)
week=${WEEK_DIR:-$(cd "$here/../../../../.."&&pwd)}
repo=$(cd "$week/../../.."&&pwd)
mkdir "$1"
for app in borrow meet;do
    "${CXX:-g++}" -std=c++23 -O3 -DNDEBUG -I"$repo" -I"$week/../combine" -I"$week/parallel" \
        "$here/$app.cpp" -o "$1/$app"
done

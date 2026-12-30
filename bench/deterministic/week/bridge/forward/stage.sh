#!/usr/bin/env bash
# Stage the new checker alongside existing week and pilot tools. Inputs
# remain untouched. The array checker is always the original executable.
set -euo pipefail
[[ $# == 4 ]] || { echo 'usage: stage.sh FORWARD_BIN WEEK_BIN PILOT_BIN NEW_DIRECTORY' >&2;exit 2; }
f=$(realpath "$1");w=$(realpath "$2");p=$(realpath "$3")
[[ -x $f/verify-dag-bits && -x $f/verifybits && -x $w/verify-dag && -x $p/white/verify && -x $p/black/verify ]]
mkdir "$4";cd "$4"
mkdir week pilot pilot/white pilot/black
for file in "$w"/*;do
    [[ ${file##*/} == verify-dag-bits ]] || ln -s "$file" week/
done
ln -s "$f/verify-dag-bits" week/
for file in "$p"/*;do
    case ${file##*/} in white|black) continue;;esac
    ln -s "$file" pilot/
done
for side in white black;do
    for file in "$p/$side"/*;do
        [[ ${file##*/} == verifybits ]] || ln -s "$file" "pilot/$side/"
    done
done
ln -s "$f/verifybits" pilot/white/verifybits
ln -s "$f/verify-dag-bits" pilot/black/verifybits
ln -s pilot/white white

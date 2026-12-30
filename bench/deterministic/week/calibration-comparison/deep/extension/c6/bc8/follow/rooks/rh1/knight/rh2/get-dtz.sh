#!/usr/bin/env bash
# Optional, ~70 MiB. Proof replay needs none of these search inputs.
set -euo pipefail
[[ $# == 1 ]] || { echo 'usage: get-dtz.sh NEW_DIR' >&2;exit 2; }
here=$(cd "$(dirname "$0")" && pwd)
mkdir "$1"; cd "$1"
for group in dtz extra queen;do
mkdir "$group";cd "$group"
while read -r sha file;do
    [[ $file =~ ^[KQRBNP]+v[KQRBNP]+\.[sg]tb[wz]$ ]]
    folder=2-3-4-5-giveaway
    if [[ $file == *.stb? ]];then folder=2-3-4-5-pawnless;fi
    curl -fsSL --max-time 90 --retry 1 --proto '=https' --max-filesize 67108864 \
        "https://tablebase.lichess.ovh/tables/antichess/$folder/$file" -o "$file.part"
    printf '%s  %s\n' "$sha" "$file.part" |sha256sum -c -
    mv "$file.part" "$file"
done <"$here/$group.sha256"
cd ..
done

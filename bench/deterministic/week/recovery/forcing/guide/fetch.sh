#!/usr/bin/env bash
# Optional local guidance only. Do not commit the third-party tables.
set -euo pipefail
umask 077
p=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$1"
cd "$1"
while read -r digest file;do
    [[ $file =~ ^[KQRBNP]+v[KQRBNP]+\.[gs]tb[wz]$ ]]
    if [[ ! -f $file ]];then
        folder=2-3-4-5-giveaway
        if [[ $file == *.stb? ]];then folder=2-3-4-5-pawnless;fi
        curl -fLsS --retry 2 --max-time 90 --max-filesize 67108864 \
            "https://tablebase.lichess.ovh/tables/antichess/$folder/$file" -o "$file.part"
        echo "$digest  $file.part" |sha256sum --quiet -c -
        mv "$file.part" "$file"
    fi
done <"$p/tables.sha256"
sha256sum --quiet -c "$p/tables.sha256"

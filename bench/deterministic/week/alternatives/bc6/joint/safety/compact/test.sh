#!/usr/bin/env bash
# Fresh build and two-way cross-check against the original replayers.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: test.sh ORIGINAL_BIN NEW_DIR' >&2;exit 2; }
base=$(realpath "$1")
d=$(cd "$(dirname "$0")" && pwd)
week=${WEEK_DIR:-$(realpath "$d/../../../../..")}
nx=${KD8_DIR:-$week/recovery/strike/nxh3/kd8}
mkdir "$2";cd "$2"
bash "$d/build.sh" compact
packed=$PWD/compact
for bin in "$base" "$packed";do
    POLICY_STATES=1000 bash "$nx/test-endpoint.sh" "$bin"
done

# A budget is a hard limit, and a full table cannot count as success.
k=$(cat "$nx/bishop.key")
head -c 41 /dev/zero >cycle
for tool in "$packed/mail" "$packed/bits";do
    POLICY_STATES=74 "$tool" "$k" black <cycle >small
    grep -Fxq 'states 74 choices 41 white_moves 289 terminals 0' small
    for cap in 73 0 74x 300000001;do
        if POLICY_STATES=$cap "$tool" "$k" black <cycle >bad 2>error;then
            echo "unexpected acceptance with cap $cap" >&2
            exit 1
        else
            [[ $? == 1 && ! -s bad && -s error ]]
        fi
    done
done

# The seeded pilot regression from test-policy.sh has more than eight men.
# A valid larger strategy must pass the originals and fail both small engines.
larger=xc2c4b8c6g2g4b7b5c4b5g8f6b5c6f6g4c6d7g4h2h1h2e8d7h2h7h8h7d1a4d7e6a4a7a8a7a2a3a7a3b1a3d8d2c1d2h7h3f1h3
printf '\005\014\015\015\002\002\001' >wide
for v in mail bits;do
    "$base/$v" "$larger" black <wide >positive
    grep -Fxq 'states 15 choices 7 white_moves 7 terminals 1' positive
    if POLICY_STATES=1000 "$packed/$v" "$larger" black <wide >bad 2>error;then
        echo "unexpected acceptance above eight men" >&2
        exit 1
    else
        [[ $? == 1 && ! -s bad && -s error ]]
    fi
done
# Measure replay only. Compare each record directly with the frozen stats.
zstd -qdc "$d/../black.zst" >black
root=$(cat "$d/../key")
printf 'round\tengine\tmethod\tseconds\tpeak_KiB\n' >times.tsv
for round in 1 2;do
    methods=(base packed)
    if [[ $round == 2 ]];then methods=(packed base);fi
    for tool in mail bits;do
        for method in "${methods[@]}";do
            stem=$round.$tool.$method
            POLICY_STATES=10000000 /usr/bin/time -f "$round\t$tool\t$method\t%e\t%M" -o "$stem.time" \
                "${!method}/$tool" "$root" black <black >"$stem.stats"
            cmp "$stem.stats" "$d/../black.stats"
            cat "$stem.time" >>times.tsv
        done
    done
done
cat times.tsv

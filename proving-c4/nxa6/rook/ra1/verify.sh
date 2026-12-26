#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
./replay.sh

# Isolate these two files from any other local tablebase versions.
mkdir "$tmp/tables"
for file in RNPPvK.gtbw RNPPvKP.gtbw; do
    if [[ -n ${ANTICHESS_TABLES:-} ]]; then
        ln -s "$(cd "$ANTICHESS_TABLES" && pwd)/$file" "$tmp/tables/$file"
    else
        group=2-3-4-5-giveaway
        if [[ $file == RNPPvKP.gtbw ]]; then group=6-giveaway; fi
        curl --fail --silent --show-error --location --retry 2 \
            "https://tablebase.lichess.ovh/tables/antichess/$group/$file" \
            -o "$tmp/tables/$file"
    fi
done
if command -v sha256sum >/dev/null; then
    (cd "$tmp/tables" && sha256sum -c -) < SHA256SUMS
else
    (cd "$tmp/tables" && shasum -a 256 -c -) < SHA256SUMS
fi
CARGO_TARGET_DIR="$tmp/target" cargo run --release --locked --quiet -- "$tmp/tables"

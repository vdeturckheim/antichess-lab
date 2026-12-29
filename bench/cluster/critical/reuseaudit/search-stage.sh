#!/usr/bin/env bash
# Optional d6-only foreground wrapper. Install by atomic rename over the search symlink.
set -euo pipefail
if [[ -x ./stage-incoming && -d incoming && ${PROOFS:-} == "$PWD/trees" ]]; then
    ./stage-incoming "$PROOFS" --stage-only </dev/null ||
        echo "Incoming proof staging deferred" >&2
fi
exec ../lane/search "$@"

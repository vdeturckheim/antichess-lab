#!/usr/bin/env bash
# Add only the new endpoints. Each registered strategy needs every
# opponent sibling between its own ancestor and its designated endpoint.
set -euo pipefail
week=$(cd "$(dirname "$0")/../.." && pwd)
k=$(cat "$week/armsprint/nh6/key")
k5=${k}g7g5
b=$(cat "$week/b6/open.txt")
before=${b:0:89}g1f3g7g5f3g5h7h6g5f7e8f7
for pair in c1:0 d1:1 e1:3;do
    king=${pair%:*}
    echo "reorder-$king white ${b:0:25} ${pair#*:} ${before}d2${king}a5a4b2b3a4b3"
done
echo "nh6-bh3 black ${k:0:21} 2 ${k}c8h3h2h3"
echo "g5-bh3 black ${k5}f1h3 3 ${k5}f1h3c8h3h2h3"
echo "g5-rh4 black ${k5}h2h4g5h4f1h3 0 ${k5}h2h4g5h4f1h3c8h3g1h3"

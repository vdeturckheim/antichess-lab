#!/usr/bin/env bash
# Inject an interrupted reply on the client side, then use a real GPU worker.
set -euo pipefail
export LC_ALL=C
w=$(realpath "$1")
owner=$(realpath "$2")
mkdir "$3"
cd "$3"
ln -s "$owner" actual
cat >request <<'EOF'
#!/usr/bin/env bash
set -eu
if [[ ! -e tried ]];then
    touch tried
    echo stale >"$SCORES"
    exit 5
fi
cd actual
exec ./request "$@"
EOF
chmod 700 request
echo "xc2c4b8c6d1c2f7f5c2f5b7b5f5b5c6b4b5d7e8d7b1a3b4a2a1a2e7e6a2a1f8a3b2a3d8g5g2g3g5d2e1d2d7c6a1a2c6b6f1h3e6e5h3c8a8c8e2e3b6a5d2d3" |"$w/check" --positions >one
SCOUT_PARENTS=0 SCOUT_POLICY=counter128 SCOUT_RETRIES=1 \
    "$w/scout" "$PWD" "$w/check" "$w/bits" result 2400000 <one
test -s result/COMPLETE
"$w/check" <result/proofs.tsv >sign
"$w/bits" <result/proofs.tsv |cmp - sign
awk -v key="$(cut -f1 one)" 'NR!=1||$1!=key||$2!=1{exit 1} END{if(NR!=1)exit 1}' sign
awk 'NR==2 && ($6!=1 || $9!=2){exit 1} END{if(NR!=2)exit 1}' result/rounds.tsv
cat result/rounds.tsv sign

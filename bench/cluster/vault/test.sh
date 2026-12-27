#!/usr/bin/env bash
# Adversarial fixtures live only in disposable directories.
set -euo pipefail
p=$(cd "$(dirname "$0")" && pwd)
root=$(mktemp -d)
trap 'chmod -R u+w "$root";rm -rf -- "$root"' EXIT
mkdir -p "$root"/{trees,cache/vault}
cd "$root/cache/vault"
echo seed >../../seed
echo one >../../all.tsv
echo first >../../trees/certificates.tsv
bash "$p/capture.sh" 0
bash "$p/capture.sh" 0 |grep -x unchanged
echo two >>../../all.tsv
printf partial >>../../trees/certificates.tsv
if bash "$p/capture.sh" 0;then exit 1;fi
echo more >>../../trees/certificates.tsv
bash "$p/capture.sh" 0
export EXPECTED=$(sha256sum shard-0/g00000001/SHA256SUMS |cut -d' ' -f1)
bash "$p/restore.sh" 0 good
cmp good/trees/certificates.tsv ../../trees/certificates.tsv
cmp good/all.tsv ../../all.tsv
if bash "$p/restore.sh" 0 good 2>/dev/null;then exit 1;fi
mv shard-0/g00000001 shard-0/hidden
if bash "$p/restore.sh" 0 rollback;then exit 1;fi
mv shard-0/hidden shard-0/g00000001
echo replacement >../../trees/certificates.tsv
if bash "$p/capture.sh" 0;then exit 1;fi
chmod u+w shard-0/g00000000/proofs.zst
echo garbage >>shard-0/g00000000/proofs.zst
if bash "$p/restore.sh" 0 corrupt 2>/dev/null;then exit 1;fi
[[ ! -e corrupt/READY && ! -e rollback/READY ]]
echo 'recovery fixtures passed'

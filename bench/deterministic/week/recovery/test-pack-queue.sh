#!/usr/bin/env bash
set -euo pipefail
tool=$(realpath "$(dirname "$0")/pack-queue.sh")
d=$(mktemp -d)
trap 'rm -rf -- "$d"' EXIT
cd "$d"
mkdir batch.1
(
    cd batch.1
    for f in result targets timing new.sign closed.sign;do echo "$f" >"$f";done
    zstd -qc targets >proofs.zst
    sha256sum result targets timing proofs.zst new.sign closed.sign >COMPLETE
    echo '1 xc2c4' >candidates
)
cp -R batch.1 trial.1
cp -R batch.1 batch.2
rm batch.2/COMPLETE
bash "$tool" . >first
[[ $(wc -l <first) == 1 && ! -e batch.1/candidates && -s batch.2/candidates ]]
zstd -qdc batch.1/candidates.zst |cmp - trial.1/candidates
(cd batch.1 && sha256sum --quiet -c COMPLETE)
cp trial.1/candidates batch.1
bash "$tool" . >again
cmp first again
bash "$tool" . >empty
[[ ! -s empty ]]
echo different >batch.1/candidates
if bash "$tool" . >/dev/null 2>&1;then exit 1;fi
grep -qx different batch.1/candidates
cp trial.1/candidates batch.1
echo corruption >>batch.1/targets
if bash "$tool" . >/dev/null 2>&1;then exit 1;fi
cmp trial.1/candidates batch.1/candidates
echo PASS

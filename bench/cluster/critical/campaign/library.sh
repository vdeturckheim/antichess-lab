#!/usr/bin/env bash
# Maintain a disposable, incremental subtree index over an append-only journal.
# The only writer is the builder. The immutable journal prefix stays in place.
set -euo pipefail
umask 077
until_epoch=$1
mkdir -p book
cd book
exec 5>maintain.lock
flock -n 5
[[ -L certificates.tsv ]] || ln -s ../trees/certificates.tsv certificates.tsv
while (( $(date +%s)<until_epoch ));do
  [[ ! -e ../STOP48 ]] || exit 0
  if [[ -s certificates.tsv ]] &&
      (( $(df -Pk . | awk 'END{print $4}')>95000000 ));then
    # Lock readers out while updating. A failed build leaves this cache disabled.
    (
      flock -x 4
      rm -f ready
      nice -n 12 ../../lane/share2/build ../all.tsv certificates.tsv
      touch ready
    ) 4>read.lock
  fi
  sleep 600
done

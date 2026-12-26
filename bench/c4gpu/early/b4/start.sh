#!/usr/bin/env bash
# Run inside a fresh build directory with compiled tools and one seed.
set -euo pipefail
export OMP_NUM_THREADS=1 TMPDIR=/dev/shm
ulimit -c 0
: "${UNTIL:?absolute deadline, Unix seconds}"
: "${WORK:?private tmpfs directory}"
[[ ! -e all.tsv ]] || { echo "use adaptive.sh for a resumed run" >&2;exit 1; }
mkdir -p "$WORK" jobs
export PROOFS="$WORK"
touch "$WORK/certificates.tsv"
case ${1:-b4} in
 b4) depth=5; budgets=(600000 2400000 6200000);cap=330000000;chunk=300 ;;
 h3) depth=3; budgets=(300000 1000000);cap=180000000;chunk=220
     export WIDTH=29 SCOUT=1600 CAP=180000000 CHUNK=190 MAX_KB=1600000 ;;
 *) exit 2 ;;
esac
cp seed f0
cp seed all.tsv
for ((i=1;i<=depth;i++));do
  ./expand <"f$((i-1))" >"f$i"
  cat "f$i" >>all.tsv
done
touch estimates
for budget in "${budgets[@]}";do
  for mode in material128 negamax128;do
    base=jobs/$budget-$mode
    awk -F'\t' 'FILENAME==ARGV[1]{done[$1]=1;next}!($1 in done)&&!seen[$2]++' \
        "$WORK/certificates.tsv" all.tsv | split -d -a3 -l "$((cap/budget>chunk?chunk:cap/budget))" - "$base."
    for job in "$base".???;do
      [[ -s $job ]] || continue
      (( $(date +%s)<UNTIL )) || exit 0
      export SCORES=$job.part
      ./search "$budget" 0 "$mode" <"$job" >"$job.csv"
      mv "$job.part" "$job.score"
      cat "$job.score" >>estimates
    done
    ./lift "$WORK" "$WORK-joined" seed <all.tsv
    cp "$WORK-joined/status.tsv" latest.tsv
  done
done
exec bash adaptive.sh

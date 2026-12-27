#!/usr/bin/env bash
# Start in a private build directory after compiling the GPU and lift tools.
set -euo pipefail
ulimit -c 0
export TMPDIR=/dev/shm LC_ALL=C OMP_NUM_THREADS=2
CAP=${CAP:-320000000}
CHUNK=${CHUNK:-280}
exec 9>adaptive.lock
flock -n 9
: "${UNTIL:?absolute stop time in Unix seconds}"
: "${WORK:?private work directory on tmpfs}"
mkdir -p "$WORK" "$WORK-joined" waves
if [[ -s snapshot.tar.zst && ! -s "$WORK/certificates.tsv" && -z $(find "$WORK" -name '*.json' -print -quit) ]]; then
  tar --zstd -xf snapshot.tar.zst -C "$WORK"
fi
touch estimates
refresh(){
  ./lift "$WORK" "$WORK-joined" seed <all.tsv
  cp "$WORK-joined/status.tsv" latest.tsv
  awk -F'\t' 'FNR==NR{a[$1]=1;next} $1 in a{print $1,$2,$3,$4,$5}' seed latest.tsv
}
safe(){
  (( $(date +%s) < UNTIL )) || exit 0
  (( $(df -Pk .|awk 'END{print $4}') > ${FREE_KB:-3900000} )) || exit 0
  (( $(du -sk "$WORK"|cut -f1) < ${MAX_KB:-2500000} )) || exit 0
  while (( $(awk '/MemAvailable/{print $2}' /proc/meminfo) < 21000000 ));do
    sleep 10
    (( $(date +%s) < UNTIL )) || exit 0
  done
}
snapshot(){
  safe
  tar -cf - -C "$WORK" . | zstd -q -1 -T1 > snapshot.tmp
  mv snapshot.tmp snapshot.tar.zst
}
rank(){
  local source=$1 limit=$2
  if [[ -x ./rank.native && -s rank.jitter && ! -f rank.stop ]]; then
    if ./rank.native "${WIDTH:-5}" "$wave" "$limit" estimates "$source" rank.jitter >rank.pending; then
      cat rank.pending
      rm rank.pending
      return
    fi
    rm -f rank.pending
    echo "native ranking unavailable, using schedule.awk" >&2
  fi
  awk -v width="${WIDTH:-5}" -v turn="$wave" -f schedule.awk estimates "$source" | sort -nk1,1 |
    awk -F'\t' '{print ++n[$2]"\t"$0}' | sort -k1,1n -k2,2n |
    awk -F'\t' -v lim="$limit" 'NR<=lim{print $4"\t"$5}'
}
batch(){
  local budget=$1 mode=$2 list=$3 jobs=$4
  mkdir -p "$jobs"
  if [[ ! -f $jobs/ready ]];then
    local rows=$((CAP/budget > CHUNK ? CHUNK : CAP/budget))
    # Wider scout batches amortize CUDA startup. Keep existing splits on resume.
    if [[ $jobs == */scout && $budget == 1000000 && -n ${SCOUT_CHUNK:-} ]] &&
       (( $(awk '/MemAvailable/{print $2}' /proc/meminfo) >= 60000000 )); then
      [[ $SCOUT_CHUNK =~ ^[1-9][0-9]{0,2}$ ]] && (( SCOUT_CHUNK <= 570 )) || return 2
      rows=$SCOUT_CHUNK
    fi
    # Scale only new deep splits. Preserve the per-position search budget.
    if [[ $jobs == */focus && ${FOCUS_SCALE:-1} == 4 ]] &&
       (( $(awk '/MemAvailable/{print $2}' /proc/meminfo) >= 65000000 )); then
      local maxrows=$((820000000/budget))
      rows=$((4*rows < maxrows ? 4*rows : maxrows))
      (( rows > 0 )) || return 2
    fi
    # With a dedicated resident server the arena has already been reserved.
    # Keep safe() headroom checks before each launch and resume old splits.
    if [[ $jobs == */focus && -n ${RESIDENT_SLOTS:-} ]];then
      case $RESIDENT_SLOTS in 480000000|960000000|1800000000) ;; *) return 2;; esac
      rows=$((RESIDENT_SLOTS/budget))
      (( rows > 0 )) || return 2
      if (( rows > 480 ));then rows=480;fi
    fi
    split -l "$rows" -d -a4 "$list" "$jobs/job"
    touch "$jobs/ready"
  fi
  local job
  for job in "$jobs"/job????; do
    [[ -e $job && ! -e $job.score ]] || continue
    safe
    export PROOFS=$WORK SCORES=$job.part
    echo "$(date +%s) $job $mode $budget"
    if ./search "$budget" 0 "$mode" <"$job" >"$job.csv";then
      tail -1 "$job.csv" |cut -d, -f1-8
      mv "$job.part" "$job.score"
    else
      echo "$job" >>failed
      if (( $(wc -l <failed) > 10 ));then exit 2;fi
      touch "$job.score"
    fi
  done
}
refresh
snapshot
for wave in $(seq 1 256);do
  d=waves/$wave
  [[ ! -f "$d/complete" ]] || continue
  mkdir -p "$d"
  safe
  if [[ ! -f $d/tasks ]];then
    rank "$WORK-joined/children.tsv" "${SCOUT:-1750}" > "$d/next"
    mv "$d/next" "$d/tasks"
    cat "$d/tasks" >>all.tsv
  fi
  mode=(material128 negamax128 bands128 counter128)
  batch 1000000 "${mode[wave%4]}" "$d/tasks" "$d/scout"
  refresh
  [[ -s "$WORK-joined/todo.tsv" ]] || break
  if [[ ! -f $d/deep ]];then
    rank "$WORK-joined/todo.tsv" 330 > "$d/deep"
  fi
  budget=(10000000 4000000 7000000 15000000)
  if [[ ${WIDTH:-5} == 29 ]]; then budget=(3200000 2600000 6500000 8000000); fi
  batch "${budget[wave%4]}" "${mode[(wave+1)%4]}" "$d/deep" "$d/focus"
  cat "$d"/{scout,focus}/job*.score >>estimates 2>/dev/null || :
  refresh
  awk -F'\t' 'length($1)<35{print}' latest.tsv | gzip -1 >"$d/out.tsv.gz"
  touch "$d/complete"
  if (( wave%3==1 ));then snapshot;fi
done
snapshot

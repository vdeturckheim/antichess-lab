#!/usr/bin/env bash
# All four trials start a new process. Keep both archives, manifests, and
# table paths fixed. The donor stream is supplied in plain UCI format.
set -euo pipefail
export LC_ALL=C
[[ $# == 7 ]] || { echo 'usage: measure.sh FINISH WHITE_BIN TARGET PLAN DONOR_KEY DONOR_STREAM NEW_DIR' >&2;exit 2; }
: "${WDL:?set WDL to colon-separated absolute table directories}"
finish=$(realpath "$1")
white=$(realpath "$2")
key=$3
plan=$(realpath "$4")
donor=$5
stream=$(realpath "$6")
mkdir "$7"
cd "$7"
export PILOT_SIDE=white PILOT_SIGN=-1 PILOT_PRUNE=6 PILOT_DEFER_MISSING=1
export PILOT_RESET_DEPTH=14 PILOT_PATH_LIMIT=511 WDL_PIECES=6 PILOT_MERGE=first
unset PILOT_GRAFT PILOT_REPLAN PILOT_REPLAN_QUIET PILOT_RESUME_MOVES PILOT_RESUME_PREFIX
test "$(wc -l <"$plan")" == 896
awk -v k="$key" 'index($1,k)!=1{exit 1}' "$plan"
printf '%s\t1\n' "$key" >manifest
sha256sum <"$plan" >plan.sha
sha256sum <"$stream" >donor.sha
trial(){
 local id=$1 mode=$2
 unset PILOT_DONOR_KEY PILOT_DONOR_MOVES
 if [[ $mode == warm ]]; then
   export PILOT_DONOR_KEY="$donor" PILOT_DONOR_MOVES="$stream"
 fi
 echo "$id $mode"
 /usr/bin/time -f '%e %U %M %x' -o "$id.finish" "$finish" "$key" "$plan" 45000000 "$id" >"$id.raw" 2>"$id.log"
 /usr/bin/time -f '%e %U %M %x' -o "$id.array" "$white/verify" "$id" <manifest >"$id.sign"
 /usr/bin/time -f '%e %U %M %x' -o "$id.bits" "$white/verifybits" "$id" <manifest >"$id.checked"
 cmp "$id.sign" "$id.checked"
 awk -v k="$key" 'NF!=6 || $1!=k || $2!=-1 {exit 1}END{if(NR!=1)exit 1}' "$id.sign"
 sha256sum <"$id/1.dag" >"$id.sha"
 paste <(echo "$id $mode") "$id.finish" "$id.array" "$id.bits" "$id.raw" "$id.sha" |awk '{$1=$1;print}' >>results
}
trial 1 cold
trial 2 warm
trial 3 warm
trial 4 cold

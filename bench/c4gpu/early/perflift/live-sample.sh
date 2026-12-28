#!/usr/bin/env bash
# Run in d6-48 after a complete budget cycle. Worker label is public.
set -euo pipefail
[[ $1 =~ ^[ABCD]$ ]]
read -r boundary _ <inc.before
# Drop the interrupted transition wave. Compare identical budget classes.
awk -v label="$1" -v b="$boundary" '
  ($1>=b-4&&$1<b)||($1>b&&$1<=b+4){
    if(seen[$1]++)exit 2
    print label","($1<b?"before":"after")","$1","$2","$3","$4","$5","$6","$7
  }
  END{if(length(seen)!=8)exit 1}' methods/rewards

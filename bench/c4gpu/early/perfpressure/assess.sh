#!/usr/bin/env bash
# Internal checker for closure.sh in its private working directory.
set -euo pipefail
out=${1:?output directory}
# Sorting by path is deterministic. Every new status must refer to the same
# FEN as before. A change of sign for an already solved path is fatal.
paste previous/status.tsv current-status | awk -F'\t' '
  NF!=14 || $1!=$8 || $7!=$14 || ($2!=0 && $2!=$9){exit 1}
  $2==0 && $9!=0{
      type=($13 ~ /^joined\//?"join":"direct")
      print $1"\t"$9"\t"$7"\t"type"\t"$3"\t"$4"\t"$12"\t"$13
  }' >delta
# Store candidate proofs outside the repository. Replay every emitted direct
# strategy with the exact target FEN and check the sign from graph rebuilding.
awk -F'\t' 'FILENAME==ARGV[1]{if($1 in proof)exit 2;proof[$1]=$2;next}
  $1 in proof{print $1"\t"$2"\t"$7"\t"proof[$1]}' hits joined/status.tsv >direct
: >checked
while IFS=$'\t' read -r key sign fen json;do
    printf '%s\n' "$json" >proof
    result=$(./replay "$fen" proof)
    case "$sign,${result%%,*}" in 1,win|-1,loss) ;; *) exit 1;; esac
    echo "$key" >>checked
done <direct
cmp <(cut -f1 hits|sort) <(sort checked)
: >joins
while IFS=$'\t' read -r key sign fen type open degree cost file;do
    [[ $type == join ]] || continue
    result=$(./replay "$fen" "$file")
    case "$sign,$result" in "1,win,$cost"|"-1,loss,$cost") ;; *) exit 1;; esac
    printf '%s\t%s\t%s\t' "$key" "$sign" "$fen" >>joins
    cat "$file" >>joins
done <delta
echo 'stage,paths,active,targets,direct_outputs,direct_changes,joined_changes,unique_joins,seed_changes' >"$out/summary.csv"
paths=$(wc -l <joined/status.tsv)
prior_paths=$(wc -l <previous/status.tsv)
before=$(wc -l <previous/todo.tsv)
after=$(wc -l <joined/todo.tsv)
targets=$(wc -l <targets)
checked=$(wc -l <checked)
echo "before,$prior_paths,$before,$targets,0,0,0,0,0" >>"$out/summary.csv"
awk -F'\t' -v rows="$paths" -v active="$after" -v targets="$targets" -v checked="$checked" '
  FILENAME==ARGV[1]{roots[$1];next}
  $4=="join"{joins++;distinct[$3]}
  $4=="direct"{direct++}
  $1 in roots{closed++}
  END{print "after,"rows","active","targets","checked","direct+0","joins+0","length(distinct)","closed+0}
' seed delta >>"$out/summary.csv"
awk -F'\t' '$4=="join"{print $2","$5","$6","$7","length($1)}' delta >"$out/join-stats.csv"
{ echo 'sign,previous_open,degree,nodes,key_length'; cat "$out/join-stats.csv"; } >header
mv header "$out/join-stats.csv"
gzip -1c hits >"$out/hits.tsv.gz"
gzip -1c joins >"$out/joins.tsv.gz"
gzip -1c delta >"$out/delta.tsv.gz"
cat "$out/summary.csv"
touch "$out/complete"

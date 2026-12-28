  # Scout and deep picks use the same verified snapshot. Only the single
  # foreground writer submits GPU jobs. Publish rankings by atomic rename.
  [[ -s "$WORK-joined/todo.tsv" ]] || break
  if [[ ! -f $d/deep ]];then
    (rank "$WORK-joined/todo.tsv" 120 > "$d/deep.pending" &&
      mv "$d/deep.pending" "$d/deep") &
    rank_pid=$!
  fi
  batch 1000000 "${mode[wave%4]}" "$d/tasks" "$d/scout"
  if [[ -n $rank_pid ]];then wait "$rank_pid";rank_pid=;fi

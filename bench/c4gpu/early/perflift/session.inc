# This worker is the only journal writer. A failed session must end before
# a fresh one-shot process can open the same journal.
session_pid=
rank_pid=
finish_session(){
  if [[ -n $rank_pid ]];then wait "$rank_pid" || :;rank_pid=;fi
  if [[ -n $session_pid ]];then
    exec {session_in}>&-
    wait "$session_pid" || :
    session_pid=
  fi
}
trap finish_session EXIT
refresh(){
  if [[ ! -e incremental.stop && -x inc1 && ( ! -d incoming || -x ./stage-incoming ) ]];then
    # The Kd8 lane imports candidates from peers before each refresh.
    if [[ -x ./stage-incoming ]];then ./stage-incoming "$WORK" --stage-only;fi
    if [[ -z $session_pid ]];then
      coproc GRAPH { exec ./inc1 "$WORK-joined" seed all.tsv; }
      session_pid=$GRAPH_PID
      exec {session_in}>&"${GRAPH[1]}"
      exec {session_out}<&"${GRAPH[0]}"
      # Close the original pipe ends so exit can send EOF to the child.
      local old_in=${GRAPH[1]} old_out=${GRAPH[0]}
      exec {old_in}>&- {old_out}<&-
    fi
    if printf '%s\n' "$WORK" >&"$session_in" && read -r result <&"$session_out";then
      echo "$(date +%s),$result" >>incremental.csv
    else
      touch incremental.stop
      finish_session
      ./lift "$WORK" "$WORK-joined" seed <all.tsv
    fi
  else
    finish_session
    ./lift "$WORK" "$WORK-joined" seed <all.tsv
  fi

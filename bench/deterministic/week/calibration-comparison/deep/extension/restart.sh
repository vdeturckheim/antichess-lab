#!/usr/bin/env bash
# Extract the modal ten half-moves. Continue forced exchanges on the c6 line.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
run=$(realpath "$2")
r=$3
[[ $r =~ ^[0-3]$ ]]
mkdir "$4";cd "$4"
root=$(sed -n "$((r+1))p" <<< $'xc2c4b8c6\nxc2c4c7c5\nxc2c4c7c6\nxc2c4g7g6')
awk -v k="$root" '$1==k{x=k;for(i=5;i<=NF;i++){split($i,a,"/");x=x a[1]}print x}' "$d/paths.tsv"|sort|uniq -c|sort -nr >policies
read -r count k <policies
[[ $count == 4 || ( $count == 2 && $r == 3 ) ]]
if ((r==2));then
    for move in b5a6 b8a6;do
        echo "$k" |"$w/check" --positions|"$w/expand"|cut -f1|cmp - <(echo "$k$move")
        k=$k$move
    done
fi
echo "$k" >root
ln -s "$run/trace" trace
ulimit -v 5000000;ulimit -c 0
bash "$d/../batch.sh" run root 96000000
touch DONE

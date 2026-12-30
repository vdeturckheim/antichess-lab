#!/usr/bin/env bash
# Classify 42 White replies to the same pawn advance in four histories.
# Evidence here checks the move-order argument. Only the root replays decide wins.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: map.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
export LC_ALL=C
here=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$1")
mkdir "$2";cd "$2"
base=$(sed -n '2p' "$here/../../../../../rh4/rooks")h8g8h4h2g3h2
g=c1g1h2g1b
kc=c3c2f7f5c1g1h2g1b
ra=c1a1f7f5a1g1h2g1b
kids(){
    echo "$1"|"$week/check" --positions|"$week/expand"|cut -f1|cut -c"$((${#1}+1))-"|sort
}
printf 'white_30\twhite_31\tsource\tcounterpart_after_gxh2\n' >routes.tsv
for origin in b2 b3 b4 d2;do
    first=c3${origin}
    start=${base}${g}${first}f7f5
    kids "$start" >replies
    while read -r move;do
        kind=tree
        other=-
        case "$move" in
            a2a3|a2a4)
                if [[ $origin != d2 ]];then
                    kind=pawn
                    other=${move}f7f5c1g1h2g1b${first}
                fi;;
            b2a1|b2a3|b3a3|b3a4|b4a3|b4a4|b4a5|b4b5|d2e1)
                kind=knight
                motif=${move:2}
                case "$motif" in
                    a1|a3) donor=b2;;
                    a4) donor=b3;;
                    a5|b5) donor=b4;;
                    e1) donor=d2;;
                esac
                other=${g}c3${donor}f7f5${donor}${motif};;
            b4c5) kind=mixed;;
            h5h6|b2c3|b3c3|b3c4|b4c3|b4c4|d2c3|d2d3|d2e2|d2e3) ;;
            *)
                kind=king
                case "${move:2}" in
                    b1|b2|b3|c1|d1) other=${kc}c2${move:2};;
                    c2|b4) other=${ra}c3${move:2};;
                    *) echo "Unclassified move $move" >&2;exit 1;;
                esac;;
        esac
        if [[ $other != - && $start$move != $base$other ]];then
            a=$start$move
            b=$base$other
            printf '%s\n' "$a" "$b"|"$week/check" --positions >positions
            awk 'NR==1{p=$2 FS $3 FS $4}
                 NR==2{if(p!=$2 FS $3 FS $4)exit 1}END{if(NR!=2)exit 1}' positions
            kids "$a" >moves
            kids "$b"|cmp - moves
        fi
        printf '%s\t%s\t%s\t%s\n' "$first" "$move" "$kind" "$other" >>routes.tsv
    done <replies
done
awk 'NR>1{n[$3]++;if($3=="knight")u[$4]++}
 END{if(NR!=43||n["king"]!=11||n["pawn"]!=6||n["knight"]!=9||length(u)!=6||n["tree"]!=15||n["mixed"]!=1)exit 1}' routes.tsv
cat routes.tsv

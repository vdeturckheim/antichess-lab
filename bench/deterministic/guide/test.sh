#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
fish=$(realpath "$1")
cd "$(dirname "$0")"/../../..
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
c++ -std=c++20 -O3 -I. bench/deterministic/guide/guide.cpp -o "$d/guide"
c++ -std=c++20 -O3 bench/frontier/expand.cpp -o "$d/expand"
printf 'x\trnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1\n' | "$d/expand" >"$d/positions"
for i in 1 2;do
    /usr/bin/time -f '%e wall seconds, %M KiB peak RSS' "$d/guide" "$fish" 10000 <"$d/positions" >"$d/hints$i"
    cut -f1-2 "$d/hints$i" |cmp - "$d/positions"
    awk -F'\t' 'NF!=3 || $3!~/^[a-h][1-8][a-h][1-8]$/{bad=1}END{if(NR!=20||bad)exit 1}' "$d/hints$i"
done
cmp "$d/hints1" "$d/hints2"
tac "$d/positions" | "$d/guide" "$fish" 10000 | tac | cmp - "$d/hints1"
sha256sum <"$d/hints1"
cat >"$d/edges" <<'EOF'
ep	8/8/8/pP6/8/8/8/7r w - a6 0 9
promo	8/4P3/8/8/8/7p/8/8 w - - 0 6
kings	8/8/8/4k3/4K3/8/8/8 w - - 0 3
done	8/8/8/8/8/8/r7/8 w - - 0 2
stale	8/8/8/8/8/p7/P7/8 w - - 1 4
EOF
"$d/guide" "$fish" 10000 <"$d/edges" >"$d/hints"
awk -F'\t' '($1=="ep" && $3!="b5a6") || ($1=="promo" && $3!~/^e7e8[nbrqk]$/) ||
    ($1=="kings" && $3!="e4e5") || (($1=="done"||$1=="stale") && $3!="-"){bad=1}
    END{if(NR!=5||bad)exit 1}' "$d/hints"
# Advertising support without confirming the selected variant must fail.
cat >"$d/stub" <<'EOF'
#!/usr/bin/env bash
while read -r command;do
    case "$command" in
        uci) echo 'option name UCI_Variant type combo default chess var chess var antichess';echo uciok;;
        'setoption name UCI_Variant value antichess') echo "info string variant $MODE files 8 ranks 8 ";;
        isready) echo readyok;;
        'go nodes '*) echo 'bestmove b5b6';;
        quit) exit;;
    esac
done
EOF
chmod +x "$d/stub"
for mode in chess antichess;do
    if MODE=$mode "$d/guide" "$d/stub" 100 <"$d/edges" >"$d/bad" 2>"$d/log";then exit 1;fi
    test ! -s "$d/bad"
    if [[ $mode == chess ]];then
        grep -q 'did not confirm' "$d/log"
    else
        grep -q 'illegal antichess hint' "$d/log"
    fi
done
echo 'PASS'

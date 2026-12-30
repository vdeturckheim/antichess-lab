set -euo pipefail
w=$1
for pair in d3:xd2d3 d4:xd2d4 e4:xe2e4 Nc3:xb1c3 Nf3:xg1f3 f4:xf2f4 h4:xh2h4; do
    gzip -dc "${pair%:*}.json.gz" >line.json
    ./walk "${pair#*:}" <line.json
done
gzip -dc b4-whole-tree.dag.gz >b4.dag
./walk xb2b4 dag <b4.dag
printf '%s W c4\n' xc2c4{d7d6,e7e5,b7b6,f7f5}
echo 'xc2c4b8c6 ? target'
echo xe2e3 |"$w/check" --positions|"$w/expand"|awk '{print $1,"W","e3"}'

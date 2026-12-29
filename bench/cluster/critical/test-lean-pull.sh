#!/usr/bin/env bash
# Linux regression test. Mock scheduling and transport, keep real replay.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp"/{pull,incoming}
cd "$tmp/pull"
g++ -std=c++20 -O2 -I"$here/../../.." "$here/audit-gains.cpp" -o audit-gains
gzip -dc "$here/gains.tsv.gz" | awk -F'\t' 'NR<=2{print $1"\tfixture"NR;print $1"\t"(NR==1?$2:"{}") >"results"}' >input
head -1 input >../seed
touch run-pull.sh
cat >rank48 <<'EOF'
#!/usr/bin/env bash
[[ ! -e ../fallback ]] || exit 3
cat ../input
EOF
cat >pool <<'EOF'
#!/usr/bin/env bash
cp local tasks
cp ../results merged/certificates.tsv
EOF
# Simulate resource headroom on small CI machines.
printf '#!/bin/sh\necho a b c 90000000\n' >df
cat >awk <<'EOF'
#!/usr/bin/env bash
if [[ $2 == /proc/meminfo ]];then echo 90000000;else exec /usr/bin/awk "$@";fi
EOF
chmod +x pool rank48 awk df
run(){
    t=$(date +%s)
    HOSTS=mock PATH="$PWD:$PATH" bash "$here/lean-pull.sh" 0 "$t" "$((t+151))" >log
    grep -q '^status 0 ' log
}
run
good=$(head -1 input|cut -f1)
bad=$(tail -1 input|cut -f1)
test -s "../incoming/$good.json"
test ! -e "../incoming/$bad.json"
grep -Fxq "$bad" lean.*/rejected
touch fallback
run
grep -q '^using seed' log
test "$(wc -l <tried-live)" = 3
rm fallback
unsafe=xe8d8d2d3d8e8d3d2h7h6a6a7h8g8a7a8rf7f6
printf '%s\tfixture3\n' "$unsafe" >input
printf '%s\t{}\n' "$unsafe" >results
run
test ! -e "../incoming/$unsafe.json"
test "$(wc -l <tried-live)" = 4
grep -Fxq "$unsafe" lean.*/rejected
printf '%s\tfixture4\n' "$bad" >input
printf '%s\t{}\n' "$bad" >results
if run;then exit 1;fi
test "$(wc -l <tried-live)" = 4
echo PASS

#!/usr/bin/env bash
# Linux integration test using a fixed CUDA output fixture and the real checker.
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
p=bench/c4gpu/early
g++ -O2 -std=c++20 -I. "$p/lift.cpp" -o "$tmp/lift.base"
g++ -O2 -std=c++20 "$p/spare.cpp" -o "$tmp/spare"
cp "$p/overlap.sh" "$tmp/lift"
cd "$tmp"
# Allow the tiny test to run below the production GB10 memory reserve.
sed -i 's/< 42000000/< 0/;s/< 5000000/< 0/;s/< 60000000/< 0/' lift
mkdir trees
printf 'x\t8/8/8/8/8/2p5/1P6/8 w - - 0 1\n' >seed
printf 'x 5 2 400 0\n' >estimates
cat >search <<'END'
#!/usr/bin/env bash
printf '%s\n' '{"outcome":"loss","children":[{"move":"b2c3","proof":{"outcome":"win","children":[]}}]}' >"$PROOFS/x.json"
if [[ -f bad ]];then echo invalid >"$PROOFS/x.json";fi
END
chmod +x search
run() {
  bash lift trees out seed <seed
  cp out/status.tsv latest.tsv
}
run
# A 192-position round with a long tail should lower the next cap.
mkdir -p spare-runs
echo "round 8000 1400 1 192 9200" >spare-runs/timing
for bad_limit in 0 257 abc; do
  if ./spare out/todo.tsv latest.tsv estimates /dev/null "$bad_limit";then exit 1;fi
done
touch bad
run
test ! -e trees/x.json
test ! -s spare-runs/tried
rm bad
run
test -s trees/x.json
test "$(awk 'END{print $5}' spare-runs/timing)" -eq 128
grep -x x spare-runs/tried
./spare out/todo.tsv latest.tsv estimates spare-runs/tried >retry
test ! -s retry
run
grep -q $'^x\t-1\t' latest.tsv
test ! -s out/todo.tsv

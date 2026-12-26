#!/usr/bin/env bash
# Optional second move generator for every state, independent of table files.
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/streams"
for f in streams/*.cut.xz;do xz -dc "$f" >"$tmp/${f%.xz}";done
cp Cargo.toml Cargo.lock probe.rs legal.rs "$tmp/"
printf '\n[[bin]]\nname = "legal"\npath = "legal.rs"\n' >>"$tmp/Cargo.toml"
sed '/^    auto moves = legal(p);$/a\
    {std::vector<std::string> v;for(int j=0;j<moves.count;j++)v.push_back(code(moves.items[j]));std::sort(v.begin(),v.end());std::cout<<show(p)<<"\\t";for(auto\&m:v)std::cout<<m<<" ";std::cout<<"\\n";}' replay.cpp |
 sed '/void noRepeat/,$ { /std::vector<std::string> v;for(int j=/d; }' >"$tmp/check.cpp"
"${CXX:-c++}" -std=c++23 -O3 -I. "$tmp/check.cpp" -o "$tmp/check"
cd "$tmp"
./check 2>leaves | cargo run --locked --quiet --release --bin legal >actual
printf '564021 states 5960743 legal moves\n' |diff -u - actual
cat actual

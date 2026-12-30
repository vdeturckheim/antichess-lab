#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")"&&pwd)
repo=${REPO_ROOT:-$(cd "$p/../../../../.." && pwd)}
jobs=$(realpath "$1")
out=$(realpath -m "$2")
mkdir "$out"
# Generate a private variant of the same Compact search as shortcut/build.sh.
# generation=1 marks solved entries, 2 eligible edges and 3 shared owners.
awk -v pat="$p/reuse.inc" '
/^  void visit\(/ {print "  const bool share = !std::getenv(\"D5_NO_SHARE\");"; print "  size_t reused=0, entries=0;"; print "  static constexpr U ref=0xffff;"}
/    auto &entry = lookup\(b\);/ {
    print;while((getline row < pat)>0)print row; close(pat); hit++;next
}
/    if \(entry.id && std::memcmp/ {
    print "    if (entry.id && tree[entry.id].solved() && !tree[entry.id].excluded() && std::memcmp(&entry.board, &b, sizeof b) == 0) {"
    hit++;next
}
/    if \(n.solved\(\)\) \{/ {
    print "    if (reset && n.first && !n.solved() && !stopped && entry.id!=id && (!entry.id || !tree[entry.id].solved())) entry={b,id,n.next==~0u?3u:2u};"
    hit++
}
{print}
END{if(hit!=3)exit 1}' "$jobs/profile.inc" >"$out/profile.inc"
awk '
/Compact search\(slots, 21/ {sub(/slots, 21/,"slots, 22"); hit++}
/const auto &node = search.tree\[i\];/ {
 print "        if(search.tree[i].pending==Compact::ref)i=search.tree[i].first;"
 hit++
}
/Split frontier\{search, open/ {
 print "    std::cerr<<key<<\"\\t\"<<search.tree[1].pn<<\"\\t\"<<search.tree[1].dn<<\"\\t\"<<search.reused<<\"\\n\";"
 hit++
}
{print}
END{if(hit!=3)exit 1}' "$repo/bench/deterministic/week/shortcut/split.cpp" >"$out/shared.cpp"
"${CXX:-g++}" -std=c++23 -O3 -march=native -I"$repo" -I"$repo/bench/hard-search" -I"$out" "$out/shared.cpp" -o "$out/split"

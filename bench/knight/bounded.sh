#!/usr/bin/env bash
# Specialize the existing solver without changing its baseline.
set -euo pipefail
s=bench/knight
d=build/knight
[[ -f "$d/reference.hpp" ]] || "$s/harvest-build.sh"
sed '/^    if (layer >= limit)/i\    if (!n.head \&\& !n.pending \&\& target==0 \&\& guard::blocked(b)) {\n      ++guard::cuts;\n      n = b.turn ? Vertex{0, infinity, 0, 0} : Vertex{infinity, 0, 0, 0};\n      return;\n    }' "$d/reference.hpp" >"$d/bounded.hpp"
grep -q 'guard::blocked' "$d/bounded.hpp"
sed -e 's/#include "reference.hpp"/#include "guard.hpp"\n#include "bounded.hpp"/' -e '/std::cerr << "#imports/a\  std::cerr << "#cuts " << guard::cuts << std::endl;' "$s/harvest.cpp" >"$d/bounded.cpp"
c++ -O3 -std=c++23 "${ARCH_FLAGS:--mcpu=native}" -I"$s" -Ibench/hard-search "$d/bounded.cpp" -o "$d/bounded"
sed 's#"$d/harvest"#"$d/bounded"#' "$s/advance.sh" >"$d/use-bounded.sh"
chmod +x "$d/use-bounded.sh"

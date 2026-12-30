#!/usr/bin/env bash
# Extract the guarded proposals already reached under a Black node when
# the parent search hits its slot limit. Open siblings stay obligations.
set -euo pipefail
[[ $# == 3 ]]||{ echo 'usage: partial.sh PILOT_BIN GUARD_BIN NEW_DIR' >&2;exit 2; }
here=$(cd "$(dirname "$0")"&&pwd)
wk=${WEEK_DIR:-$(cd "$here/../../../../../../.."&&pwd)}
src=$wk/recovery/strike/ten-g3/pilot
repo=$(cd "$wk/../../.."&&pwd)
pilot=$(realpath "$1")
guard=$(realpath "$2")
mkdir "$3";cd "$3"
sed -n '/^    Extract out/,$!p' "$guard/policy.cpp" >branch.cpp
cat >>branch.cpp <<'END'
    auto take=[&](U ix,const Position& pos,std::string const& k){
      Extract out{search};
      out.graph(ix,pos);
      out.reduce();
      for(auto &v:out.nodes)if(!v.solved){
          if(v.choiceNode)v.choice=v.edges.at(0).move;
          v.solved=true;
      }
      out.write(0,pos,k);
    };
    if(search.tree[1].solved()){take(1,b.board,key);return !std::cout.flush();}
    for (U j=search.tree[1].first;j;j=search.tree[j].next) {
      auto &e=search.tree[j];
      auto m=e.get();
      auto p=play(b.board,m);
      std::cerr<<uci(m)<<'\t'<<e.pn<<'\t'<<e.dn<<'\n';
      if (e.solved()&&!e.excluded()&&!e.pn&&p.side==side)take(j,p,key+uci(m));
    }
    return !std::cout.flush();
} catch (const std::exception &e) {
    std::cerr<<e.what()<<'\n';return 1;
}
END
"${CXX:-g++}" -O3 -std=c++23 -march=native -DPILOT_POLICY -DDFPN_WDL -I"$guard" -I"$pilot" -I"$repo" -I"$src" -I"$repo/bench/hard-search" -I"$wk/bridge" -I"$wk/recovery/forcing/guide" branch.cpp "$pilot/cargo/release/libleaf_guide.a" -ldl -pthread -o branch

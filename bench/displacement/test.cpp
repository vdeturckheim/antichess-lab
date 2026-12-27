// Counterfactual proof graphs. Proximity proposes vertices, never outcomes.
#define MERGE_LIBRARY
#include "../frontier/merge.cpp"
#define CERT_LIBRARY
#include "check-dag.cpp"
#include "strategy.hpp"
#include "pack-white.hpp"
#include <chrono>
#include <filesystem>
#include <set>
#include <map>
#include <array>

using namespace std;
Id add(Position p) {
  auto [it,fresh] = indexOf.try_emplace(key(p),pool.size());
  if (fresh) pool.push_back(State{p,!p.side});
  return it->second;
}
struct Query {
  string id;
  Id vertex;
  int clock;
};
int main(int argc,char **argv) try {
  require(argc==5);
  const auto start=chrono::steady_clock::now();
  const int mode=stoi(argv[1]);
  require(mode>=0 && mode<=4);
  ifstream seeds(argv[2]), targets(argv[3]);
  require(seeds && targets);
  filesystem::path out(argv[4]);
  filesystem::create_directories(out);
  string line;
  while (getline(seeds,line)) {
    auto tab=line.find('\t');
    require(tab!=string::npos);
    ifstream in(line.substr(0,tab));
    require(bool(in));
    auto fen=line.substr(tab+1);
    istringstream fields(fen);
    string s;
    int clock;
    require(bool(fields>>s>>s>>s>>s>>clock));
    cert::Replay graph{in};
    graph.verify(parse(fen),clock);
    for (const auto &[state,v] : graph.states) {
      Position p;
      memcpy(&p,state.data(),sizeof p);
      add(p);
    }
  }
  // Learn substitutions from pairs of queries that differ only in where
  // one piece sits. Counts are scheduling hints, never proof evidence.
  using Swap = array<int,3>;
  vector<Swap> edits;
  if(mode>=3) {
    map<string,set<int>> families;
    while(getline(targets,line)) {
      auto p=parse(line.substr(line.find('\t')+1));
      for(int a=0;a<64;++a) if(auto pc=p.squares[a]) {
        p.squares[a]=0;
        families[key(p)+char(pc)].insert(a);
        p.squares[a]=pc;
      }
    }
    targets.clear();
    targets.seekg(0);
    map<Swap,int> support;
    for(const auto &[pattern,squares]:families)
      for(int a:squares) for(int b:squares) if(a<b)
        ++support[{a,b,int(pattern.back())}];
    vector<pair<int,Swap>> ranked;
    for(auto &[edit,count]:support) ranked.emplace_back(count,edit);
    sort(ranked.rbegin(),ranked.rend());
    for(auto &[count,edit]:ranked) {
      if(edits.size()==24) break;
      edits.push_back(edit);
      cerr<<"edit,"<<edit[0]<<','<<edit[1]<<','<<edit[2]<<','<<count<<'\n';
    }
  }
  const size_t original=pool.size();
  require(original>0);
  for (size_t i=0; mode && i<original; ++i) {
    Position p=pool[i].pos;
    auto relocate=[&](int a,int b,int piece) {
      if (p.squares[a]!=piece || p.squares[b] || p.ep==b) return;
      auto q=p;
      swap(q.squares[a],q.squares[b]);
      add(q);
    };
    if(mode>=3) {
      for(auto [a,b,piece]:edits) {
        relocate(a,b,piece);
        relocate(b,a,piece);
      }
      if(mode==3) continue;
    }
    relocate(0,18,Rook);
    relocate(18,0,Rook);
    if (mode==2 || mode==4) {
      // A black rook on the back rank may have used its tempo elsewhere.
      for (int a=56;a<64;a++) if (p.squares[a]==(Rook|8))
        for(int b=56;b<64;b++) relocate(a,b,Rook|8);
      for (int a : {51,52,53,59,60,61}) if(p.squares[a]==(King|8))
        for (int b : {51,52,53,59,60,61}) relocate(a,b,King|8);
    }
  }
  const size_t displaced=pool.size()-original;
  vector<Query> queries;
  while (getline(targets,line)) {
    string id,s;
    int clock;
    istringstream fields(line);
    require(bool(fields>>id>>s>>s>>s>>s>>clock));
    require(id.find_first_not_of("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-")==string::npos);
    auto pos=parse(line.substr(line.find('\t')+1));
    require(!pos.side);
    Id root=add(pos);
    queries.push_back({id,root,clock});
    auto moves=legal(pos);
    for(int j=0;j<moves.count;++j) add(play(pos,moves.items[j]));
  }
  // Partial retrograde propagation starts only at real terminal wins.
  // Every Black reply must be present and won. Cycles cannot seed a win.
  minimize(true);
  if (auto path = getenv("WRITE_POOL")) {
    Pack pack(23);
    pack.encode();
    pack.save(path);
  }
  size_t hits=0, failed=0, settled=0;
  for(auto &v:pool) settled+=v.cost!=inf;
  for(auto &[id,v,clock]:queries) {
    if (pool[v].cost==inf) continue;
    ostringstream data;
    writeStrategy(data,v);
    istringstream in(data.str());
    cert::Replay replay{in};
    try {
      replay.verify(pool[v].pos,clock);
    } catch(const exception &e) {
      cerr<<id<<" rejected "<<e.what()<<'\n';
      ++failed;
      continue;
    }
    ofstream file(out/(id+".dag"));
    file<<data.str();
    file.close();
    require(bool(file));
    cout<<id<<' '<<pool[v].cost<<' '<<replay.states.size()<<'\n';
    ++hits;
  }
  cerr<<"mode,original,displaced,vertices,settled,queries,accepted,rejected,seconds\n"
      <<mode<<','<<original<<','<<displaced<<','<<pool.size()<<','<<settled<<','
      <<queries.size()<<','<<hits<<','<<failed<<','
      <<chrono::duration<double>(chrono::steady_clock::now()-start).count()<<'\n';
} catch(const exception &e) {
  cerr<<e.what()<<'\n';
  return 1;
}

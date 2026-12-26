#define main fitting_main
#include "../learn-cost/learn.cpp"
#undef main
#include "common.hpp"
#include <chrono>
#include <fcntl.h>
#include <sys/wait.h>
#include <unistd.h>
using Timer = chrono::steady_clock;
map<int, Position> boards;
map<string, int> bucket;
ofstream logFile, proof;
map<int, int> parents;
constexpr long long limit = 2500000;
string fen(Position p, int clock) {
  string out;
  for (int r = 7; r >= 0; r--) {
    int spaces = 0;
    for (int f = 0; f < 8; f++) {
      auto pc = p.squares[r * 8 + f];
      if (!pc) {
        spaces++;
        continue;
      }
      if (spaces) {
        out += char('0' + spaces);
        spaces = 0;
      }
      out += (color(pc) ? " pnbrqk" : " PNBRQK")[kind(pc)];
    }
    if (spaces)
      out += char('0' + spaces);
    if (r)
      out += '/';
  }
  out += " b - ";
  if (p.ep < 0)
    out += '-';
  else {
    out += char('a' + p.ep % 8);
    out += char('1' + p.ep / 8);
  }
  return out + " " + to_string(clock) + " 1";
}
string search(Position p, Move m) {
  unlink("out.dag");
  {
    ofstream in("fen");
    in << fen(play(p, m), !cert::zero(p, m)) << '\n';
    require(bool(in));
  }
  auto child = fork();
  if (child == 0) {
    int src = open("fen", O_RDONLY), out = open("/dev/null", O_WRONLY);
    if (dup2(src, 0) < 0 || dup2(out, 1) < 0 || dup2(out, 2) < 0)
      _exit(126);
    execl("./search", "search", "100000", "18", "6", "2", "unused.json",
          (char *)nullptr);
    _exit(127);
  }
  int status = 0;
  require(child > 0 && waitpid(child, &status, 0) == child &&
          WIFEXITED(status) && WEXITSTATUS(status) == 0);
  ifstream in("out.dag");
  if (!in)
    return "";
  string moves((istreambuf_iterator<char>(in)), {});
  try {
    replay(p, m, moves);
  } catch (const runtime_error &) {
    return "";
  }
  return moves + " ";
}
void trial(int seed, int f, bool learned) {
  auto start = Timer::now();
  auto now = [&]() {
    return chrono::duration_cast<chrono::microseconds>(Timer::now() - start)
        .count();
  };
  string arm = learned ? "learned" : "offer";
  auto old = dataRows.size();
  setenv("MOVE_ORDER", to_string(seed).c_str(), 1);
  IDs train, all, queue;
  double sum = 0;
  if (learned)
    for (int i = 0; i < int(old); i++) {
      auto &r = dataRows[i];
      if (!r.proof)
        continue;
      auto p = boards.at(r.id);
      auto g = material(p);
      if (bucket.contains(g) && bucket.at(g) == f)
        continue;
      r.x = features(p, legal(p));
      sum += r.target;
      train.push_back(i);
      all.push_back(i);
    }
  map<int, IDs> jobs;
  map<int, double> cost;
  for (auto [id, fold] : parents)
    if (fold == f) {
      auto p = boards.at(id);
      auto moves = legal(p);
      queue.push_back(id);
      for (int j = 0; j < moves.count; j++) {
        auto child = play(p, moves.items[j]);
        auto m = legal(child);
        if (!m.count)
          continue;
        auto x = features(child, m);
        jobs[id].push_back(dataRows.size());
        all.push_back(dataRows.size());
        dataRows.push_back({id, 0, 0, f, x});
        dataRows.back().offer = x[6] ? x[7] : 1000 + x[2];
      }
    }
  if (learned) {
    for (int i : all)
      dataRows[i].fit = sum / train.size();
    for (int k = 0; k < 64; k++) {
      for (int i : train)
        dataRows[i].resid = dataRows[i].target - dataRows[i].fit;
      tree(train, all, 2);
    }
  }
  for (int id : queue) {
    cost[id] = 0;
    for (int i : jobs[id])
      cost[id] += learned ? 2000 + pow(10., dataRows[i].fit)
                          : 100000 + dataRows[i].offer;
  }
  sort(queue.begin(), queue.end(), [&](int a, int b) {
    return cost[a] == cost[b] ? a < b : cost[a] < cost[b];
  });
  auto setup = now();
  int attempted = 0, count = 0, children = 0;
  for (int id : queue) {
    if (now() >= limit)
      break;
    attempted++;
    auto p = boards.at(id);
    auto m = legal(p);
    ostringstream certs;
    int verified = 0;
    for (int j = 0; j < m.count && now() < limit; j++) {
      auto z = search(p, m.items[j]);
      children++;
      if (z.empty())
        break;
      verified++;
      replace(z.begin(), z.end(), '\n', ' ');
      certs << id << " " << cert::code(m.items[j]) << " " << z << '\n';
    }
    auto end = now();
    bool ok = verified == m.count && end <= limit;
    logFile << seed << ',' << f << ',' << arm << ',' << id << ',' << m.count
            << ',' << verified << ',' << end << ',' << ok << '\n';
    if (ok) {
      count++;
      proof << seed << " " << f << " " << arm << " " << id << '\n'
            << certs.str();
    }
  }
  dataRows.resize(old);
  cout << seed << ',' << f << ',' << arm << ',' << queue.size() << ',' << setup
       << ',' << attempted << ',' << children << ',' << count << ',' << now()
       << endl;
  proof.flush();
  logFile.flush();
  require(bool(proof) && bool(logFile));
}
int main(int argc, char **argv) try {
  require(argc == 2);
  load(argv[1]);
  ifstream in("tasks");
  int id;
  string s;
  map<string, IDs> group;
  while (in >> id && getline(in, s)) {
    auto p = parse(s);
    boards[id] = p;
    if (eligible(p))
      group[material(p)].push_back(id);
  }
  vector<IDs> groups;
  for (auto &[key, ids] : group)
    groups.push_back(ids);
  stable_sort(groups.begin(), groups.end(),
              [](auto &a, auto &b) { return a.size() > b.size(); });
  array<int, 5> sizes{};
  for (auto &ids : groups) {
    int f = min_element(sizes.begin(), sizes.end()) - sizes.begin();
    for (int i : ids) {
      parents[i] = f;
      bucket[material(boards.at(i))] = f;
      sizes[f]++;
    }
  }
  cerr << parents.size() << " parents in " << groups.size()
       << " material groups\n";
  setenv("DAG_OUT", "out.dag", 1);
  logFile.open("jobs.csv");
  proof.open("wins.txt");
  logFile
      << "seed,fold,arm,id,children,verified_children,elapsed_us,credited\n";
  cout << "seed,fold,arm,parents,setup_us,issued,searches,completed,stop_us\n";
  for (int seed : {89, 120, 151})
    for (int f = 0; f < 5; f++) {
      bool first = (seed + f) % 2;
      trial(seed, f, first);
      trial(seed, f, !first);
    }
  return 0;
} catch (const exception &e) {
  cerr << e.what() << '\n';
  return 1;
}

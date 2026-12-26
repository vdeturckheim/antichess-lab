// Run from a fresh scratch directory containing search and tasks.
#define main fitting_main
#include "../learn-cost/learn.cpp"
#undef main
#define CERT_LIBRARY
#include "../hard-search/check-dag.cpp"
#include <chrono>
#include <fcntl.h>
#include <sys/wait.h>
#include <unistd.h>

using Timer = chrono::steady_clock;
constexpr long long limit = 2500000; // microseconds
map<int, Position> boards;
map<int, string> fens;
ofstream ledger, proofs;
int trial(int fold, int seed, bool learner) {
  setenv("MOVE_ORDER", to_string(seed).c_str(), 1);
  const string arm = learner ? "learned" : "offer";
  auto start = Timer::now();
  auto now = [&]() {
    return chrono::duration_cast<chrono::microseconds>(Timer::now() - start)
        .count();
  };
  IDs train, test, all;
  double total = 0;
  for (size_t i = 0; i < dataRows.size(); i++) {
    auto &r = dataRows[i];
    if (r.fold == fold)
      test.push_back(i);
    else if (learner && r.proof) {
      train.push_back(i);
      total += r.target;
    } else
      continue;
    all.push_back(i);
    auto p = boards.at(r.id);
    r.x = features(p, legal(p));
    r.offer = r.x[6] ? r.x[7] : 1000 + r.x[2];
  }
  if (learner) {
    for (int i : all)
      dataRows[i].fit = total / train.size();
    for (int round = 0; round < 64; round++) {
      for (int i : train)
        dataRows[i].resid = dataRows[i].target - dataRows[i].fit;
      tree(train, all, 2);
    }
  }
  auto score = learner ? &Row::fit : &Row::offer;
  sort(test.begin(), test.end(), [=](int a, int b) {
    auto &x = dataRows[a];
    auto &y = dataRows[b];
    return x.*score == y.*score ? x.id < y.id : x.*score < y.*score;
  });
  long long setup = now();
  int issued = 0, success = 0;
  for (int i : test) {
    int id = dataRows[i].id;
    if (now() >= limit)
      break;
    ++issued;
    auto name = to_string(id) + ".dag";
    unlink(name.c_str());
    setenv("DAG_OUT", name.c_str(), 1);
    {
      ofstream in("fen");
      in << fens.at(id) << '\n';
      require(bool(in));
    }
    pid_t pid = fork();
    if (pid == 0) {
      auto in = open("fen", O_RDONLY);
      auto out = open("/dev/null", O_WRONLY);
      if (in < 0 || out < 0 || dup2(in, 0) < 0 || dup2(out, 1) < 0 ||
          dup2(out, 2) < 0)
        _exit(126);
      execl("./search", "search", "100000", "18", "6", "2", "unused.json",
            (char *)nullptr);
      _exit(127);
    }
    int status = 0;
    require(pid > 0 && waitpid(pid, &status, 0) == pid && WIFEXITED(status) &&
            WEXITSTATUS(status) == 0);
    ifstream file(name);
    size_t states = 0;
    if (file) {
      cert::Replay verify{file};
      try {
        verify.verify(boards.at(id), 0);
        states = verify.states.size();
      } catch (const runtime_error &) {
        states = 0;
      }
    }
    auto end = now();
    ledger << seed << ',' << fold << ',' << arm << ',' << id << ',' << end
           << ',' << states << '\n';
    if (states && end <= limit) {
      success++;
      ifstream in(name);
      string m;
      proofs << seed << ' ' << fold << ' ' << arm << ' ' << id;
      while (in >> m)
        proofs << ' ' << m;
      proofs << '\n';
    }
  }
  cout << seed << ',' << fold << ',' << arm << ',' << setup << ',' << issued
       << ',' << success << ',' << now() << endl;
  ledger.flush();
  proofs.flush();
  require(bool(ledger) && bool(proofs));
  return success;
}
int main(int argc, char **argv) try {
  require(argc == 2);
  load(argv[1]); // fixed partition. Recompute every feature in the timed
                 // section.
  for (auto &r : dataRows) {
    r.x.clear();
    r.offer = 0;
  }
  int id;
  ifstream input("tasks");
  string fen;
  while (input >> id && getline(input, fen)) {
    fens[id] = fen;
    boards[id] = parse(fen);
  }
  ledger.open("jobs.csv");
  proofs.open("wins.txt");
  ledger << "seed,fold,arm,id,elapsed_us,verified_states\n";
  cout << "seed,fold,arm,setup_us,issued,counted,stop_us\n";
  for (int seed : {89, 120, 151})
    for (int f = 0; f < 5; ++f) {
      bool first = (seed + f) % 2;
      trial(f, seed, first);
      trial(f, seed, !first);
    }
  return 0;
} catch (const exception &e) {
  cerr << e.what() << '\n';
  return 1;
}

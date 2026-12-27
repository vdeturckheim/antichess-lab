// Replay the compact JSON dialect emitted by Verifier. No bitboards,
// search nodes, proof numbers or CUDA runtime are used here.
#include "../src/fen.hpp"
#include <algorithm>
#include <fstream>
#include <iostream>
#include <vector>
using namespace anti;
struct Replay {
  std::string_view json;
  std::vector<Position> path;
  size_t nodes = 0;
#ifdef HUMAN_STUDY
  Study study;
#endif
  bool take(std::string_view token) {
    if (!json.starts_with(token))
      return false;
    json.remove_prefix(token.size());
    return true;
  }
  void expect(std::string_view token) {
    if (!take(token))
      throw std::runtime_error("unexpected certificate token");
  }
  static std::string uci(Move m) {
    std::string v{char('a' + m.from % 8), char('1' + m.from / 8),
                  char('a' + m.to % 8), char('1' + m.to / 8)};
    if (m.promotion)
      v += " pnbrqk"[m.promotion];
    return v;
  }
#ifdef REPLAY_SUBTREE
#ifdef OVERLAP_HISTORY
  void (*inspect)(const Position&, std::string_view, int, const std::vector<Position>&, bool) = nullptr;
#endif
  void (*visitSubtree)(const Position&, std::string_view, bool) = nullptr;
  bool check(Position p, int clock) {
    auto before = json;
    bool result = checkNode(p, clock);
#ifdef OVERLAP_HISTORY
    if (inspect)
      inspect(p, before.substr(0, before.size() - json.size()), clock, path, result);
#endif
    if (visitSubtree)
      visitSubtree(p, before.substr(0, before.size() - json.size()), path.empty());
    return result;
  }
  bool checkNode(Position p, int clock) {
#else
  bool check(Position p, int clock) {
#endif
    if (path.size() > 512)
      throw std::runtime_error("certificate too deep");
    ++nodes;
    expect(R"({"outcome":")");
    bool win = take("win");
    if (!win)
      expect("loss");
    expect(R"(","children":[)");
    bool opponent = false;
    for (auto pc : p.squares)
      if (pc && color(pc) != p.side)
        opponent = true;
    auto choices = legal(p);
    if (!opponent || !choices.count) {
      if (win != opponent)
        throw std::runtime_error("wrong terminal result");
      expect("]}");
      return win;
    }
    if (clock >= 99)
      throw std::runtime_error("draw risk");
    for (auto &a : path)
      if (a.side == p.side && std::equal(a.squares, a.squares + 64, p.squares))
        throw std::runtime_error("repetition");
    path.push_back(p);
    int required = win ? 1 : choices.count;
    for (int i = 0; i < required; i++) {
      if (i)
        expect(",");
      expect(R"({"move":")");
      size_t len = json.find('"');
      int j = 0;
      while (j < choices.count && uci(choices.items[j]) != json.substr(0, len))
        ++j;
      if (j == choices.count)
        throw std::runtime_error("illegal or duplicate move");
      Move m = choices.items[j];
#ifdef HUMAN_STUDY
      study.visit(p, uci(m), win, choices.count, path.size());
#endif
      choices.items[j] = choices.items[--choices.count];
      json.remove_prefix(len);
      expect(R"(","proof":)");
      int next =
          kind(p.squares[m.from]) == Pawn || p.squares[m.to] ? 0 : clock + 1;
      if (win == check(play(p, m), next))
        throw std::runtime_error("child result mismatch");
      expect("}");
    }

    path.pop_back();
    expect("]}");
    return win;
  }
};
int main(int argc, char **argv) try {
  if (argc != 3)
    throw std::runtime_error("usage: replay 'FEN' proof.json");
  std::ifstream in(argv[2]);
  std::string line;
  if (!std::getline(in, line) || in.peek() != EOF)
    throw std::runtime_error("expected one JSON line");
  std::istringstream fen(argv[1]);
  std::string s;
  int clock;
  if (!(fen >> s >> s >> s >> s >> clock) || clock < 0)
    throw std::runtime_error("missing clock");
  Replay r{line};
  bool win = r.check(parse(argv[1]), clock);
  if (!r.json.empty())
    throw std::runtime_error("trailing input");
#ifdef HUMAN_STUDY
  if (!win) throw std::runtime_error("expected a winning root");
  r.study.report(r.nodes);
#else
  std::cout << (win ? "win" : "loss") << "," << r.nodes << '\n';
#endif
  return 0;
} catch (const std::exception &e) {
  std::cerr << e.what() << '\n';
  return 1;
}

// Compose exact certificates from independently searched subproblems.
// Inputs to "join" are a list of local files followed by the UCI prefix
// each certificate solves. Always validate the joined JSON with build/replay.
#include "../../src/fen.hpp"
#include <algorithm>
#include <fstream>
#include <iostream>
#include <map>
#include <set>
#include <vector>
using namespace anti;
std::string uci(Move m) {
  std::string s{char('a' + m.from % 8), char('1' + m.from / 8),
                char('a' + m.to % 8), char('1' + m.to / 8)};
  if (m.promotion)
    s.push_back(" pnbrqk"[m.promotion]);
  return s;
}
std::string fen(const Position &p, int clock, int fullmove) {
  std::string out;
  for (int y = 7; y >= 0; --y) {
    int empty = 0;
    for (int x = 0; x < 8; x++) {
      auto piece = p.squares[y * 8 + x];
      if (!piece) {
        ++empty;
        continue;
      }
      if (empty)
        out += char('0' + empty);
      empty = 0;
      out += " PNBRQK  pnbrqk"[piece];
    }
    if (empty)
      out += char('0' + empty);
    if (y)
      out += '/';
  }
  return out + (p.side ? " b - " : " w - ") +
         (p.ep < 0 ? "-"
                   : std::string{char('a' + p.ep % 8), char('1' + p.ep / 8)}) +
         " " + std::to_string(clock) + " " + std::to_string(fullmove);
}
Move parseMove(const Position &p, std::string key) {
  auto list = legal(p);
  for (int j = 0; j < list.count; j++)
    if (uci(list.items[j]) == key)
      return list.items[j];
  throw std::runtime_error("illegal prefix " + key);
}
// Variant SAN for reproducing the search paths in a public explorer.
std::string san(const Position &p, Move m) {
  const char *pieces = " PNBRQK";
  auto piece = kind(p.squares[m.from]);
  std::string text;
  bool take = p.squares[m.to] || (piece == Pawn && m.from % 8 != m.to % 8);
  if (piece != Pawn) {
    bool conflict = false, sameFile = false, sameRank = false;
    auto list = legal(p);
    for (int j = 0; j < list.count; j++) {
      auto x = list.items[j];
      if (x.from != m.from && x.to == m.to &&
          kind(p.squares[x.from]) == piece) {
        conflict = true;
        sameFile |= (x.from % 8 == m.from % 8);
        sameRank |= (x.from / 8 == m.from / 8);
      }
    }
    text += pieces[piece];
    if (conflict && (!sameFile || sameRank))
      text += char('a' + m.from % 8);
    if (sameFile)
      text += char('1' + m.from / 8);
  } else if (take)
    text += char('a' + m.from % 8);
  if (take)
    text += 'x';
  text += uci(m).substr(2, 2);
  if (m.promotion) {
    text += '=';
    text += pieces[m.promotion];
  }
  return text;
}
struct Frontier {
  size_t gaps = 0;
  std::vector<std::string> rows;
  bool impossible = false;
  void append(const Frontier &more) {
    gaps += more.gaps;
    rows.insert(rows.end(), more.rows.begin(), more.rows.end());
  }
};
struct Trie {
  std::map<std::string, Trie> children;
  std::string file;
  // Choose one Black continuation, retain every White defense. A missing
  // leaf is emitted as a work item and cannot be passed to the checker.
  Frontier choose(Position p, std::string prefix = "") {
    if (file == "!")
      return {0, {}, true};
    if (!file.empty())
      return {0, {file + prefix}};
    if (p.side) {
      if (children.empty())
        return {1, {"?" + prefix}};
      Frontier best;
      bool init = false;
      for (auto &[key, child] : children) {
        auto m = parseMove(p, key);
        auto next = child.choose(play(p, m), prefix + " " + key);
        if (next.impossible)
          continue;
        if (!init || next.gaps < best.gaps) {
          best = std::move(next);
          init = true;
        }
      }
      if (!init) {
        if (children.size() == size_t(legal(p).count))
          return {0, {}, true};
        return {1, {"?" + prefix}};
      }
      return best;
    }
    auto list = legal(p);
    if (list.count < 1)
      throw std::runtime_error("White has no replies at " + prefix);
    Frontier out;
    for (int j = 0; j < list.count; ++j) {
      auto m = list.items[j];
      std::string key = uci(m);
      auto next = children[key].choose(play(p, m), prefix + " " + key);
      if (next.impossible)
        return next;
      out.append(next);
    }
    return out;
  }
  void emit(Position p) {
    if (!file.empty()) {
      if (!children.empty())
        throw std::runtime_error("mixed subtree and prefix");
      std::ifstream input(file);
      std::string line;
      if (!std::getline(input, line) || line.empty() || input.peek() != EOF)
        throw std::runtime_error("bad file " + file);
      std::cout << line;
      return;
    }
    if (children.empty() ||
        children.size() != size_t(p.side ? 1 : legal(p).count))
      throw std::runtime_error("incomplete proof plan");
    std::cout << "{\"outcome\":\"" << (p.side ? "win" : "loss")
              << "\",\"children\":[";
    bool first = true;
    for (auto &[key, n] : children) {
      auto move = parseMove(p, key);
      if (!first)
        std::cout << ',';
      first = false;
      std::cout << "{\"move\":\"" << key << "\",\"proof\":";
      n.emit(play(p, move));
      std::cout << "}";
    }
    std::cout << "]}";
  }
};
int main(int argc, char **argv) try {
  if (argc < 3)
    throw std::runtime_error(
        "paths (fen|moves|san|join|select|transfer|forced-transfer) 'FEN' [uci "
        "prefix ...]");
  auto p = parse(argv[2]);
  std::string mode = argv[1], token;
  int clock, fullmove = 1;
  std::istringstream fields(argv[2]);
  if (!(fields >> token >> token >> token >> token >> clock) || clock < 0)
    throw std::runtime_error("bad clock");
  if (!(fields >> fullmove) || fullmove < 1)
    fullmove = 1;
  for (int k = 3; k < argc; k++) {
    Move move = parseMove(p, argv[k]);
    if (mode == "san")
      std::cout << (k == 3 ? "" : " ") << san(p, move);
    clock = kind(p.squares[move.from]) == Pawn || p.squares[move.to]
                ? 0
                : clock + 1;
    if (p.side)
      ++fullmove;
    p = play(p, move);
  }
  if (mode == "san")
    std::cout << '\n';
  else if (mode == "fen")
    std::cout << fen(p, clock, fullmove) << '\n';
  else if (mode == "moves") {
    auto list = legal(p);
    for (int j = 0; j < list.count; j++)
      std::cout << uci(list.items[j]) << '\n';
  } else if (mode == "transfer" || mode == "forced-transfer") {
    // Match whole verified fragment roots before building the move trie.
    // Keep en passant and halfmove state. Ignore only the fullmove index.
    std::map<std::string, std::string> solved;
    std::map<std::string, std::set<std::string>> requests;
    // A solved leaf can also discharge an obligation reached through another
    // move order. Keep suffixes from the original finite input only. Final
    // history safety depends on independent replay of the composed proof.
    struct Tail {
      std::string key, file, prefix, suffix;
    };
    std::vector<Tail> tails;
    std::string line;
    while (std::getline(std::cin, line)) {
      std::istringstream record(line);
      std::string file;
      if (!(record >> file))
        continue;
      if (file == "!")
        throw std::runtime_error("winning fragments only");
      auto q = p;
      int quiet = clock;
      std::string path;
      std::vector<std::pair<std::string, size_t>> points;
      while (record >> token) {
        if (file != "?" && !path.empty())
          points.emplace_back(fen(q, quiet, 1), path.size());
        path += " " + token;
        auto m = parseMove(q, token);
        quiet =
            kind(q.squares[m.from]) == Pawn || q.squares[m.to] ? 0 : quiet + 1;
        q = play(q, m);
      }
      auto key = fen(q, quiet, 1);
      if (file == "?") {
        requests[key].insert(path);
        // Capture orders can converge just after the only Black move.
        if (q.side && mode == "forced-transfer") {
          auto list = legal(q);
          if (list.count == 1) {
            auto m = list.items[0];
            int next = kind(q.squares[m.from]) == Pawn || q.squares[m.to]
                           ? 0
                           : quiet + 1;
            requests[fen(play(q, m), next, 1)].insert(path + " " + uci(m));
          }
        }
      } else {
        solved.try_emplace(key, file);
        for (auto &[via, n] : points)
          tails.push_back({via, file, path.substr(0, n), path.substr(n)});
        std::cout << line << '\n';
      }
    }
    for (auto &[key, file, prefix, suffix] : tails) {
      auto it = requests.find(key);
      if (it == requests.end() || solved.contains(key))
        continue;
      for (auto &alias : it->second)
        if (alias != prefix)
          std::cout << file << alias << suffix << '\n';
    }
    for (auto &[key, paths] : requests)
      for (auto &path : paths) {
        auto it = solved.find(key);
        std::cout << (it == solved.end() ? "?" : it->second) << path << '\n';
      }
  } else if (mode == "join" || mode == "select") {
    Trie root;
    std::string line;
    while (std::getline(std::cin, line)) {
      if (line.empty())
        continue;
      std::istringstream record(line);
      std::string file;
      if (!(record >> file))
        throw std::runtime_error("missing filename");
      Trie *n = &root;
      while (record >> token)
        n = &n->children[token];
      if (mode == "select" && (file == "?" || !n->file.empty()))
        continue;
      if (!n->file.empty())
        throw std::runtime_error("duplicate prefix");
      n->file = file;
    }
    if (mode == "select") {
      auto front = root.choose(p);
      if (front.impossible)
        throw std::runtime_error("all supplied Black strategies failed");
      for (auto &row : front.rows)
        std::cout << row << "\n";
      return 0;
    }
    root.emit(p);
    std::cout << '\n';
  } else
    throw std::runtime_error("unknown mode");
} catch (const std::exception &e) {
  std::cerr << e.what() << '\n';
  return 1;
}

#pragma once
#include "board.hpp"
#include <algorithm>
#include <chrono>
#include <cstdlib>
#include <iostream>
#include <span>
#include <sstream>
#include <vector>
#ifdef ENABLE_CUDA
void gpu_expand(const anti::Board *, anti::Expansion *, int, bool);
#endif
#include "dfpn.hpp"
#include "pressure.hpp"
namespace anti {
struct Search {
  std::vector<Node> tree;
  std::vector<unsigned> leaves, parents;
  std::vector<Board> boards;
  std::vector<Expansion> results;
  size_t expanded = 0;
  bool exhausted = false;
  // Divide a batch among the most proving children. Single-leaf mode
  // follows the exact minimum at OR nodes and the dual at AND nodes.
  void select(unsigned id, Board board, int quota, int depth) {
    const Node &node = tree[id];
    if (depth >= 256) {
      exhausted = true;
      return;
    }
    if (!node.count) {
      leaves.push_back(id);
      boards.push_back(board);
      return;
    }
    parents.push_back(id);
    unsigned best = infinity;
    int choices = 0;
    for (unsigned i = node.first; i < node.first + node.count; i++) {
      const auto &child = tree[i];
      if (child.solved())
        continue;
      unsigned score = depth % 2 ? child.proof : child.disproof;
      if (score < best) {
        best = score;
        choices = 0;
      }
      choices += score == best;
    }
    for (unsigned i = node.first; i < node.first + node.count && quota; i++) {
      const auto &child = tree[i];
      if (child.solved() || (depth % 2 ? child.proof : child.disproof) != best)
        continue;
      int share = (quota + choices - 1) / choices;
      select(i, board.after(child.move), share, depth + 1);
      quota -= share;
      --choices;
    }
  }
  void solve(Board root, unsigned budget, int batch, bool cuda) {
    tree.reserve(budget);
    tree.emplace_back();
    results.resize(batch);
    while (!tree[0].solved() && !exhausted) {
      leaves.clear();
      boards.clear();
      parents.clear();
      select(0, root, batch, 0);
      int size = leaves.size();
      if (!size)
        break;
#ifdef ENABLE_CUDA
      if (cuda)
        gpu_expand(boards.data(), results.data(), size, true);
      else
#endif
      {
#ifdef _OPENMP
        if (size >= 256) {
#pragma omp parallel for schedule(static)
          for (int i = 0; i < size; i++)
            frontier(boards[i], tables, results[i], true);
        } else
#endif
          for (int i = 0; i < size; i++)
            frontier(boards[i], tables, results[i], true);
      }
      expanded += size;
      for (int i = 0; i < size; i++) {
        unsigned id = leaves[i];
        auto &r = results[i];
        if (tree.size() + r.length > budget) {
          exhausted = true;
          break;
        }
        for (int j = 0; j < r.length; j++) {
          parents.push_back(id);
          tree[id].first = tree.size();
          tree[id].count = 1;
          id = tree.size();
          tree.push_back(Node{.move = r.forced[j]});
        }
        expanded += r.length;
        auto &n = tree[id];
        if (r.count <= 0) {
          n.proof = r.count ? infinity : 0;
          n.disproof = r.count ? 0 : infinity;
          continue;
        }
        if (tree.size() + r.count > budget) {
          exhausted = true;
          break;
        }
        n.first = tree.size();
        n.count = r.count;
        n.disproof = r.count;
        if (r.count > 64) {
          for (int j = 0; j < r.length; j++)
            boards[i] = boards[i].after(r.forced[j]);
          Position p{};
          p.side = boards[i].turn;
          p.ep = boards[i].ep;
          for (int k = 1; k <= 6; k++)
            for (Bits mask = boards[i].pieces[k]; mask; mask &= mask - 1)
              p.squares[low(mask)] =
                  k | ((boards[i].side[1] & bit(low(mask))) ? 8 : 0);
          auto full = legal(p);
          if (full.count != r.count)
            throw std::runtime_error("move count mismatch");
          for (int j = 0; j < full.count; j++)
            tree.push_back(Node{.move = full.items[j]});
        } else
          for (int j = 0; j < r.count; j++)
            tree.push_back(Node{.move = r.moves[j]});
      }
      for (auto it = parents.rbegin(); it != parents.rend(); ++it)
        propagate(tree.data(), *it);
    }
  }
};
inline bool same(Move a, Move b) {
  return a.from == b.from && a.to == b.to && a.promotion == b.promotion;
}
struct DrawRisk {};
struct Verifier {
  std::span<const Node> tree;
  std::vector<Position> path;
  size_t checked = 0;
  // Replay with the independent square-array implementation.
  void check(unsigned id, Position p, int clock, std::ostream &out) {
    if (id >= tree.size())
      throw std::runtime_error("missing proof node");
    const auto &n = tree[id];
    if (n.count && (n.first > tree.size() || n.count > tree.size() - n.first))
      throw std::runtime_error("invalid proof range");
    bool win = !n.proof;
#ifdef LEAF_CACHE
    if (!n.count && n.first) {
      if (!n.solved() || !appendLeaf(n.first-1, p, clock, path, win, out))
        throw DrawRisk{};
      return;
    }
#endif
    auto list = legal(p);
    bool enemy = false;
    for (auto pc : p.squares)
      if (pc && color(pc) != p.side)
        enemy = true;
    bool terminal = !enemy || !list.count;
    if (!n.solved() || (terminal && win != enemy))
      throw std::runtime_error("invalid terminal outcome");
    if (!terminal) {
      // At 99 a player may claim by announcing a non-zeroing move.
      if (clock >= 99)
        throw DrawRisk{};
      for (auto &prev : path)
        if (prev.side == p.side &&
            std::equal(p.squares, p.squares + 64, prev.squares))
          throw DrawRisk{};
    }
    ++checked;
    path.push_back(p);
    out << "{\"outcome\":\"" << (win ? "win" : "loss") << "\",\"children\":[";
    int seen = 0;
    for (unsigned i = n.first; i < n.first + n.count; i++) {
      auto &child = tree[i];
      if (win && child.disproof)
        continue;
      Move m = child.move;
      int j = 0;
      while (j < list.count && !same(m, list.items[j]))
        ++j;
      if (terminal || j == list.count || (!win && child.proof))
        throw std::runtime_error("invalid proof edge");
      list.items[j] = list.items[--list.count];
      if (seen++)
        out << ',';
      out << "{\"move\":\"" << char('a' + m.from % 8) << char('1' + m.from / 8)
          << char('a' + m.to % 8) << char('1' + m.to / 8);
      if (m.promotion)
        out << " pnbrqk"[m.promotion];
      out << "\",\"proof\":";
      check(i, play(p, m),
            kind(p.squares[m.from]) == Pawn || p.squares[m.to] ? 0 : clock + 1,
            out);
      out << '}';
      if (win)
        break;
    }
    if (!terminal && (win ? seen != 1 : list.count != 0))
      throw std::runtime_error("missing reply");
    out << "]}";
    path.pop_back();
  }
};
inline void prove(Position root, unsigned budget, int batch,
                  const std::string &mode, int clock, unsigned burst = 0) {
  using Clock = std::chrono::steady_clock;
  auto start = Clock::now();
  Result result{};
  std::ostringstream certificate;
  size_t checked = 0;
  auto solved = start;
  if (mode == "pressure") {
    // Diversify the cost assigned to open leaves. Each search owns its
    // arena and transposition table. The first replayed proof stops peers.
    struct Plan {
      unsigned policy, scale, slack;
    };
    static constexpr Plan plans[] = {
        {3, 6, 0}, {4, 8, 2}, {3, 8, 0}, {6, 10, 2}, {4, 10, 0},
        {3, 2, 2}, {4, 4, 2}, {0, 1, 0}, {3, 10, 0}, {2, 4, 2}};
    int n = std::min<unsigned>(
        {unsigned(batch), budget, unsigned(std::size(plans))});
#ifndef _OPENMP
    n = 1;
#endif
    static std::vector<Pressure> workers;
    workers.resize(n);
    std::atomic<int> winner{-1};
#ifdef _OPENMP
#pragma omp parallel for schedule(static, 1) num_threads(n)
#endif
    for (int i = 0; i < n; i++) {
      auto &w = workers[i];
      auto plan = plans[i];
      w.winner = &winner;
      w.solve(Board(root), budget / n + unsigned(i < int(budget % n)),
              plan.scale, plan.slack, plan.policy);
      w.winner = nullptr;
      if (!w.storage[0].solved())
        continue;
      auto found = Clock::now();
      Verifier v{{w.storage.get(), w.used}};
      std::ostringstream json;
      try {
        v.check(0, root, clock, json);
      } catch (const DrawRisk &) {
        continue;
      }
      int expected = -1;
      if (winner.compare_exchange_strong(expected, i)) {
        certificate = std::move(json);
        checked = v.checked;
        solved = found;
      }
    }
    for (auto &w : workers) {
      result.expanded += w.worker.expanded;
      result.hits += w.worker.hits;
      result.stored += w.used;
    }
    if (!checked)
      solved = Clock::now();
  } else if (mode == "dfpn") {
    static Dfpn engine;
    engine.solve(Board(root), budget, batch);
    result = {engine.storage.get(), 1, std::min(budget, engine.used.load()), 0};
    for (auto &worker : engine.workers) {
      result.expanded += worker.expanded;
      result.hits += worker.hits;
    }
  }
#ifdef ENABLE_CUDA
  else if (auto device = backend(mode); device != Backend::host)
    result = device_solve(Board(root), budget, device, batch, burst);
#endif
  else {
    static Search search;
    search.tree.clear();
    search.exhausted = false;
    search.expanded = 0;
    search.solve(Board(root), budget, batch, mode == "gpu");
    result = {search.tree.data(), search.expanded, search.tree.size(), 0};
  }
  if (mode != "pressure") {
    solved = Clock::now();
    Verifier verifier{
        {result.tree, result.entries ? result.entries : result.stored}};
    if (result.tree[0].solved()) {
      try {
        verifier.check(0, root, clock, certificate);
      } catch (DrawRisk &) {
        verifier.checked = 0;
        certificate.str("");
      }
    }
    checked = verifier.checked;
  }
  if (!checked)
    certificate << "{\"outcome\":\"unknown\"}";
  auto end = Clock::now();
  std::cerr << "expanded=" << result.expanded << " stored=" << result.stored
            << " verified=" << checked << " search_us="
            << std::chrono::duration<double, std::micro>(solved - start).count()
            << " total_us="
            << std::chrono::duration<double, std::micro>(end - start).count()
            << " hits=" << result.hits;
  if (std::getenv("ANTI_PROFILE"))
    std::cerr << " batches=" << result.batches << " levels=" << result.levels
              << " tasks=" << result.tasks;
  std::cerr << "\n";
  std::cout << certificate.view() << '\n' << std::flush;
}
} // namespace anti

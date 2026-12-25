#include "proof.hpp"
#include "fen.hpp"

using namespace anti;

int main() {
  // White must capture the last black pawn. The king is an ordinary target.
  Position p;
  p.squares[0] = King;
  p.squares[8] = Pawn | 8;
  Search search;
  search.solve(Board(p), 100, 8, false);
  std::ostringstream certificate;
  Verifier verifier{search.tree};
  verifier.check(0, p, 0, certificate);
  if (search.tree[0].disproof || verifier.checked != 2)
    return 1;

  // Reuse the same arena across policies and shrinking budgets. An
  // exhausted search cannot rediscover a win from a previous generation.
  Pressure race;
  for (unsigned policy = 0; policy <= 6; ++policy) {
    race.solve(Board(p), 128, 8, 2, policy);
    Verifier replay{{race.storage.get(), race.used}};
    std::ostringstream json;
    replay.check(0, p, 0, json);
    if (race.storage[0].disproof || replay.checked != 2)
      return 1;
    race.solve(Board(p), 1, 8, 0, policy);
    if (race.storage[0].solved() || race.used != 1)
      return 1;
  }

  // A fabricated loss that omits a second mandatory capture must fail.
  p.squares[1] = King | 8;
  try {
    Verifier incomplete{search.tree};
    incomplete.check(0, p, 0, certificate);
    return 1;
  } catch (const std::runtime_error &) {
  }

  // A wide antichess position can exceed the 64-move fast path.
  Position wide;
  for (int square : {2, 16, 33, 50, 57, 58})
    wide.squares[square] = Queen;
  wide.squares[27] = King | 8;
  MoveBuffer<MaxMoves> full;
  expand(Board(wide), tables, full);
  if (full.count <= 64 || full.count != legal(wide).count)
    return 1;

  // A horizon child can leave its parent with infinite proof and finite
  // disproof. Retrying such a parent cannot select a child.
  Dfpn dfpn;
  dfpn.solve(Board(wide), 2, 1);
  Worker worker;
  worker.reset();
  dfpn.storage[0] = Node{.first = 1, .proof = infinity, .count = 1};
  dfpn.storage[1] = Node{.disproof = infinity};
  dfpn.visit(worker, 0, Board(wide), infinity, 2, 1);
  if (dfpn.storage[0].disproof != infinity || dfpn.storage[0].solved())
    return 1;

  Position promotion;
  promotion.squares[48] = Pawn;
  promotion.squares[63] = King | 8;
  Expansion moves;
  expand(Board(promotion), tables, moves);
  if (moves.count != 5 || moves.moves[4].promotion != King)
    return 1;

  Position ep;
  ep.squares[36] = Pawn;
  ep.squares[35] = Pawn | 8;
  ep.ep = 43;
  expand(Board(ep), tables, moves);
  if (moves.count != 1 || moves.moves[0].to != ep.ep ||
      Board(ep).after(moves.moves[0]).side[1])
    return 1;

  // 1.d3 g5 forces Bxg5. The sacrifice hint must preserve forced replies.
  Position offered =
      parse("rnbqkbnr/pppppp1p/8/6p1/8/3P4/PPP1PPPP/RNBQKBNR w - g6 0 2");
  MoveBuffer<MaxMoves> forced;
  expand(Board(offered), tables, forced);
  Dfpn::prioritize(Board(offered), forced);
  if (forced.count != 1 || forced.moves[0].from != 2 ||
      forced.moves[0].to != 38)
    return 1;
  race.solve(Board(wide), full.count + 1, 6, 0, 3);
  if (race.storage[0].count != full.count ||
      race.used != unsigned(full.count + 1))
    return 1;

  Position blocked;
  blocked.squares[48] = Pawn;
  blocked.squares[56] = Pawn | 8;
  Search stalemate;
  stalemate.solve(Board(blocked), 2, 1, false);
  if (stalemate.tree[0].proof)
    return 1;
}

// Optional restriction on the prover's quiet moves only. Keep all offers
// and at least width candidates. The generator enumerates in reverse.
// No conclusion can be drawn from a failure in this restricted search.
inline void offersFirst(const Board &b, MoveBuffer<MaxMoves> &moves,
                        unsigned target, unsigned width) {
  if (!width || unsigned(b.turn) != target || moves.count <= int(width) ||
      moves.count > MaxMoves)
    return;
  const auto first = moves.moves[0];
  if ((b.side[1-b.turn] & bit(first.to)) ||
      (b.ep == first.to && (b.pieces[Pawn] & bit(first.from))))
    return;
  Bits attacked = offerTargets(b, tables);
  int start = moves.count;
  for (int i = moves.count - 1; i >= 0; --i) {
    if (attacked & bit(moves.moves[i].to))
      std::swap(moves.moves[--start], moves.moves[i]);
  }
  int drop = std::min(start, moves.count - int(width));
  for (int i = drop; i < moves.count; ++i)
    moves.moves[i-drop] = moves.moves[i];
  moves.count -= drop;
}

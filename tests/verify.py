"""Independently validate a finite win/loss strategy using python-chess."""
import argparse
import json
import chess.variant

parser = argparse.ArgumentParser()
parser.add_argument("fen")
parser.add_argument("certificate")
args = parser.parse_args()

def verify(board, proof):
    outcome = proof["outcome"]
    children = proof["children"]
    legal = {move.uci(): move for move in board.legal_moves}
    if board.is_variant_win() or board.is_variant_loss():
        assert not children
        assert outcome == ("win" if board.is_variant_win() else "loss")
        return 1
    assert not board.is_game_over(claim_draw=True), "proof crosses a draw"
    assert outcome in ("win", "loss")
    moves = [child["move"] for child in children]
    assert len(moves) == len(set(moves))
    if outcome == "win":
        assert len(moves) == 1 and moves[0] in legal
    else:
        assert set(moves) == set(legal)
    count = 1
    for child in children:
        assert child["proof"]["outcome"] == ("loss" if outcome == "win" else "win")
        board.push(legal[child["move"]])
        count += verify(board, child["proof"])
        board.pop()
    return count

with open(args.certificate) as source:
    proof = json.load(source)
print(f"Verified {proof['outcome']} certificate: {verify(chess.variant.AntichessBoard(args.fen), proof)} nodes")

"""Compare complete move sets with python-chess on reproducible random games."""
import argparse
import random
import subprocess
import chess.variant

parser = argparse.ArgumentParser()
parser.add_argument("engine")
parser.add_argument("--mode", default="cpu", choices=["cpu", "gpu"])
parser.add_argument("--positions", type=int, default=10000)
args = parser.parse_args()
rng = random.Random(42)
board = chess.variant.AntichessBoard()
positions = []
expected = []
while len(positions) < args.positions:
    moves = list(board.legal_moves)
    positions.append(board.fen(en_passant="fen"))
    expected.append(sorted(move.uci() for move in moves))
    if not moves or board.is_variant_end():
        board.reset()
    else:
        board.push(rng.choice(moves))
result = subprocess.run([args.engine, args.mode], input="\n".join(positions)+"\n",
                        text=True, stdout=subprocess.PIPE, check=True)
actual = result.stdout.splitlines()
assert len(actual) == len(expected), (len(actual), len(expected))
for fen, want, got in zip(positions, expected, actual):
    assert want == got.split(), (fen, want, got)
print(f"Verified {len(expected)} positions against python-chess")

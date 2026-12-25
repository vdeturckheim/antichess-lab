"""Replay published examples with python-chess outside the solver."""
import csv
import json
import pathlib
import subprocess
import sys

import chess.variant

engine, directory = sys.argv[1:]
with (pathlib.Path(directory) / "atlas.csv").open() as source:
    rows = list(csv.DictReader(source))

cases = []
for row in rows:
    position, turn, *_ = row["fen"].split()
    cases.append((row, row["fen"]))
    cases.append((row, f"{position.swapcase()} {'w' if turn == 'b' else 'b'} - - 0 1"))

def probe(fens):
    result = subprocess.run([engine, "probe", directory],
                            input="".join(fen + "\n" for fen in fens),
                            capture_output=True, text=True, check=True)
    return [json.loads(line) for line in result.stdout.splitlines()]

results = probe(fen for _, fen in cases)
assert len(results) == len(cases)
for (row, fen), result in zip(cases, results):
    board = chess.variant.AntichessBoard(fen)
    assert result["outcome"] == row["example_result"], fen
    assert len(result["line"]) == result["plies"] == int(row["max_plies"]), fen
    for move in result["line"]:
        assert not board.is_game_over(claim_draw=True), (fen, move)
        board.push_uci(move)
    outcome = board.outcome()
    assert outcome is not None and outcome.winner is not None, fen
    assert (outcome.winner == (fen.split()[1] == "w")) == (result["outcome"] == "win")
print(f"Replayed {len(results)} lines including reversed colors")

if len(rows) == 150:
    draw, loss = probe(["8/8/8/8/8/8/8/Bb6 w - - 0 1",
                        "8/8/8/8/8/8/8/Kk6 w - - 0 1"])
    assert draw == {"outcome": "draw", "plies": None, "line": []}
    assert loss == {"outcome": "loss", "plies": 1, "line": ["a1b1"]}

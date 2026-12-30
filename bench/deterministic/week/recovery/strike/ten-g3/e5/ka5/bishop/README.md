# Why 20...Rd2 fails

In the [17.g4 branch](../) of 1.c4 Nc6 2.Qc2, Black tried to sacrifice the rook with **20...Rd2**. White must capture. **21.Rxd2 loses, but 21.Bxd2 wins.** The difference between the two captures invalidates the proposed Black strategy in this line. It leaves Black free to choose a different twentieth move.

The [combined White strategy](strategy.zst) starts at 20...Rd2. Both independent verifiers agreed on [11,511,910 states and 7,104,791 White decisions](verify.tsv). The longest continuation is 234 plies. The history before the starting position matters for repetition and the draw clock. Only the history in the result file is claimed here.

| Black moves after 21.Bxd2 | Count | Evidence |
|---|---:|---|
| Original replies | 13 | [Earlier trees](../counters.tsv) |
| h5 and h6 | 2 | [Same position after en passant or ordinary capture](../next/) |
| Nh8 | 1 | [Knight retreat](../nh8/) |
| Ne7 | 1 | [22.g6](../knight-ends/) |
| Nf4 | 1 | [22.Bxf4 exf4 23.Kc5](../nf4-study/) |

## Independent replay

Run from the repository root on Linux with Bash and Zstandard. Verification uses explicit moves only. A replay starts from the initial position, enforces mandatory captures, checks every legal Black reply and rejects unsafe cycles or draw clocks.

```sh
week=bench/deterministic/week
k=$week/recovery/strike/ten-g3/e5/ka5
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$k/bishop/replay.sh" "$t/white" "$t/verified"
```

## Rebuild from individual branches

```sh
bash "$k/bishop/join.sh" "$t/white" "$t/rebuild"
cmp "$k/bishop/verify.tsv" "$t/rebuild/verify.tsv"
zstd -qdc "$k/bishop/strategy.zst" |cmp - "$t/rebuild/candidate/1.dag"
```

The join tool pools move choices by board. It follows a proposed White move and expands all Black replies until the game ends. Reusing a move under a new prefix requires another independent replay. The [join](join.time) took 83.24 seconds, the [array verifier](verify.time) 13.04 seconds and the [bitboard verifier](verifybits.time) 58.81 seconds on one Linux GB10 host. The second field of each timing record is peak RSS in KiB. Search time is excluded.

[Upstream preparation](upstream.sh) handles the corresponding cluster checkpoint. It confirms the old assignment and replays the proof before requesting a controlled stop. After the previous supervisor releases the lock, it snapshots the checked SQLite book into a new working directory and validates the copy. The new target is Black's choice after 19.g5. The original checkpoint remains available.

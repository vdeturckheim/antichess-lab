# Refuting 12.Kc2 after 11...Kd8

Black wins with **12...g5** after 1.c4 b5 2.cxb5 e6 3.Nc3 d5 4.Nxd5 Qxd5 5.Qc2 Qxd2 6.Kxd2 Ne7 7.Qxc7 Nbd7 8.Qxa7 Rxa7 9.b4 Rxa2 10.Rxa2 Ba6 11.bxa6 Kd8 12.Kc2. This excludes one White plan. The 11...Kd8 position requires a separate result.

Run this directory's `verify.sh` from the repository root. The array-board checker replays every White reply, with a root halfmove clock of two. The strategy represents 4,086 expanded tree nodes, 2,688 distinct positions and 991 Black choices. The longest path has 24 plies and the maximum quiet span is two.

The search used no imported strategies or table probes. From the repository root on Linux ARM64, regenerate a candidate with the following commands.

```bash
w=$(mktemp -d)
c++ -O3 -std=c++23 -mcpu=native -DHARD_SEED -DHARD_CLOSED -DHARD_FREEZE \
  bench/hard-search/discount.cpp -o "$w/discount"
fen="3k1b1r/3nnppp/P3p3/8/1P6/8/R1K1PPPP/2B2BNR b - - 2 12"
unset POOL
DAG_ONLY=1 DAG_OUT="$w/kc2.dag" REPACK=1 RESET_LAYER=1 MOVE_ORDER=121 \
  TARGET_COLOR=black CLOSED_BITS=19 DISCOUNT=2 BLACK_DEPTH=24 \
  "$w/discount" 12000000 21 6 2 "$w/out.json" <<<"$fen"
c++ -O3 -std=c++23 bench/hard-search/check-dag.cpp -o "$w/check"
"$w/check" "$fen" "$w/kc2.dag"
```

DAG-only mode suppresses the internal JSON export and can report rejected. The independent replay of the actual DAG is the acceptance test.

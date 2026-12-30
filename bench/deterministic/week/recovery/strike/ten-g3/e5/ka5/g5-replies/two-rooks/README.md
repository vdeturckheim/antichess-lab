# Two White wins against rook moves

From the [shared position](../) after 19.g5, the certificates begin with **19...Rd3 20.Bb2 Rxa3 21.Bxe5** and **19...Rd4 20.exd4 exd4 21.c5**. Each certificate covers every legal Black response after its respective nineteenth move.

| Defense | Checked states | White choices | Maximum plies | Completion | Mailbox replay | Bitboard replay |
|---|---:|---:|---:|---:|---:|---:|
| [Rd3](d8d3/) | 7,003,263 | 4,449,747 | 194 | 130.42 s | 8.25 s | 33.62 s |
| [Rd4](d8d4/) | 7,548,492 | 4,700,877 | 216 | 105.82 s | 8.05 s | 37.52 s |

The timings are individual runs on shared Linux GB10 machines starting with the saved plan. They exclude exploratory search. Each `.time` file gives elapsed seconds and peak resident KiB. The third column of `verify.tsv` counts visits if the proof is unfolded into a tree, including repeated subtrees.

Shared CPU DFPN produced move proposals. A [selector](../../nf4-study/rooks/deriveall.cpp) combined those choices across matching positions until each unresolved exit had at most four pieces. Local tables guided completion. Each checker independently follows the resulting move stream from the full prefix without access to tables.

The `probes.tsv` files record selected trials. Fields are label, slot cap, profile, scale, split depth, history, proof and disproof numbers, expansions, slots, hits, reused, solved and deferred counts. The ordered proposals in `donors.zst` are the inputs for rebuilding the final plans.

## Replay on Linux

```sh
week=bench/deterministic/week
d=$week/recovery/strike/ten-g3/e5/ka5/g5-replies/two-rooks
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$d/replay.sh" "$t/white" "$t/verified"
```

To also reconstruct the candidate plans from the donors and compare them byte for byte, run

```sh
PILOT_CACHE=1 bash "$week/recovery/strike/ten-g3/pilot/build.sh" "$t/pilot"
bash "$d/../../nf4-study/rooks/build-derive.sh" "$t/pilot" "$t/derive"
bash "$d/replay.sh" "$t/white" "$t/rebuilt" "$t/derive"
```

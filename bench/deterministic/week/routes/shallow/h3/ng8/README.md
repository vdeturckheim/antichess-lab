# Only 9...Kd7 can still win in the 6.h3 plan

**9...Ng8 loses to 10.Rxe8.** The [strategy](win.zst) covers all 11 Black replies. Two independent rule engines [accepted the proof](results) from each of two histories, checking 7,864,786 distinct states, 4,940,343 White decisions and a maximum depth of 198 plies. The two roots share a position and strategy.

Together with the [first nine wins](../) and [two other knight moves](../knights/), this eliminates 12 of 13 Black replies to 9.Rxa8. The only remaining move **9...Kd7** could win, lose or draw. The result applies to the specified plan after 3.Qa4. It leaves 3.Qa4 and 1.c4 unresolved.

## Two routes to the same rook capture

```text
1.c4 b5 2.cxb5 d6 3.Qa4 Nc6 4.bxc6 Nh6 5.Qxa7 Rxa7

6.h3 Bxh3 7.Rxh3 Rxa2 8.Rxa2 Qa8 9.Rxa8 Ng8 10.Rxe8
6.h3 Rxa2 7.Rxa2 Bxh3 8.Rxh3 Qa8 9.Rxa8 Ng8 10.Rxe8

After 9.Rxa8              After 9...Ng8             After 10.Rxe8

8  R . . . k b . r        8  R . . . k b n r        8  . . . . R b n r
7  . . p . p p p p        7  . . p . p p p p        7  . . p . p p p p
6  . . P p . . . n        6  . . P p . . . .        6  . . P p . . . .
5  . . . . . . . .        5  . . . . . . . .        5  . . . . . . . .
4  . . . . . . . .        4  . . . . . . . .        4  . . . . . . . .
3  . . . . . . . R        3  . . . . . . . R        3  . . . . . . . R
2  . P . P P P P .        2  . P . P P P P .        2  . P . P P P P .
1  . N B . K B N .        1  . N B . K B N .        1  . N B . K B N .
   a b c d e f g h           a b c d e f g h           a b c d e f g h
```

White must capture after 9...Ng8. The rook on h3 can take h7, or the rook on a8 can take the king. The latter wins. A king is an ordinary piece in antichess, so play continues.

## How the proof was found

A direct [155 million slot search](failed.tsv) at 9...Ng8 finished with proof number 226 and no certificate. We split the two captures into their respective Black replies. A [single CUDA batch](batch.tsv) covered twelve histories, including 10.Rxh7 Rxh7, which stayed open. Six [short trees](short) settled Black's d5, e6, e5, f5, g5 and Nf6 replies to 10.Rxe8. The [trace](trace.tsv) lists the keys, proof numbers, disproof numbers, expansions, signed results and budget. Zero as a result means unknown.

The other five replies needed separate CPU searches across all four GB10 systems. We tried more than one profile, kept successful four-piece plans, then continued them through terminal positions. Tablebases guided discovery. The final certificate contains move decisions and requires no tablebases.

| Black reply | Profile and scale | States before merging |
|---|---|---:|
| 10...Nh6 | 14 and 0 | 717,579 |
| 10...f6 | 13 and 4 | 4,916,798 |
| 10...g6 | 14 and 0 | 3,154,906 |
| 10...h5 | 13 and 4 | 4,583,596 |
| 10...h6 | 14 and 0 | 4,754,658 |

[Component signatures](parts) describe the successful graphs. The [completion log](completion.tsv) gives their budgets, search counters, elapsed and user seconds and peak KiB. The [failed runs](failed.tsv) are a subset of capped attempts on one worker. The suffix h6g8 refers to the parent. All other suffixes follow 10.Rxe8. These logs omit unsuccessful work on the other workers. They cannot establish a CPU or GPU speedup.

Joining the six trees and five graphs [took 45.71 s](join.time). Shared positions allow the final strategy to use fewer distinct states than the sum of its parts. Both histories passed the [array](verify.time) and [bitboard](verifybits.time) checks. Timing files give elapsed and user seconds, peak KiB and exit status.

## Verify from the repository root

On Linux, use C++23, Bash and zstd. The [decoder](../../../../recovery/strike/ten-g3/pilot/ranks.cpp) restores the selected moves. Each verifier regenerates all legal opponent replies. The [timed replay](replay.time) includes compiling the decoder. The first two replay commands below also check the eleven earlier wins.

```bash
w=bench/deterministic/week
h=$w/routes/shallow/h3
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/week"
bash "$w/recovery/pawn/nh4/build.sh" "$t/week" "$t/white"
bash "$w/bridge/forward/build.sh" "$t/forward"
mkdir "$t/fast"
ln -s "$t/white/join" "$t/white/verify" "$t/forward/verifybits" "$t/fast/"
bash "$h/replay.sh" "$t/week" "$t/fast" "$t/base"
bash "$h/knights/replay.sh" "$t/week" "$t/fast" "$t/knights"
bash "$h/ng8/replay.sh" "$t/week" "$t/fast" "$t/ng8"
```

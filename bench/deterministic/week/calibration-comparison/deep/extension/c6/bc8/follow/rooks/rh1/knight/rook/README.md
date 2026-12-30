# Four rook offers settle 32.Rh1

**Black wins after 32.Rh1 Nf3** in the [31...Ng5 line](../) of **1.c4 c6**. The [new certificate](strategy.zst) covers all 19 legal White moves. Black can therefore answer 32.Rh1 with 32...Nf3. Combined with the earlier fifteen replies, this establishes at least **16 of 19** after 31...Ng5. This package leaves 32.Kd3, 32.Rh2 and 32.Rh3 to other searches.

The exact opening history starts at the [second rook recapture](../../../../rh4/rooks), then continues **27...Rg8 28.Rg4 Rxg4 29.a4 Rxa4 30.Rh1 Rh4 31.Rxh4 Ng5 32.Rh1 Nf3**.

```text
After 32...Nf3              After the four offers, 34.Kd2 Nf3

8  . . k . . . . .          8  . . k . . . . .
7  . . . . p p . .          7  . . . . p p . .
6  . . . . . . . .          6  . . . . . . . .
5  . . . . . . . P          5  . . . . . . . P
4  . . . . . . . .          4  . . . . . . . .
3  . . K . . n p .          3  . . . . . n p .
2  . . . . . . . .          2  . . . K . . . .
1  . . . . . . . R          1  . . . . . . . .
   a b c d e f g h             a b c d e f g h
   White to move               White to move
```

## Finding the four missing answers

The [earlier finite search](../verified.tsv) covered fifteen moves. On each of the remaining four, White offers the rook to the knight on f3. Black must accept with the knight on e1, g1 and h4. On h2 Black can also capture with the g3 pawn. The knight capture suffices.

| Offer and reply | Pilot expansions | Pilot time | Checked states | Longest line in plies |
|---|---:|---:|---:|---:|
| 33.Re1 Nxe1 | 4,226,477 | 5.12 s | 2,366,513 | 181 |
| 33.Rg1 Nxg1 | 21,602,717 | 22.72 s | 3,637,410 | 187 |
| 33.Rh2 Nxh2 | 7,942,384 | 8.57 s | 2,354,734 | 167 |
| 33.Rh4 Nxh4 | 11,392,034 | 7.85 s | 1,847,042 | 167 |

Each [pilot](search.tsv) used profile 14, scale zero, 103 million slots, a four-piece exit and pruning through six pieces. Each proposed exit was expanded to a terminal result. The final proof contains no tablebase references.

The [completion passes](passes.tsv) tried reset depths 6, 28 and 99, retaining the move stream between passes. The number of unfinished decisions can grow as more of the tree becomes reachable. After 33.Rg1 Nxg1 it went from five to 281 before reaching zero. The four pilot runs used 44.26 seconds in total. Completion and both checks of each child used another 273.36 seconds. These are summed elapsed times on one low-priority GB10 CPU thread with concurrent workloads.

## Sharing verified work

After any of the four captures, **34.Kd2 Nf3** leads to the same board and clock. This shortcut depends on compulsory captures. For instance, **33.Re1 Nxe1 34.Kd3** forces **34...Nxd3** and precludes the return to f3.

The assembler uses full board identities and chooses among verified moves by remaining height. It then writes a fresh strategy from the complete parent history. Both an array engine and a bitboard engine independently check the resulting stream. They check every White choice, cycles and draw limits.

The four new proofs separately contain 10,205,699 states. The combined [parent](sign) includes all nineteen replies in **3,739,586 states**, with 2,410,740 Black choices and maximum height 187. The parent has 63.36% fewer states than the sum of the four new children alone. This measures the reduction in the recorded strategy. It does not measure search speed. Assembly and dual verification took 63.14 seconds at 1,157,376 KiB peak RSS.

## Replay

Run on Linux from the checkout root. No external tables or network access are required for proof replay. The compressed strategy occupies 2,967,562 bytes. Offline replay took 34.00 seconds at 1,041,600 KiB peak RSS.

```bash
w=bench/deterministic/week
d=$w/calibration-comparison/deep/extension/c6/bc8/follow/rooks/rh1/knight/rook
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/week"
bash "$d/replay.sh" "$t/week" "$t/replay"
```

## Optional regeneration

Set `WDL` to colon-separated absolute paths to local antichess table directories. The scripts compare the four new child results, merge them with the fifteen earlier finite trees, verify the parent and require byte-for-byte agreement with the archive. Table availability can affect discovery. Omit `FRESH=1` to use the saved plans.

```bash
p=$w/recovery/strike/ten-g3/pilot
bash "$p/build.sh" "$t/pilot"
mkdir "$t/children"
for name in g1 h4 e1 h2;do
    FRESH=1 bash "$d/regenerate.sh" "$t/pilot" "$name" "$t/children/$name"
done
bash "$d/join.sh" "$t/week" "$t/children" "$t/parent"
```

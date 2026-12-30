# Separating the replies after 31...Ng5

In the [30.Rh1 line](../) the rook sacrifice **30...Rh4** forces **31.Rxh4**. Black plays **31...Ng5**. Independent replay now establishes Black wins after **15 of 19** White moves at this point. This leaves four candidates for White.

| White move | Black reply examined | Next White moves proved losing | Still open in these trees |
|---|---|---:|---|
| 32.Kd3 | Kd7 | 17/19 | Rh2, Rh3 |
| 32.Rh1 | Nf3 | 15/19 | Re1, Rg1, Rh2, Rh4 |
| 32.Rh2 | gxh2 | 2/9 | Kb2, Kb3, Kb4, Kc2, Kc4, Kd2, h6 |
| 32.Rh3 | Nxh3 | 1/9 | Kb2, Kb3, Kb4, Kc2, Kc4, Kd2, Kd3, h6 |

```text
After 31...Ng5              After 32.Kd3 Kd7            After 32.Rh1 Nf3

8  . . k . . . . .          8  . . . . . . . .          8  . . k . . . . .
7  . . . . p p . .          7  . . . k p p . .          7  . . . . p p . .
6  . . . . . . . .          6  . . . . . . . .          6  . . . . . . . .
5  . . . . . . n P          5  . . . . . . n P          5  . . . . . . . P
4  . . . . . . . R          4  . . . . . . . R          4  . . . . . . . .
3  . . K . . . p .          3  . . . K . . p .          3  . . K . . n p .
2  . . . . . . . .          2  . . . . . . . .          2  . . . . . . . .
1  . . . . . . . .          1  . . . . . . . .          1  . . . . . . . R
   a b c d e f g h             a b c d e f g h             a b c d e f g h
   White to move               White to move               White to move
```

## Why split the pilot?

The first pass of the [six-piece guide](../guide.sh) used its full 135 million steps at reset depth six. It stopped after 529.37 seconds at 5,492,928 KiB peak RSS, still exploring 32.Kd3. Its saved 89,139,333-byte prefix contains 17,817,173 proposed decisions or missing-move markers. The prefix has no evidentiary weight.

Eleven separate finite searches with **no tablebase** expanded 144,138,643 nodes in 30.53 summed search seconds. The first covered fourteen White choices immediately. With its own budget, **32.Re4 Nxe4** yielded a 590,012-node Black win. At the next level, **32.Rh1 Nf3 33.Kd4 Nxd4** added 6,261 nodes to the evidence. The [54 checked trees](verified.tsv) total 601,259 nodes. The sign records the winner relative to the side to move. The two negative rows start after Black's reply, so both also prove Black wins.

The [raw search rows](search.tsv) use UCI suffixes starting after 30.Rh1. The [gaps](gaps) retain each search's original open histories. A later row can resolve an earlier gap. The replay checks coverage against the legal moves after accounting for these two new proofs.

## Replay and regeneration

```bash
w=bench/deterministic/week
d=$w/calibration-comparison/deep/extension/c6/bc8/follow/rooks/rh1/knight
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/week"
bash "$d/replay.sh" "$t/week" "$t/replay"
bash "$w/alternatives/d5/build.sh" "$t/week/jobs" "$t/tools"
bash "$d/discover.sh" "$t/tools/split" "$t/screen"
```

Discovery requires exact agreement with the measured expansion counts, open histories and tree bytes. Neither command needs the pilot, external endgame tables or a network.

A serial regeneration took 32.98 seconds and 1,272,320 KiB peak RSS. Repeating the parent screen took 8.89 seconds and 427,520 KiB peak RSS. Both matched all recorded counts and proof bytes.

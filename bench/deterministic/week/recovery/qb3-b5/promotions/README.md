# Which promotion stops Black after 5.a4?

After **1.c4 Nc6 2.Qb3 b5 3.Qxb5 Nb4 4.Qxd7 Kxd7 5.a4 Nd5 6.cxd5 Kc6 7.dxc6 Qxd2 8.Kxd2 Bb7 9.cxb7**, Black has 18 moves. We tested the 15 that force White to capture and promote. The three rook moves Rb8, Rd8 and Re8 allow quiet choices and were excluded. Each included move gives White five options, including promotion to a non-royal king.

**No move in this test has all five wins.** Each of the following requires just one further Black win in the chosen line.

| Black move | White promotion still unresolved |
|---|---|
| 9...e5 | 10.bxa8=B |
| 9...e6 | 10.bxa8=B |
| 9...g5 | 10.bxa8=B |
| 9...g6 | 10.bxa8=B |
| 9...Nf6 | 10.bxa8=Q |

The first CUDA pass verified Black wins in 45 of 75 promotion histories. The other 30 remained unresolved. A second screen of 6,644 two-ply continuations and a selective expansion of 30,980 deeper positions produced more checked subtrees, with **zero further promotion outcomes**. CPU splitting of the same 30 parents at 48.2 million slots apiece also produced no additional outcome. This is a local example of the difference between fast move generation and propagation to a decision that matters.

## Reproduce on Linux

Use the [week binaries](../../../) and zstd from the repository root.

```bash
d=bench/deterministic/week/recovery/qb3-b5/promotions
t=$(mktemp -d)
bash "$d/replay.sh" "$week_bin" "$t/check"
```

The output lists each Black move, its count of verified wins and the unresolved promotion letters. The replay rebuilds the legal candidate sets, checks all witnesses using both rule engines, rebuilds the final partial strategies and compares the verified promotion keys to the first CUDA batch. Each rank contains the trees for each stage, raw timing logs, CPU paths and the final manifest. The first input is linked to the [5.a4 strategy](../king/d5.key).

To rerun discovery, use ranks 0 to 3 in separate workspaces with the local GPU service. The second GPU expansion targets Black moves with at most five legal White replies, no verified White win and at most two unknowns. The CPU stage searches each remaining parent with a six-ply split.

```bash
bash "$d/promotion.sh" "$week_bin" "$rank" "$owner" "$t/run"
bash "$d/deeper.sh" "$week_bin" "$owner" "$t/run"
bash "$d/split.sh" "$week_bin" "$t/run"
```

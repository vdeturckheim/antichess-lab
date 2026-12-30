# Three strategy changes after 2.d4

**The opening remains unresolved.** On the [joint strategy](../) we replaced three Black continuations. The new cut leaves **65 open histories and 32 distinct full FENs**, down from 175 and 73. We proved Black wins at 59 of the 66 White replies tested on the replacement lines. All 59 certificates also passed on the other capture order.

An open history is a position where a particular proposed proof still needs work. There is no reason to assume a shallow gap costs the same as a deep one. The changes below bypass 124 old histories by replacing the moves above them. They do not determine the results of those histories or demonstrate a time-to-proof improvement.

## Where the two orders meet

Start **1.c4 Nc6 2.d4 Nxd4 3.Qxd4 g5 4.Bxg5 a6**, then either **5.Qxd7 Kxd7 6.Bxe7 Nxe7** or **5.Bxe7 Nxe7 6.Qxd7 Kxd7**. Both lead to the same position. The old history column counts both orders. The remaining columns describe each order individually.

| White decision | Old histories | Proposed line | Black wins / legal White replies | Still open |
|---|---:|---|---:|---|
| 7.Nd2 | 32 | 7...Rg8 | 21/23 | 8.g3, 8.g4 |
| 7.Kd2 | 48 | 7...Nd5 8.cxd5 Bd6 | 19/23 | 9.Nf3, 9.f4, 9.g3, 9.h3 |
| 7.g4 | 44 | 7...Nd5 8.cxd5 Bd6 | 19/20 | 9.f4 |

After ...Nd5 the c-pawn capture is forced in both cases. The structural audit re-enumerates all moves from 2.d4. We kept the 51 unaffected histories and added seven new ones under each capture order. This leaves 30 distinct boards when we retain the player and en passant field but ignore move clocks.

## How we selected the moves

We found Black decisions above multiple open leaves and enumerated the legal two-ply alternatives. We first searched copies of existing strategy books for wins on the new White replies. We ranked alternatives by how many pending positions they could replace, subtracting the number of replies still needing a witness and skipping moves with a verified White refutation. We searched promising choices on CUDA, including substitutions with many replies. An apparently attractive forced line could still contain a large unresolved subtree.

The [source ledger](sources) records the witnesses retained in the shallow cut. Six came from earlier book entries, 34 from the first GPU pass, 17 from the second, and two from the third. Their trees contain 14,343 nodes before transfer. The original databases are unnecessary for verification. The nine recorded GPU passes are targeted discovery and follow-up samples. The screening, conditioning on known results and differences in budgets prevent a fair CPU versus GPU comparison here.

## Reproduce and continue

On Linux, use the [joint replay instructions](../) through `finish.sh` to generate the `bin`, `source` and `after` directories under `$t`. Then run from the repository root.

```bash
s=bench/deterministic/week/recovery/nd4/advance/joint/switch
bash "$s/replay.sh" "$t/bin" "$t/source" "$t/after" "$t/switched"
DEEP=1 bash "$s/replay.sh" "$t/bin" "$t/source" "$t/after" "$t/deeper"
```

| Output | Histories | Boards | Full FENs | Sibling trees | Replay nodes |
|---|---:|---:|---:|---:|---:|
| Switched | 65 | 30 | 32 | 601 | 727,236 |
| Deeper | 65 | 30 | 32 | 893 | 968,858 |

The deeper cut keeps two of the seven gaps untouched and descends on the other five. It uses 146 additional sibling wins per capture order. Three of the deeper gaps have White to move, so determine the requested sign from each position. The files [holes](holes) and [deeper.holes](deeper.holes) give representative histories.

Each output contains `support` with every verified boundary tree, `gaps` with every unresolved history, `queue` with one representative per full FEN, and a fresh `proof.db` with `result/graph` for continued search. The replay runs both independent proof checkers, the structural audit and a zero-search repair. Tests on Linux rejected an omitted gap, a duplicated gap and a gap overlapping a certified sibling.

### Optional discovery runs

With a [resident GPU service](../../../../../gpu/) at `$owner`, repeat a pass on its original history list. The sample script selects the recorded policy, target color and slot budgets and checks any trees found.

```bash
bash "$s/sample.sh" "$t/bin" "$owner" third "$t/repeat-third"
```

The other pass names are `first`, `second`, `rival`, `hottest`, `close`, `gfive`, `st5` and `st6`. See [logs](logs/) for per-history scores and round measurements. We also reran the third pass independently and obtained the same three wins in the 29-history batch.

The [CPU split diagnostics](logs/dfpn.csv) include unsuccessful searches and partial certificates. To repeat row 7 after 7.Kd2 Nd5 8.cxd5 Bd6 9.f4 Bxf4 10.d6, use a fresh path.

```bash
key=$(sed -n '7p' "$s/logs/dfpn.csv" |cut -d, -f1)
"$t/bin/jobs/split" "$key" black 82000000 14 6 2 "$t/d6.gaps" >"$t/d6.tsv"
"$t/bin/check" <"$t/d6.tsv" >"$t/d6.sign"
"$t/bin/bits" <"$t/d6.tsv" |cmp - "$t/d6.sign"
```

Rows 1–7 used those settings. Rows 8–10 used 106,000,000 slots, profile 13, scale 4, depth 3. Rows 11–12 used 103,000,000 slots, profile 14, scale 6, depth 3. A search that stopped without a witness supplies no verdict.

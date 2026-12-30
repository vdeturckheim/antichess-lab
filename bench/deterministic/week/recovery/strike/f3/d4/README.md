# White can hold against two king moves

**Neither of these Black choices can force a win.** Start with the
[17.f3 line](../README.md) through 17...Rxf3 18.gxf3.

* After **18...Kd6**, White can play **19.f4**. The policy covers all
  of Black's replies, including 19...Rh3 20.Nxh3.
* After **18...Rh3 19.Nxh3 Kd6**, White can play **20.f4**.

The two sequences reach the same placement. The checkers replay them
from their actual histories. A White win or a draw remains possible
in each case. Other Black choices after 18.gxf3 and after 19.Nxh3
remain outside these certificates. The result does not settle 17.f3.

```text
8  . . b . . . . .
7  . . p . . . . .
6  . . . k p . . .
5  . . . . . . . .
4  . . . . . P . .
3  . . . . . . . N
2  . . . P P . . .
1  . . . . K B . .
   a b c d e f g h     Black to move after the transposition
```

## How White handles the missing reply

A search after 18...Kd6 19.f4 produced 33 White wins across two
levels, with one gap after 19...Rh3 20.Nxh3 Ba6 21.d4. The same gap
appears in the reversed order of the king and rook moves.

After **20...Ba6 21.d4**, Black must play **21...Bxe2**. White plays
**22.Bxe2**, leaving nine legal Black replies. Seven give immediate
proof trees for White. Against 22...Kc5 White plays 23.dxc5.
Then 23...c6 also yields a finite White win, and 23...e5 24.fxe5
reaches the first safety policy. Against 22...e5 White plays
23.fxe5 Kxe5 and reaches the second. Each policy prevents Black from
winning, enough to exclude the earlier king move as a winning choice.

| Entry point | Distinct boards | White choices | Black moves checked | White-winning terminals |
|---|---:|---:|---:|---:|
| 18...Kd6 | 21,329 | 11,944 | 22,052 | 1,073 |
| 18...Rh3 19.Nxh3 Kd6 | 17,627 | 10,183 | 19,734 | 782 |
| 20...Ba6 in rook-first order | 11,921 | 7,550 | 15,937 | 159 |
| 22...Kc5 23.dxc5 e5 24.fxe5 | 9,491 | 6,165 | 13,249 | 93 |
| 22...e5 23.fxe5 Kxe5 | 3,966 | 2,428 | 5,069 | 78 |

Counts overlap. `king-first.zst` and `rook-first.zst` are separate
complete White policies in the [one-byte format](../README.md).
Each can be checked independently without a solver, tablebase, or the
other files in this directory except the starting history.

## Replay and reconstruction

Use a C++23 compiler, Bash, GNU coreutils and zstd. At the repository
root, the first run checks every move of both policies, reconstructs
them and verifies the underlying finite wins. The second run repeats
the DFPN searches and compares the trees byte for byte.

```bash
d=bench/deterministic/week/recovery/strike/f3/d4
t=$(mktemp -d)
bash "$d/replay.sh" "$t/replay"
bash "$d/replay.sh" "$t/search" --rerun
```

`root` holds the full history after 20...Ba6 in rook-first order.
`merge.cpp` combines 41 White proof trees (62,344 nodes in
`trees.zst`) with two small safety policies (`kc5.zst` and `e5.zst`).
It indexes choices by board and includes a move only once when branches
meet. Such merging can change subsequent play, so the two independent
verifiers check the **new** policy from each root. They reject any
terminal Black win. Cycles are allowed for non-loss only.

The 33-tree shared DFPN search on a GB10 CPU expanded 22,941,698
positions in 4.85 seconds with 25,700,000 slots. The eight additional
finite trees came from eight searches expanding 6,631,979 positions
in 0.83 summed seconds on a second worker. These times exclude the
earlier exploration, policy discovery, assembly and verification.

### Optional table-guided proposal generation

For a separate attempt to regenerate the two small policies from
antichess WDL tables, use `--rerun` with `WDL` set to the table
directory. The helper uses Cargo and the repository's leaf guide,
or an existing static library selected by `GUIDE_LIB`. It needs the
relevant material classes through six pieces. Different table coverage
can change the hints or prevent regeneration. No table files are shipped.

`guide.cpp` prefers earlier visited boards, compulsory captures and
fewer opposing replies. It tests candidates against table hints,
falling back to short searches when needed. No table label, including
a suggested draw, is accepted by the verifiers as a proof.

# Six positions sufficient to refute the d6 plan

**All six are unresolved.** White wins at the [six exact histories](six.tsv) would prove that White wins after **1.c4 b5 2.cxb5 d6**. Black could still choose another second move or another defense to 1.c4. A failure of this proposed White strategy would leave other White choices open.

The plan begins with **3.b6**. Black must capture with either pawn. White chooses **4.g4** in each branch. The position after 4...Bxg4 also arises through 3.g4 Bxg4 4.b6 and the corresponding pawn capture. The order matters because 3.g4 Bxg4 4.b6 also allows 4...Bxe2. Playing 3.b6 first avoids that extra defense.

## The two remaining branches

| White's plan | Checked White wins after Black's choices | Missing Black replies |
|---|---:|---|
| 3.b6 axb6 4.g4 Rxa2 | Entire position, 98 nodes | None |
| 3.b6 axb6 4.g4 Bxg4 5.f3 Bxf3 6.Nxf3 Rxa2 7.Rxa2 | 18/20 | 7...Na6, 7...g5 |
| 3.b6 cxb6 4.g4 Bxg4 5.f3 Bxf3 6.Nxf3 | 17/21 | 6...Nd7, 6...Kd7, 6...f6, 6...g5 |

After 3...axb6 the only other capture on move five is **5...Rxa2**. The line **6.Rxa2 Bxf3 7.Nxf3** gives the same board as the second row. The checker regenerates all captures and replays each strategy with both histories. After 3...cxb6 the capture 5...Bxf3 is compulsory.

In the six remaining positions, White must play 8.Rxa6 against 7...Na6 and Nxg5 after either ...g5. The other three have 24 White choices each. A second plan on the c-pawn line uses 5.Bg2 Bxe2 6.Bxa8 Bxd1 7.Kxd1. It leaves seven replies open. [pending.tsv](pending.tsv) includes both the six primary tasks and those seven alternatives.

## Replay and extend

Run from the repository root with Linux, C++23, Bash, gzip and GNU coreutils.

```sh
d=$PWD/bench/deterministic/week/bishop
bash "$d/verify.sh"
BISHOP_OUT="$PWD/build/bishop-export" bash "$d/verify.sh"
```

The optional output directory must be new. It includes `dual.tsv`, a portable strategy book for the [weekly library](../book.cpp). The smaller `core.tsv` contains just 36 strategies and 11,590 nodes covering 4...Rxa2 and the 35 already answered replies along the two 5.f3 lines. Replay of this subset alone leaves the same six tasks. Set BISHOP_BIN to the directory containing prebuilt check and bits binaries to skip compiling those two programs.

Supply any newly found strategies for exact keys in pending.tsv as uncompressed `key<TAB>JSON` lines. The script writes a verified White strategy for the d6 position to stdout only if the legal reply sets close. Otherwise stdout stays empty.

```sh
bash "$d/verify.sh" additions.tsv > d6-result.tsv
```

## What was checked

The [archive](proofs.tsv.gz) contains 816 strategy roots totaling 541,563 expanded nodes. [audit.cpp](audit.cpp) checks the full opening prefix, replays the shared continuations in each equivalent history and attempts bottom-up composition. It discards descendants of a complete strategy. The resulting 1,495 full histories total 993,886 nodes including repeated subtrees. The square-board and bitboard replayers agree on every sign and node count. Absence of a proof has no game value.

The inputs came from two private worker inventories, certificate journals, joined strategies and read-only SQLite backups. We queried all descendants through ply 12 from the four distinct positions after move four, deduplicating the request list by FEN. A second pass tested three more plies below the three positions in [targets.tsv](targets.tsv). Only independently replayed strategies are distributed. The historic snapshots are unnecessary for independent replay.

[coverage.tsv](coverage.tsv) gives the eighth-ply history, mover-relative sign, number of White choices, checked Black wins and remaining choices. White still has 11 of 21 candidates against ...axb6 and 17 of 21 against ...cxb6. The extra ...Bxe2 position has six open choices. [holes.tsv](holes.tsv) and [replies.tsv](replies.tsv) list the next two layers of unresolved histories with total legal moves and remaining gaps. These counts answer different questions from the six positions needed for the proposed strategy.

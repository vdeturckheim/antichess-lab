# Only a king promotion draws at move 28

**17.f3 remains open.** In the following sideline, 28...g1=K draws
with best play. All four other promotions give White a forced win.
We verified a strategy for each side to avoid losing after the king
promotion. The result starts at the diagram and leaves open whether
either player can force the preceding sequence.

```text
1.c4 Nc6 2.Qc2 f5 3.Qxf5 b5 4.Qxb5 Nb4 5.Qxd7 Kxd7
6.Na3 Nxa2 7.Rxa2 e6 8.c5 Bxc5 9.b3 Bxa3 10.Rxa3 Qh4
11.Rxa7 Rxa7 12.Ba3 Qxh2 13.Rxh2 Rxa3 14.Rxh7 Rxb3
15.Rxg7 Ne7 16.Rxe7 Kxe7 17.f3 Rxf3 18.gxf3 Rh3
19.Nxh3 Kd6 20.f4 Ba6 21.f5 exf5 22.Nf4 Bxe2
23.Bxe2 Ke6 24.Nxe6 c5 25.Nxc5 f4 26.Bf1 f3
27.Bg2 fxg2 28.Ke2
```

```text
8  . . . . . . . .
7  . . . . . . . .
6  . . . . . . . .
5  . . N . . . . .
4  . . . . . . . .
3  . . . . . . . .
2  . . . P K . p .
1  . . . . . . . .
   a b c d e f g h     Black to move
```

At this position all five legal moves are promotions. Each of 28...g1=Q,
=R, =B and =N has a separate seven-node White win. After 28...g1=K
the White king, knight and pawn face one non-royal king. The file
`root` contains the full move history up to this point. The script
also checks the order 18...Kd6 19.f4 Rh3 20.Nxh3 Ba6, replaying
the history from the initial position in each case.

## Why the result is an exact draw

### Black can prevent a White win

Both checkers start at the actual history, require the root in the
supplied set and check every White-to-move board in the set. Each must
have a legal White move. **For every** such move, either White takes
Black's last piece, Black has no move, or **some** legal Black reply
returns to the set. These are the only allowed ways to continue.
Black therefore has a strategy preventing all terminal White wins.
A repetition or a draw by the move counter cannot give White a win.
Black has no pawn, so en passant cannot create an extra response in
this material class.

`mail.cpp` uses the mailbox rules and `bits.cpp` regenerates the moves
with independent bitboards. They each checked 687,996 White boards and
3,664,685 White moves, including 512,787 captures of Black's last piece.
This check needs neither an external tablebase nor a trusted search.
Cycles are allowed in this safety argument. All forced wins go through
the usual stricter proof checkers.

### White can prevent a Black win

The second certificate, `white.zst`, encodes a White policy. The
mailbox checker `white-mail.cpp` and independent bitboard checker
`white-bits.cpp` each traverse the entire reachable graph in breadth-first
order. Each distinct nonterminal White board consumes one unsigned byte
selecting a zero-based index into the legal moves sorted lexicographically
by UCI. The checkers follow every legal Black move in the same order.
A board identity includes the placement, turn and en passant square.
Neither verifier needs tablebase access or search.

Both verified 38,148 distinct positions, 26,731 White choices and
51,219 Black replies, with all 52 terminal positions won by White.
A repeated board can be revisited because the same policy remains
available. Any continuation ending by a draw rule is also safe.
Black can never force a terminal win. Taken together with Black's
certificate this establishes a draw.

The local KNPvK table also suggested a draw. Its checksum matches
[the four-piece manifest](../../../../../cluster/leaf/tables.sha256).
The replay and regeneration below are self-contained. We make no
claim that this four-piece evaluation is new.

## Producing small certificates

`make.cpp` computes the least sets of wins ignoring draw limits.
It handles captured subsets and all five White promotions. Every word
evaluates 64 Black king squares together. There were 1,488,305 labeled
White layouts and 30,796,160 quiet layout transitions. The computation
stabilized at pass 75 for White wins and pass 24 for Black wins.
For the White policy use `--white` to compute Black wins and choose
White moves outside this set. For the Black policy, only moves outside
the computed White winning set are candidates. Favoring central
king squares lets more of the branches meet. The two policies below
also favor forcing White to take Black's last piece, revisiting a board,
and leaving fewer White moves.

| Policy | Visited states including Black | Kept White boards | White moves checked | Bytes zstd -12 | Generator seconds |
|---|---:|---:|---:|---:|---:|
| Plain | 11,364,259 | 3,627,760 | 24,370,629 | 2,053,997 | 27.7882 |
| Prefer the center | 1,997,785 | 687,996 | 3,664,685 | 448,388 | 7.14628 |

One concurrent pair on a shared GB10, each using a single low-priority
CPU thread. Seconds include generating the attractor and writing the
uncompressed invariant. They exclude compression and verification.
Both policies passed both checks. These figures concern one endgame.

`invariant.zst` decompresses to 6 × 65³ little-endian 64-bit masks.
Bit k represents the Black king, with a1 = 0. For White king a,
knight b and spare c, the word index is
`(((p-1)*65+a)*65+b)*65+c`. Square 64 means absent.
The spare type p is 1 for pawn or absent, then 2 through 6 for knight,
bishop, rook, queen and king. If two pieces match, assign the lower
square to the original king or knight slot.

## Earlier Black attempts

After 17.f3 Rxf3 18.gxf3 Rh3, 19.Bxh3 loses for White in a nine-node
tree. After 19.Nxh3, both 19...Bd7 and 19...Kd8 have verified Black
wins for 6 of the 12 White moves, namely 20.d4, e3, e4, f4, Nf4 and
Ng5. The two largest trees follow 19...Bd7 20.Nf4 c5 and 20.Ng5 c5
with 15,706 and 17,027 nodes. Each line still needs 20.d3, Kd1, Kf2,
Bg2, Nf2 and Ng1. The full remaining histories are in `bd7.open` and
`kd8.open`. No proportion of search effort follows from the child count.

`proofs.zst` contains the 13 Black wins and four White wins as
history, tab, JSON. Together the 17 certificates contain 33,700 tree
nodes. `proofs.sign` gives side-to-move result and node count per
history. `trials.tsv` records the retained DFPN calls in order, with
columns ID, history, winner, slot cap, profile, scale, depth, expansions,
slots used, kept, gaps and seconds. The 18,419,868 expansions and
1.475 summed seconds cover only these retained runs. Failed exploration,
the invariant generation and the checks are separate costs.

## Replay

From the repository root on a little-endian Linux host with Bash,
GNU coreutils, zstd and a C++23 compiler, use the first three lines
for the independent checks. The remaining commands regenerate all
certificates and compare the two Black policy sizes.

```bash
d=bench/deterministic/week/recovery/strike/f3
t=$(mktemp -d)
bash "$d/replay.sh" "$t/replay"
bash "$d/replay.sh" "$t/rerun" --rerun
"$t/rerun/make" "$(cat "$d/root")" --plain >"$t/plain"
"$t/rerun/mail" "$(cat "$d/root")" <"$t/plain"
"$t/rerun/bits" "$(cat "$d/root")" <"$t/plain"
for f in "$t/plain" "$t/rerun/generated"; do
    zstd -q -T1 -12 -c "$f" | wc -c
done
```

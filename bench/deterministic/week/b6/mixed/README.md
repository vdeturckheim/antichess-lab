# Five open positions in a conditional White strategy

After **1.c4 b5 2.cxb5 d6 3.b6** Black has exactly two moves. White can wait to see which pawn captures before choosing a plan. Play **4.Qc2 against 3...axb6** and **4.g4 against 3...cxb6**. This combines two existing sets of proof trees. It replaces the two a-pawn obligations of the [all-g4 plan](../../bishop/) with one deeper position. The smaller count says nothing about the cost of solving it.

**No verdict on 3.b6.** There are 122 checked White wins off the main lines and [five remaining positions](open.tsv), each with White to move. Five White wins would win against 2...d6. Five checked strategies guaranteeing at least a draw would suffice to rule out a Black win via 2...d6. Black has 19 other legal replies to 2.cxb5. Neither conclusion alone would settle 1...b5 or 1.c4.

| Branch | Checked White trees | Expanded nodes | Open White decisions |
|---|---:|---:|---|
| [3...axb6 4.Qc2](../) | 105 | 795,445 | One after 16...d5 |
| [3...cxb6 4.g4 Bxg4 5.f3 Bxf3 6.Nxf3](../../bishop/) | 17 | 10,596 | Four after 6...Nd7, ...Kd7, ...f6 or ...g5 |

The remaining a-pawn line is

```
4.Qc2 Rxa2 5.Qxc7 Qxc7 6.Rxa2 Qxc1 7.Ra5 bxa5
8.g4 Bxg4 9.Kd1 Qxd2 10.Kxd2 Bxe2 11.Bxe2 Nc6
12.Na3 a4 13.Nf3 g5 14.Nxg5 h6 15.Nxf7 Kxf7 16.Ra1 d5
```

There are [three alternatives](../reorder/) from move 12. After 12.Nf3 g5 13.Nxg5 h6 14.Nxf7 Kxf7, choose 15.Kc1, 15.Kd1 or 15.Ke1. Each leaves one gap after 15...a4 16.b3 axb3, with 86 checked White trees elsewhere in that branch. Just one complete route through the a-pawn branch would suffice. Each still requires the four independent c-pawn results.

## A king among five promotions

We tested **17.b3 axb3 18.Ra2 bxa2 19.Bd1** after 16...d5. The same board arises after [17.b4 axb3 en passant](../twin/) followed by the same rook sacrifice. In that order Black can also play 17...Nxb4. The earlier [duel](../duel/) provides a checked 13-node White win against it.

```
After 16...d5             After 19.Bd1
8 . . . . . b n r        8 . . . . . b n r
7 . . . . p k . .        7 . . . . p k . .
6 . . n . . . . p        6 . . n . . . . p
5 . . . p . . . .        5 . . . p . . . .
4 p . . . . . . .        4 . . . . . . . .
3 N . . . . . . .        3 N . . . . . . .
2 . P . K B P . P        2 p . . K . P . P
1 R . . . . . . .        1 . . . B . . . .
  a b c d e f g h          a b c d e f g h
  White to play            Black to play
```

We verified finite White wins after 14 of the 24 legal Black moves. The 1,138 nodes in [bd1.tsv.gz](bd1.tsv.gz) replay with each complete history. All four orthodox promotions lose to White. The fifth promotion, **19...a1=K**, is still open. The other nine unresolved replies are 19...d4, ...Nd8, ...Nb8, ...Kg7, ...Ke8, ...Ke6, ...Kf6, ...Kg6 and ...Rh7.

After **19...a1=K**, 15 of 22 legal White moves lose to Black. The separate [king.tsv.gz](king.tsv.gz) archive has 2,260 proof nodes. **20.Nb1, Nc4, Be2, Kc1, Kc2, Ke1 and Ke2** have no verdict here. A Black win against every one of those choices would refute 19.Bd1, still leaving earlier White choices open. These Black wins never count toward White's coverage.

## Replay and regeneration

From the repository root on Linux, with C++23, Bash, gzip, zstd and GNU coreutils, use new output directories.

```sh
w=$PWD/bench/deterministic/week
d=$w/b6/mixed
bash "$w/shortcut/build.sh" mixed-bin
bash "$d/replay.sh" mixed-bin mixed-check
bash "$d/discover.sh" mixed-bin mixed-regen
```

[cut.cpp](cut.cpp) regenerates every legal move set along each route with the mailbox and bitboard implementations. It fixes one move per White decision, keeps every Black reply and checks that the unresolved endpoints have legal continuations. [replay.sh](replay.sh) requires a proof for each listed closed branch and both verifiers must agree on the key, sign and node count. In these archives sign +1 means the side to move wins. Each key in the second archive has Black to move. The scripts retain the prefix for every check, including the two distinct en passant histories.

[Counts](counts.tsv) list the route, a-pawn proof count and nodes, c-pawn proof count and nodes. Read each row as a separate strategy. The last two rows replace the one 16...d5 gap by ten deeper gaps. Each output `*.positions` gives full keys and FENs. The two `*.cut` files for b3 and b4 also distinguish candidate White moves from verified refutations. [discover.sh](discover.sh) regenerates just the 29 new positive certificates byte for byte, without tables or GPU.

## Exploratory safety searches

[trials.tsv](trials.tsv) records 58 single-worker [policy-seed](../../recovery/strike/ten-g3/pilot/) probes. P6 and P5 probe the four different a-pawn endpoints at cutoffs six and five. D6 probes 17.Kc2 Na7, ...Nb8, ...Nd8 and 17.b3 axb3. None produced a usable safety plan. F4 screens all 24 Black replies after 19.Bd1. W7x screens the 22 White choices after king promotion. The 14 F4 candidates later yielded full finite wins. Failure to extract a plan conveys no outcome, even at a zero proof or disproof number.

Each row gives the full key, four positional arguments, sign, search counters, GNU time measurements and process status. The following reproduces the search form with a local WDL collection. Exact counters depend on which tables are available and timings vary on a shared machine. No table result is needed for verification.

```sh
p=$w/recovery/strike/ten-g3/pilot
bash "$p/build.sh" mixed-pilot
export WDL=/path/to/antichess/tables
export PILOT_SIDE=white PILOT_PRUNE=6 WDL_PIECES=6
tail -n +2 "$d/trials.tsv" | while read -r group key cutoff slots profile scale sign rest; do
    PILOT_SIGN="$sign" mixed-pilot/policy-seed "$key" "$cutoff" "$slots" "$profile" "$scale" \
        >"$group.$key.plan" 2>"$group.$key.log" || echo "Inspect $group.$key.log"
done
```

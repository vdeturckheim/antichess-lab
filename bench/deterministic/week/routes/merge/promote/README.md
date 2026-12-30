# A bishop promotion rules out a Black win after 13...Rg8

In this antichess line White can avoid losing by choosing **14.fxg8=B**.
Black has eight legal replies. White can force a win against six and
has a verified non-losing strategy against the other two. Consequently
**13...Rg8 cannot complete a Black winning strategy here**. Black has
other options at move 13. This result leaves 3.Qa4 and 1.c4 open.

```text
1.c4 b5 2.cxb5 d6 3.Qa4 Bh3 4.gxh3 Nc6
5.bxc6 Nh6 6.Qxa7 Rxa7 7.a3 Rxa3 8.bxa3 Nxg4
9.hxg4 f5 10.gxf5 e6 11.fxe6 Kf7 12.exf7 Qd7
13.cxd7 Rg8 14.fxg8=B

8  . . . . . b B .
7  . . p P . . p p
6  . . . p . . . .
5  . . . . . . . .
4  . . . . . . . .
3  P . . . . . . .
2  . . . P P P . P
1  R N B . K B N R
   a b c d e f g h
```

Black to move. Uppercase pieces are White. Capturing the non-royal
king on move 12 did not end the game. The promoted bishop now attacks
h7. After **14...Be7**, White has exactly one legal move, **15.Bxh7**.

| Black reply | White result | States checked | White decisions |
|---|---|---:|---:|
| d5 | Win | 2,411,500 | 1,535,744 |
| c6 | Win | 2,123,173 | 1,362,730 |
| c5 | Non-loss | 168,065 | 106,039 |
| g6 | Non-loss | 1,665,593 | 1,099,612 |
| g5 | Win | 3,652,583 | 2,351,882 |
| h6 | Win | 1,077,738 | 665,291 |
| h5 | Win | 1,278,612 | 808,390 |
| Be7 | Win after Bxh7 | 1,945,036 | 1,233,208 |

## Verify without tables, CUDA or a running search

From the repository root on Linux with C++23, Bash and zstd, use the
White tools from an existing pilot build, or build them with the command
below. The full pilot build also uses Rust and Cargo. The temporary
directory for each replay must be new.

```bash
w=bench/deterministic/week
d=$w/routes/merge/promote
p=$w/recovery/strike/ten-g3/pilot
t=$(mktemp -d)
bash "$p/build.sh" "$t/bin"
bash "$d/replay.sh" "$t/bin/white" "$t/replay"
bash "$d/negative.sh" "$t/replay"
```

[The audit](replay.sh) starts from the full opening history. It
compiles [two legal-move checks](../../../recovery/forcing/g4/rh3/siblings.cpp)
to validate the choice of bishop among all five promotions, including king.
It walks the ...Be7 Bxh7 branch and requires precisely the seven other
Black moves with no off-path White move after ...Be7. The choice of
bishop is sufficient for White. No verdict on another promotion is needed.

* Each [winning proof](wins.tsv) is a compressed decision stream for
  an acyclic strategy. The six rows record history, sign relative to the
  player to move, unfolded nodes, stored states, choices and maximum
  remaining plies. Only the Bxh7 row starts with Black to move, so its
  negative sign also denotes a White win.
* Each [safety policy](safety.tsv) selects a legal White move and covers
  every Black move. The two [safety checkers](../../../recovery/strike/nxh3/kd8/)
  follow these choices independently through the reachable positions.
  They reject a terminal White loss. Repeated states can close a safety
  argument because a draw is safe for White. They cannot certify a forced
  win. The safety traversals identify symmetric boards at four or fewer
  pieces when no en passant square is present and preserve pawn direction.
* The counts refer to separate replays. They can include positions
  shared across different replies. The two proof formats have different
  state identities and traversal rules.

## Reproduce a search

[Seed measurements](search.tsv) record search counters and proposal times
in microseconds. [Stage timings](times.tsv) give seconds and peak resident
KiB for the original runs. They were taken on shared workers. They do
not measure a single machine's wall time for the full result. The initial
d5 and g5 completions returned status 3 with deferred decisions. Both
succeeded on a second pass using the saved choices.

[generate.sh](generate.sh) runs one native search using the UCI form of
the Black move. Set `WDL` to absolute colon-separated local table directories
as described in the [pilot instructions](../../../recovery/strike/ten-g3/pilot/).
The search used profile 13, scale 4, a four-piece proposal cutoff and
pruning up to six pieces. Policies used weight 8. Table coverage and
tool versions can change the selected lines or prevent completion.
Only the independent replay establishes validity.

```bash
bash "$p/build-policy.sh" "$t/policy"
bash "$d/generate.sh" c7c5 "$t/bin" "$t/policy" "$t/c5"
FROZEN=1 bash "$d/generate.sh" h7h6 "$t/bin" "$t/policy" "$t/h6"
```

The optional `FROZEN=1` reuses the [archived seeds](seeds/) and skips
the first search. Completion still needs tables. The [published proof
streams](data/) need neither seeds nor external data for verification.

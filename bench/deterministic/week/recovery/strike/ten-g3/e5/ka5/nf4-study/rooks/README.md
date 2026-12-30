# One move completes both rook branches

In the [21...Nf4 study](../), **22.Bxf4 exf4 23.Kc5 Ra8** and **23...Rg8** are both verified White wins. The two certificates start immediately after the respective Black moves. Neither addresses 23...Rf8.

## Key transposition

In both certificates White chooses **24.g6 hxg6 25.Rd2**. One troublesome sequence then runs

**25...c6 26.Kxc6 a5 27.Rd3 Rd8 28.Rxd8 g5 29.Rh8!**

The rook can come to d8 from either a8 or g8. Once White captures it, the two histories lead to the same position. Our previous choice 29.Rd3 left two difficult lines ending in ...h1=K. Moving to **h8** resolved both branches. The search never established that 29.Rd3 loses or that Rh8 is unique.

The [probe log](probes.tsv) records the late tactical search. The branch column starts on White's 29th move and uses UCI. The three rounds used a native DFPN table of 74.6 million slots shared within each round.

| Round | Positions | Slot cap per position | Profile | Scale | Split depth | Expansions |
|---|---:|---:|---:|---:|---:|---:|
| 39 | 31 White moves | 2,430,000 | 14 | 4 | 2 | 9,159,369 |
| 40 | 3 alternatives to 29.Rd3 | 19,600,000 | 16 | 4 | 4 | 54,354,613 |
| 42 | 4 deferred positions under 29.Rh8 | 22,300,000 | 16 | 4 | 3 | 15,324,144 |

These rounds exclude earlier exploration, other candidates and the subsequent completion of endgames. Proof numbers and counts of deferred positions were used to direct work. Only the final independent checkers accepted the histories.

## Evidence and replay

Each [original prefix](manifest) was replayed separately by array and bitboard implementations. The two independent results agree on the [state counts, decision counts and depth](sign.tsv). A transposition shared between streams is counted once per stream. [Measured wall times](stats.tsv) apply to two concurrent jobs on a single Linux GB10 host, with one core per job.

| Reply | States | White decisions | Max plies | Completion (s) | Array (s) | Bitboard (s) |
|---|---:|---:|---:|---:|---:|---:|
| 23...Ra8 | 4,003,058 | 2,539,968 | 208 | 63.36 | 4.05 | 22.18 |
| 23...Rg8 | 5,314,972 | 3,345,909 | 208 | 101.24 | 6.05 | 24.85 |

From the repository root on Linux, use Bash and Zstandard. Replay requires no tablebase.

```sh
week=bench/deterministic/week
d=$week/recovery/strike/ten-g3/e5/ka5/nf4-study/rooks
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$d/replay.sh" "$t/white"
```

## Rebuild candidate plans

The [donor file](donors.zst) contains 20,489 histories, including one short four-piece continuation extracted from a previous proof. The [selector](deriveall.cpp) gathers White actions by board across all donor prefixes. A priority queue accumulates costs over alternative White moves and all legal Black replies. It prefers paths that reach smaller material counts at unresolved leaves. Selection is heuristic. Each external checker still follows its own full prefix, maintains the draw history and requires legal terminal outcomes throughout.

The selector returns status 2 for a partial strategy. The script requires the expected leaf counts, rejects leaves over four pieces and compares both outputs byte for byte with the saved plans. This step leaves 691 endings for 23...Ra8 and 1,039 for 23...Rg8.

```sh
PILOT_CACHE=1 bash "$week/recovery/strike/ten-g3/pilot/build.sh" "$t/pilot"
bash "$d/build-derive.sh" "$t/pilot" "$t/deriveall"
bash "$d/rebuild-plans.sh" "$t/deriveall"
```

The final optional regeneration step uses compatible local antichess WDL and DTZ files matching the [earlier inventory](../../next/tables.sha256). It compares both regenerated streams with the archived ones.

```sh
export WDL=/path/to/local/tables
bash "$d/regenerate.sh" "$t/pilot"
```

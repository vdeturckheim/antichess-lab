# Which GPU queue gets a proof first?

The test starts after the [6.h3 move orders](../gpawn/) through 12...Rxf8. One Black win emerged from the tested queues. After **13.Kd1 h5 14.g4**, Black wins with **14...hxg4**. Both orders passed the [two rule engines](closed.tsv). White has other choices at move 14. Neither 13.Kd1 nor the opening has a verdict.

```text
After 13.Kd1 h5 14.g4     After 14...hxg4

8  . . . . . r . .        8  . . . . . r . .
7  . . . . p p p .        7  . . . . p p p .
6  . . k p . . . .        6  . . k p . . . .
5  . . . . . . . p        5  . . . . . . . .
4  . . . . . . P .        4  . . . . . . p .
3  . . . . . . . .        3  . . . . . . . .
2  . P . P P P . .        2  . P . P P P . .
1  . N B K . B N .        1  . N B K . B N .
   a b c d e f g h           a b c d e f g h
```

Fifteen of the sixteen replies to 14...hxg4 had prior proofs. The new proof of a Black win against 15.Kc2 gave a 7,474-node strategy from 14.g4. The replay checks the two incoming histories separately. Each contributes one line with sign +1 for Black to move and one with sign −1 for White to move.

## Planning work jointly

The [input](candidates) has 47 histories at Black's 14th turn following 13.Kd1, f3, f4 or g3. Forty-four have five proposals each and three have one. We retained promising moves from earlier probes. For each proposed Black move the scheduler lists **every** legal White reply. We first run two independent verifiers over [1,733 earlier child trees](trees.zst). Only a matching full history can remove work. Six candidate plans fail prefix safety checks. Repetition or quiet-clock risk excludes that proposal from the experiment without assigning an outcome.

* Independent planning chooses the move with the fewest open boards at each decision. This leaves 197 histories on 167 boards.
* Joint planning minimizes the union of open boards over those decisions. This leaves 213 histories on 116 boards. It changes 16 choices and cuts distinct boards by 30.5% while increasing the number of histories needing a check.

The [solver](cover.hpp) separates components whose choices cannot overlap. In each component it uses branch and bound. For an uncovered board with at most u remaining users, we charge 1/u per actual use. Total charges on that board cannot exceed one. We round the charge down, take the cheapest option for each decision and sum those costs for a lower bound. The search [finished](summary) in 211,760 visits and [0.40 seconds](plan.time). Exactness applies only to the offered moves and the unweighted board count. At five million visits it would return an incumbent with `exact=0`. The [test](test.cpp) compares 5,000 small random instances with exhaustive enumeration.

With `SCOUT_SHARE_BOARD=1`, proposals for the same placement and side can share a search across clock values and inactive en passant fields. The [key](../../../../gpu/search-key.hpp) keeps any legal en passant capture. The representative has the largest quiet clock in the group. A returned strategy can still fail on another prefix. Each use requires a full history replay and both checks. Ordinary scouting keeps the full FEN by default.

## First experiment on one Linux GB10

Each run uses the same resident CUDA service, a 480-million-slot arena, counter128 and a cap of 22.4 million slots per request position. Other clients ran concurrently. Entries below average two runs per setting. Independent and joint ran in opposite orders within each pair. Times cover the scout including its child checks. We disabled online parent assembly and subsequently combined each run with the earlier proofs.

| Selection | Grouping | GPU inputs | Expansions, M | Service s | Wall s | New histories | Verified parents after assembly |
|---|---|---:|---:|---:|---:|---:|---:|
| Independent | FEN | 174 | 365.14 | 23.37 | 39.47 | 3 | 1 |
| Joint | FEN | 144 | 316.44 | 17.71 | 32.31 | 1 | 1 |
| Independent | Board | 167 | 351.13 | 19.95 | 37.23 | 3 | 1 |
| Joint | Board | 116 | 255.44 | 15.54 | 27.70 | 1 | 1 |

[Batch counters](batches.tsv) use labels independent, joint, si and sj. [Search traces](samples.zst) contain run, key, proof number, disproof number, expansions, sign and budget. A zero sign means unknown. [Trees](found.zst) contain the signed outcomes' witnesses. Each queue starts with zero closed parents from the available trees. All eight runs add the same parent. Two extra child wins in the independent policy leave gaps elsewhere.

## Follow-up with time to an independently verified proof

After identifying the closed parent we ran a second experiment on the **same fixture**. First we tried only those plans with one open reply, then all plans. We used the same slot budget as above. The [timer](race.sh) starts from prepared queues and includes the scout, the merge with existing trees, composition at both levels and both verifiers on both histories. It excludes earlier discovery, queue preparation, worker startup and compilation.

| Selection | Histories requested | GPU inputs | Verified parents | Time to verified result, s |
|---|---:|---:|---:|---:|
| Independent, one open reply | 15 | 12 | 1 | 2.77 and 3.93 |
| Joint, one open reply | 15 | 12 | 1 | 3.87 and 3.43 |
| Independent, all | 197 | 174 | 1 | 39.80 and 34.17 |
| Joint, all | 213 | 116 | 1 | 30.84 and 27.79 |

The [raw timings](timing.tsv) compare independent selection with FEN grouping and joint selection with board grouping. Each timed run saved its [traces](race-samples.zst) and [child proofs](race-trees.zst). The independent full queue averaged 36.99 s. The joint full queue averaged 29.31 s. The short queues averaged 3.50 s across four runs. This is a retrospective comparison on one parent. The short queues skip 32 decisions, and the full independent queue finds two additional child wins. Other clients affected wall time. This experiment supports an initial pass over single gaps. It does not measure throughput on unseen positions or predict opening completion.

## Reproduce

On Linux with Bash, C++23, SQLite headers and zstd, run from the repository root. This offline test checks all stored proofs and recomputes the two selections. No GPU, service or tablebase is required.

```bash
w=bench/deterministic/week
d=$w/routes/shallow/h3/cover
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/week"
bash "$d/replay.sh" "$t/week" "$t/replay"
```

The optional live test needs the [resident worker](../../../../gpu/), its table index and a directory containing its client and socket. Set `OWNER` to that directory. A failed check is a failed run. If fresh searches produce different strategies, inspect the new `checked` files before comparing timings.

```bash
bash "$d/race.sh" "$t/week" "$OWNER" "$t/replay" "$t/live"
```

The solver reads one root key and candidate UCI move per line, plus a file of independently checked signs from the same ruleset. A line in `.moves` contains the chosen continuation. Each `.open` line pairs a search representative with a full history that still needs proof. The `.work` file lists only the representatives. Feed **all** open histories to the scout for replay. This fixture's shell scripts use four-character moves on the last two edges and the two specified capture orders. The C++ solver uses the legal move generator, including promotion suffixes.

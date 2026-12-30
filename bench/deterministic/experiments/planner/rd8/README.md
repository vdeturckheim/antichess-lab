# The 11.b3 obstacle

Continue the [8...Qc8 line](../bridge/) with **9.Ba6 Qxa6 10.Rh6 Nxh6 11.b3 Qxa2 12.Rxa2 Rd8 13.Rxa7**. Black has 15 choices here. Four have checked wins for White. The other eleven all require an answer to **14.Rxc7**. In two of those cases we have already checked the alternative White capture.

| Black move | Evidence |
|---|---|
| 13...Rb8, ...Rc8, ...Rd7, ...Kd7 | White wins |
| 13...Ra8 | Black wins after 14.Rxa8. Investigate 14.Rxc7 Ng4 15.fxg4 |
| 13...Ng4 | Black wins after 14.fxg4. Investigate 14.Rxc7 Ra8 15.fxg4 |
| Nine other moves | Only 14.Rxc7 is legal, still open in this snapshot |

The two investigated orders reach the same board, en passant state and clock. Replay any candidate separately with each history. A proof for Black along one path would answer 13.Rxa7. A refutation of one proposed continuation would still leave other choices.

The [frozen book](fresh.tsv.gz) contains 11,147 distinct histories and 436,719 replay nodes. Of these, 11,008 are under 12...Rd8 and 139 come from the other queen capture 11...Qxc6. These are additional histories relative to a local checkpoint. Many are deep descendants. The book supplies no outcome for 11.b3 or 1.c4.

```bash
p=bench/deterministic/experiments/planner
w=$(mktemp -d)
bash bench/deterministic/build.sh "$w/bin"
bash "$p/seeded/build.sh" "$w/dual"
bash "$p/rd8/verify.sh" "$w/bin" "$w/dual/audit"
```

## What transferred across the two orders?

Starting after **15.fxg4**, [one set of 19,255 strategies](shared.tsv.gz) passed full-history replay on each move order. The verifier rewrites just the prefix, runs both checking programs and requires identical signs and node counts for each suffix. Each order takes 714,888 replay nodes. The strategies are counted once. Here are the [gaps](expected) they leave.

| Continuation | Black wins verified against White choices | Outstanding |
|---|---:|---|
| 15...g5 16.Rxe7 Bxe7 | 14/16 | 17.Ba3, 17.c7 |
| 17.c7 Rb8 on that line | 4/5 | 18.cxb8=K |
| 15...Kd8 16.Rxe7 Kxe7 | 11/17 | 17.b4, 17.Ba3, 17.c7, 17.Kd1, 17.g3, 17.g5 |

## Did a wider GPU search move these counts?

**None of the 13 targeted histories closed.** This was a negative result despite 51,761 returned certificates from 136,648 GPU inputs. A returned certificate settles one task deep in a branch. The choice leading to that branch can require many more replies.

We explored two continuations under **15...g5 16.Rxe7 Bxe7**. The [starting book](two.tsv.gz) contains 271 checked histories. We generated [the short list](two.gaps) by retaining choices with at most five outstanding replies. Each row gives the moves after 16...Bxe7, the covered count and the missing count. Four Linux GB10 workers took disjoint groups.

| Worker | Position and choice under test | Required replies |
|---|---|---|
| A | 17.Ba3 Rxa3 18.Nxa3, trying 18...Kd7 and 18...f5 | 19.cxd7 and 19.gxf5 respectively |
| B | 17.c7 Rb8 18.cxb8=K Bd8 | 19.Ka7, 19.Ka8, 19.Kc7 |
| C | Same promotion, then 18...Kd7 | 19.Ka7, 19.Ka8, 19.Kc7, 19.Kc8 |
| D | Same promotion, then 18...Kd8 | Same four king moves |

The remaining row with 18...f5 in the promotion line was outside these 13 targets. The four workers first tried narrow searches with counter128, then six rounds with bands128, one million slots per input and up to 400 inputs per service call. The wider search allowed 20 missing replies per group and up to 98 roots in the next round. Each round selected groups with at least one attempted reply. Timings would include contention from concurrent searches.

The [raw counts](wide.csv) cover those six wider rounds only. The `composed` column counts all assembled histories, including previously known ones. The [merged book](wide.tsv.gz) retains seeds, narrow results, wider results and cross-worker transfers. It has 84,556 distinct histories and 2,876,251 replay nodes. The replay script checks that none of the 13 targets has a certificate in this book and that the same short list remains. A cutoff or incomplete strategy never counts as a draw.

## Could another defense avoid the promotion?

In the next [seven rounds](alternatives.csv) the workers tested eight other histories after 17.c7. They tried ...Ra3, ...Ra4 and ...f5 in both the g5 and Kd8 lines. In the Kd8 line they also investigated **17...Ra6**, where 19 of 21 White replies were covered. The two gaps there were **18.Ba3** and **18.c8=N**.

Using counter128 and up to 78 new roots per round, CUDA returned 50,055 certificates from 106,603 inputs. None of the eight target histories closed. The [book after merging](alternatives.tsv.gz) has 64,783 histories and 2,585,769 replay nodes. It includes earlier results and strategies transferred from other move orders. The independent replay command checks both books against the listed target sets. A CPU follow-up reopens earlier choices with these certificates available.

## Repeating a search

The initial replay command above runs offline. A fresh search also needs a running [CUDA service](../../../../cluster/critical/SERVICE.md). Set `owner` to its working directory. The example targets worker B's three missing king moves using the small starting book. This starts a new exploration. The published wider round used additional narrow-search results. The current driver also checks every nonzero service score against full replay and records only actual attempts when FENs coincide.

```bash
d="$p/rd8"
gzip -dc "$d/two.tsv.gz" >"$w/base"
start=$(cut -f1 "$d/../bridge/g4.signs" |cut -c1-65)
prefix="${start}f1a6c8a6h2h6g8h6b2b3a6a2a1a2a8d8a2a7d8a8a7c7h6g4f3g4g7g5c7e7f8e7"
awk -v p="$prefix" '/^c6c7a8b8c7b8ke7d8/{print p $1}' "$d/two.gaps" >"$w/three"
DEPTH=6 WIDTH=98 GAPS=20 POLICY=bands128 bash "$d/layers.sh" \
  "$w/bin" "$owner" "$w/dual/audit" "$w/three" "$w/base" "$w/search"
bash "$d/resume.sh" "$w/bin" "$w/dual/audit" "$w/planner" "$w/search"
```

[resume.sh](resume.sh) checks the generated positions, restores the parent histories through the opening, transfers certificates with full replay and prepares a [resident CPU search](../). GPU misses remain eligible for CPU search.

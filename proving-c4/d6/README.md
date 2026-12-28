# Testing a Black win after 1.c4 b5 2.cxb5 d6

White has 22 choices. The [previous audit](../../bench/c4root/check-d6.sh) gives Black a win against 12. We partitioned the ten remaining choices across four GB10 machines and tested Black's continuations. These [100 certificates](check.sh) demonstrate **White wins after particular Black replies**. They remove those replies from a Black winning strategy. None resolves the value of a third move, and none is asserted to be historically new.

| White choice | Legal Black replies | Verified White wins | Unknown in this snapshot |
|---|---:|---:|---:|
| Na3 | 27 | 11 | 16 |
| Qc2 | 27 | 11 | 16 |
| Qa4 | 27 | 10 | 17 |
| a3 | 27 | 11 | 16 |
| a4 | 27 | 21 | 6 |
| b3 | 27 | 9 | 18 |
| b4 | 27 | 15 | 12 |
| f4 | 27 | 12 | 15 |
| g4 | 1 | 0 | 1 |
| b6 | 2 | 0 | 2 |
| Total | 219 | 100 | 119 |

After 3.g4 Black must play 3...Bxg4. After 3.b6 either capture on b6 remains possible. A short list of legal replies says little about proof difficulty. Black needs one winning reply in each row. A White win against all replies in any row would refute this particular route for Black. It would leave other defenses to 1.c4 open.

## Independent replay

Run `bash proving-c4/d6/check.sh` from the repository root on Linux with a C++20 compiler and gzip. It reads [A](A.tsv.gz), [B](B.tsv.gz), [C](C.tsv.gz), [D](D.tsv.gz), [second A](holes-A.tsv.gz), [second D](holes-D.tsv.gz), [Na3 e5](na3-e5.tsv.gz), [a4 Bg4](a4-bg4.tsv.gz) and [Na3 Qd7](na3-qd7.tsv.gz), reconstructs each path from the initial position, checks forced captures and replays the whole strategy with the prefix history and quiet clock. It rejects duplicates and checks all signs. The total is 174,238 strategy nodes including overlaps. A negative control tries an illegal quiet move instead of the compulsory bishop capture.

These rows are a frozen sample from [the four-worker campaign](../../bench/cluster/critical/campaign/). The archive includes strategies assembled from child results. The independent checker accepts the same certificate format for both sources.

The hundredth exclusion is **3.Na3 Qd7 4.Qc2**. The strategy covers every Black response in 7,585 replay nodes. Sixteen Black replies after 3.Na3 remain open.

## Search for the last missing reply

On each worker we froze the registered graph and selected unresolved positions within two moves of a seed with at least two legal moves and exactly one unverified child. The [selector and search](../../bench/cluster/critical/campaign/holes.sh) included registered and unregistered children. The [39 targets](holes.csv) received material128 and then counter128 with 60 million slots each. Remaining positions received bands128 and negamax128 with 120 million slots each. We skipped solved tasks, so later modes faced harder positions. The CSV records the service timings, excluding graph assembly and final independent replay. The original frontier and shared database are private.

The first pass closed three gaps, the second two and the last two none. All five wins for the mover completed a loss for the parent and a win for White one level higher. White plays **4.b6** after each of 3.a4 Kd7, 3.a4 Nh6, 3.a4 h5, 3.Na3 Nf6 and 3.f4 h5. The five strategies add 32,851 independently replayed nodes. This establishes five more losing choices for Black in the lab's coverage. It does not settle 3.a4, 3.Na3 or 3.f4.

## Can we reuse a winning strategy?

Freeze the first 98 strategies, including 3.Na3 e5 4.b6. For each unresolved position in those ten rows, try replaying each complete strategy unchanged. Run from the repository root.

```sh
c++ -I. -O3 -std=c++20 bench/cluster/critical/campaign/transfer.cpp -o /tmp/transfer
gzip -dc proving-c4/d6/{A,B,C,D,holes-A,holes-D,na3-e5}.tsv.gz | /tmp/transfer
```

Zero of 11,858 attempts succeeded across 121 targets. There were 11,846 illegal or duplicate move failures and 12 certificate parsing failures. This tests verbatim transfer only.

Next we reused just **4.b6**, the common first move of six recent strategies. On active workers run `PLAN=b6 bash "$d/holes.sh" b6trial` with the same leaf environment. In 56 legal plans there were 132 replies. After filtering, 105 received counter128 and the 100 misses received material128. The [service logs](b6trial.csv) show 1,328,262,638 expansions. The [six deeper wins](b6-deep.tsv.gz) replay independently in 49,546 nodes. Every plan still had a defense left open.

Four of the six wins left exactly one reply unverified. On A and C run `PLAN=b6 FOLLOW=b6trial bash "$d/holes.sh" b6last` to [retry those four](b6last.csv) with bands128 and then negamax128 on misses. The first pass resolved 4...axb6 after **3.a4 Bg4 4.b6**. This completed the strategy against all three captures. Independent replay checked 38,611 nodes from the position after 3...Bg4. This is reply 99 in the table. The deeper file overlaps it and is counted separately. The other three attempts remained unknown.

## The missing capture after 3.a4 Bd7 4.b6

On the active frontier the two pawn captures were covered. We investigated **4...Bxa4**. The first two [service rows](bishop.csv) cover this position, all four White captures and all eight immediate Black replies, followed by a retry on misses. After **5.Rxa4 cxb6**, White wins with 6.Rxa7. The 29-node strategy continues 6...Rxa7 7.Qa4 Rxa4 8.d4.

The alternative **5...axb6** forces 6.Rxa8. The last two rows cover all 20 Black replies and a retry on the 16 misses. The [five certificates](bishop.tsv.gz) include the cxb6 strategy and wins against 6...d5, 6...f5, 6...h6 and 6...Na6. Replay checks 9,406 nodes. All 16 other replies were unresolved in this test. No additional third move has been ruled out by this experiment.

## Does 4.Qc2 also work after 3.a4 Qd7?

After **4.Qc2 Qxb5**, White can play 5.axb5, 5.Qxc7 or 5.Qxh7. We tested eleven unresolved Black fifth moves across the three choices. The [first pass](queen.csv) found a [White win](queen.tsv.gz) after **5.Qxc7 Qxe2 6.Kxe2**, with 1,487 nodes checked. Black still has 5...Qxa4 and 5...Qxb2 after 5.Qxc7. Three further searches of the ten misses gave no additional results. This does not resolve 3...Qd7 after 3.a4.

The [driver](../../bench/cluster/critical/campaign/queen.sh) runs as `bash "$d/queen.sh" NEW_DIRECTORY` in rank 0's d6-48 with the leaf environment and deadline from watch.sh. Each mode gets 120 million slots per target. Targets depend on the live frontier. Replay of the certificate is independent of it.

## Learning from 1.e3

A [paired move-selection test](../../bench/cluster/critical/campaign/motifs/) produced 57 distinct wins at White's fifth move. These deeper strategies are separate from the 100 third-reply exclusions above.

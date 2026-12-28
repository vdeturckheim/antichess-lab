# Testing a Black win after 1.c4 b5 2.cxb5 d6

White has 22 choices. The [previous audit](../../bench/c4root/check-d6.sh) gives Black a win against 12. We partitioned the ten remaining choices across four GB10 machines and tested Black's continuations. These [97 certificates](check.sh) demonstrate **White wins after particular Black replies**. They remove those replies from a Black winning strategy. None resolves the value of a third move, and none is asserted to be historically new.

| White choice | Legal Black replies | Verified White wins | Unknown in this snapshot |
|---|---:|---:|---:|
| Na3 | 27 | 9 | 18 |
| Qc2 | 27 | 11 | 16 |
| Qa4 | 27 | 10 | 17 |
| a3 | 27 | 11 | 16 |
| a4 | 27 | 20 | 7 |
| b3 | 27 | 9 | 18 |
| b4 | 27 | 15 | 12 |
| f4 | 27 | 12 | 15 |
| g4 | 1 | 0 | 1 |
| b6 | 2 | 0 | 2 |
| Total | 219 | 97 | 122 |

After 3.g4 Black must play 3...Bxg4. After 3.b6 either capture on b6 remains possible. A short list of legal replies says little about proof difficulty. Black needs one winning reply in each row. A White win against all replies in any row would refute this particular route for Black. It would leave other defenses to 1.c4 open.

## Independent replay

Run `bash proving-c4/d6/check.sh` from the repository root on Linux with a C++20 compiler and gzip. It reads [A](A.tsv.gz), [B](B.tsv.gz), [C](C.tsv.gz) [D](D.tsv.gz), [second A](holes-A.tsv.gz) and [second D](holes-D.tsv.gz), reconstructs each path from the initial position, checks forced captures and replays the whole strategy with the prefix history and quiet clock. It rejects duplicates and checks all signs. The total is 119,256 strategy nodes including overlaps. A negative control tries an illegal quiet move instead of the compulsory bishop capture.

These rows are a frozen sample from [the four-worker campaign](../../bench/cluster/critical/campaign/). Seven were assembled from child results. The independent checker accepts the same certificate format for both sources.

## Search for the last missing reply

On each worker we froze the registered graph and selected unresolved positions within two moves of a seed with at least two legal moves and exactly one unverified child. The [selector and search](../../bench/cluster/critical/campaign/holes.sh) included registered and unregistered children. The [39 targets](holes.csv) received material128 and then counter128 with 60 million slots each. Remaining positions received bands128 and negamax128 with 120 million slots each. We skipped solved tasks, so later modes faced harder positions. The CSV records the service timings, excluding graph assembly and final independent replay. The original frontier and shared database are private.

The first pass closed three gaps, the second two and the last two none. All five wins for the mover completed a loss for the parent and a win for White one level higher. White plays **4.b6** after each of 3.a4 Kd7, 3.a4 Nh6, 3.a4 h5, 3.Na3 Nf6 and 3.f4 h5. The five strategies add 32,851 independently replayed nodes. This establishes five more losing choices for Black in the lab's coverage. It does not settle 3.a4, 3.Na3 or 3.f4.

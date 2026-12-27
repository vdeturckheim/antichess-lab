# Testing a Black win after 1.c4 b5 2.cxb5 d6

White has 22 choices. The [previous audit](../../bench/c4root/check-d6.sh) gives Black a win against 12. We partitioned the ten remaining choices across four GB10 machines and tested Black's continuations. These [92 certificates](check.sh) demonstrate **White wins after particular Black replies**. They remove those replies from a Black winning strategy. None resolves the value of a third move, and none is asserted to be historically new.

| White choice | Legal Black replies | Verified White wins | Unknown in this snapshot |
|---|---:|---:|---:|
| Na3 | 27 | 8 | 19 |
| Qc2 | 27 | 11 | 16 |
| Qa4 | 27 | 10 | 17 |
| a3 | 27 | 11 | 16 |
| a4 | 27 | 17 | 10 |
| b3 | 27 | 9 | 18 |
| b4 | 27 | 15 | 12 |
| f4 | 27 | 11 | 16 |
| g4 | 1 | 0 | 1 |
| b6 | 2 | 0 | 2 |
| Total | 219 | 92 | 127 |

After 3.g4 Black must play 3...Bxg4. After 3.b6 either capture on b6 remains possible. A short list of legal replies says little about proof difficulty. Black needs one winning reply in each row. A White win against all replies in any row would refute this particular route for Black. It would leave other defenses to 1.c4 open.

## Independent replay

Run `bash proving-c4/d6/check.sh` from the repository root on Linux with a C++20 compiler and gzip. It reads [A](A.tsv.gz), [B](B.tsv.gz), [C](C.tsv.gz) and [D](D.tsv.gz), reconstructs each path from the initial position, checks forced captures and replays the whole strategy with the prefix history and quiet clock. It rejects duplicates and checks all signs. The total is 86,405 strategy nodes including overlaps. A negative control tries an illegal quiet move instead of the compulsory bishop capture.

These rows are a frozen sample from [the four-worker campaign](../../bench/cluster/critical/campaign/). Two were assembled from child results. The independent checker accepts the same certificate format for both sources.

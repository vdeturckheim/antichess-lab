# A draw after 20...e5

From [20.Nxc1](../), Black can play **20...e5**. White can hold with **21.g4**. Independent replay of two strategies gives a draw conditional on the published [giveaway table values](https://tablebase.lichess.ovh/tables/antichess/). Black might have a better twentieth move.

| Strategy | Winning paths | Drawing paths | Distinct table positions |
|---|---:|---:|---:|
| Black after 20...e5 | 110 | 36 | 123 |
| White after 20...e5 | 19 | 1 | 5 |

These are paths through separate strategies. Their frequencies have no probabilistic interpretation. The White bundle also rules out a Black win via 20...Nc5 and 20...Bb7. The latter already has a terminal proof.

## What follows for move 15?

* After 15...axb3, [23 explicit Black wins](../../../bench/c4root/bridge/) leave only 16.b6 cxb6 17.Ba6 as a possible White win. Black chooses 17...Nxa6.
* [Seven of eight White replies lose](../../nxa6/). After 18.Ne2 b2, [17 of 18 replies lose](../../nxa6/rook/).
* Against 19.Rc1, each of the five promotions forces 20.Nxc1 and resets the clock. The same Black strategy then works for all five.

Therefore Black can avoid losing after 15...axb3. This result excludes a forced White win by 15.Rb3. It gives neither a Black win nor a draw at move 15. No result is implied for earlier White alternatives.

## Reproduction

Run from the repository root on Linux with Bash, C++23, Cargo, gzip, tar, curl and GNU coreutils.

```sh
bash proving-c4/rc1/direct/verify.sh
```

Set TABLES to an absolute flat table directory to reuse local files. Otherwise the script fetches missing files under build/e5-wdl. The Black and White manifests require 29 and four files respectively, with potential overlap. Replay checks SHA-256 and exposes only the specified files to each run.

The [search](../h5/search.rs) selected the first successful Black move by iterative deepening. The [replay](../h5/check.rs) starts from 20.Nxc1, plays the move listed in each manifest and regenerates every opponent reply in UCI order. The compressed streams contain beneficiary choices only. Replay rejects cycles, stale table entries, missing moves and trailing choices. Both Rust programs use Shakmaty and the same table reader. This tests the strategy independently of the search but assumes the table values and reader are correct.

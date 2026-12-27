# Search alternatives inside existing 1.c4 strategies

We added **2,662,853 distinct four-to-six-piece positions with replayable certificates** to the lab catalogue. These are local endgames. Their outcomes do not settle the opening or establish novelty. The collection is selective and has no completeness guarantee for any material class.

| Pieces | Mover wins | Mover losses | Unknown |
|---|---:|---:|---:|
| 4 | 311,497 | 245,401 | 126,173 |
| 5 | 481,621 | 344,011 | 301,080 |
| 6 | 774,991 | 505,332 | 570,359 |
| Total | 1,568,109 | 1,094,744 | 997,612 |

[Per-worker counts](classes.csv) cover all 3,660,465 inputs. The four workers each supplied their first 100,000 archived proof trees. [Selection](select.cpp) replayed those trees and generated alternative legal moves at nonterminal winning nodes with multiple choices. The resulting position keeps the actual halfmove clock. We set the fullmove counter to one and deduplicated by FEN across all workers. Paths in these catalogues are synthetic identifiers. Search starts at the listed position with an empty ancestor stack. Every candidate must be checked again with the actual ancestor history before closing an opening branch.

## Where tablebases helped

The Rust probe uses the variant support in shakmaty-syzygy and [714 local WDL files](tables.sha256) for two through four pieces from the [public antichess tables](https://tablebase.lichess.ovh/tables/antichess/). The same files were used on all workers. A five- or six-piece search can reach covered material after captures. These experiments did not use full five- or six-piece table coverage.

At branching nodes in the first four plies, a winning table hint and a losing successor move that successor to the front. The other children receive a finite initial disproof number of 64. Probes assume a reset clock, so their only role in search is ordering. No table answer creates a solved node. Both variants use offer-first DFPN, serialize complete trees, and run the independent array-board checker. [Sealing](seal.cpp) rechecks each proposed tree at its input clock, rejects conflicts and retains the smallest valid JSON by byte count. All 27,896 solved four-piece roots with zero halfmove clock agreed with the separate WDL probe. Another 8,989 zero-clock roots remained without certificates, regardless of table label.

| Workload | Baseline verified | Guided verified | Baseline / guided worker seconds |
|---|---:|---:|---:|
| 8,000 inputs, cap 10,000 | 5,506 | 5,387 | 0.251 / 1.192 |
| 6,000 baseline misses, cap 100,000 | 1,115 | 1,110 | 3.280 / 4.319 |

**Keep the baseline as the default.** The guide recovered 80 pilot positions and 209 harder cases missed by the equal-budget control. It also lost coverage elsewhere. The two samples overlap. The hard set specifically selects earlier baseline misses. [Raw timings](runs.csv) include loading the probe, solving, serializing and checking the certificates, excluding subsequent merge and database construction. Each process used three CPU threads per GB10. Runs were single observations under live load with baseline first. This is a CPU search comparison, with the production CUDA search continuing separately.

In the full run, 10,000-node searches yielded 2,505,733 proofs. Retrying misses at 50,000 nodes added 156,625. The union with the two smaller experiments added another 495 after deduplication. See [insertion order](new.csv). No timeout or rejected tree counts as a draw.

## Reproduce

Replay the 209 supplied hard-set examples from the repository root without Rust, CUDA or table files.

```bash
bash bench/cluster/leaf/check.sh
```

To run a worker's two experiments, use a recent Rust toolchain supporting edition 2024, C++20, OpenMP, SQLite and the WDL files listed in the manifest. Set WDL to the absolute directory containing the files, named tables. From the checkout root run the following.

```bash
set -euo pipefail
export WDL
repo=$PWD
p=bench/cluster/leaf
(cd "$(dirname "$WDL")" && sha256sum -c --quiet "$repo/$p/tables.sha256")
mkdir -p build
out=$(mktemp -d "$repo/build/leaf.XXXXXXXX")
bash "$p/build.sh" "$out"
cd "$out"
bash "$repo/$p/run.sh" "$repo" "$repo/$p/samples/A-fixture.tsv.gz"
cat pilot-times hard-times coverage dbcheck
```

Repeat with B, C and D in separate directories. Each fixture has 2,000 pilot rows and 1,500 harder rows, with duplicates removed at catalogue construction. The compressed examples contain key, FEN and JSON separated by tabs.

For a new full campaign, run select-leaf in each frozen cache directory. Combine its lines with LC_ALL=C sort -u, shuffle once, assign unique keys using x followed by digits 1–8 or letters a and b, and split round-robin across workers. Save the resulting key and FEN pairs as tab-separated tasks. Run run.sh with just the checkout path. The full private input order is preserved in each protected archive. The public fixtures reproduce the comparisons, not the full campaign.

## Recovery and reuse

Each worker has four verified archives under cache27/vault/leaves. Each archive contains tasks, results.db, private/certificates.tsv, checksums and measurements. The daily [scrub](../vault/scrub.sh) checks both the archives and unpacked copies. [Lookup](../cache/lookup.sh) checks the original catalogue first and then the four new shards. It replays a hit before returning it. Automatic CUDA lookups are outside this experiment.

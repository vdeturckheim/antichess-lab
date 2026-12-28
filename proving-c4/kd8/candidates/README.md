# Which White moves survive 11...Kd8?

The [approach](../../../papers/kd8.md) leads to this White decision at move 12.

```text
3k1b1r/3nnppp/P3p3/8/1P6/8/R2KPPPP/2B2BNR w - - 1 12
```

**Eleven of 26 moves have a finite Black win in this sweep.** Each row in [coverage](coverage.csv) counts results from White's perspective after one Black reply. The witness column gives the lexicographically first certified refutation. The [archive](replies.tsv.gz) contains 331 replayable strategies for 572 legal move pairs. A surviving candidate has no guarantee. In particular, the [separate nonloss proof](../e4/) after 12.e4 Nc5 rules it out as a forced White win under its table assumptions. This leaves at most 14 candidates. None of these counts measures completion of 1.c4.

## Reproduce the checks

From the repository root on Linux, using only a C++20 compiler and gzip, run

```bash
set -eo pipefail
d=proving-c4/kd8/candidates
mkdir -p build
g++ -O3 -std=c++20 -I. "$d/audit.cpp" -o build/audit
gzip -dc "$d/replies.tsv.gz" | build/audit | diff - "$d/coverage.csv"
```

The checker reconstructs the prefix from the starting position. It plays both candidate moves legally and replays every JSON strategy with that history and clock. It checks all required replies, rejects repetition and draw risk, and counts 55,451 strategy nodes across 331 records. The coverage table is deterministic for the supplied records. GPU search order and certificate choice can vary. A single White loss proves the corresponding White choice loses because Black chooses that reply. White needs all 22 replies to certify a win here.

## Selection experiment

The first run used 5,000,000 node slots per reply, bands256, up to 24 roots per batch, distributed round-robin across four GB10s. It verified 323 results and refuted ten White moves. A second run assigned 45,000,000 slots to each of 171 unresolved replies below unrefuted candidates in batches of three. Eight more results refuted one more move, 12.f4. Unsearched and exhausted replies both remain unknown. This isolated run excludes older certificates. The larger campaign already has [20 of 22 replies after 12.Kd1](../) under its assumptions.

The [frozen hints](hints.csv) compare Fairy-Stockfish 4779441312a5ddfbee5e340ce46a6b95d23cd421 (antichess, NNUE off, one thread, 128 MiB hash, MultiPV 40, 500,000 nodes) with a [native policy probe](../../../bench/cluster/critical/policy.cpp) of [Maia-1900](https://github.com/CSSLab/maia-chess). All seven Fairy mate predictions have losing witnesses for White in this sample. Its second choice 12.e4 has the independent nonloss caveat above. Maia ranks the refuted 12.Nf3 second. Maia predicts human play in ordinary chess. Our experimental single-position adapter leaves history blank, uses the classical 112 planes, reads only logits for antichess-legal moves and omits promotions from the hint stream. No move is omitted from search. This is an out-of-domain comparison without calibration or independent validation against LCZero inference.

To repeat the probe, decompress the project's maia_weights/maia-1900.pb.gz locally. The compressed SHA-256 is `e2f565f42d7cd9f122557e6dc4eb84e5bbaedceda1d404dc485d3611c7c97a12`. Use only this trusted file with the narrow decoder.

```bash
g++ -O3 -std=c++20 -I. bench/cluster/critical/policy.cpp -o build/policy
printf 'xe8d8\t3k1b1r/3nnppp/P3p3/8/1P6/8/R2KPPPP/2B2BNR w - - 1 12\n' |
  build/policy maia.pb | LC_ALL=C sort -k2nr
```

The [next experiment](../../../bench/cluster/critical/) prioritizes two shared defenses below 12.Kd1 and gives separate search budgets to 12.e3 and 12.Kd3. The former ranked well in both models. The latter had nine missing replies in this sweep and provides a test where the models disagree.

## Follow-up on 12.Kd3

The [h6 certificate](kd3h6.tsv.gz) adds one White win to the 13 in the original sweep. After **11...Kd8 12.Kd3 h6 13.Bxh6 gxh6 14.Nh3**, every defense is covered. This gives 14 of 22 replies after 12.Kd3. The eight outstanding replies in this branch are Nc5, Kc7, Kc8, Ke8, f5, f6, g5 and g6. The original coverage CSV remains a frozen sample.

Replay from the initial position on Linux, including the history before 11...Kd8.

```bash
set -eo pipefail
mkdir -p build
c++ -O3 -std=c++20 -I. bench/cluster/critical/audit-gains.cpp -o build/checkkd3
gzip -dc proving-c4/kd8/candidates/kd3h6.tsv.gz | build/checkkd3 1 | grep -Fx 'xe8d8d2d3h7h6,win,8795'
```

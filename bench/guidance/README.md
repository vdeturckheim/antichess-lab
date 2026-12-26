# Does learned move ordering speed up verified proof search?

**Keep ordinary move ordering as the default.** A neural predictor trained on three- and four-piece antichess positions found one additional proof in our five-piece test. It missed two that the baseline found in the six-piece test. The same pattern appeared at both work limits. Predicting WDL and finding the cheapest certificate are different objectives.

## Matched tests

Each row gives independently verified Black wins and elapsed seconds for all attempts, including unsuccessful ones. All strategies were searched without tablebase lookups. The [independent verifier](../hard-search/check-dag.cpp) checks every successful output with the original clock. Missing proofs are unknown.

| Inputs | Arc limit per job | Plain | Root only | Root and resets |
|---|---:|---:|---:|---:|
| [102 five-piece](five.csv) | 150,000 | 76 / 0.721 | 76 / 0.741 | 77 / 0.955 |
| [Same positions](five-large.csv) | 1,500,000 | 77 / 1.173 | 77 / 1.342 | 78 / 1.550 |
| [64 six-piece](six.csv) | 150,000 | 43 / 1.479 | 42 / 1.564 | 41 / 3.004 |
| [Same positions](six-large.csv) | 1,500,000 | 44 / 9.234 | 44 / 9.624 | 42 / 18.507 |

The five-piece set takes the first strict Black win from each of 102 held-out material classes in the [sampler](../neural/sample.rs). The six-piece set uses the [published 1.c4 sample](../c4gpu/leaves/sample.txt). These are selected winning positions. They cannot measure draw recognition or predict the time needed to solve an entire opening. The repeat at higher budget uses the same positions. The extra five-piece success is ID 5 in both runs. The missing six-piece proofs are IDs 29 and 30.

## What changed

The [optional ordering hook](order.hpp) evaluates legal children and prefers higher predicted opponent loss probability minus opponent win probability. Ties retain the seeded order. Plain uses the same executable with guidance off. Root mode evaluates only at search layer zero. Reset mode also evaluates layer one, including the first ply and positions just after pawn moves or captures. This uses the transposition layer so regenerating a pending list cannot reorder it. We skip forced moves, parents above six pieces and lists with an en passant child or empty side. No predictions set proof numbers or remove moves.

At the larger limit, reset mode evaluated 38,675,157 children in the six-piece sample. Root mode evaluated 425. The CPU work includes solver startup per position, model loading when needed, inference, export and verification. Other jobs shared the GB10 and the two larger runs overlapped. Timings are single observations. Each position rotates the three configurations. Replayed counts and search work are better evidence here than small differences in time.

## Repeat on Linux

From the repository root use Bash, GNU date and C++23. Generate the sampler's tab-separated output per [the neural experiment](../neural/) and set SAMPLE to its path. Only the six-piece test is independent of the sampler at reproduction time.

```sh
d=bench/guidance
KEEP_SAMPLE=1 bash bench/neural/run.sh
SAMPLE=build/neural-pilot/sample.tsv
mkdir -p build/guidance
awk -f "$d/select.awk" "$SAMPLE" >build/guidance/five.txt
for cap in 150000 1500000;do
  CAP=$cap INPUT=build/guidance/five.txt bash "$d/run.sh" >build/guidance/five-$cap.csv
  CAP=$cap bash "$d/run.sh" >build/guidance/six-$cap.csv
  for set in five six;do
    awk -f "$d/report.awk" build/guidance/$set-$cap.csv
  done
done
```

The model SHA-256 is `9c48c860d34145062f9fde7ef9186ca4389a543885cb2a699412b51e988399a8`. The script uses a clean process per trial and discards the proof stream after independent replay. The summary includes elapsed microseconds for common successes across all three modes. Set CONTROL_ONLY=1 to build the unmodified algorithm without neural dependencies.

## Follow-up control

Could changing the move order alone recover the one extra win? After seeing the first runs, we repeated the unguided search at 150,000 arcs with permutation seed 58 instead of 27. It recovered the same [77 five-piece wins](five-shuffle.csv), including ID 5. On [six pieces](six-shuffle.csv) it proved 42 wins, missing ID 29 relative to the original baseline. This control is exploratory. There is no unique neural success in these samples.

```sh
PERMUTATION=58 CONTROL_ONLY=1 INPUT=build/guidance/five.txt bash bench/guidance/run.sh
PERMUTATION=58 CONTROL_ONLY=1 bash bench/guidance/run.sh
```

## Retraining with five-piece examples

The [updated network](../neural-next/) improved classification. It still missed one plain success with reset ordering at both [150,000](new-150000.csv) and [1,500,000](new-1500000.csv) arcs on the same 64 six-piece jobs. Plain, root and reset verified 43/42/42 and 44/44/43 respectively. At the higher cap the three runs took 8.68, 8.46 and 17.55 seconds. Root-only ordering recovered the same proofs as plain at the higher cap. One shared-machine measurement cannot establish a speedup. We excluded the earlier five-piece test because its material was used for training.

```sh
for cap in 150000 1500000;do
  MODEL=bench/neural-next/model.txt CAP=$cap bash bench/guidance/run.sh >"build/new-$cap.csv"
  awk -f bench/guidance/report.awk "build/new-$cap.csv"
done
```

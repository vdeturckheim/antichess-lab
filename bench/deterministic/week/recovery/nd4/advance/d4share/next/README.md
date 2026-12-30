# 6...Nf5 after 4.Bxg5

**The line is open.** Our alternative for Black leaves three early decisions in place of 62 deeper positions. Its practical cost is unknown. We retained both strategies.

Start with 1.c4 Nc6 2.d4 Nxd4 3.Qxd4 g5 4.Bxg5 a6 5.Bxe7 Nxe7 6.Qxh8. In the [previous strategy](../) Black played 6...Ng8. After **6...Nf5**, White has two captures.

* 7.Qxh7 loses to a verified Black strategy of 4,971 nodes.
* 7.Qxf8 Kxf8 leaves 20 legal White moves. We verified Black wins after 17. **8.g3, 8.h4 and 8.c5** remain unresolved.

The 18 strategies came from probes of private SQLite snapshots. The archive includes the complete trees for independent replay without those databases. Discovery inspected earlier Black decisions on paths to the outstanding positions, generated alternative Black moves and all White replies, then looked for alternatives where certificates already cover most replies. We followed 7.Qxf8 through the forced capture to find the 17 wins.

## What changed

| Strategy after 4.Bxg5 | Open histories | Distinct full FENs | Verified finite boundary rows | Replay nodes |
|---|---:|---:|---:|---:|
| Previous GPU result | 232 | 134 | 2,082 | |
| Same plan plus seven certificates | 222 | 127 | 2,092 | 1,131,244 |
| Switch to 6...Nf5 | 161 | 68 | 1,585 | 1,041,535 |

The first gain used three old frontier wins and three ancestor wins from two snapshots, plus one CUDA win. Four frontier proofs cover six histories after transfer. Three ancestor proofs bypass four outstanding histories. Bypassing a history does **not** give its outcome. The second change removes 64 histories (62 full FENs) below 6...Ng8 and adds three below 6...Nf5. A shallower open position could cost more than the old subtree. Counts include shared continuations, and the changes say nothing about the 1.c4 verdict.

After 8.g3 Nxg3 9.fxg3 we independently verified **White** wins against 9...a5, 9...b5, 9...d5 and 9...f5. The remaining 18 legal Black choices are undecided in this test. These four counterexamples stay out of the Black strategy. The b5 and d5 sacrifices each force one White capture, so we composed the two wins from the child proofs.

## Replay

Run from the repository root on Linux with the [week prerequisites](../../../../../). Reuse the first three outputs of the parent experiments if available.

```bash
week=bench/deterministic/week
p=$week/recovery/nd4/advance/d4share
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$p/replay.sh" "$t/bin" "$t/check"
bash "$p/gpu/replay.sh" "$t/bin" "$t/check" "$t/extended"
bash "$p/next/replay.sh" "$t/bin" "$t/check" "$t/extended" "$t/next"
```

The last command uses a fresh book. It checks the input trees and both subsequent finite boundaries with the two independent verifiers, including transferred strategies. It regenerates the legal replies at the switch, compares the unresolved histories outside that switch exactly, and requires an open result. The files `extended/queue` and `alternative/queue` inside the last output give both schedules. Use `alternative/gaps` for all histories, including duplicates by FEN. Removing a required Nf5 tree or duplicating an old frontier row caused replay to fail.

## Search samples

The raw scores and round timings cover three targeted GPU probes relevant to the certificates. They exclude exploratory searches and book construction. They are neither a full experimental cost nor a paired timing comparison. For each sample, use the matching scores file as a frozen list of histories.

| File stem | Policy | Slots per board | Objective | Result |
|---|---|---:|---|---|
| gpu | negamax128 | 82,000,000 | Black | 1 Black win in 24 low proof-number candidates |
| foure2 | counter128 | 34,000,000 | Black | 2 White wins in 8 histories (6 boards) |
| g3white | negamax128 | 9,000,000 | White | 2 White wins in 20 replies |

With the [resident service](../../../../../gpu/) running, set `owner` to its directory and rerun the samples in a fresh output location.

```bash
for job in 'gpu negamax128 82000000 b' 'foure2 counter128 34000000 b' 'g3white negamax128 9000000 w'; do
    read -r sample policy slots side <<<"$job"
    cut -f1 "$p/next/$sample.scores.tsv" | "$t/bin/check" --positions |
      awk -v s="$side" '{print $0"\t"($3==s?1:-1)}' |
      SCOUT_PARENTS=0 SCOUT_POLICY="$policy" "$t/bin/scout" "$owner" "$t/bin/check" "$t/bin/bits" "$t/$sample" "$slots"
done
```

[CPU search rows](search.csv) are raw split diagnostics. The first two used profile 13 and scale 10 at 44 million slots. The last tried 9...Qh4 10.gxh4 at 103 million slots with profile 16 and scale 4. All three used Black as the target and height one. None produced a certificate. They remain open.

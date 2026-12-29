# Which changes helped the 1.c4 search?

These measurements come from four Linux GB10 workers on 29 December 2026. **1.c4 remains unresolved.** Partial proofs refer to the exact histories in the data. Discovering a winning strategy for White after 1.c4 requires handling every legal Black response. The alternative project of proving a Black defense needs only one winning reply, followed by a strategy against every White continuation.

| Question | Result | Evidence |
|---|---|---|
| Can we spend fewer CPU attempts on hard cases? | Both arms verified the same 18 of 320 paths. Screening used 6.53 billion expansions versus 15.42 billion. | [Paired attempts and replay](planner/) |
| Does changing DFPN priors help? | Two profiles each recovered 99 of 110 known wins at 4M slots, up from 97. Their proofs differed in size. | [Tuning study](cpu/) |
| Can one forced strategy work on a different board? | Matching the legal move set proposed 40 more checked White wins on the historical corpus. | [Strategy transfer](reuse/) |
| How much evidence survives merging four books? | 1,712 distinct verified paths at or below 29 targeted defenses. No defense closed in that replay. | [Rebuild and audit](planner/deep/verify.sh) |
| Can the GPU avoid repeated sibling scans? | Summed service time fell from 3.11 to 2.34 seconds on matched inputs with identical proof files. | [Kernel, service and queue data](device/) |
| Is a bigger GPU budget worthwhile? | Private 4M returned the most checked paths per service second. Shared 9M returned the most per fixed batch on the 3,068-path sample. | [Six settings](device/factor.csv) |
| Which engine reached the same 78 checked results fastest? | On 105 promotion paths the tuned 12-thread CPU median was 46.84 ms against 60.42 ms for warm CUDA. A much larger cap had favored CUDA. | [Paired timings and native driver](planner/promotions/) |
| Do the additional GPU results settle more decisions? | On a separate set of 750 histories, CPU and CUDA proved the same 128 of 150 parent positions. Searching at the parent cut the CPU median from 37.85 to 17.76 ms per slice. | [Transfer test](planner/promotions/#a-second-branch) |
| Can a different Black capture close a gap? | After 14.a4, 14...Nxc1 loses and 14...Nxb2 wins for Black. Only 14.b3 remains open in that nine-choice position. | [E-pawn line and certificates](planner/tactics/#follow-the-e-pawn-line) |
| Where is the search stuck? | A single 11.Rh6 reply blocks a candidate Black strategy under 3.Qc2. The public sample contains the sibling proofs and 40 deeper targets. | [Worked line](planner/tactics/) |

These cohorts overlap and answer different questions. Adding the counts would double-count paths. Neither service speed nor replay coverage gives a percentage of the opening solved. The [existing architecture comparison](../../../papers/architectures.md) uses a separate benchmark. These experiments provide no new head-to-head time to a full opening proof.

## Check the published trees without a GPU

Run at the repository root on Linux with GNU coreutils, gawk, GCC with C++23 support and Bash.

```bash
set -euo pipefail
d=$PWD/bench/deterministic
e=$d/experiments
w=$(mktemp -d)
b=$w/bin
bash "$d/build.sh" "$b"
for name in harvest resident;do
    c++ -O3 -DNDEBUG -std=c++23 -I. "$e/planner/$name.cpp" -o "$b/$name"
done
gzip -dc "$e"/cpu/results/extras.tsv.gz |"$b/check"
gzip -dc "$e"/planner/*-cpu.tsv.gz |"$b/check"
bash "$e/reuse/verify.sh" "$b"
bash "$e/device/verify.sh" "$b"
bash "$e/planner/test.sh" "$b"
bash "$e/planner/deep/verify.sh" "$b" "$w/deep"
bash "$e/planner/tactics/prepare.sh" "$b" "$w/tactics"
bash "$e/planner/tactics/verify.sh" "$b"
bash "$e/planner/promotions/verify-transfer.sh" "$b"
bash bench/cluster/critical/test-lean-pull.sh
```

The planner test deliberately corrupts temporary checkpoints to verify rejection. The checker is independent of search, reconstructs positions from the initial board, enforces mandatory captures and all five promotions, and rejects risky clocks and repeated positions. Different checking entry points share the same square-board rules. The counts make no claim of novelty against other databases.

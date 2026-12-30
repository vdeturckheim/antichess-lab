# Rotating the GPU queue

In eight paired tests, choosing fewer recent misses gave the requested winner **331 times in 2,400 searches**, up from **34 in 2,400**. Both verifiers replayed every counted outcome from the opening. The new order produced more verified results and used more aggregate wall time. We have no measured improvement in time to a complete opening proof.

| Queue | Recent misses scheduled | Verified for either side | Verified for requested side | Summed GPU service time | Summed scout wall time |
|---|---:|---:|---:|---:|---:|
| First 300 | 1,387 | 164 | 34 | 5.785 s | 9.832 s |
| Rotation | 211 | 463 | 331 | 5.006 s | 11.659 s |

[The measurements](results.tsv) count events. Different workers and waves may revisit histories and some wins were already in the book. The requested column counts verified wins for the chosen color. Worker 1 contributed 210 of the 297 extra requested wins. The workers shared their GPUs with ongoing searches. Sums of wall times include waiting for service and do not measure elapsed cluster time.

## Method

Each of four Linux GB10 workers supplied two completed Black search rounds from the 1...Nc6 campaign. Both arms chose 300 distinct histories from the same ordered candidate pool in each round. They could choose different histories. Round 44 used negamax128 and tested the original order first. Round 46 used bands128 and tested rotation first. Both arms used the same sequence of slot budgets, 96,000, 640,000 and 4,100,000. The order of the tests is confounded with the GPU policy.

A miss means an exact history with no verdict and no rejection in a completed round using the same policy, target color, budgets and epoch within the last 64 rounds. [Selection](select.sh) prefers up to 270 other histories in their original order, then retries up to 30 misses, oldest last attempt first. If either pool is too small, the other fills the remaining slots. The rule never excludes a candidate from a queue of 300 or fewer. A miss conveys no information about who wins.

The offline experiment treats the earlier matching rounds as one epoch. Live [renewal](../renew.sh) starts cold when launched with `ROTATE_EPOCH=run1`. It ignores untagged results. Keep the same tag over successive rounds and change it when the scout configuration changes. Leaving it unset retains the first-300 policy.

## Replay

From the repository root on Linux with GNU awk, Bash, gzip and the [week build dependencies](../../)

```sh
week=bench/deterministic/week
p=$week/alternatives/rotation
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$p/test.sh"
bash "$p/compare.sh" "$t/bin" "$t/out"
cmp "$p/results.tsv" "$t/out/results.tsv"
```

This rebuilds both selections from the archived pools and previous scores, checks the full histories and winners, and reads timing counters from the original logs. It requires no GPU. To measure a new pair, use a [resident GPU worker](../../gpu/) and the path to a completed, unrotated history directory from the four-policy schedule. The experiment rejects a mismatch with the original dispatch.

```sh
bash "$p/experiment.sh" "$t/bin" "$owner" "$track" 44 "$t/pair"
bash "$p/save.sh" "$t/pair" "$t/archive"
```

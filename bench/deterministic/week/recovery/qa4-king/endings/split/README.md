# Combining 76 proposals after 18.Bxg8

The [fourth ending](../4/sign) is a Black win after **16.Bf3 g5 17.Bd5 Bg7 18.Bxg8**. The direct four-piece search did not produce a plan. Black has only **18...Rxg8**. We split on White's 12 replies and expanded the two positions where the pilot failed. That procedure worked three times in succession.

| Stage in the logs | Position just before White's choice | Proposals found | What needed a deeper search |
|---|---|---:|---|
| `.` | 18...Rxg8 | 10 / 12 | 19.a4 and 19.Ke1 |
| `g4` | 19.a4 g4 or 19.Ke1 g4 | 22 / 24 | 20.f3 after either move |
| `fp` | 20...gxf3 | 21 / 23 | 21.h3 after a4, 21.Kd1 after Ke1 |
| `xp1` | 21.h3 f2 or 21.Kd1 Kd6 | 23 / 23 | None |

The 76 plans proposed 9,053 paths. Several reached the same board with different moves. The default completion rejected that conflict on all four workers. With `PILOT_MERGE=first`, each worker tried one ordering of the same paths. All four resulting streams passed independent mailbox and bitboard replay from 18.Bxg8. The [smallest verified one](../4/1.zst) came from reversing the sequence of lines. We reused it at 17.Bd5 and [6.Kd1](../../).

| Rank | Input in C locale | Conflicting occurrences | Verified states | Completion seconds |
|---|---|---:|---:|---:|
| 0 | Concatenate ranks 0 through 3 | 58 | 5,893,174 | 112.11 |
| 1 | Reverse the concatenation | 67 | 5,652,348 | 97.90 |
| 2 | Sort ascending | 57 | 5,667,556 | 103.96 |
| 3 | Sort descending | 68 | 5,734,151 | 115.17 |

[Raw measurements](orders.tsv) include finish time before verification, peak KiB for that stage, guide totals and replay counts. Workers had different local table inventories and competing workloads. These timings exclude split search and verification and do not isolate the effect of changing order. There is no end-to-end time measurement for this row.

## Reproduce

Use the [pilot build](../../../strike/ten-g3/pilot/) with `PILOT_CACHE=1`. For regeneration set `WDL` to absolute antichess table directories. There is no network download. Each rank file records stage, local job number, full history, return code, proof and disproof estimates, expansions, used slots, reuses, probes and known outcomes. A failed proposal leaves the result unknown.

```bash
d=bench/deterministic/week/recovery/qa4-king/endings/split
t=$(mktemp -d)
for rank in 0 1 2 3;do
  bash "$d/run.sh" "$pilot_bin" "$rank" "$t/order-$rank" order
done
# Optional. Repeat one rank of the original searches or merge the saved proposals.
bash "$d/run.sh" "$pilot_bin" 2 "$t/search" pilot
bash "$d/run.sh" "$pilot_bin" 1 "$t/completion" merge
```

The `order` mode reads the archived paths offline. Rank 1 must reproduce the saved plan byte for byte. The `pilot` mode repeats the fixed worklist on a single worker, with the original slot budgets. A repeat of rank 2 reproduced the records and proposal contents exactly. The `merge` mode runs the completion and both independent replays. To check the shipped certificate directly without any tables use the [endings replay](../).

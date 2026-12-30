# A White win against every promotion after 31...h2

After **28.Rxh3 Kg8 29.Ne2 g4 30.Nc6 gxh3 31.Nxe5 h2**, White wins with **32.Nf4**. In the [full history](result.tsv) White already promoted to a king on b8. Black now has ten legal choices, including all five promotions on h1. These kings have no royal privilege. The winning strategy must handle a new black king as well as a queen, rook, bishop and knight.

Both independent implementations accepted **1,398,212 states**, 898,179 White decisions and a longest continuation of 160 plies. This proves one continuation of 28...Kg8. It does not cover any sibling outside this subtree.

## Why the smaller searches worked

Our five-piece proposal yielded [95 paths](g4plan) under 31...h2. Eighty-six continue through promotion to king. We split with a limit of 20 paths per White decision. All [22 jobs](g4jobs) required replay on their own history before the parent check. The two jobs on worker 3 needed three-piece exits. For workers 0 to 2 we switched to four-piece exits after three-piece searches ran slowly. This saved search work on some branches but made the final replay expensive. The workers checked 16,453,781 states in sum. Many overlapped when the branches rejoined.

| Rank | Jobs | Seconds on selected run | Peak RSS, KiB |
|---|---:|---:|---:|
| 0 | 6 | 160.58 | 779,200 |
| 1 | 6 | 135.50 | 672,256 |
| 2 | 8 | 181.03 | 782,464 |
| 3 | 2 | 12.79 | 658,944 |

We kept the first complete four-piece run on each of ranks 0 to 2 and the first complete three-piece run on rank 3. These selected timings omit other attempts and transfers. [Assembly](merge.time) including both verifiers on the component histories and again on the parent took 224.29 s on another shared CPU process. It is a substantial part of the cost.

## Replay or regenerate

Use the [parent build commands](../#reproduce-on-linux). Running the following needs no tables. The verified stream is `$t/h2/joined/parent/1.dag`.

```bash
bash "$d/h2/replay.sh" "$t/white" "$t/h2"
```

For new searches with the pilot and local table files, repeat the following per worker. The [worker settings](../#reproduce-on-linux) and the raw costs in each rank directory record failures within the selected run.

```bash
if ((rank == 3));then
    unset PROFILES STEPS
else
    export PROFILES='4.14.6.5200000.5 4.13.6.18800000.5 4.14.5.38700000.6'
    export STEPS=18600000
fi
bash "$d/work.sh" "$t/pilot" white "$d/h2/g4jobs" "$rank" "$t/search-h2-$rank"
```

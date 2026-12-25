# Two missing orders out of 1,024

With exactly six pawnless White men and one Black pawn able to capture and promote either way, **1,022 ordered sets of winning moves occur**. Only NBR on one side and RK on the other is absent, in both orders. With three White men it occurs four times. We impose no game history and use unclocked play, including draws. See the [rules and earlier census](README.md).

| Winning types, up to swapping sides | Three White | Four | Five | Six | Six with no drawing move |
|---|---:|---:|---:|---:|---:|
| R and NBRK | 4 | 0 | 0 | 10 | 4 |
| NR and NBRK | 2 | 0 | 0 | 10 | 4 |
| NBR and RK | 4 | 0 | 0 | 0 | 0 |

[All 528 unordered pairs](population.csv) · [All six-White outcome counts and examples](six.csv)

The first two rows even have a matched pair. Put White kings on b8 and c8, rooks on d8 and d7, knight on a1 and bishop on c1. Black has only b2. **Only bxa1=R wins on the left.** Change just the bishop to a king and bxa1=N wins too. On the right, all promotions except queen win in both diagrams. Every other choice loses. See the last and sixth [certificates](rare.csv).

## Draws and practical choices

Of 48,923,906,250 diagrams, 44,909,888,700 have a win. Among those, **2,247,952,988 lose with either queen promotion**, and in 22 more the better queen promotion draws. Only one move wins in 1,702,082,188. The counts include positions with an immediate forced capture of the promoted piece. They describe a specific diagram distribution, with no claim about frequencies in real games. [Choice counts](choice.csv)

There are 12,141 ordered ten-move outcome strings at six and 12,484 across two through six. Only two diagrams at six have seven drawing moves. They are file reflections. One is `7N/8/7N/8/B7/8/1p6/KNK5 b - - 0 1`, giving DDDLD and DDLLD in NBRQK order. No diagram in this range has eight or more.

Requiring every non-win to lose leaves **1,014 ordered patterns** at six. We closed eight of the [13 previously outstanding unordered cases](open.csv). Five remain absent throughout two to six, namely NR/NRK, NBR/RK, NBR/NRK, NBR/BRK and NBR/RQK. Larger sizes remain untested here.

## Evidence and limits

We enumerated one representative of each file reflection in Rust on three remote machines. Six pawn files times 25 ordered target types times C(61,4) times 625 assignments to the other squares gives the total. The 210 tasks group by three representative files and 70 material multisets. The [worker measurements](time.csv) sum to 41,924 worker-seconds elapsed, overlapping across up to 48 concurrent CPU processes. Largest individual peak RSS was 577,024 KiB. This is a CPU table lookup experiment.

The six-White census depends on the [public pawnless tables](https://tablebase.lichess.ovh/tables/antichess/6-pawnless/). Direct legal move generation rechecked all 61,230 moves in the 6,123 representative diagrams against those same tables. Two repeated material shards matched byte for byte. A complete independent second implementation of the six-White sweep remains future work. In particular the absence claim depends on this enumeration.

For the eight new draw-free pairs we also replayed [all ten strategies per pair](rare.uci.gz) with independent C++ move generation, 3,066 states and 823 distinct rank lookups in 65 authenticated Atlas files. Replay requires neither Syzygy nor the census. Historical priority is uninvestigated for these counts.

## Reproduce

Use the [earlier setup](README.md#reproduction) for the small tables, six-man checksum manifest and Atlas files. Use GNU awk and GNU time. Run from a fresh build directory on Linux.

```sh
r=bench/pawn/captures/wdl
d=build/ternary
bash "$r/check-rare.sh" build/pawn/five
bash "$r/fetch-all.sh"
cargo build --locked --release --manifest-path "$r/../Cargo.toml" --target-dir "$d/target" --bin pair-wdl --bin pair-witness
JOBS=16 bash "$r/six.sh"
bash "$r/merge.sh"
SIX_DIR="$d/all" "$d/target/release/pair-witness" "$d/six.csv"
awk -f "$r/project.awk" "$r/results.csv" "$d/six.csv" | cmp - "$r/population.csv"
awk -f "$r/choice.awk" "$r/results.csv" "$d/six.csv" | cmp - "$r/choice.csv"
awk -f "$r/needed.awk" "$r/results.csv" "$d/six.csv"
bash "$r/make-rare.sh"
cmp "$d/rare.csv" "$r/rare.csv"
gzip -dc "$d/rare.uci.gz" | cmp - <(gzip -dc "$r/rare.uci.gz")
```

For distributed replay pass 1, 2 or 3 to six.sh on separate machines and gather the resulting CSV and time files in the same shards directory before merging.

# When draws matter

There are **185 distinct win/draw/loss patterns** for the five straight
promotions of a lone Black pawn against one to four White non-pawns.
Counting just which moves win hides two particularly rare cases. Each
occurs in exactly one diagram up to file reflection across all
2,515,971,910 legal parents in scope.

| Black results in NBRQK order | FEN before promotion |
|---|---|
| DLDWD | `5N2/6B1/7N/8/8/8/2p5/K7 b - - 0 1` |
| WDLDL | `8/8/8/7R/8/2K5/K2p4/B7 b - - 0 1` |

In the first position, only a queen wins and only a bishop loses.
In the second, only a knight wins. Bishop and queen draw.

| White pieces | Positions | Additional patterns | Cumulative |
|---:|---:|---:|---:|
| 1 | 2,410 | 20 | 20 |
| 2 | 357,000 | 77 | 97 |
| 3 | 34,662,500 | 63 | 160 |
| 4 | 2,480,950,000 | 25 | 185 |

The other 58 strings out of 3⁵ remain absent within these bounds.
There is no claim of impossibility with more material. The rules and
counting convention are the same as in the [minimum study](README.md).
The four-worker independent recount agreed on all 12,579,859,550
outcomes aggregated by material and pattern, including all 9,674 nonempty
bins. It also checked the representative FEN of each bin individually.

## Reproduce

For [the four-piece opposition data](four.csv), stage the compressed
rank files for all 350 classes of four against one from the
[five-man run](../../five/) directly in build/pawn/five. The driver
verifies SHA-256 after decompressing each group of five. Use a clean
build/pawn/rows directory. [The C++ reader](four.cpp) uses the
promoted unit as the anchor and only needs the first four buckets.
It accounts for identical pieces, restores file reflections and checks
the total separately for each of the 70 White material multisets.

~~~sh
bash bench/pawn/masks/four.sh
awk -F, 'FNR>1 {n[length($1)]+=$4; if(!a[$3]++) c[length($1)]++}
END{for(i=1;i<=4;i++)printf "%d %.0f %d\n",i,n[i],c[i]}' \
  bench/pawn/masks/{push,four}.csv
bash bench/cross-check/fetch.sh
mkdir -p build/mask-check
cargo run --locked --release --manifest-path bench/pawn/masks/Cargo.toml \
  --features four --target-dir build/pawn/audit -- build/cross-check/tables
~~~

The [Rust audit](audit.rs) requires Rust 1.97 or newer and reconstructs legal parents independently
on eight files. If White attacks the promoted unit, every legal reply
captures Black's last piece, so all five promotions win. Otherwise it
uses public Syzygy WDL after each move. The 40 independent jobs partition
the input by pawn file and the type of the lowest-index White square.
Each file is paired with every possible type once. Completed counts are
cached as build/mask-check/shard0.csv through shard39.csv. Start without
these files for a fresh audit. The comparison checks every nonempty material and
outcome bin, including the example in each row, and rejects any leftovers.

We used four remote workers. To split the computation, prefix the Cargo
command with `SHARDS=0-10`, `SHARDS=10-20`, `SHARDS=20-30` or
`SHARDS=30-40` on each worker, respectively. These ranges exclude their
upper endpoints and only generate checkpoints. Gather the 40 files into
one build/mask-check directory and repeat without SHARDS to compare.

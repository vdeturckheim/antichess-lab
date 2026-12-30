# Black refutes 23 of 27 White choices after 29...g4

The position follows [28...Kg6 29.e4](../) and **29...g4**. The White king on b8 came from a pawn promotion.

```text
1K6/8/6k1/4p3/1N2P1p1/7R/8/6N1 w - - 0 30
```

Black wins after **23** of the legal moves. We have no verdict here for **30.Ne2, 30.Rh5, 30.Rh6 or 30.Rh7**. The [31.Kc7 analysis](../kc7/) is several plies below 30.Ne2. The three rook offers force a king capture.

The short refutation of **30.Nf3** illustrates why a favorable endgame on one capture does not settle a position with multiple compulsory captures. Black chooses **30...gxf3**. White must play **31.Rxf3**. Black offers the king by **31...Kf6**, forcing **32.Rxf6**. The only remaining black piece is a pawn on e5, blocked by White's pawn on e4. Black wins by stalemate. The same line appears in the rank 0 certificate.

## Verification and discovery

The [23 win trees](sign.tsv) contain 228 expanded nodes in total. The largest contains 36. Each rank holds its own compressed strategies, scores, round metrics and GNU time output. From the [standard setup](../../#reproduce-on-linux) run

```bash
bash "$d/e4/rh7/replay.sh" "$t/tools" "$t/rh7"
```

The script regenerates all 27 legal moves, checks the two forced White captures in the example, verifies both board implementations and compares the checked histories against the inventory. No WDL or GPU is needed.

Discovery used the [resident CUDA scout](../../../../../../../gpu/). With a running service and one rank from 0 through 3 on each machine, reuse the generated legal list. The position keys include the entire opening history.

```bash
export SCOUT_POLICY=counter128 SCOUT_PARENTS=0 SCOUT_GROUP=0
awk -v r="$rank" '(NR-1)%4==r' "$t/rh7/legal" |"$t/tools/check" --positions |awk '{print $0"\t1"}' >"$t/input"
"$t/tools/scout" "$OWNER" "$t/tools/check" "$t/tools/bits" "$t/new" 1650000 <"$t/input"
```

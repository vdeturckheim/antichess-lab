# A narrower test after 1.c4 Nc6 2.g4

**2.g4 remains open.** The proposed Black strategy begins **2...b5 3.cxb5 Nf6 4.bxc6 Nxg4 5.cxd7 Nxh2 6.Rxh2 Kxd7 7.Rxh7 Rxh7**. The [8.f3 certificate](../../../bridge/f3/) and 41 smaller trees leave [seven gaps](seven) in 316,584 distinct states. Four gaps follow 8.a3, 8.Na3, 8.Nc3 and 8.Nh3 after the rook goes to h3 and 9.Bxh3 f5 10.Bxf5. The other three follow 8.Qa4 Ke6 9.Qxa7 Rxa7 and 10.a3, 10.Na3 or 10.Nc3.

## A proposed route to 10.a3

**Update.** [12...Rh3 draws in both capture orders](rh3/). This rules out the following plan as a forced Black win. Other choices on move 12 remain open.

One candidate is **10...Rxa3 11.Nxa3 Qxd2 12.Bxd2 Rh3 13.Nxh3 g5 14.Bxg5 Bd7 15.Bxe7 Kxe7 16.Rd1 Bxh3 17.Bxh3**. With 24 [checked supporting trees](a3.gz), the assembler visits 3,351 states from 10.a3 and finds only [the position after 17.Bxh3](key) missing. The new result establishes that the required Black win is impossible there. Black could also choose a different route.

For example, after 17...Kd7 the [small regression case](mini.gz) covers 18.Rxd7 Bxa3 and all three White captures. White can also play 18.Bxd7. A successful line against one capture leaves the other to check. The [pair of rook moves](pair) reached later in this alternative are search inputs only.

The deeper assembly combines 68 trees with 8.f3. It visits 320,092 distinct states and lists [eight unresolved histories](open.keys). A count can increase when one unexplored choice splits into several opposing replies. Neither count estimates remaining work.

## Reproduce

The [test commands](../) replay this snapshot. To test a proposed Black continuation, append a manifest and directory pair to `bash "$p/g4/assemble.sh" "$w" "$tmp/fresh"`. The assembler verifies inputs twice, writes missing histories to `gaps`, and creates `VERIFIED` only after a complete root passes both checkers.

The [cluster trials](runs/) include a wide GPU search (g4density, 14,130 of 18,759 target histories checked) and a hard subset (g4solo, one CPU success and zero GPU successes in 28 targets). The two runs have different slot budgets and inputs. Neither establishes a speedup in time to opening proof. The qbwave1 directory records the related 2.Qb3 trial.

Use the [cluster command](../../../bridge/CLUSTER.md) on four workers. Choose a fresh run name for each repeat.

```sh
dir=bench/deterministic/week/recovery/forcing/g4/runs/g4solo
read -r run side engine slots root ranks threads <"$dir/args"
gzip -dc "$dir/keys.gz" >jobs
./proof --run "repeat-$run" --engine "$engine" --threads "$threads" \
    --slots "$slots" --targets jobs "$side" "$root"
```

The metrics columns give rank, uncached histories, CPU solves, CPU milliseconds, GPU solves, GPU milliseconds and worker wall milliseconds. They exclude transport and final aggregation. The tally records history, result for the mover and replay visits. The coverage summary includes reuse. Searches share an evolving book and other workloads. The archives retain measurements for all these runs and full proofs for the strategy checks above.

# Why the king on f6 fails

After **17.f3 Rxf3 18.gxf3** there are 24 legal moves for Black. This experiment screened all 23 alternatives to 18...Rh3. The exact opening history is in [root](root). The search uses mandatory captures, non-royal kings and all five promotion choices.

**18...Kf6 loses to 19.f4.** Of ten legal White replies, seven allow verified Black wins (Kd1, Kf2, Bh3, Nh3, d4, e3 and e4). The remaining two, Bg2 and d3, are unnecessary for this conclusion and unclassified in this package. The proof after f4 covers every Black response. This is why counting how many White replies lose can mislead a Black search.

**18...Rh3 19.Nxh3 Kf6 loses to 20.f4** as well. The first strategy already contains the position after 19.f4 Rh3 20.Nxh3. Extracting that subtree and replaying it from the reordered history gave the second proof. Both complete histories passed the array and bitboard verifiers.

The seven immediate White wins after 18...c5, e5, Rd8, Rf8, Rg8, Rh1 or Rh4 reproduce earlier results. In all, [sign.tsv](sign.tsv) records 16 trees with 135,018 nodes, including repeated positions across trees. Positive sign means the player to move wins. This experiment leaves the root after 18.gxf3 open.

## Search record

[trials.tsv](trials.tsv) includes the initial screen (A), a second pass on five White responses to ...Kf6 (D), the decisive White search (E) and exploratory White probes (G). The 19.f4 run expanded 17,919,058 nodes in 2.6952 seconds. Times measure individual CPU searches plus extraction under concurrent load and exclude independent verification. Each row gives the exact arguments after the trial tag. The final argument for the executable is a fresh file for unresolved histories. A nonzero open count provides no game result.

The first pass gave 18...Kd6 and 18...Kf6 exceptionally small proof numbers (92 and 102) for the player to move, White. The White probe after 18...Kd6 19.f4 produced 33 verified trees and one hole. The 33 trees include descendants of 19...Rh3, so 33 is not a count of legal moves. The unresolved history in that probe continues 19...Rh3 20.Nxh3 Ba6.

## Replay

From the repository root on Linux with a C++23 compiler, SQLite and Zstandard installed, run

```sh
week=bench/deterministic/week
p="$week/recovery/strike/alternate"
out=$(mktemp -d)
bash "$week/build.sh" "$out/bin"
bash "$p/replay.sh" "$out/bin"
```

To also repeat the decisive search and recover the second proof from the first, run

```sh
bash "$week/alternatives/d5/build.sh" "$out/bin/jobs" "$out/share"
bash "$p/replay.sh" "$out/bin" "$out/share/split"
```

Neither replay requires a GPU or external tablebase.

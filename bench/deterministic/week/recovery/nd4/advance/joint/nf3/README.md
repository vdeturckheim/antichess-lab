# What remains after 14.Nf3?

After the [14.Bg2 proof](../), 14.Nf3 is the remaining White choice in that 13...Qh4 line. **Its outcome is unknown.** We tried 14...Qxh2 again. A 15-node tree covers 15.Rxh2. The harder capture was **15.Nxh2 Kc7 16.f3 Bxg4 17.fxg4 c5**. In this proposal, six White replies remain open after 17...c5. They are 18.Kf2, 18.Kd2, 18.Kd1, 18.Nc3, 18.g5 and 18.a4.

The first CPU trial after 15.Nxh2 used 133 million slots, profile 14, scale 8 and depth 6. It returned 21 verified siblings. The four workers then divided the six open histories in the [original order](0/open), round-robin starting at rank 0. Each search used 83.4 million slots, profile 13, scale 7 and depth 4. We preserved the resulting 427 checked subtrees and 139 pending histories. No additional choice closed. The 139 histories belong to a deeper cut and do not increase the opening count.

From the [joint replay](../#verify-without-cuda), reuse its variables and run

```sh
bash "$p/nf3/replay.sh" "$t/bin" "$t/runs" "$t/knight"
```

The first and full output directories reconstruct both proposals. To repeat any search row, take its history key from the first column of the CSV and use the corresponding parameters above.

```sh
"$t/bin/jobs/split" "$key" black "$slots" "$profile" "$scale" "$depth" "$t/pending" >"$t/subtrees"
```

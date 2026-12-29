# The 11.b3 obstacle

Continue the [8...Qc8 line](../bridge/) with **9.Ba6 Qxa6 10.Rh6 Nxh6 11.b3 Qxa2 12.Rxa2 Rd8 13.Rxa7**. Black has 15 choices here. Four have checked wins for White. The other eleven all require an answer to **14.Rxc7**. In two of those cases we have already checked the alternative White capture.

| Black move | Evidence |
|---|---|
| 13...Rb8, ...Rc8, ...Rd7, ...Kd7 | White wins |
| 13...Ra8 | Black wins after 14.Rxa8. Investigate 14.Rxc7 Ng4 15.fxg4 |
| 13...Ng4 | Black wins after 14.fxg4. Investigate 14.Rxc7 Ra8 15.fxg4 |
| Nine other moves | Only 14.Rxc7 is legal, still open in this snapshot |

The two investigated orders reach the same board, en passant state and clock. Replay any candidate separately with each history. A proof for Black along one path would answer 13.Rxa7. A refutation of one proposed continuation would still leave other choices.

The [frozen book](fresh.tsv.gz) contains 11,147 distinct histories and 436,719 replay nodes. Of these, 11,008 are under 12...Rd8 and 139 come from the other queen capture 11...Qxc6. These are additional histories relative to a local checkpoint. Many are deep descendants. The book supplies no outcome for 11.b3 or 1.c4.

```bash
p=bench/deterministic/experiments/planner
w=$(mktemp -d)
bash bench/deterministic/build.sh "$w/bin"
bash "$p/seeded/build.sh" "$w/dual"
bash "$p/rd8/verify.sh" "$w/bin" "$w/dual/audit"
```

# Where 15...Ba6 works

Continue the [rook exchange](../) with **14.Nd6 exd6**. Two of
the six previously unclassified choices now have checked Black wins.

| White move | Black reply | Checked states | Longest line in plies |
| --- | --- | ---: | ---: |
| 15.f3 | Ba6 | 104,176 | 106 |
| 15.Kb3 | Ba6 | 359,871 | 144 |

Combined with the parent archive, **13 of 17** legal White moves
lose here. The remaining four are King moves to b4, b2, c2 or d2.
After 15.Kb4 the capture 15...cxb4 is forced and reaches the shared
position in the parent experiment.

The other three all refute 15...Ba6 with **16.Ne2**. For each one,
15...Rh3 forces a choice between 16.Nxh3 and 16.gxh3. The knight
capture loses in all three cases. The following trial looks at
15...Kd8 instead.

| After | Black wins | Untested or unresolved White moves |
| --- | ---: | --- |
| 15.Kb2 Kd8 | 16/18 | 16.Ne2, Ka3 |
| 15.Kc2 Kd8 | 16/18 | 16.Ne2, e4 |
| 15.Kd2 Kd8 | 14/17 | 16.Ne2, e4, Ke2 |

## The expensive reply

In the 15.Kb3 line, Black can use the white king as a target.

```text
15.Kb3 Ba6 16.Kb4 Bxc4 17.Bxc4 cxb4 18.Bxf7 Kxf7
```

The last three captures are compulsory after 17.Bxc4. White now
has eight choices. In the 19.Ne2 branch, Black plays 19...d5
and covers all eleven replies. A direct completion trial stopped
after 13,800,000 calls. Splitting the position at move 20, searching
the harder children with a three-piece cutoff and joining checked
strategies gave a proof for 19.Ne2 with 79,616 states. The enclosing
certificate is checked again from the actual 15.Kb3 history.

## Replay and measurements

Use the same [Linux binaries](../../../../../../build.sh) and shell
as in the parent experiment. To check the combined result from the
repository root, run both commands.

```sh
d=bench/deterministic/week/alternatives/bc6/joint/retreat/b5
bash "$d/replay.sh" "$WEEK_BIN" old-cut
bash "$d/ba6/replay.sh" "$WEEK_BIN" ba6-cut
```

The second command checks the new claims independently. Two engines
verify 52 short trees (1,146 nodes) and the two longer DAGs (464,047
states). The [expected results](checked.tsv) use the same columns as
the parent archive. Negative signs here are the White refutations
after 16.Ne2.

The [scout rounds](gpu.tsv) include alternative trials. The banext
and twinBS batches include the two new proofs' upper branches, endg
and end20s cover the 19th and 20th decisions, and nd3g screens the
three other king moves. The [CPU requests](request.tsv) record
successful subproblems with the same fields and settings as in the
parent experiment. No endgame files are needed for replay.

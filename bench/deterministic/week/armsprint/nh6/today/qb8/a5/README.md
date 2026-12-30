# Where 19.a5 gets stuck

In the [17.Rh6 line](../../kb5/) play **17...Bxh6 18.Ke3 Bf8 19.a5**. White can win against every Black move except the still unclassified **19...d5**. Several shorter proposals failed on that last reply. Early failures when searching for a win on both sides leave its score unknown.

| Position | Checked wins | Still unresolved in this sample |
|---|---|---|
| After 19.a5 | White 16 of 17 | 19...d5 |
| After 19...d5 | Black 15 of 18 | 20.Ba3, Nc4, Kf4 |
| After 20.Ba3 Bxa3 | Black 10 of 16 | 21.a6, Nc4, Ne4, Kf2, Kf3, Kf4 |
| After 21.Kf3 | White 20 of 25 | 21...Bd6, Be7, Bf8, Rc8, g4 |

On 21...Kc8 a larger pilot produced a checked White strategy with 728,820 states. On 21...Rc8 the pilot offered no usable win and a Black search exhausted 127 million slots. Neither attempt is a result for ...Rc8.

[Search](search.tsv) and [completion](measure.tsv) rows follow the [parent schema](../). The saved wins use four-piece exits. The first screen after 19.a5 used 12.3 million slots. We allocated 2.55 million for each Black trial after ...d5, 5.55 million after ...Bxa3 and 4.2 million for each White trial after 21.Kf3. The last six unresolved replies were retried at 27.5 million slots. The [White](white.tsv) and [Black](black.tsv) signatures contain 36 and 25 histories, respectively.

Run the [parent build](../#replay-the-48-histories) and then the command below. The extra replay took [9.56 s](replay.time) and validates all four lists of legal moves, including which ones have no certificate.

```bash
A5=1 bash "$d/replay.sh" "$t/week" "$t/white" "$t/black" "$t/a5"
```

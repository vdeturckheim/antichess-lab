# Reusing 12.e4 after 11...g6

After the [Swiss line](../e4win/) through 11.bxa6, **11...g6 12.e3 g5 13.e4 reaches the same position as 11...g5 12.e4.** Pieces, turn and quiet clock agree. Black cannot capture en passant after the double push. The final pawn move precludes a return to the preceding history. The [21-reply strategy](../e4win/) applies with the same table assumptions. Other Black replies to 12.e3 still need proofs.

[scan.cpp](scan.cpp) indexes positions with a continuation in that proof and searches five more plies after each initial move. It stops upon a match reached by a clock reset and expands a repeated board only with greater depth remaining. The [UCI paths](result.txt) list the donor reply and remaining strategy height. The entry `root 0` means the complete strategy. Each match is a reusable position, not necessarily a separate defense.

| Initial move | Visits including repeats | Distinct matches |
|---|---:|---:|
| f5 | 1,148,841 | 0 |
| g6 | 1,531,798 | 21 |
| Kd8 | 1,927,324 | 8 |

CUDA search and proof joins also found two Black wins under the older 11...g6 12.e4 plan. [Independent replay](check.cpp) checks the full history through [17...Rxe8](rook.json) and [15...Kxd7](king.json), then checks eight and 127 tree nodes respectively. The [CPU certificates](../g6/) give the same verdicts. Earlier alternatives remain possible.

From the repository root, use Bash, xz and C++23. Only the first command requires external tables.

```bash
bash proving-c4/e4win/verify.sh
cd proving-c4/shortcuts
bash scan.sh 5 >actual
diff result.txt actual
c++ -std=c++23 -O3 check.cpp -o check
./check
```

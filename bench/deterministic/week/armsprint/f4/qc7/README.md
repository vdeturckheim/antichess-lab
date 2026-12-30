# 12.Qxc7 d4

From [6.b4](../), play 6...Qxg5 7.Qa4 Qxg2 8.Bxg2 a5 9.bxa5 Rxa5 10.Qxa5 d5 11.Bxd5 exd5 12.Qxc7. Black is considering 12...d4.

**13.Qxc8 loses.** After 13.Qxf7 Kxf7 Black beats ten of the seventeen White moves. The strategy narrows the other seven to nine distinct positions on move 16. They are listed in [open](open). The parent 12.Qxc7 remains unresolved.

Two details matter for reuse. After both 14.e3 and 14.e4 Black can play 14...dxe3, in the latter case en passant. After 15.dxe3 the boards coincide. Another branch requires checking promotion to a king, 14.c7 Bh3 15.Nxh3 Nf6 16.c8=K. Neither position has a verdict here.

The [extra Black strategy](win.zst) answers 14.Nh3 Bxh3 15.c7 d3 16.exd3. It has 19,956 states and 7,686 decisions. The four other gaps after 14.Nh3 remain. The proposed moves came from the [endgame-assisted search](../../../recovery/strike/ten-g3/pilot/). The proof replays without tables.

## Reproduce

Use the tools built in the [parent instructions](../). Run this additional command from the repository root.

```bash
bash "$d/qc7/replay.sh" "$t/week" "$t/qc7"
```

Both engines validate 105 trees and the separate decision stream. The script also checks the 17 legal continuations, both verifiers' output for every complete root, and the remaining frontier from 12.Qxc7. The 61,256 states visited during this partial traversal include unresolved positions. The ten complete certificates [sum to 1,709 states](verified). Replay took [0.58 s](replay.time) on the Linux worker.

[Search measurements](search.csv) use the same columns as the parent table. The 41 recorded split searches include unsuccessful follow-ups and total 2,101,973,815 expansions and 529.001 summed search seconds. The archive retains the fixed strategy at the move-16 checkpoint. Separate timing files record the assisted search and two checks of its output, with wall seconds, user seconds, peak KiB and exit code.

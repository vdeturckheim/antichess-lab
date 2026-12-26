# How to Statistically Win at Antichess

[Download EPUB](https://raw.githubusercontent.com/vdeturckheim/antichess-lab/main/book/antichess.epub) · [Read the PDF](antichess.pdf) · [Research paper](../papers/how-to-statistically-win-at-antichess.md) · [Data and C++ analysis](../bench/pareto/)

<img src="cover.png" alt="How to Statistically Win at Antichess, Antichess Lab second edition" width="280">

**Second edition · 145 pages · 23 chapters · 61 board diagrams and two charts.** Play through eleven complete Lichess games, then work through the exercises with the moves hidden. The reflowable EPUB and the PDF have the same text. EPUBCheck 5.2.1 reported no errors or warnings.

| Start here | PDF | Lesson |
|---|---:|---|
| [Opening frequencies](front.md) | 4 | Choosing what to learn and when to stop memorizing |
| [Both seats after 1.e3 b5](long/b5.md) | 19 | Four complete games |
| [The bishop offer](long/offer.md) | 45 | Two queens, five promotions and a pawn push that decides the game |
| [Flank openings](long/flanks.md) | 56 | Transpositions and the losing knight move |
| [The d-pawn games](practice.md) | 65 | A forced win and two departures from the script |
| [Playing Black](long/black.md) | 74 | The d4 and e4 repertoires and selected d3 branches |
| [Endings](long/endings.md) | 99 | Queen geometry, promotion, defense and the draw clock |
| [The 1.c4 experiment](long/c4.md) | 127 | How far a verified win reaches |
| [Testing your progress](back.md) | 135 | Rating effects, four weeks of drills and study notes |

The [case files](long/) include a native replay tool and 43 independently checked position certificates. The study describes observed play. It cannot tell you how many games reading a book will win. The [first edition](https://github.com/vdeturckheim/antichess-lab/tree/68e0305/book) remains available.

## Build the editions

Run on Linux with Python 3, DejaVu and Liberation fonts. The publishing code uses the included PNGs. The game analysis is a separate C++ program.

```sh
python3 -m venv build/book-env
build/book-env/bin/pip install -r book/requirements.txt
bash book/assemble.sh
build/book-env/bin/python book/build.py
```

To regenerate diagrams after changing the placement fields in [boards.txt](boards.txt), use awk and librsvg from this folder. The optional square names highlight tactical details. The board uses the DejaVu Sans chess glyphs.

```sh
awk -f boards.awk boards.txt long/*.boards
for f in figures/*.svg cover.svg coverage.svg depth.svg; do
  out="${f%.svg}.png"
  case "$f" in coverage.svg|depth.svg) out="figures/$out";; esac
  rsvg-convert "$f" -o "$out"
done
```

Artwork and typesetting are part of the project. The eleven scores come from the CC0 Lichess archive and contain no player names.

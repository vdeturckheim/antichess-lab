# How to Statistically Win at Antichess

[Download EPUB](https://raw.githubusercontent.com/vdeturckheim/antichess-lab/main/book/antichess.epub) · [Read the PDF](antichess.pdf) · [Research paper](../papers/how-to-statistically-win-at-antichess.md) · [Data and C++ analysis](../bench/pareto/)

<img src="cover.png" alt="How to Statistically Win at Antichess, Antichess Lab field guide 01" width="280">

A 24-chapter pocket guide to choosing what to practice. Try the diagrams on a board, then check your answers. The [first section](front.md) explains what players actually face, the [practice section](practice.md) teaches forced lines and the [last section](back.md) gives the limits of the data and seven ten-minute sessions.

The linked 27-page PDF and reflowable EPUB 3 contain the same lessons. The first edition was checked with Poppler and EPUBCheck 5.2.1.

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
awk -f boards.awk boards.txt
for f in figures/*.svg cover.svg coverage.svg; do
  out="${f%.svg}.png"
  if [ "$f" = coverage.svg ]; then out=figures/coverage.png; fi
  rsvg-convert "$f" -o "$out"
done
```

Artwork and typesetting are part of the project. No Lichess account names or game dumps are included.

# Advent of Code 2026


## Download a puzzle input

Set `AOC_TOKEN` to the value of your Advent of Code `session` cookie. To save
the 2026 day 1 input to `inputs/day1_input.txt`, run the following command.

```bash
pixi run get 1
```

Use `--dest DIR` to choose the output directory or `--year YEAR` to choose the
puzzle year. You can also run `python3 get.py 1` directly.


## Mojo Days

Build a puzzle with the local Mojo compiler from `../../modular` and run the
executable directly to measure startup.

```bash
pixi run build-native mojo/day1.mojo -o .pixi/day1
./.pixi/day1
```

The task uses the `mojo/optional-max-runtime` branch and passes
`--no-max-runtime`. On a fresh checkout, build the compiler and its matching
standard library, then fetch the Mojo package sources at the tag in `pixi.toml`.
The local compiler needs source imports because the Pixi packages were compiled
with a different Mojo version.

```bash
(cd ../../modular && ./bazelw build //Mojo/tools/mojo:mojo //Mojo/stdlib/std:std)
git clone --depth 1 --branch nightly-2026-12-01-b5f4aba \
    https://github.com/sstadick/mojoverse.git .pixi/mojoverse
```

## Goose Days

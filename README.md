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
standard library, then fetch the Mojo package sources at the tags in `pixi.toml`.
The local compiler needs source imports because the Pixi packages were compiled
with a different Mojo version.

```bash
(cd ../../modular && ./bazelw build //Mojo/tools/mojo:mojo //Mojo/stdlib/std:std)
git clone --depth 1 --branch nightly-2026-12-01-b5f4aba \
    https://github.com/sstadick/mojoverse.git .pixi/mojoverse
# bstr is pinned to a newer tag than extramojo and mojopt.
git -C .pixi/mojoverse fetch --depth 1 origin tag nightly-2026-12-06-470807f
git -C .pixi/mojoverse worktree add --detach ../mojoverse-bstr nightly-2026-12-06-470807f
```

### Day 3 on the GPU

```bash
pixi run -e gpu day3-gpu
```

This runs part B on a supported GPU with the same embedded input as `mojo/day3.mojo`.
Each block takes a starting tree and splits the remaining trees among its threads.
The GPU runtime is only needed in the `gpu` environment.

### Day 11B: brute force on the RTX 5080

Use the **Pixi GPU environment** (not `build-native`). The program uses the same
embedded instructions as `mojo/day11.mojo`. Ranges are inclusive:

```bash
pixi run -e gpu day11-gpu --range -1000000 1000000
pixi run -e gpu mojo run --target-accelerator sm_120 mojo/test_day11_gpu.mojo
# Opt-in: all 2^64 inputs. This is a multi-year run.
pixi run -e gpu day11-gpu --full
```

The sweep uses bounded launches, independent candidates per GPU lane and a
per-block count. Near the signed limits it widens the accumulator to avoid
wraparound. Every ten seconds it prints the next unchecked input and a running
count. To continue after an interruption, use `--range NEXT LAST` and add the
saved count to the new result (use `9223372036854775807` for LAST on a full sweep).
Use the same program/input when resuming.

The default visible CUDA device must be the 5080. On multi-GPU systems, set
`CUDA_VISIBLE_DEVICES` to its GPU UUID if needed. If MAX reports an NVML
version mismatch, make sure the loaded kernel driver and user-space NVIDIA
libraries match (a reboot after a driver update is usually sufficient).

## Goose Days

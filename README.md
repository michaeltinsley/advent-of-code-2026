# Advent of Code 2026

[![uv](https://img.shields.io/endpoint?url=https://raw.githubusercontent.com/astral-sh/uv/main/assets/badge/v0.json)](https://github.com/astral-sh/uv)
[![Mojo](https://img.shields.io/badge/Mojo-1.2+-ff4b1f?logo=fire&logoColor=white)](https://www.modular.com/mojo)
[![CI](https://github.com/michaeltinsley/advent-of-code-2026/actions/workflows/ci.yaml/badge.svg)](https://github.com/michaeltinsley/advent-of-code-2026/actions/workflows/ci.yaml)

[Advent of Code 2026](https://adventofcode.com/) solutions in [Mojo](https://www.modular.com/mojo).

## Setup

This repository uses [uv](https://github.com/astral-sh/uv) to manage the Mojo toolchain.

```sh
uv sync --locked
```

## Daily commands

Run these commands from the repository root.

| Command             | Action                                                           |
| ------------------- | ---------------------------------------------------------------- |
| `make`              | List available tasks                                             |
| `make day DAY=1`    | Run `src/day_01/main.mojo`                                       |
| `make test DAY=1`   | Run all `test_*.mojo` files for day 01                           |
| `make test`         | Run tests for every day                                          |
| `make format`       | Format all Mojo files under `src/`                               |
| `make format-check` | Check formatting without changing files                          |
| `make check`        | Check formatting, then run all tests (same as CI; ignores `DAY`) |

# Project analysis (detailed)

*Read time: 11 mins*

Based on `main` at [5dc2986](https://github.com/saru2020/cpu_bound_task_poc/tree/5dc29862aa9f22bf7de5fb91c54f34871c0e6a82) (2025-12-06), analysed on 2026-11-28. Short version: [PROJECT_ANALYSIS.md](PROJECT_ANALYSIS.md).

## Purpose and current status

The repository backs a blog post, kept here as `blog.md` and as a standalone page in `blog.html`, which argues that Go and Rust beat Python for CPU-bound work because Python threads cannot run bytecode in parallel. The same task, a sum of squares over 50 million numbers per worker, is written three times:

- `python/python_cpu_thread.py`: four `threading.Thread` workers.
- `go/main.go`: four goroutines with `runtime.GOMAXPROCS(workers)`.
- `rust/main.rs`: four `std::thread` workers, built with `rustc -O`.

`run_benchmarks.sh` runs the Python version, builds and runs the Go and Rust versions when `go` and `rustc` are on `PATH`, times each with the shell's `time` and prints a comparison and a winner.

Status: two commits on 2025-12-06 (`f1ca219` code, `5dc2986` blog material), nothing since. The repository is public with no issues, no pull requests from others, no licence, no CI and no deployment. It runs as documented, but the Go and Rust times it reports do not measure the task (see [Risks and known issues](#risks-and-known-issues)).

## Tech stack

| Part | Declared in the repository | Tested here | Latest on 2026-11-28 | Support |
|---|---|---|---|---|
| Go | `go 1.21` in `go/go.mod`, module `cpu-go`, no dependencies | 1.21.13, 1.27.4 | 1.27.4 | 1.21 reached end of life on 2024-08-13; 1.26 and 1.27 are supported |
| Rust | nothing: `rustc main.rs -O`, no Cargo project | 1.100.1, 1.100.0 (Ubuntu 24.04) | 1.100.1 | only the latest stable release is supported |
| Python | nothing: `PY=python3` from `PATH` | 3.9.6 (macOS `/usr/bin/python3`), 3.12.3 (Ubuntu 24.04), 3.14.4, 3.14.4 free-threaded | 3.15.2 | 3.9 reached end of life on 2025-10-31 and 3.10 on 2026-10-01; 3.11 to 3.15 are supported |
| Shell | `#!/usr/bin/env bash` | 3.2.57 (macOS `/bin/bash`), 5.3.20, 5.2.21 (Ubuntu 24.04) | | |

There are no third-party libraries: the Python file imports `sys`, `threading` and `time`, the Go file only the standard library, and the Rust file only `std`.

## Architecture

```
README.md                     overview and run instructions
blog.md, blog.html            the blog post (Markdown and standalone HTML)
blog_banner.png               1536x1024 banner used by both versions of the post
run_benchmarks.sh             entry point: runs, builds and times the three programs
python/python_cpu_thread.py   Python threads
go/main.go, go/go.mod         Go goroutines
go/cpu_go                     committed build output (Mach-O x86_64)
rust/main.rs                  Rust threads
rust/cpu_rust                 committed build output (Mach-O x86_64)
```

Each program takes `<N> <workers>`, starts `workers` threads that each sum `i*i` for `i` below `N`, waits for them and prints its own wall time. Every worker does the full `N` iterations, so four workers do four times the work of one: perfect scaling would show the same time for one and four workers.

The script fixes `N=50000000` and `WORKERS=4` (`run_benchmarks.sh` lines 7 and 8). It wraps each program in `time` inside a command substitution, reads the `real` line with `extract_time` (lines 11 to 23), prints the three times and picks the smallest with an `awk` comparison (lines 84 to 100). There are no external services, no stored data and no API.

```mermaid
flowchart TD
    S["run_benchmarks.sh, N=50000000, WORKERS=4"] --> P["python3 python/python_cpu_thread.py"]
    S -->|"go on PATH"| GB["go build -o cpu_go in go/"]
    GB --> G["./go/cpu_go"]
    S -->|"rustc on PATH"| RB["rustc main.rs -O in rust/"]
    RB --> R["./rust/cpu_rust"]
    P --> T["time: real seconds of each process"]
    G --> T
    R --> T
    T --> W["comparison table and winner"]
```

## Getting started, as verified

- Prerequisites: bash and `python3`. Go and `rustc` are optional; without them the script prints "Go not found; skipping Go build/run." or "rustc not found; skipping Rust build/run." and carries on.
- Configuration: none. There are no environment variables; change `N` or `WORKERS` at the top of `run_benchmarks.sh`.
- Install: nothing to install.
- Run, from the repository root: `./run_benchmarks.sh`. This worked with Python 3.9.6 and 3.14.4, Go 1.21.13 and 1.27.4, Rust 1.100.1, under macOS `/bin/bash` 3.2 and bash 5.3, and in an Ubuntu 24.04 container with Python 3.12.3, Go 1.21.13 and Rust 1.100.0. On the machine described under [Performance and scalability](#performance-and-scalability) it takes about 5 to 7 seconds, almost all of it Python.
- Run one program: `python3 python/python_cpu_thread.py 50000000 4`, `cd go && go build -o cpu_go && ./cpu_go 50000000 4`, or `cd rust && rustc main.rs -O -o cpu_rust && ./cpu_rust 50000000 4`.
- Test: there are no tests.
- Deploy: nothing is deployed. GitHub Pages is not enabled for the repository, and it has no workflows, deployments, environments or webhooks.

Not verified: Windows, where the script needs a bash; and the machine the blog's figures came from.

## Code quality

The code is short and readable, with the same structure in all three languages. The problems are about what gets measured:

- `go/main.go` line 19 discards the sum (`_ = s`). The compiler inlines `cpuTask` into the goroutine and drops the multiply and the add as dead code; the disassembly of `main.main.func1` (`go tool objdump`) is a three-instruction countdown loop (`SUB $1`, `CMP $0`, `BGT`) with Go 1.27.4. The loop still runs, so the time grows with `N` (13.4 ms for 50 million, 129 ms for 500 million), but it counts without computing anything.
- `rust/main.rs` line 12 discards the sum (`let _ = s;`) and `rustc -O` removes the loop: four workers took 72 µs for 50 million iterations each and 82 µs for 5 billion. Returning and printing the sum is not enough on its own; the optimiser then computes it in closed form (49 to 85 µs up to 5 billion iterations, with correct results). Passing the loop index through `std::hint::black_box` (stable since Rust 1.66) restores the loop: 18.5 ms for 50 million, 199 ms for 500 million.
- The three programs do different arithmetic. Python's integers are exact and unbounded, so each worker's sum (about 4.2 x 10^22 for 50 million) is computed exactly with big-integer additions; Go's `int` wraps at 2^63; Rust's `u128` is exact. None of them prints its sum, so nothing shows whether the three agree.
- `run_benchmarks.sh` sets `ROOT` on line 4 and never uses it (shellcheck SC2034). The Python path on line 30 and the `cd go` and `cd rust` on lines 37 and 50 are relative to the caller's folder.
- When the Python run fails, its output is captured on line 30 and `set -e` stops the script before it is printed, so the failure is silent apart from the exit status.
- `extract_time` and the `printf` calls depend on the locale's decimal separator (see Risks).
- Argument handling differs: Go ignores `strconv.Atoi` errors (lines 27 and 28), so `abc` becomes 0 iterations; Rust panics on `unwrap()` (lines 21 and 22); Python raises `ValueError`.
- Style: `gofmt -l` lists `go/main.go`, which uses four spaces instead of tabs. `ruff check` passes with the default rules; `ruff format` would add blank lines, wrap the long `print` on line 36 and switch to double quotes.

There is no duplicated logic and no dead code beyond `ROOT`.

## Testing

There are no tests and no CI. The only check is running the script and reading the output. The most important missing check is that the three programs compute the same result, which would have caught the Go and Rust problems.

## Security

- Dependencies: none, so there is nothing for Dependabot to watch (its alerts are disabled for the repository). `osv-scanner` found one package, `cpu-go` itself, and no issues.
- Secrets: `gitleaks` found nothing in the working tree or in the history of both commits.
- Input: only command-line arguments. Nothing touches the network or the file system beyond building into `go/` and `rust/`.
- Committed binaries: `go/cpu_go` (2.5 MB) and `rust/cpu_rust` (490 KB) are x86_64 macOS executables that a reader cannot check against the source. The script never uses them, because it rebuilds both before running and skips a language whose compiler is missing.
- Licence: there is none, so others have no stated right to reuse the code or the post.

## Performance and scalability

Measured on an Apple M4 Max (12 performance and 4 efficiency cores) while other jobs were running, so the figures are indicative. Each program's own wall time, `N` = 50 million per worker, best of three:

| Program | 1 worker | 4 workers |
|---|---|---|
| Python 3.14.4, default build | 1.17 s | 4.46 s |
| Python 3.14.4, free-threaded | 1.06 s | 1.52 s |
| Python 3.9.6 | 1.71 s | 6.73 s |
| Go 1.27.4, code on `main` (countdown loop only) | 12.8 ms | 12.9 ms |
| Go 1.27.4, sum returned and used | 13.6 ms | 13.8 ms |
| Rust 1.100.1, code on `main` | | under 0.2 ms at any `N` |
| Rust 1.100.1, sum returned, loop index through `black_box` | 17.8 ms | 18.4 ms |

What this shows:

- With the default Python build, four threads take almost four times as long as one: the GIL point holds.
- The free-threaded build (PEP 703, officially supported since Python 3.14 under PEP 779) runs the four threads in parallel, about 2.8 times the throughput of one thread, so "Python threads cannot use more than one core" is true only of the default build.
- Go and Rust, once they do the work, scale perfectly to four workers. With four workers they are about 320 times (Go) and 240 times (Rust) faster than the default Python 3.14 build here.

The script reports something else. It times each process with `time`, and it builds the Go and Rust binaries just before timing their first launch. On macOS that first launch took between 0.18 and 1.16 s in these runs, the following ones 0.01 to 0.03 s. On `main` the script reported Go at 0.845 s and 1.032 s and Rust at 0.487 s and 0.250 s in two runs, while the programs themselves measured 21.6 ms and 15.7 ms for Go and 82 µs and 84 µs for Rust. With the program fixes and one untimed run of each binary first, the same script reports Python 3.14.4 at 5.133 s, Go at 0.030 s and Rust at 0.038 s, process start included: Go and Rust come out about 170 and 135 times faster.

The blog's figures (Python 7.376 s, Go 0.278 s, Rust 0.330 s, a gap of 22 to 27 times) are most likely the same artefact. The committed programs cannot have spent that time computing: run under Rosetta, the committed binaries take 13.4 ms (Go) and 0.23 ms (Rust) for 50 million iterations per worker, and 129 ms and 0.12 ms for 500 million. Not verified: the machine the post was measured on.

## Tooling and delivery

- No CI, no hooks, no linter or formatter configuration, no containers and no environments.
- `shellcheck run_benchmarks.sh` reports SC2034 (`ROOT` unused) and exits 1.
- Running the script rebuilds `go/cpu_go` and `rust/cpu_rust`, which are tracked, so every run leaves the checkout modified. There is no `.gitignore`.
- The `main` branch is not protected. GitHub Pages is off (`has_pages` is false and the Pages API returns 404), and there are no deployments, so merging to `main` publishes nothing.

## Documentation

- `README.md` explains what the repository is and how to run it, but line 8 names `python/cpu_thread.py`; the file is `python/python_cpu_thread.py` (corrected in the change that adds these documents). The `chmod +x` step is harmless but not needed, because the script is committed as executable. Line 28 says the trend "should show Python not scaling with threads while Go/Rust do", but the script only runs four workers, so its output cannot show scaling.
- `blog.md` and `blog.html` carry the same post. Their title mentions Node.js, which the repository has no example for. The results list gives Python as "~7.3376s" while the output block below it says 7.376 seconds. The Go and Rust results and the "near-linear speedup" claims are not backed by the code as committed (see above). `blog.html` is not served from this repository.

## Risks and known issues

| ID | Severity | Issue | Evidence |
|---|---|---|---|
| R1 | High | The Go and Rust programs do not compute what they time: Go runs an empty countdown loop, Rust skips the loop | `go/main.go` line 19, `rust/main.rs` line 12; disassembly and scaling runs in [Code quality](#code-quality) |
| R2 | High | The script's Go and Rust times are mostly the first launch of a freshly built binary on macOS | 0.25 to 1.03 s reported against 0.08 to 21.6 ms measured inside the programs; see [Performance and scalability](#performance-and-scalability) |
| R3 | Medium | The published results in `blog.md` and `blog.html` repeat R1 and R2: the post shows Go and Rust 22 to 27 times faster than Python, while the corrected programs measure 135 to 170 times by process time and 240 to 320 times by their own wall time | `blog.md` lines 24, 25 and 43 to 47; `blog.html` lines 173, 174 and 192 to 196 |
| R4 | Medium | The GIL conclusion depends on the Python build; free-threaded 3.14t runs these threads in parallel | 1.52 s against 4.46 s for four threads |
| R5 | Medium | Run from any other folder, the script stops after "Running Python" with exit status 2 and no message | `run_benchmarks.sh` lines 4, 30, 37 and 50 |
| R6 | Medium | Under macOS `/bin/bash` 3.2 with a comma decimal locale such as `de_DE.UTF-8`, `awk` reads every time as whole seconds: Python 4.598 s was printed as "4,000 seconds", Go and Rust as "0,000 seconds", and Go was named the winner | `run_benchmarks.sh` lines 14 to 22, 68 to 76 and 95 |
| R7 | Low | Committed x86_64 binaries are stale, unused and rewritten by every run | `go/cpu_go`, `rust/cpu_rust`; no `.gitignore` |
| R8 | Low | No tests or CI, and nothing checks that the three programs agree | see [Testing](#testing) |
| R9 | Low | `go/go.mod` declares Go 1.21, which reached end of life on 2024-08-13; macOS `/usr/bin/python3` is 3.9.6, which reached end of life on 2025-10-31 | see [Tech stack](#tech-stack) |
| R10 | Low | Argument errors are handled three different ways, and Go silently turns bad input into 0 | `go/main.go` lines 27 and 28 |
| R11 | Low | No licence | repository metadata |
| R12 | Low | The README names a file that does not exist | `README.md` line 8 |

There are no open issues and no pull requests from others.

## Strengths

- Small: 97 lines of code across the three programs plus an 89-line script (cloc), the same algorithm in each language, and nothing to install beyond the toolchains.
- The Python half of the experiment is sound: with the default build, four threads take about four times as long as one.
- The script works with the bash that ships with macOS as well as bash 5, and skips a language cleanly when its compiler is missing.
- The post and the code live together, so readers can rerun what they read about.

Next: [IMPROVEMENT_PLAN_DETAILED.md](IMPROVEMENT_PLAN_DETAILED.md).

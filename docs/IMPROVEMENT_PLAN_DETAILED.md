# Improvement plan (detailed)

*Read time: 12 mins*

For `main` at [5dc2986](https://github.com/saru2020/cpu_bound_task_poc/tree/5dc29862aa9f22bf7de5fb91c54f34871c0e6a82) (2025-12-06), written on 2026-11-28. Short version: [IMPROVEMENT_PLAN.md](IMPROVEMENT_PLAN.md). Evidence: [detailed analysis](PROJECT_ANALYSIS_DETAILED.md).

There is no P0 item: no security problem was found. The priorities run from P1 (high value) to P3 (long term). Six items have pull requests, and IMP-15 is done alongside these documents. The four pull requests change different files, or different parts of `run_benchmarks.sh`, and merge cleanly in any order; once IMP-07 is on `main`, CI runs the others.

| ID | Priority | Item | Status |
|---|---|---|---|
| IMP-01 | P1 | Make the Go and Rust programs do the work they time | Addressed in [#3](https://github.com/saru2020/cpu_bound_task_poc/pull/3) |
| IMP-02 | P1 | Keep first-launch cost out of the timings | Addressed in [#3](https://github.com/saru2020/cpu_bound_task_poc/pull/3) |
| IMP-03 | P1 | Correct the results published in the post | Proposed |
| IMP-04 | P2 | Run the script from any folder | Addressed in [#4](https://github.com/saru2020/cpu_bound_task_poc/pull/4) |
| IMP-05 | P2 | Read times the same way in every locale | Addressed in [#4](https://github.com/saru2020/cpu_bound_task_poc/pull/4) |
| IMP-06 | P2 | Stop tracking the compiled binaries | Addressed in [#2](https://github.com/saru2020/cpu_bound_task_poc/pull/2) |
| IMP-07 | P2 | Build and run the benchmarks in CI | Addressed in [#1](https://github.com/saru2020/cpu_bound_task_poc/pull/1) |
| IMP-08 | P2 | Show the output of a program that fails | Proposed |
| IMP-09 | P2 | Show scaling, and allow another Python build | Proposed |
| IMP-10 | P3 | Check in CI that the three programs agree | Proposed |
| IMP-11 | P3 | Validate arguments the same way in all three programs | Proposed |
| IMP-12 | P3 | Move `go/go.mod` to a supported Go release | Proposed |
| IMP-13 | P3 | Format the Go and Python files | Proposed |
| IMP-14 | P3 | Add a licence | Proposed |
| IMP-15 | P3 | Correct the README and link these documents | Addressed alongside these documents |

## Fixes

### IMP-01, P1: Make the Go and Rust programs do the work they time

- Problem and evidence: both programs throw the sum away (`go/main.go` line 19, `rust/main.rs` line 12). Go 1.27.4 compiles the worker to a countdown loop without a multiply, and `rustc -O` removes the loop: four Rust workers took 72 µs for 50 million iterations each and 82 µs for 5 billion. See [Code quality](PROJECT_ANALYSIS_DETAILED.md#code-quality).
- Proposed change: each worker returns its sum. Go adds it to an `atomic.Uint64`; Rust collects the results from `join()` and passes the loop index through `std::hint::black_box`, because with the sum returned alone the optimiser switches to the closed form. All three programs, Python included, print the sum of the results modulo 2^64.
- Benefit: the comparison times the computation, and matching checksums show that the three programs agree.
- Effort: S. Risk: low; `black_box` keeps the Rust loop scalar, like the Go loop.
- Dependencies: none.
- Acceptance criteria: with four workers of 50 million, all three print 328960700901149440, the closed-form value; the Go worker contains a multiply instruction when built with Go 1.21.13 and 1.27.4; the Go and Rust times grow about tenfold from 50 to 500 million iterations (measured: 13.9 to 139.6 ms and 18.8 to 182.9 ms).
- Status: Addressed in [#3](https://github.com/saru2020/cpu_bound_task_poc/pull/3).

### IMP-02, P1: Keep first-launch cost out of the timings

- Problem and evidence: `run_benchmarks.sh` builds each binary and then times its first launch. On macOS the first launch took 0.18 to 1.16 s and later ones 0.01 to 0.03 s, so on `main` the script reported Go at 0.845 s and Rust at 0.487 s while the programs measured 21.6 ms and 82 µs. See [Performance and scalability](PROJECT_ANALYSIS_DETAILED.md#performance-and-scalability).
- Proposed change: run each binary once, untimed, with `1 1` straight after building it.
- Benefit: the reported time is the run itself plus process start.
- Effort: S. Risk: low; two very short extra runs.
- Dependencies: none; it ships with IMP-01.
- Acceptance criteria: with IMP-01, the script reports Go and Rust within a few hundredths of a second of the programs' own wall time (measured: 0.030 s and 0.038 s against 14.1 ms and 19.0 ms).
- Status: Addressed in [#3](https://github.com/saru2020/cpu_bound_task_poc/pull/3).

### IMP-04, P2: Run the script from any folder

- Problem and evidence: `ROOT` is set on line 4 and never used (shellcheck SC2034), and the paths on lines 30, 37, 39, 50 and 52 are relative to the caller's folder. Run from `/tmp`, the script printed "Running Python (threads, demonstrates GIL)..." and stopped with exit status 2.
- Proposed change: `cd "$ROOT"` once `ROOT` is set.
- Benefit: `path/to/run_benchmarks.sh` works from anywhere, and shellcheck is clean.
- Effort: S. Risk: low.
- Dependencies: none.
- Acceptance criteria: run from `/tmp`, the script prints every result and exits 0; `shellcheck run_benchmarks.sh` exits 0.
- Status: Addressed in [#4](https://github.com/saru2020/cpu_bound_task_poc/pull/4).

### IMP-05, P2: Read times the same way in every locale

- Problem and evidence: with macOS `/bin/bash` 3.2 and `LC_ALL=de_DE.UTF-8`, `time` prints `0m4.598s` with a decimal point, but `awk` reads numbers with the locale's decimal comma, so every time became whole seconds: the script printed "Python: 4,000 seconds", "0,000 seconds" for Go and Rust, and named Go the winner. Bash 5.3 prints its times with a comma in that locale and gets them right.
- Proposed change: `export LC_ALL=C` at the top of the script.
- Benefit: correct figures and winner in any locale.
- Effort: S. Risk: low; the programs print ASCII only.
- Dependencies: none.
- Acceptance criteria: under bash 3.2 with `LC_ALL=de_DE.UTF-8` and under bash 5.3 with `LANG=de_DE.UTF-8`, the comparison shows the times from the `real` lines, with a decimal point.
- Status: Addressed in [#4](https://github.com/saru2020/cpu_bound_task_poc/pull/4).

### IMP-11, P3: Validate arguments the same way in all three programs

- Problem and evidence: Go ignores `strconv.Atoi` errors (`go/main.go` lines 27 and 28), so `abc` runs 0 iterations and `-1` workers runs nothing, both reported as success; Rust panics on `unwrap()` (`rust/main.rs` lines 21 and 22); Python raises `ValueError`.
- Proposed change: in all three, accept a non-negative `N` and at least one worker, and otherwise print the usage line and exit 1.
- Benefit: bad input fails the same, clear way everywhere.
- Effort: S. Risk: low.
- Dependencies: IMP-01, to avoid conflicting edits.
- Acceptance criteria: `abc`, `-1` and `0` workers give the usage line and exit status 1 in all three programs.
- Status: Proposed.

## Upgrades

No dependencies need upgrading; there are none. Python and Rust versions are not declared: the code runs unchanged on Python 3.9.6, 3.12.3 and 3.14.4 and builds with Rust 1.100.0 and 1.100.1.

### IMP-12, P3: Move `go/go.mod` to a supported Go release

- Problem and evidence: `go 1.21` reached end of life on 2024-08-13; 1.26 and 1.27 are supported. The CI workflow from IMP-07 reads this file, so it builds with Go 1.21.13.
- Proposed change: set `go 1.26` (or `go 1.27`). The code needs nothing newer than Go 1.19 (`atomic.Uint64`, from IMP-01) and vets and builds with 1.21.13 and 1.27.4. The per-iteration loop variables of Go 1.22 change nothing here, because the goroutine does not use the loop variable. Migration: edit the directive, run `go vet ./...` and the script.
- Benefit: CI and new contributors build with a supported compiler.
- Effort: S. Risk: low; a local Go older than the new directive downloads the newer toolchain under the default `GOTOOLCHAIN=auto`, or stops with an error under `GOTOOLCHAIN=local`.
- Dependencies: IMP-07, so CI checks the new version.
- Acceptance criteria: `go vet` and `run_benchmarks.sh` pass in CI with the new version.
- Status: Proposed.

## Enhancements

### IMP-09, P2: Show scaling, and allow another Python build

- Problem and evidence: `README.md` line 28 says the output should show Python not scaling with threads while Go and Rust do, but the script only runs four workers, so no output shows scaling. The free-threaded Python 3.14 build runs the threads in parallel (1.52 s against 4.46 s for four threads with the default build), so the result depends on the interpreter.
- Proposed change: run each program with one and with four workers and print the ratio; take `PY` from the environment (`PY=${PY:-python3}`), so `PY=python3.14t ./run_benchmarks.sh` compares the free-threaded build.
- Benefit: the output shows the post's claim directly, for either Python build.
- Effort: M. Risk: low; the one-worker runs add about 1.2 s with Python 3.14.
- Dependencies: IMP-01.
- Acceptance criteria: the comparison shows times for one and four workers and a ratio per language; with the default build, Python's four-worker time is about four times its one-worker time.
- Status: Proposed.

## Testing

### IMP-07, P2: Build and run the benchmarks in CI

- Problem and evidence: there is no `.github/workflows/`; nothing builds the Go and Rust code or runs the script when it changes.
- Proposed change: `.github/workflows/ci.yml` on pull requests and pushes to `main`, on `ubuntu-24.04`: Go from `go/go.mod` through `actions/setup-go`, a step that prints the Python, Go and Rust versions and fails if one is missing (the script would skip that language and still pass), `go vet ./...` and `./run_benchmarks.sh`. It has a read-only token, a 10-minute timeout and cancels superseded runs.
- Benefit: build and run failures show up on the pull request; nothing is deployed.
- Effort: S. Risk: low; shared runners make the timings noisy, so CI checks that the programs build and run, not how fast.
- Dependencies: none.
- Acceptance criteria: actionlint reports nothing; the steps pass in an Ubuntu 24.04 linux/amd64 container with Python 3.12.3, Go 1.21.13 and Rust 1.100.0, on the branch and with all four branches merged; the workflow passes on its pull request.
- Status: Addressed in [#1](https://github.com/saru2020/cpu_bound_task_poc/pull/1).

### IMP-10, P3: Check in CI that the three programs agree

- Problem and evidence: nothing compares the programs' results; such a check would have caught IMP-01.
- Proposed change: a CI step that runs the three programs with a small `N` and fails unless their checksum lines match (1331334000 for four workers of 1,000).
- Benefit: a change that stops one program computing the sum fails CI.
- Effort: S. Risk: low.
- Dependencies: IMP-01 and IMP-07.
- Acceptance criteria: CI fails when one program's checksum differs, and passes otherwise.
- Status: Proposed.

## Security

No security item. There are no dependencies, `gitleaks` found no secrets in the tree or in the history, and the only input is two command-line numbers. IMP-06 removes the committed executables, which cannot be checked against the source.

## Developer experience

### IMP-06, P2: Stop tracking the compiled binaries

- Problem and evidence: `go/cpu_go` (2.5 MB) and `rust/cpu_rust` (490 KB) are x86_64 macOS builds. Every run of the script rebuilds them, which leaves the checkout modified, and there is no `.gitignore`.
- Proposed change: remove both from the repository and ignore the two paths in a new `.gitignore`.
- Nothing needs the committed copies: `run_benchmarks.sh` builds each binary immediately before running it and skips a language whose compiler is missing, so they are never executed; the CI workflow from IMP-07 builds them itself; `README.md` and the post do not mention them.
- Benefit: running the benchmark no longer modifies the checkout, and the repository holds no executables that cannot be checked against the source.
- Effort: S. Risk: low; the files stay in the history, and running them by hand now needs Go or Rust installed.
- Dependencies: none.
- Acceptance criteria: without `go` or `rustc` the script runs Python only and exits 0; with both, `git status --ignored` after a run lists only the two ignored binaries.
- Status: Addressed in [#2](https://github.com/saru2020/cpu_bound_task_poc/pull/2).

### IMP-08, P2: Show the output of a program that fails

- Problem and evidence: each run is captured with `$( ... )` (lines 30, 39 and 52), and `set -e` stops the script before the captured output is printed, so a failing program's message is lost, as in the run from another folder (IMP-04).
- Proposed change: for example `if ! PYTHON_OUTPUT=$( ... ); then echo "$PYTHON_OUTPUT"; exit 1; fi`, and the same for Go and Rust.
- Benefit: failures explain themselves.
- Effort: S. Risk: low.
- Dependencies: IMP-01, which edits the same lines.
- Acceptance criteria: with `python/python_cpu_thread.py` renamed, the script prints Python's error and exits with a non-zero status.
- Status: Proposed.

### IMP-13, P3: Format the Go and Python files

- Problem and evidence: `gofmt -l` lists `go/main.go`, which indents with spaces; `ruff format` would add blank lines, wrap line 36 and switch to double quotes in `python/python_cpu_thread.py`.
- Proposed change: `gofmt -w go/main.go` and `ruff format python` in a commit of their own.
- Benefit: the files match each language's standard formatting, so later diffs stay small.
- Effort: S. Risk: none at run time.
- Dependencies: IMP-01, to avoid a conflict.
- Acceptance criteria: `gofmt -l go` and `ruff format --check python` report nothing.
- Status: Proposed.

## Infrastructure

Nothing to change. Nothing is deployed: GitHub Pages is off, and there are no deployments, environments or webhooks. The only workflow is the one IMP-07 adds, and it deploys nothing.

## Documentation

### IMP-03, P1: Correct the results published in the post

- Problem and evidence: `blog.md` (lines 24, 25 and 43 to 47) and `blog.html` (lines 173, 174 and 192 to 196) report Python at 7.376 s, Go at 0.278 s and Rust at 0.330 s, a gap of 22 to 27 times; the corrected programs measure 135 to 170 times by process time and 240 to 320 times by their own wall time. The results list says "~7.3376s" where the output block says 7.376. The title mentions Node.js, which has no example. The post says Python threads use one core, which the free-threaded 3.14 build no longer does.
- Proposed change: once IMP-01 and IMP-02 are merged, run `./run_benchmarks.sh` on one machine, put that output in both files, correct the 7.3376 typo, drop Node.js from the title or add an example, and mention the free-threaded build next to the existing `multiprocessing` advice.
- Benefit: the post's numbers match what readers get when they run the code.
- Effort: S. Risk: low here; copies of the post published elsewhere would need the same change (not verified: none are linked from the repository).
- Dependencies: IMP-01 and IMP-02.
- Acceptance criteria: the figures in both files come from one run of the corrected script, and the two files agree.
- Status: Proposed; the wording of the post is a decision for its author.

### IMP-14, P3: Add a licence

- Problem and evidence: the repository has no licence, so others have no stated right to reuse the code, although the post invites readers to run it.
- Proposed change: choose a licence and add a `LICENSE` file.
- Benefit: clear terms for reuse.
- Effort: S. Risk: none; it is a decision rather than a code change.
- Dependencies: none.
- Acceptance criteria: GitHub shows the licence on the repository page.
- Status: Proposed.

### IMP-15, P3: Correct the README and link these documents

- Problem and evidence: `README.md` line 8 names `python/cpu_thread.py`; the file is `python/python_cpu_thread.py`.
- Proposed change: correct the name and add a Documentation section that links the analysis and this plan.
- Effort: S. Risk: none.
- Status: Addressed alongside these documents.

## Open issues

There are no open issues and no open pull requests from others; the repository has never had either.

## Suggested order

1. Quick wins, all with pull requests: IMP-07, IMP-06, IMP-04 and IMP-05, IMP-01 and IMP-02, in any order.
2. Next: IMP-03 once IMP-01 and IMP-02 are merged, then IMP-08 and IMP-10.
3. Later: IMP-09, IMP-11, IMP-12, IMP-13 and IMP-14.

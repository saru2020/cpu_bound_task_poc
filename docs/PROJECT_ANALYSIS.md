# Project analysis

*Read time: 1 min*

Based on `main` at [5dc2986](https://github.com/saru2020/cpu_bound_task_poc/tree/5dc29862aa9f22bf7de5fb91c54f34871c0e6a82) (2025-12-06).

This repository holds the code behind a blog post (`blog.md`, `blog.html`) arguing that Go and Rust beat Python threads for CPU-bound work. The same task, a sum of squares over 50 million numbers in each of four workers, is written with Python threads, Go goroutines and Rust threads, and `run_benchmarks.sh` builds, times and ranks the three. It needs nothing beyond the toolchains, has no tests or CI and deploys nothing.

The Python half holds up: with the default build, four threads take about four times as long as one. The Go and Rust figures do not measure the task. The top three risks:

1. Both programs throw their result away, so the compilers remove the work: Go times an empty countdown loop and Rust skips the loop.
2. The script times the first launch of each freshly built binary, which took 0.18 to 1.16 s on macOS, so its Go and Rust times are mostly launch cost. The post's figures most likely come from both problems.
3. Run from another folder, the script stops without a message; under a comma decimal locale, the bash that ships with macOS makes it misread every time.

Run `./run_benchmarks.sh` from the repository root with `python3`, and optionally `go` and `rustc`, on `PATH`. [Detailed analysis](PROJECT_ANALYSIS_DETAILED.md).

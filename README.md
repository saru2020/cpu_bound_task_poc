# CPU Parallelism Comparison (Minimal)
This minimal repo compares a simple CPU-bound task (sum of squares) across:
- Python (threaded — demonstrates GIL limiting parallelism)
- Go (goroutines — real parallelism on multiple cores)
- Rust (threads — real parallelism on multiple cores)

**Documentation**
- [Project analysis](docs/PROJECT_ANALYSIS.md): what the benchmark measures, its current state and main risks. Detailed version: [PROJECT_ANALYSIS_DETAILED.md](docs/PROJECT_ANALYSIS_DETAILED.md).
- [Improvement plan](docs/IMPROVEMENT_PLAN.md): prioritised fixes and the pull requests that address them. Detailed version: [IMPROVEMENT_PLAN_DETAILED.md](docs/IMPROVEMENT_PLAN_DETAILED.md).

**What you'll find**
- `python/python_cpu_thread.py` : Python threaded CPU task (GIL-bound).
- `go/main.go`          : Go version using goroutines.
- `rust/main.rs`        : Rust version using threads.
- `run_benchmarks.sh`   : Simple script to compile (Go/Rust) and run each program with timing.
- `blog.md`             : Short explanation and expected results.

**How to run**
Make the runner executable:
```
chmod +x run_benchmarks.sh
./run_benchmarks.sh
```
This script will:
- Run the Python example (4 threads)
- Build & run the Go example (4 goroutines)
- Build & run the Rust example (4 threads)

Notes:
- Ensure `go` and `rustc` are installed if you want to compile/run those examples.
- The Python example uses pure Python loops — results will show the GIL effect.
- Times will vary by machine; the trend should show Python not scaling with threads while Go/Rust do.

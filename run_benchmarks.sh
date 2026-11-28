#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
PY=python3

N=50000000   # 50 million iterations per worker (adjust if it's too slow/fast for your CPU)
WORKERS=4

# Function to extract real time in seconds from time output
extract_time() {
    local time_output="$1"
    # Extract real time line and convert "0m7.476s" format to seconds
    echo "$time_output" | grep "^real" | awk '{
        # Split by "m" to get minutes and seconds
        split($2, parts, "m")
        minutes = parts[1] + 0
        # Remove "s" from seconds part
        gsub(/s/, "", parts[2])
        seconds = parts[2] + 0
        print minutes * 60 + seconds
    }'
}

PYTHON_TIME=""
GO_TIME=""
RUST_TIME=""

echo "Running Python (threads, demonstrates GIL)..."
PYTHON_OUTPUT=$( { time $PY python/python_cpu_thread.py $N $WORKERS 2>&1; } 2>&1 )
echo "$PYTHON_OUTPUT"
PYTHON_TIME=$(extract_time "$PYTHON_OUTPUT")

if command -v go >/dev/null 2>&1; then
    echo
    echo "Building Go..."
    (cd go && go build -o cpu_go)
    # Untimed first run: on macOS the first launch of a freshly built binary can take up to a second.
    ./go/cpu_go 1 1 >/dev/null
    echo
    GO_OUTPUT=$( { time ./go/cpu_go $N $WORKERS 2>&1; } 2>&1 )
    echo "$GO_OUTPUT"
    GO_TIME=$(extract_time "$GO_OUTPUT")
else
    echo
    echo "Go not found; skipping Go build/run."
fi

if command -v rustc >/dev/null 2>&1; then
    echo
    echo "Building Rust..."
    (cd rust && rustc main.rs -O -o ../rust/cpu_rust)
    ./rust/cpu_rust 1 1 >/dev/null
    echo
    RUST_OUTPUT=$( { time ./rust/cpu_rust $N $WORKERS 2>&1; } 2>&1 )
    echo "$RUST_OUTPUT"
    RUST_TIME=$(extract_time "$RUST_OUTPUT")
else
    echo
    echo "rustc not found; skipping Rust build/run."
fi

# Compare results and print winner
echo
echo "========================================="
echo "BENCHMARK RESULTS COMPARISON"
echo "========================================="

# Display results
if [ -n "$PYTHON_TIME" ]; then
    printf "Python: %.3f seconds\n" "$PYTHON_TIME"
fi

if [ -n "$GO_TIME" ]; then
    printf "Go:     %.3f seconds\n" "$GO_TIME"
fi

if [ -n "$RUST_TIME" ]; then
    printf "Rust:   %.3f seconds\n" "$RUST_TIME"
fi

# Find winner using direct comparison
WINNER=""
FASTEST_TIME=""

# Helper function to compare and update winner
update_winner() {
    local lang="$1"
    local time_val="$2"
    if [ -z "$time_val" ]; then
        return
    fi
    if [ -z "$FASTEST_TIME" ]; then
        FASTEST_TIME="$time_val"
        WINNER="$lang"
    else
        # Use awk for floating point comparison
        if [ "$(awk -v a="$time_val" -v b="$FASTEST_TIME" 'BEGIN {print (a < b)}')" -eq 1 ]; then
            FASTEST_TIME="$time_val"
            WINNER="$lang"
        fi
    fi
}

# Check each language
update_winner "Python" "$PYTHON_TIME"
update_winner "Go" "$GO_TIME"
update_winner "Rust" "$RUST_TIME"

if [ -n "$WINNER" ]; then
    echo
    printf "🏆 WINNER: %s (%.3fs)\n" "$WINNER" "$FASTEST_TIME"
else
    echo
    echo "No benchmarks completed successfully."
fi
echo "========================================="

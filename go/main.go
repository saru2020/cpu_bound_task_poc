// Minimal Go CPU-bound example (goroutines)
// Usage: go run main.go <N> <workers>   OR build with `go build`
package main

import (
    "fmt"
    "os"
    "runtime"
    "strconv"
    "sync"
    "time"
)

func cpuTask(n int) {
    s := 0
    for i := 0; i < n; i++ {
        s += i * i
    }
    _ = s
}

func main() {
    if len(os.Args) < 3 {
        fmt.Println("Usage: main <N> <workers>")
        os.Exit(1)
    }
    n, _ := strconv.Atoi(os.Args[1])
    workers, _ := strconv.Atoi(os.Args[2])

    runtime.GOMAXPROCS(workers) // let Go use up to `workers` OS threads

    var wg sync.WaitGroup
    start := time.Now()
    for i := 0; i < workers; i++ {
        wg.Add(1)
        go func() {
            cpuTask(n)
            wg.Done()
        }()
    }
    wg.Wait()
    duration := time.Since(start)
    fmt.Printf("Completed %d workers, each %d iterations. Wall time: %s\n", workers, n, duration)
}

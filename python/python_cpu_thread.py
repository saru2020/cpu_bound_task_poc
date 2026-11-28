# Minimal Python CPU-bound example (threads)
# Usage: python3 python_cpu_thread.py <N> <workers>
# Computes sum(i*i for i in range(N)) per worker in threads

import sys
import threading
import time

def cpu_task(n):
    s = 0
    for i in range(n):
        s += i * i
    return s

def worker(n, results):
    results.append(cpu_task(n))

def main():
    if len(sys.argv) < 3:
        print("Usage: python3 python_cpu_thread.py <N> <workers>")
        sys.exit(1)
    n = int(sys.argv[1])
    workers = int(sys.argv[2])

    threads = []
    results = []
    start = time.time()
    for _ in range(workers):
        t = threading.Thread(target=worker, args=(n, results))
        t.start()
        threads.append(t)

    for t in threads:
        t.join()
    end = time.time()

    print(f"Completed {workers} workers, each {n} iterations. Wall time: {end - start:.3f}s")
    print(f"Checksum (sum of results mod 2^64): {sum(results) % 2**64}")

if __name__ == '__main__':
    main()

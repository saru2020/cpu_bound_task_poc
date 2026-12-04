// Minimal Rust CPU-bound example (threads)
// Usage: rustc main.rs -O -o cpu_rust && ./cpu_rust <N> <workers>
use std::env;
use std::hint::black_box;
use std::thread;
use std::time::Instant;

fn cpu_task(n: u64) -> u128 {
    let mut s: u128 = 0;
    for i in 0..n {
        // Without black_box the optimiser replaces the loop with a closed-form sum.
        let i = black_box(i);
        s += (i as u128) * (i as u128);
    }
    s
}

fn main() {
    let args: Vec<String> = env::args().collect();
    if args.len() < 3 {
        eprintln!("Usage: main <N> <workers>");
        std::process::exit(1);
    }
    let n: u64 = args[1].parse().unwrap();
    let workers: usize = args[2].parse().unwrap();

    let start = Instant::now();
    let mut handles = Vec::new();
    for _ in 0..workers {
        let n_copy = n;
        handles.push(thread::spawn(move || cpu_task(n_copy)));
    }

    let mut checksum: u64 = 0;
    for h in handles {
        checksum = checksum.wrapping_add(h.join().unwrap() as u64);
    }
    let duration = start.elapsed();
    println!("Completed {} workers, each {} iterations. Wall time: {:?}", workers, n, duration);
    println!("Checksum (sum of results mod 2^64): {}", checksum);
}

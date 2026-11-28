# Improvement plan

*Read time: 1 min*

For `main` at [5dc2986](https://github.com/saru2020/cpu_bound_task_poc/tree/5dc29862aa9f22bf7de5fb91c54f34871c0e6a82) (2025-12-06). Six items have pull requests; the README correction comes with these documents and the rest are proposed. There are no open issues.

- **IMP-01, P1:** Make the Go and Rust programs do the work they time, and print the same checksum in all three languages. Addressed in [#3](https://github.com/saru2020/cpu_bound_task_poc/pull/3).
- **IMP-02, P1:** Keep the first launch of each freshly built binary out of the timings. Addressed in [#3](https://github.com/saru2020/cpu_bound_task_poc/pull/3).
- **IMP-03, P1:** Re-run the corrected benchmark and update the results in `blog.md` and `blog.html`, mentioning free-threaded Python 3.14. Proposed.
- **IMP-04 and IMP-05, P2:** Let the script run from any folder and read times correctly in any locale. Addressed in [#4](https://github.com/saru2020/cpu_bound_task_poc/pull/4).
- **IMP-06 and IMP-07, P2:** Stop tracking the compiled binaries, which nothing uses, and build and run all three programs in CI. Addressed in [#2](https://github.com/saru2020/cpu_bound_task_poc/pull/2) and [#1](https://github.com/saru2020/cpu_bound_task_poc/pull/1).

Later items show a failing program's output, print scaling from one to four workers, check in CI that the three checksums agree, and move `go/go.mod` off Go 1.21, which is past end of life.

[Detailed improvement plan](IMPROVEMENT_PLAN_DETAILED.md).

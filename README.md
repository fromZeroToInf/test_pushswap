![red panda](red_panda.png)
# test_pushswap
Test your push_swap project from 42 school

## Requirements

- Linux with `bash` and `make`
- `valgrind`, for example `sudo apt install valgrind`
- `checker_linux` from the project page, executable (`chmod +x checker_linux`)
- a push_swap with the flags `--simple`, `--medium`, `--complex`, `--adaptive` and `--bench` (subject version 1.3)

The test folder has to be inside your push_swap folder:

```text
push_swap/
├── Makefile
├── checker_linux
└── test_pushswap/
    └── run_test.sh
```

## Usage

```bash
bash run_test.sh        # 50 runs per test
bash run_test.sh 20     # 20 runs, faster
bash run_test.sh 1      # 1 run, super fast, recommended to start here
```

## What is tested

| Section | Test |
|---|---|
| Makefile | builds the project and does not relink |
| Performance | 3, 5, 100 and 500 random numbers per strategy: sorted correctly, and the maximum number of operations is within the limits of the subject |
| Flags | simple, medium and complex use different algorithms |
| Adaptive | picks the right strategy for low, medium and high disorder |
| Errors | duplicates, invalid numbers, `int` overflow and wrong flags print `Error` on stderr only |
| Edge cases | no arguments, one number or sorted input print nothing |
| Bench mode | `--bench` prints the same operations and shows the correct total on stderr |
| Memory | no leaks or memory errors, also in error cases |
| Forbidden functions | `push_swap` only uses functions allowed by the subject |

Simple is O(n²), so it is not tested with 500 numbers. With 100 numbers its limit is n² + n instead of the subject's limit.

## Contact
shur@42berlin.de
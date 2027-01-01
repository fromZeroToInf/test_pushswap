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
bash run_test.sh        # 100 runs per test
bash run_test.sh 20     # 20 runs, faster
```

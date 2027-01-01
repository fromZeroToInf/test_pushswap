#!/usr/bin/env bash

# always work in the folder of this script
cd "$(dirname "$0")" || exit 1

PS_DIR=".."
PS="$PS_DIR/push_swap"
CHECKER="$PS_DIR/checker_linux"
RUNS=${1:-50}	# first argument: number of runs, default 100

GREEN='\033[32m'
RED='\033[31m'
YELLOW='\033[33m'
RESET='\033[0m'

fails=0

pass()
{
	echo -e "${GREEN}OK    $1${RESET}"
}

fail()
{
	echo -e "${RED}FAIL  $1${RESET}"
	fails=$((fails + 1))
}

# $numbers and $flag are used without quotes on purpose:
# the shell has to split them into separate arguments

# bench FLAG N PASS GOOD EXCELLENT (FLAG may be "")
bench()
{
	local flag=$1 n=$2 pass=$3 good=${4:-0} excellent=${5:-0}
	local name="${flag:-no flag}, $n numbers"
	local max=0
	local numbers count state

	for i in $(seq $RUNS); do
		numbers=$(seq -10000 10000 | shuf -n "$n")
		"$PS" $flag $numbers > ops.txt
		count=$(wc -l < ops.txt)
		state=$("$CHECKER" $numbers < ops.txt)
		if [ "$state" != "OK" ]; then
			fail "$name: not sorted ($state)"
			return
		fi
		if [ "$count" -gt "$max" ]; then max=$count; fi
	done

	if [ "$max" -le "$excellent" ]; then
		pass "$name: max $max, excellent ($excellent)"
	elif [ "$max" -le "$good" ]; then
		pass "$name: max $max, good performance ($good)"
	elif [ "$max" -le "$pass" ]; then
		pass "$name: max $max, passed ($pass)"
	else
		fail "$name: max $max, limit $pass"
	fi
}

# adaptive FLAG NUMBERS: the default has to print the same as FLAG
adaptive()
{
	local flag=$1
	shift
	"$PS" "$@" > ops.txt
	if "$PS" "$flag" "$@" | cmp -s - ops.txt; then
		pass "adaptive uses $flag"
	else
		fail "adaptive does not use $flag"
	fi
}

# different NUMBERS: every flag has to use its own algorithm
different()
{
	"$PS" --simple "$@" > simple.txt
	"$PS" --medium "$@" > medium.txt
	"$PS" --complex "$@" > complex.txt
	if cmp -s simple.txt medium.txt || cmp -s medium.txt complex.txt \
		|| cmp -s simple.txt complex.txt; then
		fail "two flags use the same algorithm"
	else
		pass "simple, medium and complex are different"
	fi
}

# expect_error ARGS: "Error" on stderr, nothing on stdout
expect_error()
{
	"$PS" "$@" > ops.txt 2> err.txt
	if [ "$(cat err.txt)" = "Error" ] && [ ! -s ops.txt ]; then
		pass "Error for: $*"
	else
		fail "no correct Error for: $*"
	fi
}

# expect_empty ARGS: no output at all
expect_empty()
{
	"$PS" "$@" > ops.txt 2> err.txt
	if [ ! -s ops.txt ] && [ ! -s err.txt ]; then
		pass "no output for: ${*:-(no arguments)}"
	else
		fail "unexpected output for: ${*:-(no arguments)}"
	fi
}

# bench_mode ARGS: same operations as without --bench, total count on stderr
bench_mode()
{
	local count
	"$PS" "$@" > ops.txt
	count=$(wc -l < ops.txt)
	if ! "$PS" --bench "$@" 2> err.txt | cmp -s - ops.txt; then
		fail "--bench changes the operations"
	elif ! grep -qw -- "$count" err.txt; then
		fail "--bench does not show the total of $count operations"
	else
		pass "--bench shows $count operations"
	fi
}

# memory ARGS: valgrind finds no errors and no leaks
# push_swap exits with 0 or 1, everything else is a problem
# (42: valgrind error, 127: valgrind not installed)
memory()
{
	local name="$*"
	if [ $# -gt 5 ]; then name="$1 and $(($# - 1)) numbers"; fi
	valgrind -q --leak-check=full --show-leak-kinds=all \
		--errors-for-leak-kinds=all --error-exitcode=42 \
		"$PS" "$@" > /dev/null 2>&1
	if [ $? -gt 1 ]; then
		fail "valgrind: ${name:-(no arguments)}"
	else
		pass "valgrind: ${name:-(no arguments)}"
	fi
}

# intro
clear
bash red_pandas.sh
clear


echo "--- Makefile"
if ! make -C "$PS_DIR" > /dev/null; then
	fail "make"
	exit 1
fi
if make -q -C "$PS_DIR" > /dev/null; then
	pass "make does not relink"
else
	fail "make relinks"
fi

echo "--- Performance"
for flag in "" --adaptive --medium --complex; do
	bench "$flag" 3 5 3
	bench "$flag" 5 15 12
	bench "$flag" 100 1999 1499 699
	bench "$flag" 500 11999 7999 5499
done
# simple is O(n^2): the limit is its upper bound n^2 + n
bench --simple 3 5 3
bench --simple 5 15 12
bench --simple 100 10100

echo "--- Flags"
# medium and high disorder, so that a fallback to adaptive is noticed
different $(seq 1 50 | shuf; seq 51 100 | shuf)
different $(seq 51 100 | shuf; seq 1 50 | shuf)

echo "--- Adaptive"
adaptive --simple $(seq 1 25 | shuf; seq 26 50 | shuf; seq 51 75 | shuf; seq 76 100 | shuf)
adaptive --medium $(seq 1 50 | shuf; seq 51 100 | shuf)
adaptive --complex $(seq 51 100 | shuf; seq 1 50 | shuf)

echo "--- Errors"
expect_error 1 2 1
expect_error 1 01
expect_error 1 two 3
expect_error 1 2x
expect_error 1 -
expect_error 1 ""
expect_error 2147483648 1
expect_error -2147483649 1
expect_error --foo 1 2
expect_error --simple --medium 2 1
expect_error 2 1 --simple

echo "--- Edge cases"
expect_empty
expect_empty 42
expect_empty 1 2 3
expect_empty -2147483648 0 2147483647

echo "--- Bench mode"
"$PS" --bench 3 2 1 > /dev/null 2> err.txt
if [ ! -s err.txt ]; then
	echo -e "${YELLOW}SKIP  --bench prints nothing yet${RESET}"
else
	bench_mode --simple $(seq 100 | shuf)
	bench_mode --medium $(seq 100 | shuf)
	bench_mode --complex $(seq 100 | shuf)
	bench_mode $(seq 100 | shuf)
	bench_mode 1 2 3
fi

echo "--- Memory"
for flag in --adaptive --simple --medium --complex; do
	memory "$flag" $(seq 100 | shuf)
done
memory
memory 1 2 3
memory 1 2 1
memory 1 two 3
memory --foo 1 2

echo "--- Forbidden functions"
allowed="read|write|malloc|free|exit|__libc_start_main|__stack_chk_fail"
forbidden_func=$(nm -D --undefined-only "$PS" | awk '$1 == "U" {print $2}' \
	| sed 's/@.*//' | grep -vxE "$allowed")
if [ -n "$forbidden_func" ]; then
	fail "forbidden function detected: $forbidden_func"
else
	pass "no forbidden functions"
fi

rm -f ops.txt err.txt simple.txt medium.txt complex.txt
make -C "$PS_DIR/" fclean 1>/dev/null 2>&1

echo
if [ "$fails" -eq 0 ]; then
	echo -e "${GREEN}All tests passed${RESET}"
else
	echo -e "${RED}$fails tests failed${RESET}"
	exit 1
fi

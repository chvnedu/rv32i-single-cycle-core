#!/usr/bin/env bash
set -euo pipefail

# Always run from the repository root
cd "$(dirname "$0")/.."

mkdir -p build/verilator docs

report="docs/verification-results.txt"

tests=(
    tb_pc
    tb_alu
    tb_register_file
    tb_instruction_decoder
    tb_control_unit
    tb_instruction_memory
    tb_cpu
)

markers=(
    "ALL PC TESTS PASSED"
    "ALL ALU TESTS PASSED"
    "ALL REGISTER FILE TESTS PASSED"
    "ALL INSTRUCTION DECODER TESTS PASSED"
    "ALL CONTROL UNIT TESTS PASSED"
    "ALL INSTRUCTION MEMORY TESTS PASSED"
    "ALL CPU VERIFICATION TESTS PASSED"
)

{
    echo "RV32I RTL VERIFICATION RESULTS"
    verilator --version
    echo
} > "$report"

passed=0

for i in "${!tests[@]}"; do
    tb="${tests[$i]}"
    dir="build/verilator/$tb"

    mkdir -p "$dir"

    echo "Running $tb..."

    if ! verilator --binary --timing \
        -Wall -Wno-UNUSEDSIGNAL -Wno-UNUSEDPARAM -Irtl \
        --top-module "$tb" \
        --Mdir "$dir" \
        rtl/*.v "tb/$tb.v" \
        > "$dir/compile.log" 2>&1; then

        echo "FAIL: $tb (compilation)" | tee -a "$report"
        tail -n 30 "$dir/compile.log"
        exit 1
    fi

    if ! "$dir/V$tb" > "$dir/run.log" 2>&1; then
        echo "FAIL: $tb (simulation)" | tee -a "$report"
        tail -n 30 "$dir/run.log"
        exit 1
    fi

    if ! grep -Fq "${markers[$i]}" "$dir/run.log"; then
        echo "FAIL: $tb (missing PASS marker)" | tee -a "$report"
        cat "$dir/run.log"
        exit 1
    fi

    echo "PASS: $tb" | tee -a "$report"
    passed=$((passed + 1))
done

echo "RESULT: $passed/${#tests[@]} TEST SUITES PASSED" \
    | tee -a "$report"

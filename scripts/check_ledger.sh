#!/usr/bin/env bash
#!/usr/bin/env bash

failures=0

check_structure() {
    echo "Phase 1: Checking project structure..."

    local required_dirs=(
        "batches"
        "scripts"
        "tests/sample_batches"
    )

    for path in "${required_dirs[@]}"; do
        if [[ -d "$path" ]]; then
            echo "PASS: $path exists"
        else
            echo "FAIL: $path is missing"
            ((failures++))
        fi
    done

    if [[ -f "tests/expected_output.txt" ]]; then
        echo "PASS: tests/expected_output.txt exists"
    else
        echo "FAIL: tests/expected_output.txt is missing"
        ((failures++))
    fi
}

check_scripts() {
    echo "Phase 2: Checking scripts..."

    local script
    for script in scripts/*.sh; do
        if [[ ! -f "$script" ]]; then
            echo "FAIL: No shell scripts found"
            ((failures++))
            continue
        fi

        if [[ "$(head -n 1 "$script")" == "#!/usr/bin/env bash" || "$(head -n 1 "$script")" == "#!/bin/bash" ]]; then
            echo "PASS: $script has a valid shebang"
        else
            echo "FAIL: $script has an invalid shebang"
            ((failures++))
        fi

        if [[ -x "$script" ]]; then
            echo "PASS: $script is executable"
        else
            echo "FAIL: $script is not executable"
            ((failures++))
        fi

        if bash -n "$script"; then
            echo "PASS: $script syntax is valid"
        else
            echo "FAIL: $script has syntax errors"
            ((failures++))
        fi
    done
}

check_secrets() {
    echo "Phase 3: Scanning for secrets..."

    local result
    result=$(grep -rnE --exclude="check_ledger.sh" 'CARD_NUMBER=|CVV=|SECRET_KEY=' batches/ scripts/ || true)

    if [[ -z "$result" ]]; then
        echo "PASS: No secrets found"
    else
        echo "FAIL: Possible secrets found"
        echo "$result"
        ((failures++))
    fi
}

check_batches() {
    echo "Phase 4: Validating CSV files..."

    local file line tx_id category status amount extra
    local line_number
    local invalid

    for file in batches/*.csv; do
        if [[ ! -f "$file" ]]; then
            echo "FAIL: No CSV files found in batches/"
            ((failures++))
            return
        fi

        if [[ ! -s "$file" ]]; then
            echo "FAIL: $file is empty"
            ((failures++))
            continue
        fi

        line_number=0
        invalid=0

        while IFS=, read -r tx_id category status amount extra || [[ -n "$tx_id$category$status$amount$extra" ]]; do
            ((line_number++))

            if [[ "$line_number" -eq 1 && "$tx_id" == "TX_ID" ]]; then
                continue
            fi

            if [[ -z "$tx_id" || -z "$category" || -n "$extra" ]]; then
                invalid=1
            elif [[ ! "$status" =~ ^(APPROVED|DECLINED|FLAGGED)$ ]]; then
                invalid=1
            elif [[ ! "$amount" =~ ^[0-9]+$ ]]; then
                invalid=1
            fi

            if [[ "$invalid" -eq 1 ]]; then
                echo "FAIL: Invalid row in $file at line $line_number"
                ((failures++))
                break
            fi
        done < "$file"

        if [[ "$invalid" -eq 0 ]]; then
            echo "PASS: $file is valid"
        fi
    done
}

check_functional_test() {
    echo "Phase 5: Running functional test..."

    if diff -u <(./scripts/generate_ledger.sh tests/sample_batches) tests/expected_output.txt; then
        echo "PASS: Generated report matches expected output"
    else
        echo "FAIL: Generated report does not match expected output"
        ((failures++))
    fi
}

check_structure
check_scripts
check_secrets
check_batches
check_functional_test

if [[ "$failures" -eq 0 ]]; then
    echo "RESULT: ALL CHECKS PASSED!"
    exit 0
else
    echo "RESULT: $failures CHECK(S) FAILED!" >&2
    exit 1
fi


#!/usr/bin/env bash
# adapters/python.sh - Python language adapter for Ralph Loop
# Supports: pytest, coverage, uv/pip

# Apply default values for Python if not already set
adapter_apply_defaults() {
  : "${TEST_COMMAND:=uv run pytest -q}"
  : "${COVERAGE_COMMAND:=uv run coverage report --show-missing}"
  : "${COVERAGE_PATTERN:=^src/}"
}

# Run tests and capture output
adapter_run_tests() {
  local iter_dir="$1"

  echo "[ADAPTER:python] Running: $TEST_COMMAND"
  set +e
  eval "$TEST_COMMAND" >"$iter_dir/test.stdout.txt" 2>"$iter_dir/test.stderr.txt"
  local code=$?
  set -e

  echo "----- Test stdout (tail) -----"
  tail -n 50 "$iter_dir/test.stdout.txt" || true
  echo "----- Test stderr (tail) -----"
  tail -n 50 "$iter_dir/test.stderr.txt" || true

  echo "$code" >"$iter_dir/test.exitcode"
}

# Measure coverage and extract percentage
adapter_measure_coverage() {
  local iter_dir="$1"

  echo "[ADAPTER:python] Running: $COVERAGE_COMMAND"
  set +e
  local out
  if [[ -n "$COVERAGE_PATTERN" ]]; then
    # Filter by pattern and calculate aggregate coverage
    out="$(/bin/sh -lc "$COVERAGE_COMMAND | grep \"$COVERAGE_PATTERN\" | awk '{sum+=\$2; miss+=\$3} END {if (sum>0) printf \"%.1f%%\\n\", (sum-miss)*100/sum; else print \"0.0%\"}'" 2>/dev/null)"
  else
    # Extract total coverage from last line
    out="$(/bin/sh -lc "$COVERAGE_COMMAND | tail -n1 | awk '{print \$NF}'" 2>/dev/null)"
  fi
  set -e

  echo "$out" | tee "$iter_dir/coverage.report.txt" >/dev/null

  # Parse percentage
  local pct
  pct="$(echo "$out" | tr -d ' \n' | sed 's/%$//')"
  if [[ -z "$pct" || "$pct" == "nan" || ! "$pct" =~ ^[0-9]+(\.[0-9]+)?$ ]]; then
    pct="0"
  fi

  echo "$pct" >"$iter_dir/coverage.pct"
}

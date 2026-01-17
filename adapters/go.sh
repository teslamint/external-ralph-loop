#!/usr/bin/env bash
# adapters/go.sh - Go language adapter for Ralph Loop
# Supports: go test with built-in coverage

set -euo pipefail

# Apply default values for Go if not already set
adapter_apply_defaults() {
  : "${TEST_COMMAND:=go test -coverprofile=coverage.out ./...}"
  : "${COVERAGE_COMMAND:=go tool cover -func=coverage.out}"
  : "${COVERAGE_PATTERN:=}"
}

# Run tests and capture output
adapter_run_tests() {
  local iter_dir="$1"

  echo "[ADAPTER:go] Running: $TEST_COMMAND"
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

  echo "[ADAPTER:go] Running: $COVERAGE_COMMAND"
  set +e
  local out
  out="$(eval "$COVERAGE_COMMAND" 2>/dev/null)"
  set -e

  echo "$out" | tee "$iter_dir/coverage.report.txt" >/dev/null

  # Parse percentage from Go's "total:" line
  # Format: "total:    (statements)    XX.X%"
  local pct
  pct="$(echo "$out" | grep -E '^total:' | awk '{print $NF}' | tr -d '%')"

  # Fallback: try to find any percentage
  if [[ -z "$pct" || ! "$pct" =~ ^[0-9]+(\.[0-9]+)?$ ]]; then
    pct="$(echo "$out" | grep -oE '[0-9]+(\.[0-9]+)?%' | tail -1 | tr -d '%')"
  fi

  if [[ -z "$pct" || "$pct" == "nan" || ! "$pct" =~ ^[0-9]+(\.[0-9]+)?$ ]]; then
    pct="0"
  fi

  echo "$pct" >"$iter_dir/coverage.pct"
}

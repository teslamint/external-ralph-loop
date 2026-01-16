#!/usr/bin/env bash
# adapters/javascript.sh - JavaScript/TypeScript language adapter for Ralph Loop
# Supports: jest, vitest, c8, nyc

# Apply default values for JavaScript if not already set
adapter_apply_defaults() {
  : "${TEST_COMMAND:=npm test -- --coverage}"
  : "${COVERAGE_COMMAND:=npx c8 report --reporter=text}"
  : "${COVERAGE_PATTERN:=^src/}"
}

# Run tests and capture output
adapter_run_tests() {
  local iter_dir="$1"

  echo "[ADAPTER:javascript] Running: $TEST_COMMAND"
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

  echo "[ADAPTER:javascript] Running: $COVERAGE_COMMAND"
  set +e
  local out
  out="$(eval "$COVERAGE_COMMAND" 2>/dev/null)"
  set -e

  echo "$out" | tee "$iter_dir/coverage.report.txt" >/dev/null

  # Parse percentage - different formats for jest/c8/nyc
  local pct
  # Try to extract from "All files" line or similar summary line
  pct="$(echo "$out" | grep -E '(All files|TOTAL)' | head -1 | awk '{for(i=1;i<=NF;i++) if($i ~ /^[0-9]+(\.[0-9]+)?%?$/) {gsub(/%/,"",$i); print $i; exit}}')"

  # Fallback: try to find any percentage in the output
  if [[ -z "$pct" || ! "$pct" =~ ^[0-9]+(\.[0-9]+)?$ ]]; then
    pct="$(echo "$out" | grep -oE '[0-9]+(\.[0-9]+)?%' | head -1 | tr -d '%')"
  fi

  if [[ -z "$pct" || "$pct" == "nan" || ! "$pct" =~ ^[0-9]+(\.[0-9]+)?$ ]]; then
    pct="0"
  fi

  echo "$pct" >"$iter_dir/coverage.pct"
}

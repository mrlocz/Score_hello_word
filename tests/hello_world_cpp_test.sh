#!/usr/bin/env bash
set -euo pipefail

binary="$1"
output="${TEST_TMPDIR}/hello_world_cpp.out"

"${binary}" >"${output}" 2>&1 &
process_id=$!
cleanup() {
  if kill -0 "${process_id}" 2>/dev/null; then
    kill -KILL "${process_id}" 2>/dev/null || true
  fi
}
trap cleanup EXIT

for _ in $(seq 1 50); do
  if grep -qx "Hello from C++" "${output}"; then
    break
  fi
  sleep 0.1
done
grep -qx "Hello from C++" "${output}"

kill -TERM "${process_id}"
wait "${process_id}"
trap - EXIT

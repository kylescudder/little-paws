#!/bin/bash
# Use the same build for each class, but give each its own XCTest runner
# and finished result bundle. A stalled class can't hold earlier results open.
set -euo pipefail

simulator="${1:?Pass a simulator ID or name and OS followed by the UI test class names}"
if [[ "$simulator" != name=* ]]; then simulator="id=$simulator"; fi
shift
if (( $# == 0 )); then
  echo "No UI test classes selected" >&2
  exit 1
fi
output="${E2E_OUTPUT:-.artifacts/e2e-ci}"
mkdir -p "$output"
options=(-project LittlePaws.xcodeproj -scheme LittlePawsUITests
         -configuration Debug -destination "platform=iOS Simulator,$simulator"
         -derivedDataPath .artifacts/e2e-build CODE_SIGNING_ALLOWED=NO)

xcodebuild build-for-testing "${options[@]}" 2>&1 | tee "$output/build.log"
failed=0
for suite in "$@"; do
  echo "Running $suite"
  if ! xcodebuild test-without-building "${options[@]}" \
    -parallel-testing-enabled NO \
    -only-testing:"LittlePawsUITests/$suite" \
    -resultBundlePath "$output/$suite.xcresult" \
    -test-timeouts-enabled YES -default-test-execution-time-allowance 900 \
    -maximum-test-execution-time-allowance 1200 \
    2>&1 | tee "$output/$suite.log"; then
    echo "::error::Failed to run $suite"
    failed=1
    continue
  fi
  # A stale selector can produce a successful xcodebuild with zero tests.
  xcrun xcresulttool get test-results summary --path "$output/$suite.xcresult" \
    > "$output/$suite.json"
  passed=$(plutil -extract passedTests raw "$output/$suite.json")
  if (( passed == 0 )); then
    echo "::error::No tests passed in $suite"
    failed=1
  fi
done
exit "$failed"

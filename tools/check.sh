#!/usr/bin/env bash
# The finish gate: type check, tests, lint of this package, and the Windows build, side by side.
set -uo pipefail
cd "$(dirname "$0")/.."
blood check || exit 1
tools/windows/build.sh hemo.main build/hemo.exe console > build.log 2>&1 & build=$!
BLOOD_TEST_ALL_REACHING=1 blood test 2>&1 | tail -30; tested=${PIPESTATUS[0]}
blood lint 2>&1 | { grep -E '^src/|^(hemo|cdp|edit|shot|ps|procs|job|win)\.' || echo "lint: nothing in src"; }
wait $build || { tail -30 build.log; exit 1; }
exit "$tested"

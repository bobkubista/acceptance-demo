#!/usr/bin/env bash
# Test: a tag filter that matches no scenario must fail the e2e build, not pass with everything skipped.
# Needs no running app (no scenario is executed). Run from anywhere: e2e/tests/zero-scenarios.sh
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
if mvn -B -ntp verify -Dcucumber.filter.tags=@no-such-tag >/tmp/zero-scenarios.log 2>&1; then
  echo "FAIL  build is green although no scenario ran"; echo "TEST FAILED"; exit 1
fi
if grep -q "No scenario was executed" /tmp/zero-scenarios.log; then
  echo "PASS  zero scenarios fail the build"; echo "TEST PASSED"
else
  echo "FAIL  build failed for another reason (see /tmp/zero-scenarios.log)"; echo "TEST FAILED"; exit 1
fi

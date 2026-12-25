#!/usr/bin/env bash
# Test: the Jenkinsfile calls the shared library step appPipeline (kvm-server ADR-0070) and the build pod
# lives in ci/build-pod.yaml. Static, no cluster. Run from anywhere: tests/jenkinsfile.sh [Jenkinsfile [build-pod.yaml]]
set -euo pipefail
root="$(dirname "$0")/.."
f="${1:-$root/Jenkinsfile}"
pod="${2:-$root/ci/build-pod.yaml}"
FAILED=0
check() { if [[ -f "$3" ]] && grep -Pzoq "$2" "$3"; then echo "PASS  $1"; else echo "FAIL  $1"; FAILED=1; fi; }
check "loads the shared library" "@Library\\('jenkins-shared-library'\\) _" "$f"
check "calls appPipeline(" "appPipeline\\(" "$f"
check "appName is acceptance-demo" "appName: 'acceptance-demo'" "$f"
check "validateManifests is skipped" "validateManifests: skip\\(" "$f"
check "waitForRollout is skipped" "waitForRollout: skip\\(" "$f"
check "smoke stage curls the public site" "smoke: \\{ cfg -> sh 'curl -fsS \"\\\$APP_URL/\" \\| grep -q \"End of the internet\"' \\}" "$f"
check "appUrl is the public site" "appUrl: 'https://bobkubista.com'" "$f"
check "build pod has the maven container" "containers:\\s*\\n\\s*- name: maven\\n" "$pod"
check "build pod uses a maven image" "image: maven:" "$pod"
check "maven image is pinned by tag and sha256 digest" "image: maven:[^\\s@]+@sha256:[0-9a-f]{64}\\n" "$pod"
if grep -q 'pipeline {' "$f"; then echo "FAIL  no inline declarative pipeline"; FAILED=1; else echo "PASS  no inline declarative pipeline"; fi
if grep -q 'repo.maven.apache.org\|settings.xml' "$f" "$pod" 2>/dev/null; then echo "FAIL  mirror is set by the pod template, not here"; FAILED=1; else echo "PASS  no Maven mirror set here"; fi
check "renovate updates the digest-pinned images of the build pod" "(?s)ci/build-pod.*sha256" "$root/renovate.json"
[[ $FAILED == 0 ]] && echo "TEST PASSED" || echo "TEST FAILED"
exit $FAILED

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
if grep -q 'validateManifests' "$f"; then echo "FAIL  validateManifests runs (not skipped: the build pod has kubeconform and yamllint)"; FAILED=1; else echo "PASS  validateManifests runs (not skipped)"; fi
check "waitForRollout is skipped" "waitForRollout: skip\\(" "$f"
check "smoke stage curls the public site" "smoke: \\{ cfg -> sh 'curl -fsS \"\\\$APP_URL/\" \\| grep -q \"End of the internet\"' \\}" "$f"
check "appUrl is the public site" "appUrl: 'https://bobkubista.com'" "$f"
check "build pod has the maven container" "containers:\\s*\\n\\s*- name: maven\\n" "$pod"
check "build pod uses a maven image" "image: maven:" "$pod"
check "maven image is pinned by tag and sha256 digest" "image: maven:[^\\s@]+@sha256:[0-9a-f]{64}\\n" "$pod"
if grep -q 'pipeline {' "$f"; then echo "FAIL  no inline declarative pipeline"; FAILED=1; else echo "PASS  no inline declarative pipeline"; fi
if grep -q 'repo.maven.apache.org\|settings.xml' "$f" "$pod" 2>/dev/null; then echo "FAIL  mirror is set by the pod template, not here"; FAILED=1; else echo "PASS  no Maven mirror set here"; fi
if grep -Eq 'coverage[[:space:]]*:[[:space:]]*false' "$f"; then echo "FAIL  coverage not switched off (the library records JaCoCo by default)"; FAILED=1; else echo "PASS  coverage not switched off"; fi
# ci/build-pod.yaml: the kubeconform and yamllint containers of the library's manifests check (moved from kvm-server's example, 2026-12-24)
pod="$(dirname "$f")/ci/build-pod.yaml"
if python3 -I - "$pod" <<'PY'
import re, sys, yaml
bad = 0
def check(ok, msg):
    global bad
    print(("PASS  " if ok else "FAIL  ") + msg)
    bad |= not ok
pod = yaml.safe_load(open(sys.argv[1])) or {}
cs = {c["name"]: c for c in pod.get("spec", {}).get("containers", [])}
pins = {"kubeconform": r"^alpine/k8s:\d+\.\d+\.\d+@sha256:[0-9a-f]{64}$",
        "yamllint": r"^pipelinecomponents/yamllint:\d+\.\d+\.\d+@sha256:[0-9a-f]{64}$"}
for name, pat in pins.items():
    c = cs.get(name, {})
    check(re.search(pat, c.get("image", "")) is not None, f"container {name} is pinned by tag and digest: {c.get('image')}")
    sc = c.get("securityContext", {})
    check(sc.get("runAsNonRoot") is True and sc.get("allowPrivilegeEscalation") is False
          and sc.get("capabilities", {}).get("drop") == ["ALL"] and sc.get("seccompProfile", {}).get("type") == "RuntimeDefault",
          f"container {name} runs restricted (non-root, no escalation, drop ALL, RuntimeDefault)")
    check(bool(c.get("resources", {}).get("limits", {}).get("memory")), f"container {name} has a memory limit")
check("maven" in cs, "the maven container is still there")
sys.exit(bad)
PY
then :; else FAILED=1; fi
check "renovate updates the digest-pinned images of the build pod" "(?s)ci/build-pod.*sha256" "$root/renovate.json"
[[ $FAILED == 0 ]] && echo "TEST PASSED" || echo "TEST FAILED"
exit $FAILED

#!/usr/bin/env bash
# Test: the k8s/ manifests follow the platform's HPA convention (kvm-server ADR-0066) and stay public-only (no Ingress in
# the production overlay, ADR-0030). Static, no cluster. Needs kustomize, kubeconform and yamllint (like the library's
# manifests check). Run from anywhere: tests/k8s-manifests.sh
# shellcheck disable=SC2016,SC2034  # check() evals single-quoted conditions on purpose
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
FAILED=0
ok() { echo "PASS  $1"; }
bad() { echo "FAIL  $1"; FAILED=1; }
check() { if eval "$2"; then ok "$1"; else bad "$1"; fi; }

check "base/hpa.yaml exists and is listed in base/kustomization.yaml" '[[ -f k8s/base/hpa.yaml ]] && grep -q "hpa.yaml" k8s/base/kustomization.yaml'
check "HPA targets Deployment app, min 1, max 3, cpu 80 percent" \
  'grep -Pzoq "kind: HorizontalPodAutoscaler(.|\n)*name: app\n(.|\n)*kind: Deployment\n\s+name: app\n(.|\n)*minReplicas: 1\n\s+maxReplicas: 3(.|\n)*name: cpu(.|\n)*averageUtilization: 80" k8s/base/hpa.yaml'
check "Deployment sets no replicas (Argo CD would reset the HPA)" '! grep -Eq "^\s*replicas:" k8s/base/deployment.yaml'
check "Deployment sets a cpu and memory request (the HPA needs it)" 'grep -Eq "requests: \{memory: [0-9]+Mi, cpu: [0-9]+m\}" k8s/base/deployment.yaml'

if command -v kustomize >/dev/null 2>&1; then
  prod=$(kustomize build k8s 2>&1) || { bad "kustomize build k8s"; prod=""; }
  [[ -n $prod ]] && ok "kustomize build k8s"
  check "production overlay has an HPA and no Ingress" '[[ $prod == *"kind: HorizontalPodAutoscaler"* && $prod != *"kind: Ingress"* ]]'
  if command -v kubeconform >/dev/null 2>&1; then
    check "kubeconform accepts the production overlay" 'printf "%s\n" "$prod" | kubeconform -strict -summary -'
    test_out=$(kustomize build k8s/app-test 2>&1) || test_out=""
    check "kubeconform accepts app-test (Ingress needs no CRD)" '[[ -n $test_out ]] && printf "%s\n" "$test_out" | kubeconform -strict -summary -'
  else bad "kubeconform is installed"; fi
else bad "kustomize is installed"; fi
if command -v yamllint >/dev/null 2>&1; then
  check "yamllint accepts k8s/" 'yamllint -c .yamllint k8s'
else bad "yamllint is installed"; fi

[[ $FAILED == 0 ]] && echo "TEST PASSED" || echo "TEST FAILED"
exit $FAILED

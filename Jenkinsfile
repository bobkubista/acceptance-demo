// Build and release pipeline: the shared library step appPipeline (kvm-server ADR-0070). The pod is ci/build-pod.yaml.
// Every green master build is a release (kvm-server ADR-0028); branches build and test, push nothing, deploy nothing.
@Library('jenkins-shared-library') _

appPipeline(
  appName: 'acceptance-demo',
  junitAllowEmpty: true,          // a build without test reports does not fail (as before)
  // No internal Ingress and no route from build pods to the apps namespace: the public site (ADR-0030) serves only /.
  appUrl: 'https://bobkubista.com',
  stages: [
    validateManifests: skip('the demo pod has no kubeconform and yamllint containers'),
    waitForRollout: skip('no route to /version from Jenkins; the public site serves only /'),
    // The site is up; it does not prove the new release runs (the e2e module in app-test does, library v2).
    smoke: { cfg -> sh 'curl -fsS "$APP_URL/" | grep -q "End of the internet"' },
  ]
)

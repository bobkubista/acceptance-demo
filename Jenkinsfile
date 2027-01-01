// Build and release pipeline: the shared library step appPipeline (kvm-server ADR-0070). The pod is ci/build-pod.yaml.
// Every green master build is a release (kvm-server ADR-0028); branches build and test, push nothing, deploy nothing.
@Library('jenkins-shared-library') _

appPipeline(
  appName: 'acceptance-demo',
  junitAllowEmpty: true,          // a build without test reports does not fail (as before)
  // No internal Ingress and no route from build pods to the apps namespace: the public site (ADR-0030) serves only /.
  appUrl: 'https://bobkubista.com',
  // app-test (library v2, kvm-server ADR-0071): the e2e module (e2e/, plain HTTP, no browser) runs against the app-test host
  // before the promote; no test data, so no fill. The demo has no /q/info: the test rollout wait reads its plain-text /version.
  e2eDir: 'e2e',
  e2eContainer: 'maven',
  infoPath: '/version',
  infoMatch: 'acceptance-demo @VERSION@',
  healthPath: '/actuator/health/readiness',
  stages: [
    waitForRollout: skip('no route to /version from Jenkins; the public site serves only /'),
    // The site is up; the e2e module in app-test proved the release before the promote.
    smoke: { cfg -> sh 'curl -fsS "$APP_URL/" | grep -q "End of the internet"' },
  ]
)

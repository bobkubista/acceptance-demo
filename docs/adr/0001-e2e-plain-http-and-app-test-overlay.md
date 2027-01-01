# ADR-0001: End-to-end suite over plain HTTP, and the app-test overlay

Date: 2026-12-24. Status: accepted; amended 2027-01-01. Context: kvm-server ADR-0071 (the `app-test` namespace) and
the handoff `app-test-namespace` D5.

## Context

Every release passes the namespace `app-test` before production. acceptance-demo needs one end-to-end
scenario there. The house rule is that e2e tests drive a real browser when the app has a frontend.

## Decision

- `e2e/` is a separate Maven module (not part of the root build, so the app's `mvn verify` needs no
  deployed instance) with one Cucumber (Java) scenario, tagged `@smoke`: `GET /` shows "End of the internet".
  The target is `APP_URL` (or `-Dapp.url`); there is no default host.
- **Exception to the browser rule:** the scenario uses plain HTTP (`java.net.http`), no browser. The page is
  static HTML with no script, form or navigation, so a browser would test the browser, not the app, at the
  cost of a Playwright image in the pipeline. Revisit when the page gets behaviour.
- `k8s/app-test/` is the overlay for namespace `app-test`: it adds an Ingress for
  `acceptance-demo-test.internal.bobkubista.com` (LAN only, no public-site entry), one replica (as the base).
- The base manifests moved from `k8s/` to `k8s/base/`; `k8s/kustomization.yaml` (production, unchanged
  behaviour) and the overlay both build on `base`. Reason: the kvm-server contract `resources: [../]` does not
  build, kustomize rejects a base folder that contains the overlay ("cycle detected"), and its load restrictor
  forbids listing `../deployment.yaml`.

## Consequences

- The suite runs against any deployed instance: `APP_URL=https://... mvn -f e2e/pom.xml verify`
  (`-Dcucumber.filter.tags='@smoke or @regression'` to change the filter; default `@smoke`).
- Reports: `e2e/target/cucumber/cucumber.{json,html}`, failsafe XML for Jenkins' `junit` step.
- Image Updater uses write-back-method `argocd` for both Applications: it sets a kustomize image override on the
  Application and writes nothing to git. The `images` blocks only name the image and its initial tag (`0.0.0`,
  and `0.0.0-test` in the overlay).
- A tag filter that matches no scenario must not give a green build: the `AtLeastOneScenarioPlugin` fails the
  run when no scenario was executed. `e2e/tests/zero-scenarios.sh` checks that behaviour.
- A path prefix in `APP_URL` is kept (the request goes to `APP_URL` itself).

## Amendment 2027-01-01

The app-test overlay moved to kvm-server (`k8s/app-test/apps/acceptance-demo/`, kvm-server ADR-0072): it uses this
repo's `k8s/` as a remote base and adds the Ingress there. `k8s/app-test/` is removed here, together with its
manifest check. `k8s/base/` stays: the production kustomization builds on it. Its original reason (the in-repo overlay caused a kustomize cycle) is gone; it is kept to avoid churn.

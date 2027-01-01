# acceptance-demo

The smallest app that exercises the kvm-server delivery loop (ADR-0028 in
[kvm-server](https://github.com/bobkubista/kvm-server)): a Java HTTP server with a page saying
End of the internet on `/` (public on https://bobkubista.com, ADR-0030 in kvm-server), `acceptance-demo <release>`
on `/version`, and `UP` on `/actuator/health/readiness` and `/liveness` (not public).

## Onboarding

This repository is the platform's one example app (it replaces the former `docs/examples/app-repo/` in kvm-server). To build
your own app, follow [building-apps.md](https://github.com/bobkubista/kvm-server/blob/master/docs/guides/building-apps.md) in
kvm-server (Jenkinsfile, Dockerfile, `k8s/`, release and Argo CD wiring), read the
[jenkins-shared-library README](https://github.com/bobkubista/jenkins-shared-library) for the pipeline settings, and copy
what you need from here: the Jenkinsfile, `ci/build-pod.yaml`, `Dockerfile`, `k8s/` and `.yamllint`.

## How it is delivered

1. A push reaches Jenkins (GitHub webhook). The `Jenkinsfile` only calls the step `appPipeline` of the shared
   library `jenkins-shared-library` (ADR-0070 in kvm-server); the library owns the stages. Every branch builds and
   tests (`mvn verify`); Jenkins shows the JUnit results and the JaCoCo coverage of every build, and Maven
   dependencies come from the Nexus mirror. The build pod is [ci/build-pod.yaml](ci/build-pod.yaml).
2. On `master` a green build (tests, SonarQube quality gate) is a release
   `<major>.<minor>.<build>`: major.minor from the pom (a `-SNAPSHOT` pom version loses its suffix).
   With library v2 (kvm-server ADR-0071) the image is pushed as `<release>-test` first; the build waits until
   `app-test` runs it (`/version` says `acceptance-demo <release>`), runs the `e2e/` module against
   https://acceptance-demo-test.internal.bobkubista.com, and only then adds the tag `<release>` that production follows
   (promote), then the Git tag `v<release>`. A smoke stage then fetches the public site (https://bobkubista.com) and checks
   for End of the internet. There is no production rollout wait (no route from Jenkins to the public `/version`).
3. Argo CD runs `k8s/` (manifests in `k8s/base/`) in namespace `apps` as `acceptance-demo-api` / `acceptance-demo-app`;
   Image Updater moves it to the newest release within a few minutes.
4. Roll back: `./lab.sh rollback acceptance-demo <release>` in kvm-server.

`acceptance/namespace/` and `acceptance/foreign-namespace/` are deliberately forbidden manifests for kvm-server's acceptance test
(an app may not create a Namespace, nor objects in another namespace). Nothing deploys them on purpose.

## Code and layout

It is a test app for the platform's delivery loop, not a product; keep it minimal. Stack: Java (release set in `pom.xml`), the JDK's
`com.sun.net.httpserver` (no framework), JUnit, JaCoCo, Maven (Spotless with google-java-format formats the
Java code on every build). The image is built from the Eclipse Temurin JRE image (pinned by tag and digest in the `Dockerfile`) and runs as uid 65532.

- `src/main/java/demo/App.java`: the routes `/`, `/version` and `/actuator/health/{readiness,liveness}`;
  `src/test/java/demo/AppTest.java` starts the server on a free port.
- `Jenkinsfile` calls the shared library step `appPipeline` (Version and Release on master; branches push nothing);
  `ci/build-pod.yaml` is the Maven build pod merged into the platform's `buildkit` template;
  `tests/jenkinsfile.sh` checks both statically.
- `k8s/base/` is the Deployment (`app`), Service (`api`) and HorizontalPodAutoscaler (`hpa.yaml`: min 1, max 3, 80 % of the CPU request; kvm-server ADR-0066; the Deployment sets no `replicas`), no Ingress on purpose (the demo is public, ADR-0030); `k8s/kustomization.yaml` (production) builds on it, and the app-test overlay in kvm-server uses `k8s/` (the production set) as its remote base, so changes there also reach app-test; Image Updater sets the tag on the Application.
- `tests/k8s-manifests.sh` checks the manifests statically (HPA convention, no Ingress in production, kustomize, kubeconform, yamllint with `.yamllint`).
- `acceptance/namespace/` is a Namespace manifest the platform must refuse (used by kvm-server's
  `tests/acceptance/apps-namespace-releases.sh`).

Rules: test first; the owner merges.

## End-to-end test and app-test

`e2e/` is a separate Maven module with one Cucumber scenario (`@smoke`): `/` shows End of the internet, over plain
HTTP, no browser ([ADR-0001](docs/adr/0001-e2e-plain-http-and-app-test-overlay.md)). It runs against a deployed
instance, base URL from `APP_URL`; the root `mvn verify` does not run it. A filter that matches no scenario fails the build (`e2e/tests/zero-scenarios.sh`).

```bash
APP_URL=https://acceptance-demo-test.internal.bobkubista.com mvn -B -ntp -f e2e/pom.xml verify
# locally: java -jar target/acceptance-demo.jar &  APP_URL=http://localhost:8080 mvn -f e2e/pom.xml verify
```

The overlay for namespace `app-test` lives in kvm-server (`k8s/app-test/apps/acceptance-demo/`, ADR-0072 there): this
repo's `k8s/` as a remote base, plus an Ingress for `acceptance-demo-test.internal.bobkubista.com` (LAN only).

## Open items

Open work is tracked in [docs/todo.md](docs/todo.md).

## Build locally

```bash
mvn verify                                   # google-java-format (Spotless, applied at process-sources), tests + JaCoCo coverage (fails below 80% lines/branches)
docker build -t acceptance-demo --build-arg APP_VERSION=dev . && docker run -p 8080:8080 acceptance-demo
curl localhost:8080/                           # page saying End of the internet
curl localhost:8080/version                    # acceptance-demo dev
```

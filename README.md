# acceptance-demo

The smallest app that exercises the kvm-server delivery loop (ADR-0028 in
[kvm-server](https://github.com/bobkubista/kvm-server)): a Java HTTP server with a page saying
End of the internet on `/` (public on https://bobkubista.com, ADR-0030 in kvm-server), `acceptance-demo <release>`
on `/version`, and `UP` on `/actuator/health/readiness` and `/liveness` (not public).

## Onboarding

This repository is the worked example of an app on the kvm-server platform. To build your own app, follow
[building-apps.md](https://github.com/bobkubista/kvm-server/blob/master/docs/guides/building-apps.md) in kvm-server
(Jenkinsfile, Dockerfile, `k8s/`, release and Argo CD wiring) and copy what you need from here.

## How it is delivered

1. A push reaches Jenkins (GitHub webhook). Every branch builds and tests (`mvn verify`); Jenkins shows the JUnit
   results and the JaCoCo coverage of every build, and Maven dependencies come from the Nexus mirror.
2. On `master` a green build (tests, SonarQube quality gate) is a release
   `<major>.<minor>.<build>`: major.minor from the pom (a `-SNAPSHOT` pom version loses its suffix).
   The image `registry.internal.bobkubista.com/acceptance-demo:<release>` is pushed first,
   then the Git tag `v<release>`.
3. Argo CD runs `k8s/` (manifests in `k8s/base/`) in namespace `apps` as `acceptance-demo-api` / `acceptance-demo-app`;
   Image Updater moves it to the newest release within a few minutes.
4. Roll back: `./lab.sh rollback acceptance-demo <release>` in kvm-server.

`acceptance/namespace/` and `acceptance/foreign-namespace/` are deliberately forbidden manifests for kvm-server's acceptance test
(an app may not create a Namespace, nor objects in another namespace). Nothing deploys them on purpose.

Rollout: merge the junit and coverage Jenkinsfile only after kvm-server's Jenkins has the `junit` and
`coverage` plugins (its acceptance run green); without them the build fails.

## Code and layout

It is a test app for the platform's delivery loop, not a product; keep it minimal. Stack: Java (release set in `pom.xml`), the JDK's
`com.sun.net.httpserver` (no framework), JUnit, JaCoCo, Maven (Spotless with google-java-format formats the
Java code on every build). The image is built from the Eclipse Temurin JRE image (pinned by tag and digest in the `Dockerfile`) and runs as uid 65532.

- `src/main/java/demo/App.java`: the routes `/`, `/version` and `/actuator/health/{readiness,liveness}`;
  `src/test/java/demo/AppTest.java` starts the server on a free port.
- `Jenkinsfile` is kvm-server's `docs/examples/app-repo/Jenkinsfile` (Version and Release stages on master;
  branches push nothing); `tests/jenkinsfile.sh` checks it statically.
- `k8s/base/` is the template's Deployment (`app`) and Service (`api`), no Ingress; `k8s/kustomization.yaml` (production) and `k8s/app-test/` (test overlay with its own Ingress) build on it; Image Updater sets the tag on the Application.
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

`k8s/app-test/` is the overlay for kvm-server's namespace `app-test` (ADR-0071 there): same app, plus an Ingress
for `acceptance-demo-test.internal.bobkubista.com` (LAN only).

## Open items

Open work is tracked in [docs/todo.md](docs/todo.md).

## Build locally

```bash
mvn verify                                   # google-java-format (Spotless, applied at process-sources), tests + JaCoCo coverage (fails below 80% lines/branches)
docker build -t acceptance-demo --build-arg APP_VERSION=dev . && docker run -p 8080:8080 acceptance-demo
curl localhost:8080/                           # page saying End of the internet
curl localhost:8080/version                    # acceptance-demo dev
```

# acceptance-demo

The smallest app that exercises the kvm-server delivery loop (ADR-0028 in
[kvm-server](https://github.com/bobkubista/kvm-server)): a Java 25 HTTP server with a page saying
End of the internet on `/` (public on https://bobkubista.com, ADR-0030 in kvm-server), `acceptance-demo <release>`
on `/version`, and `UP` on `/actuator/health/readiness` and `/liveness` (not public).

## How it is delivered

1. A push reaches Jenkins (GitHub webhook). Every branch builds and tests (`mvn verify`); Jenkins shows the JUnit
   results and the JaCoCo coverage of every build, and Maven dependencies come from the Nexus mirror.
2. On `master` a green build (tests, SonarQube quality gate) is a release
   `<major>.<minor>.<build>`: major.minor from the pom (`1.0.0-SNAPSHOT` gives `1.0.<build>`).
   The image `registry.internal.bobkubista.com/acceptance-demo:<release>` is pushed first,
   then the Git tag `v<release>`.
3. Argo CD runs `k8s/` (manifests in `k8s/base/`) in namespace `apps` as `acceptance-demo-api` / `acceptance-demo-app`;
   Image Updater moves it to the newest release within a few minutes.
4. Roll back: `./lab.sh rollback acceptance-demo <release>` in kvm-server.

`acceptance/namespace/` and `acceptance/foreign-namespace/` are deliberately forbidden manifests for kvm-server's acceptance test
(an app may not create a Namespace, nor objects in another namespace). Nothing deploys them on purpose.

Rollout: merge the junit and coverage Jenkinsfile only after kvm-server's Jenkins has the `junit` and
`coverage` plugins (its acceptance run green); without them the build fails.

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

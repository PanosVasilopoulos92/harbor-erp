# Harbor-ERP: Epic 0, Foundation (tickets)

_BA, 2026-11-30, v0.3 (2026-12-01). Ticket IDs E0-01 to E0-12 are placeholders: replace them with your Jira keys (`HRB-n`) when you create the tickets. You run all git and GitHub commands yourself; the tickets only say what has to be true._

_v0.2 changes the plan from one monorepo to **two repositories**, as decided on 2026-11-30. It affects E0-01, E0-04, E0-08, E0-09, E0-10 and E0-11, and adds E0-12 (frontend CI and E2E)._

_v0.3 (2026-12-01) adopts the **`develop` / `main` branching model**: ticket PRs go into `develop`, and `main` receives a release PR at the end of each sprint. This updates E0-10 and E0-12._

---

## Repository structure

| Repository | Local folder | Contents |
|---|---|---|
| **`harbor`** (backend) | `C:\Users\user-86\practice-projects\java25\harbor` | The Spring Boot app **at the repository root** (`pom.xml`, `mvnw`, `src/`), plus `Dockerfile`, `compose.yaml`, `compose.override.yaml`, `infra/keycloak/`, `infra/postgres/init/`, `.env.example`, `.github/workflows/`, `dev_guides/` and `README.md`. **The whole stack starts from here.** |
| **`harbor-frontend`** | `C:\Users\user-86\practice-projects\angular-apps\harbor-frontend` | The Angular app, plus `Dockerfile`, `nginx.conf`, `proxy.conf.json`, the Playwright tests, `.github/workflows/` and `README.md`. |

**How the two connect:** `compose.yaml` in `harbor` builds the frontend image from the folder named by **`FRONTEND_DIR`** in `.env`. By default that's `../../angular-apps/harbor-frontend`, relative to `harbor/`. Both repositories have to be checked out for the full stack.

**Suggested replacement for the "Repository layout" section of the project instructions:**
```
Two repositories, same Jira project (HRB):

harbor/  (backend — ...\practice-projects\java25\harbor)
  .github/workflows/        backend CI
  dev_guides/               BA, Mentor and Tracking documents
  infra/keycloak/           realm-export.json
  infra/postgres/init/      database init scripts
  src/                      Spring Boot app (Maven project at the repo root)
  pom.xml, mvnw, Dockerfile
  compose.yaml              the whole stack; builds the frontend from ${FRONTEND_DIR}
  compose.override.yaml     development overrides
  .env.example, README.md

harbor-frontend/  (frontend — ...\practice-projects\angular-apps\harbor-frontend)
  .github/workflows/        frontend CI + E2E (checks out both repos)
  src/                      Angular app
  e2e/                      Playwright tests
  Dockerfile, nginx.conf, proxy.conf.json, README.md
```

---

## EPIC: Foundation
- **Type:** Epic
- **Goal:** With both repositories checked out, `docker compose up --build` run from `harbor/` starts Postgres, Keycloak, the backend and the frontend. A user logs in through Keycloak and sees their name and roles, which come from the backend. CI in both repositories is green and enforces formatting, linting, tests and coverage.
- **Out of scope:** any business entity (vessels, requisitions and so on), and every Flyway migration that creates business tables. Those come in Epic 1.
- **"The app runs" during this epic:** the backend first starts in E0-04 and the whole stack runs from E0-08 onwards. Before that, "runs" means "builds".

**Ports (agreed here and used in every ticket):**
| Service | Inside Compose | Published on the host |
|---|---|---|
| frontend (nginx) | 80 | **8080**: the single entry point |
| keycloak | 8080 (management 9000) | **8180** |
| backend | 8080 | not published (8081 in the dev override only) |
| postgres | 5432 | not published (5432 in the dev override only) |
| pgadmin | 80 | 5050 (dev override only) |
| `ng serve` (dev) | — | 4200 |

**Recommended build order:** E0-01 → E0-02 → E0-03 → E0-04 → E0-05 → E0-06 → E0-07 → E0-10 → E0-08 → E0-09 → E0-11 → E0-12. The summary table at the end lists each ticket's exact dependencies.

---

## E0-01: Tidy the backend repository and align the build with the pinned stack
- **Type:** Task. **Parent epic:** Foundation
- **User story:** As the developer, I want the backend repository tidy and its build on the pinned versions, so that every later ticket starts from a clean, consistent base.
- **Context:** Spring Initializr generated the project at the root of `harbor/`, which is where it stays (the backend-only repository). The generated `pom.xml` hasn't been checked against the pinned stack yet.

**Acceptance criteria:**
- Given the repository root, when I list it, then it contains `pom.xml`, `mvnw`, `mvnw.cmd`, `.mvn/`, `src/`, `dev_guides/`, `README.md`, `.gitignore`, `.gitattributes` and `.env.example`. The Initializr `HELP.md` is gone.
- Given `pom.xml`:
  - then the parent is Spring Boot **4.2.0**, `java.version` is **25**, and the groupId is `org.viators`.
  - The dependencies are exactly the starters in the tech-stack table, plus `flyway-database-postgresql`, the PostgreSQL driver (runtime scope), `spring-boot-devtools` (optional), springdoc **3.2.0** and the test starters.
  - No dependency or plugin overrides a version that the Boot BOM manages.
- Given `.mvn/wrapper/maven-wrapper.properties`, when I run `./mvnw -v`, then Maven is **3.10.2**.
- Given the repository, when I run `./mvnw -DskipTests package`, then the build succeeds.
- Given `.gitignore`, then it ignores `target/`, `.env` and IDE files.
- Given `.env.example`, then it exists and contains only placeholder values. It is completed in E0-02 and E0-03.

**Technical notes:**
- The repository has no commits yet. Push an initial commit (for example `README.md` and `.gitignore`) straight to `main`, then turn on branch protection, then do this ticket on `chore/<KEY>-align-build` through a PR.
- Rename `application.yaml` to `application.yml`, to match the conventions.
- The generated `HarborApplicationTests.contextLoads()` will fail without a database. Remove it for now; it returns as `HarborApplicationIT` in E0-07.
- Decide now whether `.idea/` is committed. The usual answer is no.

**Estimate:** 2 SP. **Dependencies:** none

---

## E0-02: Docker Compose with PostgreSQL (application database and Keycloak database)
- **Type:** Task. **Parent epic:** Foundation
- **User story:** As the developer, I want PostgreSQL running in Docker with separate databases for Harbor-ERP and Keycloak, so that both have persistent storage that one command can reset.
- **Context:** The instructions require one Postgres instance, a separate database for Keycloak created by an init script, a named volume and health checks.

**Acceptance criteria:**
- Given `compose.yaml`, then it sets the project name `harbor-erp` and defines a `postgres` service on image `postgres:19`, with a **named volume** and a health check based on `pg_isready`.
- Given an empty volume, when I run `docker compose up -d postgres`, then the service becomes **healthy**, and `\l` in psql lists a `harbor` database and a `keycloak` database, each owned by its own user.
- Given `infra/postgres/init/`, then it holds the init script that creates the Keycloak database and user, reading the names and passwords from environment variables.
- Given `.env.example`, then it lists every Postgres variable, with placeholder values only (NFR-10).
- Given `compose.override.yaml`, then it publishes Postgres on 5432 and adds a **pgAdmin** service on 5050 (image pinned to at least its major version). Neither exists in `compose.yaml`.
- Given a running stack, when I run `docker compose down -v && docker compose up -d postgres`, then both databases are created again from scratch.

**Technical notes:**
- Init scripts run **only when the volume is empty**. Remember this when you change the script.
- Postgres init can run `.sh` or `.sql` files. A shell script can read environment variables; a plain `.sql` file can't.

**Estimate:** 2 SP. **Dependencies:** E0-01

---

## E0-03: Keycloak realm with roles, test users and the frontend client
- **Type:** Story. **Parent epic:** Foundation
- **User story:** As a developer, I want a Keycloak realm with every Harbor-ERP role, test users and the Angular client, imported automatically, so that login works the same on every fresh clone.
- **Context:** The roles and the four-eyes and data-scoping rules (BR-11, BR-27) need several test users from day one.

**Acceptance criteria:**
- Given `compose.yaml`, then it has a `keycloak` service:
  - image `quay.io/keycloak/keycloak:26.8.2`
  - uses the `keycloak` database in Postgres and `depends_on` Postgres being healthy
  - published on **8180**, with a health check on the management port
- Given the container starts, when I open `http://localhost:8180`, then the realm **`harbor-erp`** exists, imported from `infra/keycloak/realm-export.json`.
- Given the realm, then it has exactly these **realm roles**: `vessel-user`, `superintendent`, `purchaser`, `purchasing-manager`, `fleet-director`, `top-management`, `admin`.
- Given the realm, then it has these **test users** (fake names, `@harbor.test` emails, dev-only passwords):

  | Username | Role | Why |
  |---|---|---|
  | `vessel1` | vessel-user | Will be assigned to vessel A in Epic 1 |
  | `vessel2` | vessel-user | Vessel B, for testing data scoping (BR-11) |
  | `supt1` | superintendent | |
  | `purchaser1` | purchaser | |
  | `purchaser2` | purchaser | Second purchaser for the four-eyes rule (BR-27) |
  | `pmanager` | purchasing-manager | |
  | `fdirector` | fleet-director | |
  | `owner` | top-management | |
  | `admin1` | admin | |
- Given the client **`harbor-frontend`**, then it is **public**, uses the standard flow (Authorization Code) with **PKCE S256**, has direct access grants turned off, and allows redirect URIs and web origins for `http://localhost:8080` and `http://localhost:4200`.
- Given an access token issued to `harbor-frontend`, then it includes the realm roles under `realm_access.roles` and has an **audience** of `harbor-backend` (needed for NFR-08).
- Given `docker compose down -v && docker compose up -d`, then the realm, users and client are all back with no manual steps.

**Technical notes:**
- Set up the realm in the admin console, then export it **with its users**. The export has to come from the Keycloak CLI inside the container; the console's partial export leaves out users.
- For the audience, use an audience mapper (on a client scope or on the client).
- ⚠️ **Issuer pitfall (affects E0-05):** the browser reaches Keycloak at `localhost:8180`, but the backend inside Compose reaches it at `keycloak:8080`. Tokens carry the issuer the browser used. Set Keycloak's hostname to `http://localhost:8180` so the issuer is always the same, and read E0-05's notes.
- Document the dev passwords in the README (E0-11). They are not secrets, but never reuse them anywhere real.

**Estimate:** 3 SP. **Dependencies:** E0-02

---

## E0-04: Backend skeleton running in Docker
- **Type:** Task. **Parent epic:** Foundation
- **User story:** As the developer, I want the Spring Boot backend to start in Docker against Postgres, with profiles, Flyway and health endpoints, so that the API has a running home.
- **Context:** This is the first ticket after which the backend runs (NFR-18, NFR-24).

**Acceptance criteria:**
- Given `application.yml`, then it defines the `dev`, `test` and `prod` profiles, reads the datasource from environment variables, and sets `ddl-auto=validate` and `open-in-view=false`.
- Given the app starts, then Flyway runs against `db/migration` and reports no pending migrations, and only the `dev` profile adds the seed location (for example `db/seed-dev`).
- Given the app runs, then `/actuator/health/liveness` and `/actuator/health/readiness` return `UP` **without authentication**, and every other Actuator endpoint is not exposed.
- Given the `Dockerfile` at the repository root, then it is multi-stage: a Maven/JDK 25 build stage, then an `eclipse-temurin` **JRE 25** runtime that runs as a **non-root** user.
- Given `.dockerignore`, then it keeps `target/`, `dev_guides/`, `infra/`, `.git/`, `.env` and IDE files out of the build context.
- Given `compose.yaml`, then the `backend` service builds from that Dockerfile, waits for Postgres to be healthy, has a readiness health check and publishes no port (8081 in the override only).
- Given `docker compose up --build -d postgres backend`, then `docker compose ps` shows both **healthy**.

**Technical notes:**
- ⚠️ With Spring Security on the classpath, **everything is locked by default**: the health endpoints return 401 and the container never becomes healthy. Add a minimal security filter chain that permits health. E0-05 builds on it.
- Check what the runtime image includes before you write the health check command (`curl`, `wget`?). Choose an approach you can explain.
- Why turn off `open-in-view`? Ask in Mentor mode if you don't remember. It's the root of many `LazyInitializationException` surprises.
- Optional, for faster builds: copy `pom.xml` and download dependencies in a separate layer before copying `src/`.

**Estimate:** 3 SP. **Dependencies:** E0-02

---

## E0-05: Backend validates Keycloak JWTs and exposes `GET /api/v1/me`
- **Type:** Story. **Parent epic:** Foundation
- **User story:** As a logged-in user, I want the backend to recognise me and my roles, so that every later feature can be secured by role and by data scope.
- **Context:** NFR-08 and NFR-09. Every future endpoint relies on this. User profiles aren't stored yet; BR-01 (creating the profile on first login) comes in Epic 1.

**Acceptance criteria:**
- Given no token, when I call `GET /api/v1/me`, then I get **401**.
- Given a valid token for `purchaser1`, when I call `GET /api/v1/me`, then I get **200** with `username`, `fullName`, `email` and `roles` (the Harbor-ERP realm roles only).
- Given a token with the wrong issuer, an expired token, or a token without the `harbor-backend` audience, then I get **401**.
- Given realm roles in `realm_access.roles`, then they become Spring authorities that `@PreAuthorize("hasRole('purchaser')")` works with (method security is on).
- Given any other `/api/**` path, then authentication is required (**deny by default**). The health endpoints stay public.
- Given the API, then it's stateless (no HTTP session) and CSRF is off for `/api/**`. Be ready to explain why that's safe here.
- Tests: a `@WebMvcTest` for `/me` with `jwt()` (allowed, unauthenticated, wrong roles), and a unit test for the role converter.

**Technical notes:**
- Build the Spring Security setup yourself: one security filter chain plus a custom JWT authentication converter.
- ⚠️ **The issuer pitfall from E0-03:** if you only set `issuer-uri`, Spring fetches the OpenID configuration from that URL at startup, and `localhost:8180` doesn't exist inside the container. Look at setting **`jwk-set-uri`** (the internal URL) and validating the **issuer** (the external URL) separately.
- Put `/me` in the core module's package (for example `org.viators.harbor.core.user`), following NFR-22.

**Estimate:** 3 SP. **Dependencies:** E0-03, E0-04

---

## E0-06: Cross-cutting concerns: error format, correlation ID, JSON logging, auditing
- **Type:** Story. **Parent epic:** Foundation
- **User story:** As a developer, and as anyone supporting the app, I want consistent errors, traceable requests and audit-ready persistence, so that problems are easy to find and every later entity gets audit fields for free.
- **Context:** NFR-14, NFR-15, NFR-17. Doing this before any feature means no endpoint is ever built without it.

**Acceptance criteria:**
- Given any error from a controller, then the response is an RFC 9457 **`ProblemDetail`** with `type`, `title`, `status`, `detail`, a stable **`code`** and the **`correlationId`**. A validation error also includes the field errors. Nothing leaks a stack trace.
- Given a 401 or 403 raised by **Spring Security**, then the response is also a `ProblemDetail` in the same format.
- Given a request with an `X-Request-Id` header, then that value is the correlation ID. Without the header, a new ID is generated. Either way, the ID is returned in `X-Request-Id`, appears in every log line for the request, and is in error responses.
- Given the `dev` and `prod` profiles, then the logs are **structured JSON**. No access tokens or passwords appear in them.
- Given JPA auditing is on, then a base type exists that later entities can reuse for created and changed by and at, with the user coming from the JWT. Wiring is tested once Epic 1 adds the first entity.
- Tests: `@WebMvcTest` for the error format (including a security error), and a unit test for the correlation ID filter.

**Technical notes:**
- ⚠️ Security exceptions are raised **in the filter chain, before any controller**, so `@RestControllerAdvice` never sees them. Look at the authentication entry point and the access-denied handler.
- Spring Boot has built-in structured logging. Check which formats it offers before adding a library.
- The correlation ID belongs in SLF4J's MDC. Remember to clear it after each request, because threads are reused.
- The `@Version` field for NFR-12 can go on the same base type.

**Estimate:** 3 SP. **Dependencies:** E0-05

---

## E0-07: Spike: integration tests with Testcontainers
- **Type:** Spike (timebox: 1 day). **Parent epic:** Foundation
- **User story:** As the developer, I want a reusable Testcontainers setup against real PostgreSQL 19, so that every integration test runs on the same engine and migrations as production.
- **Context:** Never H2. One shared container, wired with `@ServiceConnection`. `*Test` classes run through Surefire and `*IT` classes through Failsafe.

**Acceptance criteria:**
- Given a shared `@TestConfiguration` that declares a `postgres:19` container with `@ServiceConnection`, when any integration test runs, then it uses that container and Flyway migrates it.
- Given `HarborApplicationIT`, then the application context loads.
- Given `MeEndpointIT`, then a full `@SpringBootTest` request to `/api/v1/me` with a `jwt()` returns 200, and returns 401 without one.
- Given `./mvnw verify` on the host, then Surefire runs the `*Test` classes, Failsafe runs the `*IT` classes, and both pass.
- Given the spike is finished, then you can explain in a few lines how one container is shared across test classes and what `@ServiceConnection` replaces.

**Technical notes:**
- Use the Testcontainers 2.x artifact names: `testcontainers-postgresql` and `testcontainers-junit-jupiter`.
- Failsafe is in Boot's plugin management, with its `integration-test` and `verify` goals already bound. You only declare the plugin in your `pom.xml` (see `Mentor/harbor-pom-guide.md`).
- Docker has to be running on the host. Tests don't run inside the backend container.

**Estimate:** 2 SP. **Dependencies:** E0-04, E0-05

---

## E0-08: Frontend skeleton served by nginx, built into the stack
- **Type:** Task. **Parent epic:** Foundation. **Repository:** `harbor-frontend`, plus `compose.yaml` and `.env.example` in `harbor`
- **User story:** As a user, I want to open Harbor-ERP in my browser at one address, so that the frontend and the API share the same origin.
- **Context:** nginx is the single entry point, which means no CORS is needed. It proxies `/api/` to the backend. The frontend lives in its own repository, and Compose in `harbor` builds it from `FRONTEND_DIR`.

**Acceptance criteria:**
- Given `...\angular-apps\harbor-frontend`, then it contains an **Angular 22.3** app with standalone components, strict TypeScript, **Angular Material 22.3** with a theme, and an app shell with a toolbar titled "Harbor-ERP".
- Given the linters, then `ng lint` (angular-eslint and typescript-eslint) and `prettier --check` both pass, at the pinned versions.
- Given `harbor-frontend/Dockerfile`, then it is multi-stage: a `node:26` build stage, then `nginx:1.30-alpine`.
- Given `harbor-frontend/nginx.conf`, then it serves the app with an SPA fallback to `index.html` and proxies `/api/` to `backend:8080`.
- Given `harbor/.env.example`, then it contains `FRONTEND_DIR=../../angular-apps/harbor-frontend`.
- Given `harbor/compose.yaml`, then the `frontend` service builds from `${FRONTEND_DIR}`, publishes **8080**, has a health check and waits for the backend to be healthy.
- Given `FRONTEND_DIR` is missing or wrong, when I run `docker compose up`, then Compose stops with a clear message, not a confusing build error.
- Given `docker compose up --build` run from `harbor/`:
  - then `http://localhost:8080` shows the shell.
  - A request to `http://localhost:8080/api/...` reaches the backend: you get the backend's 401, not an nginx 404.
  - A deep link such as `/anything` still loads the app.
- Given `ng serve`, then `proxy.conf.json` forwards `/api` to `localhost:8081` (the backend's dev-override port).
- Given `ng test` and `ng build`, then both pass.
- Given `harbor-frontend/README.md`, then it explains `ng serve` and points to the `harbor` README for the full stack.

**Technical notes:**
- Check `proxy_pass` carefully: a trailing slash changes how nginx rewrites the path.
- Check `npm ci` against the pinned Node version, and commit `package-lock.json`.
- Compose's variable interpolation can fail with your own message when a variable isn't set. Look up the `${VAR:?message}` form.
- The build context is a folder outside `harbor/`. Relative paths in `.env` are resolved from the folder that contains `compose.yaml`.

**Estimate:** 3 SP. **Dependencies:** E0-04

---

## E0-09: Log in with Keycloak and see "Who am I"
- **Type:** Story. **Parent epic:** Foundation. **Repository:** `harbor-frontend`
- **User story:** As any Harbor-ERP user, I want to log in with my account and see my name and roles, so that I know I'm signed in with the right permissions.
- **Context:** This proves the whole path works end to end: browser → Keycloak → Angular → nginx → backend → JWT validation.

**Acceptance criteria:**
- Given I'm not logged in, when I open `http://localhost:8080`, then I'm redirected to the Keycloak login page for realm `harbor-erp`.
- Given I log in as `purchaser1`, then the home page shows **"Hello, \<full name\>"** and my roles as chips, taken from `GET /api/v1/me`.
- Given I'm logged in, then the access token is attached **only to `/api` requests**, and it's refreshed before it expires without me noticing.
- Given I click **Log out**, then my Keycloak session ends and I'm back at the login page.
- Given a demo route guarded for the `admin` role, when `purchaser1` opens it, then a "Not authorised" page appears, and `admin1` sees the route.
- Tests: unit tests for the "me" service and the guard, and a **Playwright** test (in `harbor-frontend/e2e/`) that logs in as `purchaser1` and checks the greeting and the role, against the full stack on `http://localhost:8080`.

**Technical notes:**
- Use `keycloak-angular`'s provider-based setup, its interceptor with a URL condition, and its role guard. Don't hand-roll any of them (project rule).
- Keep "me" in a signal-based service and model the API response with a typed interface.
- The Keycloak URL in the browser is `http://localhost:8180`. Keep it in environment configuration, not hard-coded in components.

**Estimate:** 5 SP. **Dependencies:** E0-03, E0-05, E0-08

---

## E0-10: Backend CI with quality gates
- **Type:** Task. **Parent epic:** Foundation. **Repository:** `harbor`
- **User story:** As the developer, I want every push and PR to the backend checked automatically, so that `main` is always releasable.
- **Context:** The CI rules in the project instructions, and NFR-23 (the JaCoCo gate).

**Acceptance criteria:**
- Given the backend uses Spotless with google-java-format, then `./mvnw spotless:check` fails on unformatted code and `spotless:apply` fixes it.
- Given JaCoCo is configured, when `./mvnw verify` runs, then the build **fails below 80% line coverage** on service and domain code. Configuration, DTOs and the application class are excluded.
- Given `harbor/.github/workflows/ci.yml`, then on every push and PR it runs `./mvnw spotless:check verify` on Temurin 25, with a Maven cache, and the Testcontainers integration tests pass on the runner.
- Given branch protection on `develop` and `main` in `harbor`, then a PR can't be merged into either unless the backend job is green.

**Technical notes:**
- Pin JaCoCo to a release that supports Java 25, and add it to the tech-stack table in the project instructions (an open item in `progress.md`).
- Use action versions pinned to at least their major version.
- Upload the JaCoCo HTML report as a build artifact. It's handy when the gate fails.

**Estimate:** 2 SP. **Dependencies:** E0-07

---

## E0-11: Swagger UI with Keycloak login, and the README
- **Type:** Task. **Parent epic:** Foundation. **Repository:** `harbor`
- **User story:** As a developer, I want to try secured endpoints in Swagger UI after logging in through Keycloak, and to set up the project from the README alone, so that development and onboarding are quick.
- **Context:** The project instructions require OpenAPI documentation with Keycloak login, available in `dev` only. NFR-24 and NFR-25.

**Acceptance criteria:**
- Given the `dev` profile, then Swagger UI and the OpenAPI spec are reachable **through nginx** on `http://localhost:8080`. Given the `prod` profile, they're turned off.
- Given Swagger UI, when I click **Authorize**, then I log in through Keycloak with Authorization Code and PKCE, using a dedicated public client **`harbor-swagger`**. The client is added to the realm and re-exported.
- Given I'm authorised, when I call `GET /api/v1/me` from Swagger UI, then I get 200.
- Given the `/me` endpoint, then it's documented with `@Tag`, `@Operation`, a `@ApiResponse` for 401, and a schema example.
- Given `harbor/README.md`, then it covers:
  - prerequisites and versions
  - **the two repositories**, how to check both out side by side, and what `FRONTEND_DIR` is for
  - quick start (`cp .env.example .env`, then `docker compose up --build`)
  - a table of URLs and ports
  - a table of test users
  - common commands (tests, formatting, resetting volumes)
  - troubleshooting
- Given the known springdoc risk, if Swagger UI breaks on Boot 4.2.0, then a separate upgrade ticket is created. Boot is never downgraded.

**Technical notes:**
- nginx only proxies `/api/`. Either serve the docs under an `/api/...` path or add a proxy rule. Pick one and say why.
- The Swagger client needs its own redirect URI (springdoc's `oauth2-redirect.html`).

**Estimate:** 3 SP. **Dependencies:** E0-03, E0-05

---

## E0-12: Frontend CI and the end-to-end pipeline
- **Type:** Task. **Parent epic:** Foundation. **Repository:** `harbor-frontend`
- **User story:** As the developer, I want every frontend change checked automatically, including a real login against the full stack, so that `main` in both repositories works together.
- **Context:** The Playwright tests live in `harbor-frontend`, but the stack they need is defined in `harbor`. The E2E job therefore checks out **both** repositories.

**Acceptance criteria:**
- Given `harbor-frontend/.github/workflows/ci.yml`, then on every push and PR the **frontend job** runs `npm ci`, `ng lint`, a Prettier check, `ng test` (headless) and `ng build` on Node 26, with an npm cache.
- Given a PR to `develop` or `main`, then an **E2E job**:
  - checks out `harbor-frontend` and `harbor` side by side, with `harbor` on the **same branch as the PR's target** (`develop` for ticket PRs, `main` for release PRs)
  - creates `.env` from `harbor/.env.example`, with `FRONTEND_DIR` pointing at the frontend checkout
  - runs `docker compose up --build -d` from `harbor/` and waits until every service is healthy
  - runs the Playwright tests and uploads the Playwright report if they fail
- Given branch protection on `develop` and `main` in `harbor-frontend`, then a PR can't be merged into either unless both jobs are green.

**Technical notes:**
- Checking out a second repository in GitHub Actions: look at `actions/checkout` with `repository`, `ref` and `path`. The PR's target branch is available as `github.base_ref`. If `harbor` is private, the default token can't read it. You'll need a token with read access, stored as a secret.
- **Trade-off to be aware of:** a backend PR can break the E2E flow without anything noticing until the next frontend PR. A scheduled (nightly) run of the E2E job reduces that gap. It's optional here.

**Estimate:** 3 SP. **Dependencies:** E0-09, E0-10

---

## Summary
| ID | Title | Type | SP | Depends on |
|---|---|---|---|---|
| E0-01 | Tidy the backend repository and pin the build | Task | 2 | — |
| E0-02 | Compose with PostgreSQL (two databases) | Task | 2 | E0-01 |
| E0-03 | Keycloak realm, roles, users, client | Story | 3 | E0-02 |
| E0-04 | Backend skeleton in Docker | Task | 3 | E0-02 |
| E0-05 | JWT validation and `GET /api/v1/me` | Story | 3 | E0-03, E0-04 |
| E0-06 | Errors, correlation ID, JSON logs, auditing | Story | 3 | E0-05 |
| E0-07 | Spike: Testcontainers | Spike | 2 | E0-04, E0-05 |
| E0-08 | Frontend skeleton behind nginx (`harbor-frontend`) | Task | 3 | E0-04 |
| E0-09 | Keycloak login and "Who am I" (`harbor-frontend`) | Story | 5 | E0-03, E0-05, E0-08 |
| E0-10 | Backend CI with quality gates | Task | 2 | E0-07 |
| E0-11 | Swagger UI with Keycloak, and the README | Task | 3 | E0-03, E0-05 |
| E0-12 | Frontend CI and E2E (`harbor-frontend`) | Task | 3 | E0-09, E0-10 |
| | **Total** | | **34** | |

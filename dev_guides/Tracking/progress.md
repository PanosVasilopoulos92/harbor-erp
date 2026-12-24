# Harbor-ERP: Project progress

_Last updated: 2026-12-03_

## Where we are
**Current phase:** Sprint 1 (3 weeks): Epic 0, Foundation. **HRB-2 (E0-01)** is merged into `develop` (PR #1); it's waiting only on the build output to be pasted (see `Mentor/review-2026-12-01-after-HRB-2.md`). **HRB-3 (E0-02)**, Docker Compose with PostgreSQL, is merged into `develop` (PR #2); R1 was settled by renaming the files to `compose.yaml` / `compose.override.yaml` (staged on `HRB-4`). **HRB-4 (E0-03)**, the Keycloak realm, is in progress on branch `HRB-4`: the concepts guide `Mentor/HRB-4-keycloak-realm.md` is written; next, the user builds the `keycloak` service and the realm.

## Milestones
| # | Milestone | Role | Status | Output |
|---|---|---|---|---|
| 1 | Choose the domain and app | BA | ✅ Done (2026-11-20) | Harbor-ERP, Purchasing module first |
| 2 | Product definition | BA | ✅ Done (v0.6) | `BA/harbor-erp-product-definition.md` |
| 3 | Conceptual domain model | BA | ✅ Done (v0.2) | `BA/harbor-erp-domain-model.md` |
| 4 | Business rules register | BA | ✅ Started (BR-01 to BR-32) | `Tracking/business-rules.md` |
| 5 | Non-functional requirements | BA | ✅ Done (2026-11-30) | `BA/harbor-erp-nfr.md` (NFR-01 to NFR-25) |
| 6 | Epic 0, Foundation: tickets | BA | ✅ Done (2026-11-30, v0.2) | `BA/epic-0-foundation-tickets.md` (12 tickets, 34 SP) |
| 7 | Epic 1, Walking skeleton: tickets | BA | ⬜ To do | Tickets in the chat |
| 8 | Physical schema design and review | Mentor | ⬜ To do | Your design, my review |
| 9 | Build Epic 0 | Mentor | ⏳ In progress (HRB-2 and HRB-3 merged; HRB-4 started 2026-12-03) | Code and reviews |
| 10 | Build Epic 1 | Mentor | ⬜ To do | Code and reviews |
| 11 | Epics E2 (split award), E3 (tiered approvals), E4 (live rates) | BA + Mentor | ⬜ Later | |
| 12 | Stretch epics: email, uploads, live updates, reports | BA + Mentor | ⬜ Later | |

## Decision log
| Date | Decision |
|---|---|
| 2026-11-20 | Build a marine ERP modelled on the user's ship-management company (which uses Danaos). It's a learning project: fake data only, no Danaos integration. |
| 2026-11-20 | Modular monolith. Shared core first, then the **Purchasing** module. Single organisation, no multi-tenancy. |
| 2026-11-20 | Name **Harbor-ERP**. Base package `org.viators.harbor`. Jira key `HRB`. Repository, Keycloak realm and Compose project are named `harbor-erp`. |
| 2026-11-20 | Roles: `vessel-user`, `superintendent`, `purchaser`, `purchasing-manager`, `fleet-director`, `top-management` (the owner), `admin`. |
| 2026-11-20 | Award split per line, one PO per winning supplier, built in epic E2. |
| 2026-11-20 | Three approval tiers based on the requisition total in USD. Tier 3 is approved by the Purchasing Manager, then the Fleet Director, then Top Management (always last). Built in epic E3. |
| 2026-11-20 | Multiple currencies with live exchange rates. The rate is frozen on the PO when it's issued. Built in epic E4; the walking skeleton uses rates entered by hand. |
| 2026-11-20 | Item catalogue (IMPA codes or maker part numbers), with free-text lines also allowed. |
| 2026-11-20 | Stretch topics for later epics: email notifications, file uploads, live updates, reports and CSV export. |
| 2026-11-20 | Vessel users are linked to vessels through assignment periods with history. Each vessel has one superintendent. Ports are master data (UN/LOCODE). Requisitions have a category. |
| 2026-11-20 | Four-eyes principle on award approvals (BR-27). Deliveries can be recorded by the vessel or a purchaser (BR-30). |
| 2026-11-20 | Documentation lives in `dev_guides/`, with subfolders `BA/`, `Mentor/` and `Tracking/`. |
| 2026-11-30 | Epic 0: ports are frontend 8080 (single entry point), Keycloak 8180, backend internal (8081 in the dev override only), Postgres 5432 and pgAdmin 5050 in the dev override only, `ng serve` 4200. Test users: one per role, plus `purchaser2` (four-eyes) and `vessel2` (data scoping). Clients: `harbor-frontend`, `harbor-swagger`, audience `harbor-backend`. |
| 2026-11-30 | The user runs all git and GitHub commands. The GitHub repository already exists. |
| 2026-11-30 | **Two repositories** instead of a monorepo. `harbor` (`...\java25\harbor`) holds the backend only, with the Maven project at the repository root, plus `compose.yaml`, `infra/` and `dev_guides/`; the whole stack starts from here. `harbor-frontend` (`...\angular-apps\harbor-frontend`) holds the Angular app, with its own GitHub repository and CI; the Playwright tests and the E2E job live there, and the job checks out both repositories. Compose builds the frontend from `FRONTEND_DIR` in `.env` (default `../../angular-apps/harbor-frontend`). |
| 2026-11-30 | The full project instructions were rewritten for Harbor-ERP and saved as `Tracking/project-instructions.md`, ready to paste into the claude.ai project. |
| 2026-12-01 | **Branching model:** `develop` is the integration branch and the GitHub default. Ticket branches go into it through squash-merged PRs. At the end of each sprint, a release PR goes from `develop` into `main`, tagged for example `sprint-1`. Both branches are protected. The project instructions and E0-10 and E0-12 are updated. |
| 2026-12-01 | `CLAUDE.md` added at the root of `harbor`, so Claude Code sessions get the same context as the claude.ai chat. It imports `dev_guides/Tracking/project-instructions.md` and points to `progress.md`; Claude Code doesn't run git and doesn't write code under `src/` unless asked. `dev_guides/` is the single source of truth for both. |
| 2026-12-01 | **Branch names are the Jira key only**, for example `HRB-3`: no `feature/`, `fix/` or `chore/` prefix and no description. Replaces the `<type>/HRB-n-…` convention. `CLAUDE.md`, the project instructions and the product definition are updated. |
| 2026-12-01 | **Commit messages and PR titles use `<Jira key>: <message>`**, for example `HRB-12: add create requisition endpoint`. Replaces Conventional Commits. `CLAUDE.md` and the project instructions are updated. |
| 2026-12-01 | **HRB-3 database decisions:** (1) option A: `POSTGRES_ADMIN_*` is a maintenance-only superuser, and the init script creates the `harbor` and `keycloak` users and databases, each owned by its own user, so neither app connects as a superuser. (2) pgAdmin (`dpage/pgadmin4`) is pinned to its **major version only**; confirm the current major on Docker Hub. (3) Variable names are prefixed per database: `POSTGRES_ADMIN_USER/_PASSWORD`, `HARBOR_DB_NAME/_USER/_PASSWORD`, `KEYCLOAK_DB_NAME/_USER/_PASSWORD`, `PGADMIN_DEFAULT_EMAIL/_PASSWORD`. |
| 2026-12-03 | **HRB-4 = E0-03** (Keycloak realm). **Keycloak decisions:** (1) the base `compose.yaml` runs Keycloak with `start` (not `start-dev`), with `http-enabled` and `hostname=http://localhost:8180`, so the issuer is always the browser URL. (2) The `harbor-backend` audience mapper goes on a dedicated **client scope** (for example `harbor-backend-audience`), a Default scope of `harbor-frontend` and later `harbor-swagger`. (3) The realm **signing keys are stripped** from `realm-export.json` before committing, so Keycloak generates fresh keys on each fresh import. |
| 2026-11-30 | NFRs: audit fields plus business histories (no Envers); optimistic locking with the version in the request body (409 Conflict); structured JSON logs with a correlation ID; JaCoCo coverage gate at 80% on service and domain code. |

## Open items
- [x] Replace the claude.ai project instructions with `Tracking/project-instructions.md` (done 2026-11-30).
- [ ] Check the "To check with colleagues" list in the product definition with the purchasing team.
- [ ] Domain model: confirm the requisition number format, the list of units and the requisition categories against Danaos.
- [ ] Create the Epic 0 tickets in Jira and replace the E0-xx placeholders with HRB keys. So far HRB-2 is E0-01 (assumed; HRB-1 is the epic).
- [ ] Create the `harbor-frontend` GitHub repository (needed by E0-08), with the same `develop` / `main` setup.
- [x] HRB-3 merged (PR #2), with the compose files renamed to `.yaml` (R1).
- [ ] HRB-4: still to choose the bootstrap admin variable names in `.env` and whether to remove `offline_access` / `uma_authorization` from the default roles (`Mentor/HRB-4-keycloak-realm.md`, section 10).
- [ ] Paste the HRB-2 build outputs for review (`./mvnw -v`, `package`, `dependency:tree`).
- [ ] GitHub (`harbor`): make `develop` the default branch, and protect `develop` and `main` (PR required, no force push).
- [ ] Paste the updated `Tracking/project-instructions.md` into the claude.ai project (the Git and CI sections changed for `develop`, and branch names are now the Jira key only).
- [ ] Commit `CLAUDE.md` (repository root) together with the current `dev_guides/`, for example on `HRB-3` as `HRB-3: add CLAUDE.md and update dev_guides with the branch naming rule`.

## Repository observations (updated 2026-12-01)
- A Spring Boot project generated from Spring Initializr is at the **root** of `harbor/`. It stays there, because `harbor` is the backend-only repository.
- **Found on 2026-12-01 (fixed in HRB-2):**
  - `java.version` is **27**; the pin is 25.
  - The Maven Wrapper points to Maven **3.10.1**; the pin is 3.10.2.
  - The only dependencies are `spring-boot-starter` and `-test`.
  - `.env` isn't gitignored.
  - The file is `application.yaml` (the convention is `.yml`).
  - `HELP.md` is still there.
- **Git (2026-12-01):**
  - The remote is `harbor-erp` on GitHub.
  - `main` has two bootstrap commits; the second one already holds the tidied project, pushed directly.
  - `develop` = `main` plus PR #1 (HRB-2), from a branch named `HRB-2` with the commit message `HRB-2:finish HRB-2 repo tidy-up.`.
  - Branches are named after the Jira key (`HRB-n`); commit messages and PR titles use `HRB-n: <message>`.

## Next steps
1. You: paste the HRB-2 build outputs and answer the three review questions; set up the GitHub branch settings.
2. You: HRB-4: follow `Mentor/HRB-4-keycloak-realm.md` section 8 (Keycloak service, realm in the console, Evaluate, CLI export, import, `down -v` check).
3. Mentor: review the HRB-4 files and the Evaluate output (the generated access token for `purchaser1`).
4. BA: Epic 1 (Walking skeleton) tickets, any time before Epic 0 finishes.

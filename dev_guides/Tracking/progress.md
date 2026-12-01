# Harbor-ERP: Project progress

_Last updated: 2026-11-30_

## Where we are
**Current phase:** Epic 0 tickets are written (v0.2: E0-01 to E0-12, 34 SP, two repositories). Next: create them in Jira, then build E0-01 in Mentor mode.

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
| 9 | Build Epic 0 | Mentor | ⏳ Next (start with E0-01) | Code and reviews |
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
| 2026-11-30 | NFRs: audit fields plus business histories (no Envers); optimistic locking with the version in the request body (409 Conflict); structured JSON logs with a correlation ID; JaCoCo coverage gate at 80% on service and domain code. |

## Open items
- [x] Replace the claude.ai project instructions with `Tracking/project-instructions.md` (done 2026-11-30).
- [ ] Check the "To check with colleagues" list in the product definition with the purchasing team.
- [ ] Domain model: confirm the requisition number format, the list of units and the requisition categories against Danaos.
- [ ] Create the Epic 0 tickets in Jira and replace the E0-xx placeholders with HRB keys.
- [ ] Create the `harbor-frontend` GitHub repository (needed by E0-08).

## Repository observations (2026-11-20, updated 2026-11-30)
- A Spring Boot project generated from Spring Initializr is at the **root** of `harbor/`: `pom.xml`, `mvnw`, `src/main/java/org/viators/harbor/HarborApplication.java`, `application.yaml`. There are no commits yet on `main`.
- It stays at the root, because `harbor` is the backend-only repository. E0-01 aligns `pom.xml` with the pinned versions and removes `HELP.md`.

## Next steps
1. You: create the Epic 0 tickets in Jira.
2. Mentor: E0-01, tidying the backend repository and aligning the pinned build.
3. BA: Epic 1 (Walking skeleton) tickets, any time before Epic 0 finishes.

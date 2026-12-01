# Harbor-ERP: Non-functional requirements (v0.2)

_Status: agreed in the BA session on 2026-11-30. These requirements apply to every epic. Tickets refer to them by ID, for example `NFR-10`. v0.2 (2026-11-30) changes NFR-24 for the two-repository structure._

**Decisions made in this session:**
- Audit trail: audit fields on every record plus the business histories already modelled. No full entity history.
- Concurrent edits: optimistic locking, with the version sent in the request body.
- Logging: structured JSON with a correlation ID.
- Test coverage: a JaCoCo gate at 80%.

## 1. Capacity and performance
| ID | Requirement | How to verify |
|---|---|---|
| NFR-01 | Sized for about **60 users**, around **20 at the same time**, a fleet of **up to 30 vessels**, a few hundred requisitions a month and up to **100 lines per requisition**. | Dev seed data at this scale |
| NFR-02 | API response time is **under 500 ms at the 95th percentile** for single records and list pages, on a developer laptop running the full Docker Compose stack. | Spot checks during reviews. No SQL query runs once per row (N+1) on list endpoints. |
| NFR-03 | Every list endpoint is **paginated**: page size 20 by default, 100 at most. Lists also support sorting and the filters each ticket defines. | `@WebMvcTest` and integration tests |

## 2. Data
| ID | Requirement | How to verify |
|---|---|---|
| NFR-04 | **Time:** all timestamps are stored and exchanged in **UTC**, as ISO 8601 with a `Z` suffix. Business dates with no time (such as "required by" or "delivered on") are plain dates. The UI shows timestamps in the user's local time zone. | Tests on serialisation and display |
| NFR-05 | **Money:** amounts are never floating-point. Unit prices have **4 decimals**; line totals, document totals and USD amounts have **2 decimals**; exchange rates have **6 decimals**. Rounding is **half-up**, applied once per line and then summed. | Unit tests on the calculations |
| NFR-06 | **Fake data only.** Seed data loads only in the `dev` profile. No real company, crew or supplier data, ever. | Review |
| NFR-07 | **No hard deletes** of master data or business documents that have been used (BR-07). Records are made inactive, blocked or cancelled instead. | Tests |

## 3. Security
| ID | Requirement | How to verify |
|---|---|---|
| NFR-08 | **Authentication:** every `/api/**` endpoint needs a valid Keycloak JWT, checked for signature, issuer, expiry and audience. Only the health endpoints and, in `dev`, the API docs are public. | `@WebMvcTest` with `jwt()`. An unauthenticated request gets 401. |
| NFR-09 | **Authorisation:** access is **denied by default**. Every endpoint states the roles it needs. Data-level rules (BR-11 and the vessel checks) are enforced in the backend, never only in the UI. A missing role gets **403**. A record outside the user's data scope also gets **404**, so it doesn't reveal that the record exists. | Security tests for every endpoint, covering at least one allowed and one denied role |
| NFR-10 | **Secrets** (database passwords, Keycloak admin credentials) come only from environment variables or `.env`, which is gitignored. Nothing secret is committed, and `.env.example` holds placeholders. | Review, CI |
| NFR-11 | Every request DTO is **validated** with Bean Validation. The Angular forms mirror the same rules, but the backend never trusts the client. | `@WebMvcTest` |

## 4. Reliability and consistency
| ID | Requirement | How to verify |
|---|---|---|
| NFR-12 | **Optimistic locking:** records that people edit or decide on (requisitions, quotes, awards, approvals, master data) carry a **version**. The client receives it with the record and sends it back with each change. If the record changed in the meantime, the API answers **409 Conflict** and the UI asks the user to reload. | Integration test with two concurrent updates |
| NFR-13 | **Transactions:** each business action (submit, approve, award, issue POs) is atomic. For example, issuing POs either creates every PO and moves the requisition to Ordered, or does nothing. | Integration tests that force a failure halfway |
| NFR-14 | **Error format:** every error response is an RFC 9457 `ProblemDetail` with a stable, machine-readable `code` (for example `REQUISITION_NOT_EDITABLE`), the business rule ID where one applies, the field errors for validation failures, and the request's correlation ID. Stack traces are never returned. | `@WebMvcTest` |

## 5. Audit and observability
| ID | Requirement | How to verify |
|---|---|---|
| NFR-15 | **Audit fields:** every record stores **created at, created by, last changed at and last changed by**. They're filled in automatically from the authenticated user, never from the request body. | `@DataJpaTest` / integration test |
| NFR-16 | **Business histories** (requisition status changes, approvals) are append-only: never updated, never deleted. | Tests |
| NFR-17 | **Logging:** the backend writes **structured JSON logs** to the console through SLF4J. Each request gets a **correlation ID**: taken from the `X-Request-Id` header if present, otherwise generated. It appears in every log line, in the response header and in error responses. Tokens, passwords and personal data are never logged. | Run the stack and check the logs |
| NFR-18 | **Health:** Actuator **liveness** and **readiness** endpoints are exposed. Docker Compose health checks use them. All other Actuator endpoints are off, or require the `admin` role. | `docker compose ps` shows healthy services |

## 6. Usability
| ID | Requirement | How to verify |
|---|---|---|
| NFR-19 | The UI is in **English** only. Dates and numbers display consistently: dates as `dd MMM yyyy`, amounts with thousands separators and their currency code. | Review |
| NFR-20 | Supports the **latest Chrome, Edge and Firefox**. Desktop first, and usable on a laptop screen at 1366×768 (the size of a typical laptop on board). | Manual check, Playwright |
| NFR-21 | **Accessibility:** Angular Material's accessibility defaults are kept. Every form can be used with the keyboard and every field has a label. Status is never shown by colour alone. | Review, Playwright |

## 7. Maintainability and delivery
| ID | Requirement | How to verify |
|---|---|---|
| NFR-22 | **Modular monolith:** the shared core and each business module have their own top-level packages under `org.viators.harbor`. Modules depend on the core; the core never depends on a module; modules talk to each other only through their public services. | Review |
| NFR-23 | **Test coverage gate:** the JaCoCo Maven plugin runs in `./mvnw verify`. The build **fails below 80% line coverage** on service and domain code. Configuration, DTOs and the application class are excluded. | CI |
| NFR-24 | **Reproducible setup:** fresh clones of both repositories (`harbor` and `harbor-frontend`), side by side as `FRONTEND_DIR` expects, plus `docker compose up --build` run from `harbor/`, give a working app with seeded data, including Keycloak users for every role. | README, the CI end-to-end job |
| NFR-25 | **API documentation:** every endpoint appears in the OpenAPI docs, with its roles, its error responses and its `code` values. | Swagger UI in `dev` |

## Impact on the tech stack
- **New tool: the JaCoCo Maven plugin.** Pin a release that officially supports Java 25, and add it to the "Code quality and CI" table in the project instructions. Adding it is part of the Epic 0 CI ticket.
- Everything else uses what's already in the stack:
  - Spring Data JPA auditing for the audit fields
  - `@Version` for optimistic locking
  - Spring Boot's built-in structured logging and SLF4J's MDC for the correlation ID
  - Actuator health groups for liveness and readiness

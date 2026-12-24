# HRB-4 (E0-03): Keycloak realm with roles, test users and the frontend client: what you'll learn

_Mentor guide, 2026-12-03. Repository: `harbor`. Branch: `HRB-4`. Ticket: `BA/epic-0-foundation-tickets.md`, section E0-03._

This guide covers the concepts and the pitfalls. It doesn't give you the solution: you write the `keycloak` service, the `.env.example` additions and the realm (built in the console, then exported), and I review them.

---

## 0. What you'll build
| File / thing | Purpose |
|---|---|
| `compose.yaml` → `keycloak` service | `quay.io/keycloak/keycloak:26.8.2`, uses the `keycloak` database, published on 8180, health check on the management port (9000), imports the realm on startup. |
| `.env.example` | Bootstrap admin username and password (placeholders), next to the `KEYCLOAK_DB_*` variables you already have. |
| Realm `harbor-erp` (built in the admin console) | 7 realm roles, 9 test users, a client scope that adds the `harbor-backend` audience, and the public client `harbor-frontend`. |
| `infra/keycloak/realm-export.json` | The realm **with its users**, exported with the Keycloak CLI and imported automatically on a fresh volume. |

**Learning goals.** After this ticket you should be able to explain:
1. How Keycloak's `start` and `start-dev` modes differ, and what "build options" are.
2. What the **issuer** of a token is, why it depends on the URL the browser used, and how `hostname` fixes it.
3. The building blocks of a realm: **roles, users, clients, client scopes, protocol mappers**.
4. What a **public client with Authorization Code + PKCE** is, and why direct access grants are off.
5. What the **audience** (`aud`) claim is and why the backend checks it.
6. Why the import runs only when the realm doesn't exist yet, and what that means for your workflow.

---

## 1. Running Keycloak in Compose

### `start-dev` and `start`
| | `start-dev` | `start` |
|---|---|---|
| Meant for | Trying things on a laptop | Production-like runs |
| HTTP | Allowed by default | HTTPS expected; plain HTTP needs `http-enabled=true` |
| Hostname | Not strict: works under any URL | **Strict**: you must set `hostname` (or turn strictness off explicitly) |
| Caches, themes | Local, no theme caching | Clustered cache, cached themes |

**Recommendation:** `start` in `compose.yaml`, with `http-enabled=true` and `hostname=http://localhost:8180`. The base file stays production-like (HRB-3's rule), and you're forced to understand the hostname, which E0-05 needs anyway. `start-dev` "just works" and hides the issuer problem until the backend rejects every token.

### Configuration by environment variable
Every Keycloak option has an env var form: `--db-url` becomes `KC_DB_URL`, `--health-enabled` becomes `KC_HEALTH_ENABLED`, and so on. Find the ones you need in the Keycloak 26 **"All configuration"** guide. You need options for:
- **database:** the vendor, the JDBC URL (remember: the host is the **service name** `postgres`, not `localhost`), the username and the password. Feed them from the `KEYCLOAK_DB_*` variables you already have, with `:?` fail-fast like in HRB-3.
- **HTTP and hostname:** see the table above and section 2.
- **health:** turned on. It's served on the **management port 9000**, not 8080.
- **bootstrap admin:** a temporary admin user in the `master` realm, created on the first start. ⚠️ The old `KEYCLOAK_ADMIN` / `KEYCLOAK_ADMIN_PASSWORD` variables from older tutorials are **deprecated in 26**. Look up the `KC_BOOTSTRAP_ADMIN_*` ones.

Some options (database vendor, health) are **build options**: they're baked into an optimized server. With plain `start`, Keycloak notices this and runs an automatic build on each startup. That costs a few seconds and is fine here. A custom image with `kc.sh build` would be the production way, which is out of scope.

### The command line
The image's entrypoint is `kc.sh`, so `command:` in Compose is just the arguments: the mode (`start`) and the import flag (section 5).

### Health check: the image has no `curl` or `wget`
The Keycloak image is built on a minimal base: no `curl`, no `wget`. Most tutorials' health checks fail with "command not found". Two ways around it:
- **bash's `/dev/tcp`**: bash can open a TCP connection with `exec 3<>/dev/tcp/<host>/<port>`, write a raw `GET /health/ready HTTP/1.1` request to it, and `grep` the reply for `UP`. Search "keycloak docker compose healthcheck /dev/tcp" to see the idiom, and make sure you understand each part before you copy it.
- A custom image with `curl` added. That's overkill here.

Give it a generous `start_period`: the first start (auto-build, database schema creation, realm import) can take a minute or more.

### Ports
- `8180:8080` on the host: the browser needs it for the login redirect (it's in the base file, not the override).
- **9000 isn't published.** The health check runs inside the container, so nothing outside needs it.

---

## 2. The issuer pitfall (the most important concept of this ticket)
Every token has an `iss` claim, for example `http://localhost:8180/realms/harbor-erp`. Without a fixed hostname, Keycloak builds it from **the URL the request arrived on**:
- the browser logs in through `http://localhost:8180` → `iss` = `http://localhost:8180/realms/harbor-erp`
- the backend (E0-05) talks to `http://keycloak:8080` inside Compose → it expects `iss` = `http://keycloak:8080/...`

The two don't match, so the backend rejects every token with 401.

**The fix:** set `hostname` to the **full URL** `http://localhost:8180`. Then the frontend URLs, and with them the issuer, are always `localhost:8180`, whoever asks.

**Preview for E0-05:** the backend still has to *fetch the signing keys* (the JWKS) over `keycloak:8080`. Keycloak 26 has an option, `hostname-backchannel-dynamic`, that keeps the issuer fixed while letting backchannel URLs follow the request. You don't need it to finish this ticket, but read about it now, because it explains the E0-05 note about `jwk-set-uri` and the issuer.

---

## 3. Realm building blocks
| Concept | What it is | In Harbor-ERP |
|---|---|---|
| **Realm** | An isolated tenant: its own users, roles, clients, keys and login page. `master` is only for administering Keycloak. | `harbor-erp`. Never create app users in `master`. |
| **Realm role** | A role defined once for the whole realm. | The 7 roles. |
| **Client role** | A role defined inside one client (for example `harbor-backend:approve`). | Not used. The ticket uses realm roles, which is simpler for a single backend. |
| **Composite role** | A role that contains other roles. | Keycloak's own `default-roles-harbor-erp`. Don't model a hierarchy (for example "manager includes purchaser"): the BRs treat the roles as distinct. |
| **Client** | An application that asks Keycloak for tokens. | `harbor-frontend` now, `harbor-swagger` in E0-11. |
| **Client scope** | A reusable bundle of protocol mappers (and role scope), attached to clients as *default* or *optional*. | Built-in `roles`, `profile`, `email`, plus one of yours for the audience. |
| **Protocol mapper** | A rule that puts a claim into a token. | The built-in realm-role mapper (puts `realm_access.roles` in the token) and your audience mapper. |

### ⚠️ Default roles also appear in the token
Every new user automatically gets `default-roles-harbor-erp`, which contains `offline_access` and `uma_authorization`. They show up in `realm_access.roles` next to your roles. So:
- The ticket says *"exactly these realm roles"*. Read that as "the Harbor-ERP roles are exactly these seven", **not** "delete Keycloak's built-ins". You can't delete `default-roles-<realm>`.
- E0-05's converter must **filter** to the seven Harbor-ERP roles (its AC says "the Harbor-ERP realm roles only"). Keep that in mind.
- Optional tidy-up: remove `offline_access` and `uma_authorization` from the default roles (Realm settings → User registration → Default roles), so tokens stay small. That's your choice; mention it in the PR.

---

## 4. Users and the `harbor-frontend` client

### Test users: things that silently break login later
- **Passwords not temporary.** A temporary password forces a "change password" screen on the first login, which breaks the Playwright tests in E0-12.
- **First name, last name and email filled in, and email marked verified.** Keycloak 26's user profile makes these required by default. If one is missing, the user gets an "Update account information" form at login. `fullName` in E0-05 also comes from them.
- **No required actions** on any user.
- Fake names, `@harbor.test` emails (`.test` is a reserved TLD, so it can never be a real address), and the same simple dev password pattern for all of them. That keeps the README (E0-11) short.
- Assign the role through **Role mapping** on each user. Group-based roles would be fine too, but they're one more concept than the ticket needs.

### Public client, Authorization Code, PKCE
- **Public** (Client authentication **off**): an Angular app runs in the browser, so it can't keep a secret. Anything shipped to the browser is public.
- **Standard flow** (Authorization Code) **on**: the browser is redirected to Keycloak, the user logs in there, and the app gets a short-lived code that it exchanges for tokens.
- **PKCE S256**: the app creates a random `code_verifier`, sends its SHA-256 hash with the login redirect, and proves it has the original when it exchanges the code. A stolen code is useless without the verifier. In the console it's under the client's **Advanced** tab → *Proof Key for Code Exchange Code Challenge Method* → `S256`. Setting it **enforces** PKCE: requests without it are rejected.
- **Direct access grants off**: that's the "password grant", where the app collects the password itself. It bypasses Keycloak's login page (MFA, brute-force protection, password policies) and OAuth 2.1 drops it. Side effect: **you can't get a token with a simple `curl -d username=… -d password=…` for this client.** Section 6 shows how to inspect tokens instead.
- **Implicit flow off** (it's off by default; keep it that way).

### Redirect URIs and web origins
- **Valid redirect URIs:** where Keycloak may send the user back after login, for both `http://localhost:8080` and `http://localhost:4200`. A trailing `/*` is the usual compromise for an SPA. A bare `*` lets an attacker redirect codes anywhere, so never use it.
- **Valid post logout redirect URIs:** set these too, or logout in E0-09 fails with "invalid redirect uri". The `+` value means "same as the redirect URIs".
- **Web origins:** the CORS origins that may call Keycloak's token endpoint from JavaScript. The browser exchanges the code with `fetch`, so Keycloak needs CORS for `http://localhost:8080` and `http://localhost:4200`. `+` means "derive from the redirect URIs". Remember the backend needs **no** CORS (nginx is the single origin), but Keycloak, on its own port, does.

---

## 5. The audience (`aud`) claim
- `aud` says **who the token is meant for**. If the backend accepted any token from the realm, a token issued to some other client in the realm (a future reporting tool, say) would work against the API. Checking `aud = harbor-backend` (NFR-08) prevents that.
- Keycloak doesn't add your API to `aud` by itself. You add an **Audience** protocol mapper:
  - **Included Client Audience** points to an existing client, so it needs a `harbor-backend` client to exist (with every flow turned off, because nothing logs in through it).
  - **Included Custom Audience** is just a string, so no extra client is needed.
- **Where to put the mapper.** On the `harbor-frontend` client directly, or on a **dedicated client scope** (for example `harbor-backend-audience`) assigned as a **Default** scope. I recommend the client scope: `harbor-swagger` (E0-11) needs exactly the same audience, and then it's one click there instead of a second copy of the mapper.
- Turn on **Add to access token**. The audience matters only in the access token, the one the backend sees.
- You'll probably also see `"aud": "account"` in tokens. That comes from the built-in account client's roles through the `roles` scope, and it's harmless.

---

## 6. Inspecting a token without a login flow
The client has direct access grants off and there's no frontend until E0-08, so how do you check the AC "the token has `realm_access.roles` and `aud` = `harbor-backend`"?

**Clients → `harbor-frontend` → Client scopes → Evaluate.** Pick a user (for example `purchaser1`) and open **Generated access token**. Keycloak shows the decoded token it would issue to that user for this client: `iss`, `aud`, `realm_access.roles` and the name and email claims. That's your proof for the AC. Paste that JSON (it's fake dev data) in the review.

> Don't paste real tokens into online JWT decoders. These are fake dev tokens, but it's a habit worth keeping. Decoding locally takes one line of bash: split on `.` and base64-decode the middle part.

---

## 7. Export and import

### Import on startup
- Keycloak imports every realm JSON in **`/opt/keycloak/data/import`** when it's started with the **`--import-realm`** flag.
- Mount `infra/keycloak/` there as a **read-only** bind mount, exactly like the Postgres init folder.
- ⚠️ **The import is skipped when the realm already exists.** The realm lives in the Postgres volume, so after the first start, editing `realm-export.json` changes nothing until you `docker compose down -v` (or delete the realm in the console). It's the same "runs only once" behaviour as the Postgres init scripts. Look for the log line saying the realm was imported (or skipped) to know which case you're in.

### Export with the CLI, not the console
- The console's **Partial export** leaves out users and masks secrets, so it's useless here.
- The CLI export is `kc.sh export` with a target directory or file, the realm name, and **`--users realm_file`** (users inside the same file as the realm, instead of separate `*-users-*.json` files).
- It runs **its own Keycloak instance** against the database. The safest way is to stop the `keycloak` service and run a one-off container of the same service (`docker compose run --rm …`) with the export arguments instead of `start`.
- Your import mount is read-only, so the export needs a **writable** destination: a temporary extra bind mount, or exporting inside the container and copying the file out with `docker compose cp`. Pick one and note which in the PR.
- Rename the result to `realm-export.json`, the path the ticket and the project instructions use.

### What's inside the export (look before you commit)
- **Users with hashed passwords** (`credentials`). That's what makes the users come back after `down -v`, which is the point.
- **The realm's signing keys, private keys included** (the `KeyProvider` components). For a dev realm with fake data that's acceptable, but you're committing a private key, so know it. The alternative is to delete the key-provider components from the JSON; Keycloak then generates fresh keys on each fresh import. My recommendation: delete them. Nothing should depend on a specific key, and it's a good habit. It's your call, so tell me which you chose.
- **No `master` realm**, because you export only `harbor-erp`. Good: the bootstrap admin isn't in the file.
- It's a large, noisy file (default flows, built-in clients, scopes). That's normal. Don't hand-edit it beyond the keys question.

> ⚠️ **Versioning:** realm exports are version-sensitive, which is why Keycloak is pinned to exactly 26.8.2. If Keycloak is ever upgraded, re-export the realm in the same ticket.

---

## 8. Suggested order of work
1. Add the `keycloak` service (no import yet) and the new `.env.example` variables. Start it and log in to `http://localhost:8180` as the bootstrap admin. Check that the health check goes **healthy** in `docker compose ps`.
2. In the console, create realm `harbor-erp`, then the 7 roles, the audience client scope, the `harbor-frontend` client and the 9 users.
3. Verify with **Evaluate** (section 6) for at least `purchaser1` and `owner`.
4. Export with the CLI, delete the keys (if you choose to), and save the result as `infra/keycloak/realm-export.json`.
5. Add the import mount and `--import-realm`, then run `docker compose down -v && docker compose up -d`. Check the import log line, log in to the console and re-run Evaluate. That's the last AC.

**Commands you'll use (bash):**
```bash
docker compose up -d
docker compose ps                       # both services "healthy"?
docker compose logs -f keycloak         # startup, auto-build, "imported realm" lines
docker compose stop keycloak            # before the CLI export
docker compose down -v && docker compose up -d   # the reproducibility check
```

---

## 9. Out of scope (flag it, don't do it)
- `harbor-swagger` client: E0-11.
- Backend JWT validation and the role converter: E0-05.
- Login UI, `keycloak-angular`: E0-09.
- TLS, an optimized custom Keycloak image, themes, SMTP, MFA.
- README dev-password section: E0-11 (but keep a note of the password pattern for it).

## 10. Decisions
Settled on 2026-12-03 (logged in `Tracking/progress.md`):
1. ✅ `start` in `compose.yaml`, with `http-enabled` and `hostname=http://localhost:8180`.
2. ✅ The audience mapper goes on a dedicated **client scope**, assigned as a Default scope.
3. ✅ The realm **keys are stripped** from the export before committing.

Still yours to choose (tell me in the review):
4. Names of the bootstrap admin variables in `.env`, following the HRB-3 prefix convention (for example `KEYCLOAK_ADMIN_USER` / `KEYCLOAK_ADMIN_PASSWORD`, mapped to `KC_BOOTSTRAP_ADMIN_*` in Compose).
5. Remove `offline_access` and `uma_authorization` from the default roles, or leave them.

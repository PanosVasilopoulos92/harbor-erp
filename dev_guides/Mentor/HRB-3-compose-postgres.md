# HRB-3 (E0-02): Docker Compose with PostgreSQL: what you'll learn

_Mentor guide, 2026-12-01. Repository: `harbor`. Branch: `HRB-3`. Ticket: `BA/epic-0-foundation-tickets.md`, section E0-02._

This guide covers the concepts. It doesn't give you the solution: you write `compose.yaml`, the init script, `.env.example` and `compose.override.yaml`, and I review them. Snippets here show syntax on generic examples only.

---

## 0. What you'll build
| File | Purpose |
|---|---|
| `compose.yaml` | Project name `harbor-erp`, a `postgres:19` service, a named volume and a `pg_isready` health check. No published ports. |
| `infra/postgres/init/<nn>-<name>.sh` | Creates the `harbor` and `keycloak` databases, each with its own owner, from environment variables. |
| `.env.example` | Every Postgres (and pgAdmin) variable, with placeholder values only (NFR-10). |
| `compose.override.yaml` | Development only: publishes Postgres on 5432 and adds pgAdmin on 5050. |

**Learning goals.** After this ticket you should be able to explain:
1. How Compose turns one YAML file into containers, a network and volumes, and what the project name does.
2. The difference between **interpolation** (`.env` read by Compose) and the **container environment** (`environment:` seen by the process).
3. How the official `postgres` image initialises a database, and why init scripts run **only once**.
4. What a health check really proves, and how `depends_on` uses it.
5. How `compose.yaml` and `compose.override.yaml` merge, and why the base file must stay production-like.

---

## 1. Compose fundamentals

### Services, project, network
- A **service** is a container definition (image, environment, volumes, ports, health check). `docker compose up` creates one container per service (or more with `scale`).
- The **project name** (top-level `name: harbor-erp`) prefixes everything Compose creates: containers `harbor-erp-postgres-1`, network `harbor-erp_default`, volume `harbor-erp_<volume>`. Without it, Compose uses the folder name (`harbor`). Setting it explicitly makes the names stable whatever the folder is called.
- Compose creates a **default network** for the project. Each service is reachable from the others **by its service name** through Docker's DNS. In E0-03 Keycloak reaches the database at `postgres:5432`, and in E0-04 the backend does too. **`localhost` inside a container is the container itself**, not your machine and not another service. This is the most common Compose bug.

### Volumes: named or bind mount
| | Named volume (`pgdata:/path`) | Bind mount (`./infra/x:/path`) |
|---|---|---|
| Where the data lives | Managed by Docker | A folder in your repository |
| Use it for | Database files | Config and scripts you edit (the init script) |
| Survives `down`? | Yes. Only `down -v` removes it. | Yes, always; it's your file |

Database files go in a **named volume**. A bind mount of a Postgres data directory on Windows is slow and has permission problems. The init folder goes in as a **read-only bind mount** (`:ro`), because the container must never change it.

> ⚠️ **Postgres 18+ changed the data path.** Since version 18, the official image keeps its data under a version-specific directory (`PGDATA=/var/lib/postgresql/<major>/docker`) and expects the volume to be mounted on **`/var/lib/postgresql`**, not on `/var/lib/postgresql/data` as most older tutorials show. Check the "Where to store data" and `PGDATA` sections of the `postgres` page on Docker Hub for 19 before you write the volume line. If you mount the wrong path, the data ends up in an anonymous volume and disappears without warning.

### Image pinning
`postgres:19` follows the project rule (at least the major version). Its minor updates (19.0 → 19.1) are bug fixes and arrive when you `docker compose pull`. A major upgrade (19 → 20) needs `pg_upgrade` or a dump and restore, so that is a ticket of its own.

---

## 2. Environment variables: two different worlds
This is the concept people get wrong most often.

| | Interpolation | Container environment |
|---|---|---|
| Who reads it | **Compose**, while parsing the YAML | **The process** inside the container |
| Syntax | `${VAR}` in the YAML | `environment:` (or `env_file:`) on the service |
| Source | `.env` next to `compose.yaml`, plus your shell | Whatever the YAML passes in |

- `.env` is **not** copied into the container automatically. It only fills in `${...}` in the YAML. If your init script needs `KEYCLOAK_DB_PASSWORD`, the service must list it under `environment:`.
- **Fail fast on missing values:** `${VAR:?VAR must be set in .env}` stops Compose with your message when the variable is missing or empty. Use it for every password. The project already uses the same idea for `FRONTEND_DIR`.
- `${VAR:-default}` supplies a default. That's fine for non-secrets such as database names, and never acceptable for passwords.
- **`$$` escaping:** Compose treats `$` as interpolation. To pass a literal `$` through to the container (for example in a health check command that the container's shell should expand), write `$$VAR`. A generic example:
  ```yaml
  test: ["CMD-SHELL", "some-tool --user $$SOME_USER"]   # expanded by the container's shell, not by Compose
  ```
- **See what Compose really runs:** `docker compose config` prints the fully merged, interpolated file. Use it every time something looks wrong. Remember that it prints secret values too, so don't paste its output anywhere.

**Secrets rule (NFR-10):** real values live only in `.env` (already gitignored). `.env.example` lists every variable name with an obviously fake value such as `change-me`, and a comment saying what it's for.

---

## 3. How the `postgres` image initialises
The image's entrypoint script does the following **only if the data directory is empty**:
1. Runs `initdb` and creates the superuser from `POSTGRES_USER` / `POSTGRES_PASSWORD` (`POSTGRES_PASSWORD` is required).
2. Creates the database `POSTGRES_DB` (defaults to the user name).
3. Starts a **temporary server that listens only on the Unix socket** (no TCP).
4. Runs every file in **`/docker-entrypoint-initdb.d/`** in **alphabetical order**: `*.sql` and `*.sql.gz` are piped into `psql`; `*.sh` files are executed if they have the executable bit, otherwise **sourced**.
5. Stops the temporary server and starts the real one.

On every later start, with data present, **steps 1 to 5 are skipped entirely**. Consequences:
- If you change the init script, nothing happens until you `docker compose down -v` (which deletes the data).
- If you change `POSTGRES_PASSWORD` in `.env` later, the password in the database **does not change**. This catches out almost everyone once.
- If the script **fails halfway**, the container exits, and the data directory may be left half initialised. Fix the script, then `down -v` and start again.

### Why `.sh` and not `.sql`
A `.sql` file is static: it can't read `KEYCLOAK_DB_PASSWORD`. A shell script can read the container environment and pass the values to `psql`. That's why the ticket asks for a shell script.

### Things to get right in the script (hints, not the solution)
- Start it with `set -e` (stop on the first error) and call `psql` with **`-v ON_ERROR_STOP=1`**. Without that, `psql` reports an SQL error and carries on, and the container starts "healthy" with a missing database.
- Connect as the superuser: `--username "$POSTGRES_USER"`. Inside the init phase you're on the Unix socket, so no host or password is needed.
- **Quoting.** Don't paste environment values straight into SQL strings. psql variables quote for you: pass `-v name=value` and use `:"name"` for identifiers and `:'name'` for literals inside the SQL you feed it. Look up "psql variables interpolation" in the PostgreSQL docs.
- `CREATE DATABASE` can't run inside a transaction block and can't take psql variables in every position. Test the script by running `down -v` and `up` several times.
- **Line endings:** `.gitattributes` already forces `*.sh` to LF (done in HRB-2). A CRLF script fails inside Linux with `$'\r': command not found`. Check your editor too: IntelliJ shows the line separator in the status bar.
- Name the file with a numeric prefix (`01-…`) so the order stays clear if a second script ever appears.

---

## 4. A design decision for you: who owns what?
The acceptance criteria say the `harbor` and `keycloak` databases are **each owned by its own user**. Two common layouts:

| Option | How | Trade-off |
|---|---|---|
| **A. A separate admin superuser** | `POSTGRES_USER` is an admin account (for example `postgres`) used only for maintenance. The init script creates the `harbor` user and database and the `keycloak` user and database. | ✅ Least privilege: the app and Keycloak never connect as a superuser. Both databases are treated the same way. ➖ One more password in `.env`. |
| **B. The app user is the superuser** | `POSTGRES_USER=harbor`, `POSTGRES_DB=harbor`. The init script creates only the Keycloak user and database. | ✅ Simpler. ➖ The backend connects as a **superuser**: a SQL injection or a bad Flyway migration can do anything to the instance, including Keycloak's data. |

Decide, and say which one you chose and why when you send me the files. Think about which account Flyway should use (E0-04) and what a superuser lets a compromised app do.

A related detail: on PostgreSQL 15+, the `public` schema no longer lets every user create objects. The **database owner** can. So making the `harbor` user the owner of the `harbor` database is what allows Flyway to create tables later, without extra `GRANT`s.

**The init script creates users and databases only, never tables.** Tables in `harbor` belong to Flyway (from E0-04 on), and tables in `keycloak` belong to Keycloak.

---

## 5. Health checks and start-up order

### What a health check is
Docker runs the `test` command inside the container every `interval`. After `retries` failures in a row, the container is `unhealthy`. During `start_period`, failures don't count (but a success marks it healthy immediately). The general shape:
```yaml
healthcheck:
  test: ["CMD-SHELL", "<command that exits 0 when ready>"]
  interval: 10s
  timeout: 5s
  retries: 5
  start_period: 30s
```
- `CMD` runs the program directly. `CMD-SHELL` runs it through `sh -c`, which you need for variable expansion (and then the `$$` rule above applies).

### What `pg_isready` proves, and its trap
`pg_isready` only checks that the server **accepts connections**. It doesn't log in or check that a database exists.
> ⚠️ During initialisation (section 3) the **temporary server** accepts connections on the Unix socket. A plain `pg_isready` uses that socket, so the container can be reported healthy **while your init script is still running**, or just before it fails. Use **`-h localhost`** (TCP, which the temporary server doesn't open), and pass `-U` and `-d` so the check targets the right user and database.

### `depends_on` with conditions
```yaml
depends_on:
  postgres:
    condition: service_healthy
```
Without the `condition`, `depends_on` waits only until the container has **started**, not until Postgres is ready. Nothing uses this yet, because Postgres is the only service, but E0-03 (Keycloak) and E0-04 (backend) depend on it, and they will rely on your health check being correct.

---

## 6. `compose.yaml` and `compose.override.yaml`
- `docker compose up` automatically reads **`compose.yaml` and then `compose.override.yaml`**, and merges them.
- **Merge rules:** single values (image, command) are replaced. Mappings (`environment`) are merged by key. **Lists such as `ports` are appended**, and an override can't remove a port. That's why the base file publishes **no** database port, and the override adds it.
- To run "production-like" (base file only): `docker compose -f compose.yaml up`. Try it once, and check that 5432 is then closed.
- **Publish ports on loopback only** in the override: `"127.0.0.1:5432:5432"` instead of `"5432:5432"`. Without the IP, Docker listens on every network interface, so anyone on the same Wi-Fi can reach your database.
- **Port conflict on Windows:** if a Postgres is installed locally, it already owns 5432, and `up` fails with "port is already allocated". Find it with `netstat -ano | grep 5432` and stop that service, or tell me so we can agree a different host port.

### pgAdmin
- It needs `PGADMIN_DEFAULT_EMAIL` and `PGADMIN_DEFAULT_PASSWORD` (put them in `.env` too, with `:?`).
- Inside pgAdmin, register the server with **host `postgres`, port 5432**, not `localhost` (see section 1).
- Give it a named volume if you want the registered servers to survive a restart. Optional: a `servers.json` file can pre-register the server. That's a nice extra, not part of the ticket.
- Use `depends_on` with `condition: service_healthy` on `postgres`.
- **Version:** agree the `dpage/pgadmin4` major version with me before you add it (pinned versions rule), and pin at least that major.

---

## 7. Commands you'll use (Git Bash)
| What | Command |
|---|---|
| Show the merged, interpolated config | `docker compose config` |
| Start only Postgres in the background | `docker compose up -d postgres` |
| Status and health | `docker compose ps` |
| Follow the logs (watch the init script run) | `docker compose logs -f postgres` |
| Open psql inside the container | `docker compose exec postgres psql -U <user> -d <db>` |
| List databases and owners | `\l` inside psql |
| List users (roles) | `\du` inside psql |
| Stop and keep the data | `docker compose down` |
| Stop and **delete the data** (rerun the init) | `docker compose down -v` |

**Git Bash pitfalls:**
- If an interactive `exec` complains about a TTY ("the input device is not a TTY"), prefix it with `winpty`.
- Git Bash rewrites arguments that look like Unix paths (for example `/var/lib/...`) into Windows paths. If a path argument arrives mangled inside the container, prefix the command with `MSYS_NO_PATHCONV=1`.

---

## 8. How this ticket feeds the next ones
| Ticket | What it takes from HRB-3 |
|---|---|
| E0-03 Keycloak | `KC_DB_URL=jdbc:postgresql://postgres:5432/keycloak` with the Keycloak user; `depends_on` on `postgres` being healthy |
| E0-04 Backend in Docker | `SPRING_DATASOURCE_URL=jdbc:postgresql://postgres:5432/harbor` with the `harbor` user; Flyway creates the tables |
| E0-07 Testcontainers | Tests **don't** use this Compose database. They start their own throwaway `postgres:19`. |

---

## 9. Self-check questions
Answer these in your head (or to me) before you open the PR:
1. You changed the Keycloak password in `.env` and ran `docker compose up -d`. Keycloak can't log in. Why, and what are the two ways to fix it?
2. Why does the base `compose.yaml` publish no Postgres port at all?
3. What exactly does `pg_isready -h localhost` prove that `pg_isready` alone doesn't?
4. What's the difference between `docker compose down` and `docker compose down -v`, and which one do the acceptance criteria use?
5. Where does the init script get `KEYCLOAK_DB_PASSWORD` from? Trace it from `.env` to the script.
6. Why does the backend later use `postgres:5432` and not `localhost:5432`?

---

## 10. Acceptance criteria → how to check them
| Criterion | Check |
|---|---|
| Project name, `postgres:19`, named volume, `pg_isready` health check | `docker compose config` and `docker volume ls` (look for `harbor-erp_…`) |
| Healthy, with `harbor` and `keycloak` databases, each with its own owner | `docker compose ps` shows `healthy`; `\l` shows both databases and their owners; `\du` shows the users |
| Init script reads names and passwords from env vars | Read the script: no hard-coded values. `docker compose logs postgres` shows it ran. |
| `.env.example` has every variable, placeholders only | Compare it with `.env` key by key (`cut -d= -f1`), without printing the values |
| Override publishes 5432 and adds pgAdmin on 5050; neither is in the base file | `docker compose -f compose.yaml config` has neither; `docker compose config` has both. pgAdmin opens on `http://localhost:5050` and connects to `postgres`. |
| `down -v` then `up` recreates both databases | Run it and repeat the `\l` check |

---

## 11. Decisions (made 2026-12-01)
| Decision | Choice |
|---|---|
| Ownership layout (section 4) | **Option A.** `POSTGRES_ADMIN_USER` is a maintenance-only superuser. The init script creates the `harbor` and `keycloak` users and databases, each owned by its own user. |
| pgAdmin image | `dpage/pgadmin4` pinned to its **major version only**. Check the current major on Docker Hub. |
| Variable names | Prefixed per database: `POSTGRES_ADMIN_USER` / `_PASSWORD`, `HARBOR_DB_NAME` / `_USER` / `_PASSWORD`, `KEYCLOAK_DB_NAME` / `_USER` / `_PASSWORD`, `PGADMIN_DEFAULT_EMAIL` / `_PASSWORD`. |

Note that the `postgres` image itself only understands `POSTGRES_USER`, `POSTGRES_PASSWORD` and `POSTGRES_DB`. You map our names to them in the service's `environment:` (for example `POSTGRES_USER: ${POSTGRES_ADMIN_USER:?...}`). The pgAdmin names are already the image's own names.

Now write the files and paste them, or tell me they're ready to read, and I'll review them.

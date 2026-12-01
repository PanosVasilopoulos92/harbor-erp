# HRB-3 (E0-02): Docker Compose with PostgreSQL, step by step

_Mentor guide, 2026-12-01. Repository: `harbor`. Branch: `HRB-3`. You asked for the full implementation, so this guide contains complete files. Read the concepts first in [`HRB-3-compose-postgres.md`](HRB-3-compose-postgres.md); each step below points to the section that explains the why._

**How to use this guide.** Type the files yourself rather than copying them. Run the check at the end of each step before you move on. Every step has a **"Try breaking it"** exercise: that's where most of the learning happens.

**Decisions this guide follows** (section 11 of the concepts guide): a separate admin superuser (option A), pgAdmin pinned to its major version, and variable names prefixed per database.

---

## Step 0: Prerequisites
```bash
cd /c/Users/user-86/practice-projects/java25/harbor
```
```bash
git status
```
```bash
docker version
```
```bash
docker compose version
```
- `git status` shows you're on `HRB-3`.
- `docker version` shows both a **Client** and a **Server** section. If the Server part errors, Docker Desktop isn't running.
- Check that nothing else uses port 5432 (a local Postgres install, for example). No output means the port is free:
  ```bash
  netstat -ano | grep ":5432 "
  ```

---

## Step 1: `.env.example` and your local `.env`
_Concepts: section 2 (environment variables) and section 11 (names)._

### 1.1 Replace `.env.example` (repository root)
```dotenv
# Harbor-ERP local environment variables (template)
#
# Copy this file to .env and fill in real values:
#   cp .env.example .env
#
# .env is gitignored and must never be committed (NFR-10).
# This file is the committed template: list variable names here, never secrets.

# --- PostgreSQL: admin superuser (maintenance only; no application connects with it) ---
POSTGRES_ADMIN_USER=postgres
POSTGRES_ADMIN_PASSWORD=change-me

# --- PostgreSQL: Harbor-ERP application database ---
HARBOR_DB_NAME=harbor
HARBOR_DB_USER=harbor
HARBOR_DB_PASSWORD=change-me

# --- PostgreSQL: Keycloak database (used from E0-03) ---
KEYCLOAK_DB_NAME=keycloak
KEYCLOAK_DB_USER=keycloak
KEYCLOAK_DB_PASSWORD=change-me

# --- pgAdmin (compose.override.yaml, development only) ---
# pgAdmin rejects some reserved domains such as .local, so use a normal-looking address.
PGADMIN_DEFAULT_EMAIL=admin@example.com
PGADMIN_DEFAULT_PASSWORD=change-me
```

### 1.2 Create your `.env` from it
`.env` already exists (it's empty or nearly empty). Look at it first, then overwrite it from the template and set real passwords:
```bash
cat .env
```
```bash
cp .env.example .env
```
Then edit `.env` and replace every `change-me` with a different password. Use letters and digits only for now: characters such as `$`, `#`, quotes and spaces need escaping in `.env` files, and that's a distraction today.

Check that `.env` is still ignored. The output must name `.gitignore`:
```bash
git check-ignore -v .env
```

**Why the names, users and databases are variables but have obvious values:** the names aren't secret, but keeping them in `.env` means E0-03 (Keycloak) and E0-04 (backend) read the same values from one place.

---

## Step 2: The init script
_Concepts: section 3 (how the image initialises) and section 4 (ownership)._

### 2.1 Create `infra/postgres/init/01-create-databases.sh`
```bash
mkdir -p infra/postgres/init
```
```bash
#!/usr/bin/env bash
# Runs once, when the Postgres data volume is empty (see /docker-entrypoint-initdb.d in the postgres image docs).
# Creates one login role and one database per application, each database owned by its own role,
# so that neither the backend nor Keycloak ever connects as a superuser.
#
# Reads: HARBOR_DB_NAME, HARBOR_DB_USER, HARBOR_DB_PASSWORD,
#        KEYCLOAK_DB_NAME, KEYCLOAK_DB_USER, KEYCLOAK_DB_PASSWORD
#        (passed in through `environment:` in compose.yaml)
set -e

harbor_create_database() {
  local db_name="$1"
  local db_user="$2"
  local db_password="$3"

  echo "harbor-init: creating role '${db_user}' and database '${db_name}'"

  # Values are passed as psql variables, never pasted into the SQL text:
  #   :"name"  -> quoted identifier   (role and database names)
  #   :'name'  -> quoted literal      (the password)
  # The heredoc delimiter is quoted ('EOSQL'), so bash doesn't touch the SQL at all.
  psql -v ON_ERROR_STOP=1 \
       --username "$POSTGRES_USER" \
       --dbname postgres \
       -v db_name="$db_name" \
       -v db_user="$db_user" \
       -v db_password="$db_password" <<'EOSQL'
CREATE ROLE :"db_user" WITH LOGIN PASSWORD :'db_password';
CREATE DATABASE :"db_name" OWNER :"db_user";
REVOKE ALL ON DATABASE :"db_name" FROM PUBLIC;
EOSQL
}

# Fail early, with a clear message, if a variable is missing.
: "${HARBOR_DB_NAME:?HARBOR_DB_NAME is not set}"
: "${HARBOR_DB_USER:?HARBOR_DB_USER is not set}"
: "${HARBOR_DB_PASSWORD:?HARBOR_DB_PASSWORD is not set}"
: "${KEYCLOAK_DB_NAME:?KEYCLOAK_DB_NAME is not set}"
: "${KEYCLOAK_DB_USER:?KEYCLOAK_DB_USER is not set}"
: "${KEYCLOAK_DB_PASSWORD:?KEYCLOAK_DB_PASSWORD is not set}"

harbor_create_database "$HARBOR_DB_NAME"   "$HARBOR_DB_USER"   "$HARBOR_DB_PASSWORD"
harbor_create_database "$KEYCLOAK_DB_NAME" "$KEYCLOAK_DB_USER" "$KEYCLOAK_DB_PASSWORD"

echo "harbor-init: done"
```

### 2.2 What each part does
| Part | Why |
|---|---|
| `set -e` | Stop at the first failing command. A half-run script must make the container fail, not start "healthy". |
| `-v ON_ERROR_STOP=1` | Without it, `psql` prints an SQL error and **exits 0**, so `set -e` never notices. |
| `--dbname postgres` | Connect to the always-present maintenance database; ours don't exist yet. |
| `:"db_user"` / `:'db_password'` | psql quotes the values for you, so a name with odd characters can't break or inject SQL. |
| `<<'EOSQL'` (quoted) | Bash expands nothing inside the heredoc. psql does the substitution, safely. |
| `OWNER :"db_user"` | The owner can create tables in the database's `public` schema (Postgres 15+ changed this for everyone else). Flyway needs exactly that in E0-04. |
| `REVOKE ALL ... FROM PUBLIC` | By default **every** role may connect to every database. After this, `harbor` can't open the `keycloak` database and the other way round. The owner (and the superuser) keep access. |
| `: "${VAR:?msg}"` | A no-op command whose argument expansion fails with your message when the variable is empty. |
| The function name prefix `harbor_` | The image may **source** the script instead of running it (next point), so its functions end up in the entrypoint's own shell. A unique prefix avoids clashing with the entrypoint's functions. For the same reason there's no `exit` and no `set -u` in this script. |

**Executed or sourced?** The entrypoint runs a `.sh` file if it's executable, and sources it otherwise. The script works both ways. Record it as executable in git anyway, so it behaves the same on Linux and macOS machines:
```bash
git add infra/postgres/init/01-create-databases.sh
```
```bash
git update-index --chmod=+x infra/postgres/init/01-create-databases.sh
```

### 2.3 Check the line endings
`.gitattributes` forces LF for `*.sh` in the repository, but your editor can still save CRLF in the working copy, and the bind mount uses the working copy. This must print nothing:
```bash
grep -c $'\r' infra/postgres/init/01-create-databases.sh | grep -v '^0$'
```
In IntelliJ, the status bar shows `LF` or `CRLF` for the open file; click it to change.

---

## Step 3: `compose.yaml`
_Concepts: section 1 (Compose basics) and section 5 (health checks)._

### 3.1 Check the data path for `postgres:19` first
Open the `postgres` image page on Docker Hub and read the `PGDATA` and "Where to store data" sections. Since version 18 the image expects the volume on **`/var/lib/postgresql`** (the data then lives in a versioned subfolder). If the page says something different for 19, use what it says and tell me.

### 3.2 Create `compose.yaml` (repository root)
```yaml
# Harbor-ERP: the whole stack. Started from this repository with `docker compose up --build`.
# This file is production-like: no development ports or tools. Those live in compose.override.yaml.
name: harbor-erp

services:
  postgres:
    image: postgres:19
    restart: unless-stopped
    environment:
      # Read by the postgres image: the admin superuser, created on first start.
      POSTGRES_USER: ${POSTGRES_ADMIN_USER:?POSTGRES_ADMIN_USER must be set in .env}
      POSTGRES_PASSWORD: ${POSTGRES_ADMIN_PASSWORD:?POSTGRES_ADMIN_PASSWORD must be set in .env}
      # Keep the admin user on the built-in maintenance database; don't create an extra one.
      POSTGRES_DB: postgres
      # Read by infra/postgres/init/01-create-databases.sh.
      HARBOR_DB_NAME: ${HARBOR_DB_NAME:?HARBOR_DB_NAME must be set in .env}
      HARBOR_DB_USER: ${HARBOR_DB_USER:?HARBOR_DB_USER must be set in .env}
      HARBOR_DB_PASSWORD: ${HARBOR_DB_PASSWORD:?HARBOR_DB_PASSWORD must be set in .env}
      KEYCLOAK_DB_NAME: ${KEYCLOAK_DB_NAME:?KEYCLOAK_DB_NAME must be set in .env}
      KEYCLOAK_DB_USER: ${KEYCLOAK_DB_USER:?KEYCLOAK_DB_USER must be set in .env}
      KEYCLOAK_DB_PASSWORD: ${KEYCLOAK_DB_PASSWORD:?KEYCLOAK_DB_PASSWORD must be set in .env}
    volumes:
      - postgres-data:/var/lib/postgresql
      - ./infra/postgres/init:/docker-entrypoint-initdb.d:ro
    healthcheck:
      # -h localhost forces TCP. During initialisation the temporary server listens on the
      # Unix socket only, so this check can't pass before the init script has finished.
      # $$ escapes Compose interpolation: the container's shell expands these variables.
      test: ["CMD-SHELL", "pg_isready -h localhost -U \"$$HARBOR_DB_USER\" -d \"$$HARBOR_DB_NAME\""]
      interval: 10s
      timeout: 5s
      retries: 5
      start_period: 30s

volumes:
  postgres-data:
```

### 3.3 What each part does
| Line | Why |
|---|---|
| `name: harbor-erp` | Stable names: `harbor-erp-postgres-1`, the network `harbor-erp_default` and the volume `harbor-erp_postgres-data`. |
| `postgres:19` | The pinned major version. |
| `restart: unless-stopped` | Comes back after a Docker restart, unless you stopped it yourself. |
| `${VAR:?msg}` everywhere | Compose refuses to start with a clear message if `.env` lacks a value. No silent empty passwords. |
| `POSTGRES_DB: postgres` | Without it, the image creates a database named after the admin user. We don't need one. |
| Our six variables under `environment:` | `.env` only feeds interpolation. The init script can see only what's listed here. |
| `postgres-data:/var/lib/postgresql` | A named volume, mounted where Postgres 18+ expects it. |
| `...init:/docker-entrypoint-initdb.d:ro` | A read-only bind mount of the init folder. The path is relative to `compose.yaml`. |
| `-U` and `-d` in the health check | Checks against the application's user and database, not just "some server answers". |
| No `ports:` | Nothing outside Compose reaches the database in the base file. The override adds a port for development. |

### 3.4 Validate before running
```bash
docker compose -f compose.yaml config --quiet && echo "compose.yaml OK"
```
`--quiet` validates without printing (the full output would show your passwords). Leave `.env` out on purpose once to see the `:?` message:
```bash
mv .env .env.bak && docker compose -f compose.yaml config --quiet; mv .env.bak .env
```

---

## Step 4: Start Postgres and verify
Start only the base file for now, so you test exactly what production would get:
```bash
docker compose -f compose.yaml up -d postgres
```
```bash
docker compose -f compose.yaml logs -f postgres
```
In the logs, look for these, in this order:
1. `running /docker-entrypoint-initdb.d/01-create-databases.sh` (or `sourcing ...`)
2. `harbor-init: creating role 'harbor' and database 'harbor'`
3. `harbor-init: creating role 'keycloak' and database 'keycloak'`
4. `harbor-init: done`
5. `PostgreSQL init process complete; ready for start up.`
6. `database system is ready to accept connections`

Press Ctrl+C to stop following the logs (the container keeps running). Then:
```bash
docker compose -f compose.yaml ps
```
The `STATUS` column must say `(healthy)`. It can take up to about 30 seconds.

### 4.1 Check the databases, owners and users
```bash
docker compose -f compose.yaml exec postgres psql -U postgres -c '\l'
```
```bash
docker compose -f compose.yaml exec postgres psql -U postgres -c '\du'
```
(Replace `postgres` after `-U` if you named your admin user differently.) Expect `harbor` owned by `harbor` and `keycloak` owned by `keycloak`. In `\du`, only the admin role has `Superuser`.

### 4.2 Check the isolation you built
Log in as `harbor` and try to reach the Keycloak database. This must **fail** with "permission denied for database":
```bash
docker compose -f compose.yaml exec postgres psql -U harbor -d keycloak -c 'select 1'
```
And `harbor` must be able to create a table in its own database (that's what Flyway will do):
```bash
docker compose -f compose.yaml exec postgres psql -U harbor -d harbor -c 'create table smoke(id int); drop table smoke;'
```

> Inside the container, no password is asked: the image's default `pg_hba.conf` **trusts** connections from inside the container itself (the Unix socket and `localhost`). That's the "enabling trust authentication for local connections" warning in the logs. Connections from **other** containers or your machine must use a password; that's how Keycloak, the backend and pgAdmin connect. The `REVOKE` check above still works, because database privileges are checked after authentication, whatever the method.

**Try breaking it**
1. Add a typo to the SQL in the init script (for example `CREATE ROL`). Run `docker compose -f compose.yaml down -v`, then `up -d postgres`, and read the logs: the container must stop and never become healthy. Fix it, then `down -v` and `up` again.
2. Change `HARBOR_DB_PASSWORD` in `.env` and run `up -d` (without `-v`). Then connect with the new password **from another container** on the project network, as Keycloak and the backend will:
   ```bash
   docker run --rm --network harbor-erp_default postgres:19 psql "postgresql://harbor:<new-password>@postgres/harbor" -c 'select 1'
   ```
   It fails with "password authentication failed", because the init script didn't run again (concepts guide, section 3). Try the old password: it works. Put the old password back in `.env`.

---

## Step 5: `compose.override.yaml` and pgAdmin
_Concepts: section 6 (override files and pgAdmin)._

### 5.1 Confirm the pgAdmin major version
Check the current major version of `dpage/pgadmin4` on Docker Hub. The file below uses `9`; change it if the current major is different, and tell me so I can record it.

### 5.2 Create `compose.override.yaml` (repository root)
```yaml
# Development overrides. `docker compose up` merges this file over compose.yaml automatically.
# Production-like runs skip it: docker compose -f compose.yaml up
services:
  postgres:
    ports:
      # Loopback only: reachable from this machine (IntelliJ, DBeaver, psql), not from the network.
      - "127.0.0.1:5432:5432"

  pgadmin:
    image: dpage/pgadmin4:9
    restart: unless-stopped
    environment:
      PGADMIN_DEFAULT_EMAIL: ${PGADMIN_DEFAULT_EMAIL:?PGADMIN_DEFAULT_EMAIL must be set in .env}
      PGADMIN_DEFAULT_PASSWORD: ${PGADMIN_DEFAULT_PASSWORD:?PGADMIN_DEFAULT_PASSWORD must be set in .env}
    ports:
      - "127.0.0.1:5050:80"
    volumes:
      - pgadmin-data:/var/lib/pgadmin
    depends_on:
      postgres:
        condition: service_healthy
    healthcheck:
      # pgAdmin answers on /misc/ping once it's up. wget is available in the image.
      test: ["CMD-SHELL", "wget -q -O /dev/null http://localhost:80/misc/ping || exit 1"]
      interval: 15s
      timeout: 5s
      retries: 5
      start_period: 60s

volumes:
  pgadmin-data:
```

| Line | Why |
|---|---|
| `postgres: ports:` only | Merges into the base `postgres` service and adds a port; everything else comes from `compose.yaml`. |
| `127.0.0.1:` | Don't expose the database or pgAdmin to everyone on your Wi-Fi. |
| `5050:80` | pgAdmin listens on 80 inside its container; the project's port table says 5050 on the host. |
| `pgadmin-data` volume | Keeps pgAdmin's settings and registered servers between restarts. |
| `depends_on ... service_healthy` | pgAdmin starts only after Postgres passes **your** health check. Keycloak and the backend will use the same pattern. |
| `healthcheck` | Project rule: every service has one. If the check never passes on your machine, tell me; the `wget` and `/misc/ping` details depend on the image version. |

### 5.3 Compare the merged config with the base one
```bash
docker compose config --services
```
```bash
docker compose -f compose.yaml config --services
```
The first lists `postgres` and `pgadmin`; the second lists only `postgres`. To see the ports without printing secrets:
```bash
docker compose config | grep -A3 "ports:"
```

### 5.4 Start the development stack
```bash
docker compose up -d
```
```bash
docker compose ps
```
Both services must reach `(healthy)`. pgAdmin takes about a minute the first time.

### 5.5 Use pgAdmin
1. Open `http://localhost:5050` and log in with `PGADMIN_DEFAULT_EMAIL` and `PGADMIN_DEFAULT_PASSWORD` from `.env`.
2. Right-click **Servers** → **Register** → **Server**.
   - General → Name: `harbor-erp`
   - Connection → Host name: **`postgres`** (the service name, not `localhost`), Port: `5432`, Maintenance database: `harbor`, Username: `harbor`, Password: `HARBOR_DB_PASSWORD` from `.env`.
3. Expand the server. You see the `harbor` database. Try opening `keycloak`: it's refused, as in step 4.2.

### 5.6 Connect from your machine too
The port is published, so tools on Windows can connect to `localhost:5432` with the `harbor` user. For example, in IntelliJ: Database → + → Data Source → PostgreSQL, host `localhost`, port `5432`, database `harbor`. Note the difference from step 5.5: from **your machine** it's `localhost`; from **inside Compose** it's `postgres`.

**Try breaking it**
1. In pgAdmin, register the server with host `localhost`. It fails: inside the pgAdmin container, `localhost` is pgAdmin itself.
2. Run `docker compose -f compose.yaml up -d` and then `docker compose -f compose.yaml ps`. No port is shown for `postgres`, and pgAdmin isn't started. Afterwards, go back with `docker compose up -d`.

---

## Step 6: Reset test (last acceptance criterion)
```bash
docker compose down -v
```
```bash
docker volume ls | grep harbor-erp
```
No output means both volumes are gone. Now start again and repeat the step 4.1 checks:
```bash
docker compose up -d
```
```bash
docker compose exec postgres psql -U postgres -c '\l'
```
`down` alone keeps the volumes (and your data). `down -v` deletes them, and the init script runs again on the next start.

---

## Step 7: README
The full README comes in E0-11, but setup has changed now (Definition of Done). Add a short section to `README.md`:
```markdown
## Run the database (development)
1. `cp .env.example .env` and replace every `change-me` with a real value.
2. `docker compose up -d` starts PostgreSQL 19 and pgAdmin (http://localhost:5050).
3. `docker compose down -v` deletes the data; the databases are created again on the next start.
```

---

## Step 8: Self-review, then the PR
Go through the acceptance criteria table in section 10 of the concepts guide. Then:
- [ ] `docker compose -f compose.yaml config --quiet` passes.
- [ ] `.env.example` contains only `change-me` placeholders (and the example email).
- [ ] `git status` doesn't list `.env`.
- [ ] The init script uses LF line endings and is recorded as executable.
- [ ] You can answer the six self-check questions in section 9 of the concepts guide.

Files to commit on `HRB-3`:
```bash
git status
```
```bash
git add compose.yaml compose.override.yaml .env.example infra/postgres/init/01-create-databases.sh README.md dev_guides/
```
```bash
git commit -m "HRB-3: add docker compose with postgres and keycloak database"
```
PR into `develop`, titled `HRB-3: add docker compose with postgres and keycloak database`. In the description, link the Jira ticket, list the files and say how you tested it (steps 4 to 6).

Before you open the PR, paste the files or tell me they're ready, and I'll review them.

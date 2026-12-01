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
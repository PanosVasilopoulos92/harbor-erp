# Harbor-ERP

Harbor-ERP is the backend for a marine ERP learning project, built with Spring Boot, PostgreSQL and Keycloak.

The full README (setup, running locally, architecture) comes in E0-11.

## Run the database (development)
1. `cp .env.example .env` and replace every `change-me` with a real value.
2. `docker compose up -d` starts PostgreSQL 19 and pgAdmin (http://localhost:5050).
3. `docker compose down -v` deletes the data; the databases are created again on the next start.
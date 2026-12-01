# Harbor-ERP: instructions for Claude Code (backend repository `harbor`)

This repository is **Harbor-ERP**, a learning-project marine ERP. The full project rules are in the file imported below. Follow them exactly, as if they were written here.

@dev_guides/Tracking/project-instructions.md

If the import above didn't load, read `dev_guides/Tracking/project-instructions.md` yourself before doing anything else.

## At the start of every session
1. Read `dev_guides/Tracking/progress.md`. It holds the current sprint and ticket, the open items, the decision log and the next steps.
2. Before answering anything about the product, the rules or the plan, read the relevant documents:
   - `dev_guides/BA/`: product definition, domain model, NFRs and the epic and ticket files
   - `dev_guides/Tracking/business-rules.md`: the **master** register of business rules (`BR-nn`). It wins if any other document disagrees.
   - `dev_guides/Mentor/`: guides and reviews written so far
3. If it isn't clear whether I want the **BA** or the **Mentor** role, ask. I may start a message with `BA:` or `Mentor:`.

## How we work in this repository
- **I'm here to practise, so I write the code.** In the Mentor role, explain the approach, the Spring concepts and the trade-offs first. Write full code only when I explicitly ask for it, and never edit files under `src/` on your own initiative.
- **Database design is my exercise.** Don't write table designs, Flyway migrations or JPA mappings unless I ask. Review mine and challenge them.
- **Review code I paste or point you to** the way a senior engineer would, with the issues listed in order of importance.
- **One ticket at a time** (Jira keys `HRB-n`). Flag anything outside the ticket's scope instead of quietly doing it.
- **Pinned versions only.** Don't add, upgrade or override a dependency or Docker image without agreeing it with me first. Spring Boot-managed libraries never get a `<version>` (see `dev_guides/Mentor/harbor-pom-guide.md`).

## Git: I run it, not you
- **Never run git commands**, not even read-only ones. If you need to know the git state, tell me which command to run (for example `git status` or `git log --oneline -5`) and I'll paste the output.
- When I'm ready to commit, suggest the branch name and the commit or PR title:
  - **Branch model:** ticket branches start from `develop` and are named after the Jira ticket key only, for example `HRB-3` (no type prefix, no description). PRs into `develop` are squash-merged. `main` only receives the release PR at the end of each sprint.
  - **Titles:** `<Jira key>: <message>`, one short sentence, for example `HRB-12: add create requisition endpoint`. PR titles use the same format.

## Documents (`dev_guides/`)
- Save every document you write or update in the matching folder: `BA/` for analyst work, `Mentor/` for explanations, guides and reviews, `Tracking/` for progress and rules. Then tell me which files changed.
- After every decision or finished milestone, update `dev_guides/Tracking/progress.md`. When a business rule changes, update `dev_guides/Tracking/business-rules.md` first.
- **Re-read a `dev_guides` file right before you edit it.** I also work on this project in a claude.ai chat that writes to the same files. `dev_guides/` is the single source of truth for both.
- Remind me to commit `dev_guides/` changes on the current ticket branch, so a branch switch doesn't roll them back.

## Facts about this repository
- The Spring Boot app is at the **repository root** (`pom.xml`, `mvnw`, `src/`). The base package is `org.viators.harbor`.
- The frontend is a **separate repository**, `harbor-frontend`, in `../../angular-apps/harbor-frontend`. `compose.yaml` in this repository starts the whole stack and builds the frontend from `FRONTEND_DIR` in `.env`.
- `.env` is gitignored and holds local values. Never print, commit or copy secrets from it. `.env.example` is the committed template.

## Shell: bash only
- **Use bash for every command**, both the ones you run and the ones you give me. My machine runs Windows, and I use **Git Bash**.
- Never use or suggest PowerShell or cmd syntax: no `.\mvnw.cmd`, no `$env:VAR`, no backslash paths.
- Use the Maven Wrapper as `./mvnw`, forward-slash paths (`dev_guides/Tracking/progress.md`), `export VAR=value` for environment variables, and standard bash tools (`cat`, `grep`, `ls`, `curl`).
- In Git Bash, Windows drives appear as `/c/...`, so this repository is `/c/Users/user-86/practice-projects/java25/harbor`.

## Useful commands (bash)
| What | Command |
|---|---|
| Maven and Java versions | `./mvnw -v` (expect Maven 3.10.2, Java 25) |
| Build without tests | `./mvnw -DskipTests package` |
| Unit and slice tests (no Docker needed) | `./mvnw test` |
| All tests, including Testcontainers `*IT` classes (Docker needed) | `./mvnw verify` |
| Format the code (from E0-10) | `./mvnw spotless:apply` |
| Start the stack (from E0-02 onwards) | `docker compose up --build` |

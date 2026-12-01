# Review: state of `harbor` after HRB-2 (E0-01)

_Mentor review, 2026-12-01. What I checked:_
- _the working tree in `...\java25\harbor`_
- _the commits on `main` and `develop`, which I read straight from `.git`; I didn't run any git commands_
- _HRB-2's acceptance criteria and `Mentor/harbor-pom-guide.md`_

## Verdict
**HRB-2's code is done and correct.** One acceptance criterion still needs proof from your machine: the build output. On the process side, there are three things to correct for the tickets that follow. None of them blocks HRB-3.

## 1. Acceptance criteria
| Acceptance criterion | Status | Evidence |
|---|---|---|
| The root holds `pom.xml`, `mvnw`, `mvnw.cmd`, `.mvn/`, `src/`, `dev_guides/`, `README.md`, `.gitignore`, `.gitattributes` and `.env.example`, and `HELP.md` is gone | ✅ | Working tree and the `develop` commit |
| Parent is Spring Boot 4.2.0, `java.version` is 25, groupId is `org.viators` | ✅ | `pom.xml` |
| The dependencies are exactly the pinned starters, plus the Flyway PostgreSQL module, the driver (runtime), devtools (runtime + optional), springdoc 3.2.0 and the test starters | ✅ | Matches the guide's section 1 line by line |
| No version overrides a BOM-managed library | ✅ | The only `<version>` is `${springdoc.version}` |
| The Maven Wrapper downloads 3.10.2 | ✅ | `distributionUrl` ends in `apache-maven-3.10.2-bin.zip` |
| `./mvnw -DskipTests package` succeeds | ⏳ **Not verified** | My sandbox has only Java 11 and can't reach Maven Central. Paste the output (section 4). |
| `.gitignore` ignores `target/`, `.env` and IDE files | ✅ | `.env` is added. Your local (empty) `.env` isn't in any commit. |
| `.env.example` exists, with placeholders only | ✅ | Header comment, no values |

**Also done:**
- `application.yaml` is renamed to `application.yml`.
- The context-load test is removed (it returns in E0-07).
- `*.sh text eol=lf` is in `.gitattributes`.
- There's a minimal README.

## 2. Code findings
No issues. Two nits, neither needing action now:
1. `.gitignore` still lists `HELP.md` and `.mvn/wrapper/maven-wrapper.jar`. Both are harmless leftovers. The second is even useful, since `only-script` wrappers never need the jar.
2. `<name>` is now "Harbor-ERP Backend". That's fine: it's only shown in build logs.

## 3. Git and process findings
| # | Finding | Why it matters | From now on |
|---|---|---|---|
| G1 | **PR #1 was merged into `develop`, not `main`.** | The project rules only had `main`. | **Decided:** keep `develop`. The model is in section 5, and the project instructions and tickets E0-10 and E0-12 are updated. |
| G2 | The ticket branch is called **`HRB-2`**. | The convention is `<type>/<KEY>-short-description`. The type prefix tells you at a glance what kind of change a branch holds. | `chore/HRB-3-compose-postgres`, `feature/HRB-6-me-endpoint` and so on. |
| G3 | The commit message is **`HRB-2:finish HRB-2 repo tidy-up.`** | It isn't a Conventional Commit, so changelog tools and `git log --oneline` scanning can't use it. | `chore(build): align pom and wrapper with pinned stack [HRB-2]`. Tip: use **squash merge** and give the PR a Conventional Commit title. Each ticket then becomes one clean commit on `develop`. |
| G4 | **`main`'s second commit, "initial commit", already contains the whole tidied project,** including `pom.xml` and `dev_guides/`, and it was pushed straight to `main`. | Most of HRB-2's content skipped review. The ticket allowed a direct push only for the bootstrap commit. | Acceptable as a one-off bootstrap. From now on nothing goes straight to `develop` or `main`, and branch protection (section 5) enforces it. |
| G5 | **The `dev_guides` files in your commits are older than the latest versions.** For example, the committed `progress.md` is the 2026-11-30 version, and your checkout put that old version back on disk. I've now written the current versions again. | `dev_guides` is the project's memory. A checkout or reset can silently roll it back. | Commit `dev_guides/` changes with each ticket branch, for example `docs(guides): update progress and review [HRB-3]`. After switching branches, check that `progress.md` shows the latest date. |

## 4. Please paste these outputs (to close HRB-2)
```bash
./mvnw -v
./mvnw help:evaluate -Dexpression=maven.compiler.release -q -DforceStdout
./mvnw -DskipTests package
./mvnw dependency:tree -Dincludes=org.hibernate.orm,org.flywaydb,org.springdoc
```
**Expected:**
- Maven 3.10.2 and Java 25.x
- `25`
- `BUILD SUCCESS`
- Hibernate 7.4.15, Flyway 12.11.0, springdoc 3.2.0

## 5. Branching model (decided 2026-12-01)
```
feature/HRB-n-…  ──PR (squash)──►  develop  ──PR at sprint end (release)──►  main
fix/HRB-n-…      ──PR (squash)──►  develop
```
- **`develop`** is the integration branch: every ticket branch starts from it and merges back into it through a PR.
- **`main`** holds released states only. At the end of each sprint, a PR from `develop` into `main` creates the release. Tag it, for example `sprint-1`.
- **Both branches are protected:** changes only through a PR, CI must be green (once E0-10 exists), and no force pushes.
- **Make `develop` the default branch on GitHub.** New PRs then target it automatically, and CI checkouts of the other repository (E0-12) get the integration state by default.
- The rule "the app runs after each ticket" now applies to `develop`. `main` is what you would demo.

**To do on GitHub, in `harbor` now and in `harbor-frontend` when you create it:**
1. Settings → General → set the default branch to `develop`.
2. Settings → Branches (or Rules) → protect `develop` and `main`: require a pull request and block force pushes. Add "require status checks" after E0-10.
3. Optional: allow only squash merging for ticket PRs.

## 6. Ready for HRB-3 (E0-02: Docker Compose with PostgreSQL)?
**Yes,** once section 4's outputs look right. Before you start:
- Docker Desktop is running, and `docker compose version` shows Compose v2.
- Port 5432 on your machine is free, because the dev override will publish Postgres there. If you already have a local PostgreSQL installed, stop it or tell me and we'll pick another port.
- Create the branch `chore/HRB-3-compose-postgres` **from `develop`**.

## 7. Questions from the HRB-2 guide (section 8)
Answer these in your own words in the chat before we start HRB-3. They're quick, and they're exactly the concepts HRB-3 and HRB-5 build on:
1. Why would a `<version>` on a Boot-managed starter be a bad idea, even with the same number the BOM uses?
2. What does `java.version` change in the build, and what happens with a JDK 21 `JAVA_HOME`?
3. Why can `-DskipTests package` succeed while `spring-boot:run` fails right now?

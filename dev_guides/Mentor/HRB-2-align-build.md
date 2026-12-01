# HRB-2 (E0-01): Tidy the backend repository and align the build with the pinned stack

_Mentor guide, 2026-12-01. Repository: `harbor`. This guide assumes HRB-2 is ticket E0-01 (HRB-1 being the epic)._

## 1. What I found in the repository today
| # | Finding | Where | Severity |
|---|---|---|---|
| 1 | **`java.version` is 27.** The stack is pinned to Java 25 (LTS). Initializr defaulted to a newer JDK. | `pom.xml` | 🔴 Must fix |
| 2 | The **Maven Wrapper downloads Maven 3.10.1**. The pin is 3.10.2. | `.mvn/wrapper/maven-wrapper.properties` | 🔴 Must fix |
| 3 | The only dependencies are `spring-boot-starter` and `spring-boot-starter-test`. None of the pinned starters are there yet. | `pom.xml` | 🔴 Must fix (that's the ticket) |
| 4 | **The remote `main` already has commits**, but your local `main` has none, and 15 files are staged on it. A first push from here will be rejected. | git | 🟠 Sort out before committing (section 5) |
| 5 | The staged copies of the `dev_guides` files are **older** than the files on disk, because they were updated after you ran `git add`. | git index | 🟠 Run `git add` again before committing |
| 6 | Initializr left empty `<url/>`, `<licenses>`, `<developers>` and `<scm>` blocks. | `pom.xml` | 🟡 Noise: delete them |
| 7 | `.env` isn't in `.gitignore`. It must be ignored before E0-02 creates one (NFR-10). | `.gitignore` | 🟡 Fix now |
| 8 | `HELP.md` is still on disk (it's already gitignored). | root | 🟡 Delete it |
| 9 | The file is called `application.yaml`. The convention is `application.yml`. | `src/main/resources` | 🟡 Rename it |
| 10 | `HarborApplicationTests` loads the full context. As soon as JPA and Flyway are on the classpath, it fails without a database. | `src/test` | 🟡 Delete it; it returns as `HarborApplicationIT` in E0-07 |
| 11 | `.gitattributes` forces LF only for `mvnw`. E0-02 adds a **shell** init script for Postgres, and a `.sh` file checked out with Windows line endings fails inside the Linux container. | `.gitattributes` | 🟡 Add `*.sh text eol=lf` now |

`.idea/` is already gitignored, so that decision is made: IDE files aren't committed.

## 2. Concepts to refresh before you edit `pom.xml`

### The parent POM does the version management for you
`spring-boot-starter-parent` brings two things in through inheritance:
- **`<dependencyManagement>`**, imported from the `spring-boot-dependencies` BOM. It fixes the version of every library Boot supports (Hibernate, Flyway, the PostgreSQL driver, JUnit, Mockito, Testcontainers and so on). That's why the pinned-stack rule says **never write a `<version>` on a managed dependency**. If you do, you override the tested combination for that one library, and nothing warns you.
- **`<pluginManagement>`**, which fixes the versions and sensible defaults of the build plugins (compiler, Surefire, Failsafe, and so on).

It also turns **`java.version`** into `maven.compiler.release`. That compiles against the Java 25 API: the right class-file version, and a compile error if you call an API newer than 25.

Check what the parent manages with:
```bash
./mvnw help:effective-pom -Doutput=target/effective-pom.xml
```

### Which dependencies need an explicit version
Only libraries that the Boot BOM **doesn't** manage. In our stack that's **springdoc** (3.2.0). Put the version in a property (for example `springdoc.version`) rather than inline, so a future upgrade ticket changes one line.

### Starters
A starter is a dependency bundle plus auto-configuration. The rule of thumb: **adding a starter changes how the app starts.** For example, with `-data-jpa` on the classpath, Boot tries to create a `DataSource` at startup. That's why the generated context-load test breaks (finding 10), and why the app can't *run* until E0-04 gives it Postgres. `package` with tests skipped still works, which is all this ticket asks for.

### Scopes you'll need
| Dependency | Scope / flag | Why |
|---|---|---|
| PostgreSQL JDBC driver | `runtime` | Your code never imports it. Only JDBC needs it at runtime. |
| `spring-boot-devtools` | `runtime` + `<optional>true</optional>` | Dev only. Boot's repackaging leaves it out of the final jar by default. |
| Test starters | `test` | |

## 3. Target dependency list (ticket scope)
_The complete `pom.xml`, with explanations and what later tickets add, is in `Mentor/harbor-pom-guide.md`._

| Group | Artifact | Version |
|---|---|---|
| `org.springframework.boot` | `spring-boot-starter-webmvc` | managed |
| `org.springframework.boot` | `spring-boot-starter-data-jpa` | managed |
| `org.springframework.boot` | `spring-boot-starter-validation` | managed |
| `org.springframework.boot` | `spring-boot-starter-security` | managed |
| `org.springframework.boot` | `spring-boot-starter-oauth2-resource-server` | managed |
| `org.springframework.boot` | `spring-boot-starter-actuator` | managed |
| `org.springframework.boot` | `spring-boot-starter-flyway` | managed |
| `org.flywaydb` | `flyway-database-postgresql` | managed |
| `org.postgresql` | `postgresql` (runtime) | managed |
| `org.springframework.boot` | `spring-boot-devtools` (runtime, optional) | managed |
| `org.springdoc` | `springdoc-openapi-starter-webmvc-ui` | **3.2.0** (property) |
| `org.springframework.boot` | `spring-boot-starter-test` (test) | managed |
| `org.springframework.boot` | `spring-boot-starter-webmvc-test`, `-data-jpa-test`, `-flyway-test`, `spring-boot-starter-security-test` (test) | managed |

- **Replace** the plain `spring-boot-starter`. Every starter above already includes it.
- **Testcontainers** (`spring-boot-testcontainers`, `testcontainers-postgresql`, `testcontainers-junit-jupiter`) belongs to **E0-07**. You can add it now or then. If it goes in now, say so in the PR so the scope change is visible.
- **Spotless and JaCoCo** belong to **E0-10**. Leave them out of this ticket.

## 4. Steps
1. **Maven Wrapper → 3.10.2.** Let the wrapper plugin rewrite the properties file; don't edit the URL by hand.
   ```bash
   ./mvnw wrapper:wrapper -Dmaven=3.10.2
   ```
   On Windows, use `.\mvnw.cmd` in PowerShell or `mvnw.cmd` in cmd.
2. **`pom.xml`:**
   - set `java.version` to 25
   - remove the empty Initializr blocks
   - give it a real `<name>` and `<description>`
   - replace the dependencies with the list in section 3
   - add the springdoc version property
3. **Files:**
   - delete `HELP.md`
   - rename `application.yaml` to `application.yml`
   - delete `HarborApplicationTests.java`
   - add a placeholder `.env.example` with a header comment and no values yet (E0-02 fills it)
   - add a minimal `README.md` (one line on what Harbor-ERP is; the full README is E0-11)
4. **`.gitignore`:** add `.env`. Leave `.env.example` tracked.
5. **`.gitattributes`:** add `*.sh text eol=lf`.

## 5. Git (you run these)
The remote `main` already has at least one commit, probably the README or `.gitignore` that GitHub created. Your local `main` has no commits, so start from the remote:
1. See what's on the remote: `git ls-tree -r --name-only origin/main`.
2. If any of those files also exist locally (for example `README.md` or `.gitignore`), a pull will refuse to overwrite them. Move your local copies aside, pull, then merge the content back by hand.
3. Base your work on the remote: run `git reset` to unstage everything, then `git pull origin main`.
4. Turn on **branch protection** for `main` on GitHub: require a PR before merging. Required checks come in E0-10.
5. Create the branch `chore/HRB-2-align-build`, re-add your files (including `dev_guides/`, finding 5), commit and open a PR:
   - Commit message example: `chore(build): align pom and wrapper with pinned stack [HRB-2]`

## 6. Check your work
| Check | Command (Git Bash; use `.\mvnw.cmd` in PowerShell) | Expected |
|---|---|---|
| Maven and Java versions | `./mvnw -v` | `Apache Maven 3.10.2`, Java version 25.x (Temurin). If it shows another JDK, fix `JAVA_HOME`. |
| Compiler target | `./mvnw help:evaluate -Dexpression=maven.compiler.release -q -DforceStdout` | `25` |
| Build | `./mvnw -DskipTests package` | `BUILD SUCCESS`, `target/harbor-0.0.1-SNAPSHOT.jar` |
| No overridden versions | `./mvnw dependency:tree` | Hibernate 7.4.15, Flyway 12.11.0, springdoc 3.2.0, and no unexpected versions |
| `.env` ignored | `git check-ignore -v .env` (after creating a dummy `.env`) | Prints the `.gitignore` rule |

## 7. What to paste for review
- `pom.xml` (the full file)
- `.mvn/wrapper/maven-wrapper.properties`
- `.gitignore` and `.gitattributes` (diff only)
- The output of `./mvnw -v`

## 8. Questions to be able to answer afterwards
1. Why would putting `<version>` on `spring-boot-starter-data-jpa` be a bad idea, even if you set it to the same value the BOM uses?
2. What exactly does `java.version` change in the build, and what happens if your `JAVA_HOME` is JDK 21?
3. Why can `./mvnw -DskipTests package` succeed while `./mvnw spring-boot:run` fails right now?

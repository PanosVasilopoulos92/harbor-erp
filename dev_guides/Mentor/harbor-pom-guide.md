# Harbor-ERP backend: the `pom.xml` guide

_Mentor guide, 2026-12-01. Repository: `harbor`. Based on the pinned tech stack, the NFRs and the Epic 0 tickets._

This guide covers:
1. **The `pom.xml` at the end of HRB-2 (E0-01)**: the full file, ready to compare with yours.
2. **Why every part is there.**
3. **What later Epic 0 tickets add:** Testcontainers and Failsafe (E0-07), Spotless and JaCoCo (E0-10).
4. **The final dependency picture**, the checks and common mistakes.

> **Golden rule:** only springdoc (and later JaCoCo and Spotless) has a `<version>`. Everything else gets its version from the Spring Boot 4.2.0 BOM through the parent. If you find yourself typing a version for anything else, stop: that's an upgrade ticket, not a build tweak.

---

## 1. `pom.xml` at the end of HRB-2 (E0-01)

```xml
<?xml version="1.0" encoding="UTF-8"?>
<project xmlns="http://maven.apache.org/POM/4.0.0"
         xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
         xsi:schemaLocation="http://maven.apache.org/POM/4.0.0 https://maven.apache.org/xsd/maven-4.0.0.xsd">
    <modelVersion>4.0.0</modelVersion>

    <!-- (A) Parent: dependency + plugin management for the whole Boot ecosystem -->
    <parent>
        <groupId>org.springframework.boot</groupId>
        <artifactId>spring-boot-starter-parent</artifactId>
        <version>4.2.0</version>
        <relativePath/> <!-- always resolve from the repository, never from a parent folder -->
    </parent>

    <!-- (B) Coordinates -->
    <groupId>org.viators</groupId>
    <artifactId>harbor</artifactId>
    <version>0.0.1-SNAPSHOT</version>
    <name>harbor</name>
    <description>Harbor-ERP backend: marine ERP learning project (Spring Boot, PostgreSQL, Keycloak)</description>

    <!-- (C) Properties: only what the parent doesn't already define -->
    <properties>
        <java.version>25</java.version>
        <springdoc.version>3.2.0</springdoc.version>
    </properties>

    <dependencies>
        <!-- (D) Web layer: Spring MVC on the servlet stack, plus Bean Validation -->
        <dependency>
            <groupId>org.springframework.boot</groupId>
            <artifactId>spring-boot-starter-webmvc</artifactId>
        </dependency>
        <dependency>
            <groupId>org.springframework.boot</groupId>
            <artifactId>spring-boot-starter-validation</artifactId>
        </dependency>

        <!-- (E) Persistence: JPA/Hibernate, Flyway migrations, PostgreSQL -->
        <dependency>
            <groupId>org.springframework.boot</groupId>
            <artifactId>spring-boot-starter-data-jpa</artifactId>
        </dependency>
        <dependency>
            <groupId>org.springframework.boot</groupId>
            <artifactId>spring-boot-starter-flyway</artifactId>
        </dependency>
        <dependency>
            <groupId>org.flywaydb</groupId>
            <artifactId>flyway-database-postgresql</artifactId>
        </dependency>
        <dependency>
            <groupId>org.postgresql</groupId>
            <artifactId>postgresql</artifactId>
            <scope>runtime</scope>
        </dependency>

        <!-- (F) Security: Spring Security + OAuth2 resource server (Keycloak JWTs) -->
        <dependency>
            <groupId>org.springframework.boot</groupId>
            <artifactId>spring-boot-starter-security</artifactId>
        </dependency>
        <dependency>
            <groupId>org.springframework.boot</groupId>
            <artifactId>spring-boot-starter-oauth2-resource-server</artifactId>
        </dependency>

        <!-- (G) Operations: health, liveness and readiness probes -->
        <dependency>
            <groupId>org.springframework.boot</groupId>
            <artifactId>spring-boot-starter-actuator</artifactId>
        </dependency>

        <!-- (H) API docs: NOT managed by Boot, so it carries an explicit version -->
        <dependency>
            <groupId>org.springdoc</groupId>
            <artifactId>springdoc-openapi-starter-webmvc-ui</artifactId>
            <version>${springdoc.version}</version>
        </dependency>

        <!-- (I) Developer experience: dev only, never in the production jar -->
        <dependency>
            <groupId>org.springframework.boot</groupId>
            <artifactId>spring-boot-devtools</artifactId>
            <scope>runtime</scope>
            <optional>true</optional>
        </dependency>

        <!-- (J) Tests: JUnit, AssertJ, Mockito + Boot's per-feature test starters -->
        <dependency>
            <groupId>org.springframework.boot</groupId>
            <artifactId>spring-boot-starter-test</artifactId>
            <scope>test</scope>
        </dependency>
        <dependency>
            <groupId>org.springframework.boot</groupId>
            <artifactId>spring-boot-starter-webmvc-test</artifactId>
            <scope>test</scope>
        </dependency>
        <dependency>
            <groupId>org.springframework.boot</groupId>
            <artifactId>spring-boot-starter-data-jpa-test</artifactId>
            <scope>test</scope>
        </dependency>
        <dependency>
            <groupId>org.springframework.boot</groupId>
            <artifactId>spring-boot-starter-flyway-test</artifactId>
            <scope>test</scope>
        </dependency>
        <dependency>
            <groupId>org.springframework.boot</groupId>
            <artifactId>spring-boot-starter-security-test</artifactId>
            <scope>test</scope>
        </dependency>
    </dependencies>

    <build>
        <plugins>
            <!-- (K) Builds the executable jar the Dockerfile will run (E0-04) -->
            <plugin>
                <groupId>org.springframework.boot</groupId>
                <artifactId>spring-boot-maven-plugin</artifactId>
            </plugin>
        </plugins>
    </build>
</project>
```

---

## 2. Why each part is there

### (A) The parent
| What it gives you | Why it matters |
|---|---|
| `<dependencyManagement>` imported from `spring-boot-dependencies` (the BOM) | Every library Boot supports gets a tested version: Hibernate 7.4.15, Flyway 12.11.0, JUnit 6.1.3, Mockito 5.24.0, Testcontainers 2.0.5 and so on. That's how our pinned stack stays consistent. |
| `<pluginManagement>` | Versions **and default configuration** for the compiler, Surefire, Failsafe, the jar plugin and others. That's why the plugins in sections 3 and 4 need no version. |
| `maven.compiler.release = ${java.version}` | Compiles against the Java 25 API and produces Java 25 class files. |
| UTF-8 encoding, `-parameters` and resource filtering | `-parameters` keeps method parameter names, which Spring uses for `@PathVariable` and `@RequestParam` without explicit names. |

`<relativePath/>` (empty) tells Maven not to look for the parent in `../pom.xml`. Without it, Maven warns, and it could pick up an unrelated POM one folder up, which is a real risk with your `java25/` folder full of other projects.

### (B) Coordinates
- `groupId` `org.viators` plus `artifactId` `harbor` produce the jar name `harbor-0.0.1-SNAPSHOT.jar` (used in E0-04's Dockerfile).
- The empty `<url/>`, `<licenses>`, `<developers>` and `<scm>` blocks that Initializr generated are removed. Empty metadata is noise.

### (C) Properties
- **`java.version` = 25**, the pinned LTS. Initializr had set it to 27.
- **`springdoc.version` = 3.2.0**: springdoc isn't in the Boot BOM, so its version has to live somewhere. A property keeps the future upgrade (see the known risk in the project instructions) to a one-line change.
- **Don't** add `maven.compiler.source` or `target`, or `project.build.sourceEncoding`. The parent already handles them, and duplicating them invites drift.

### (D) to (I) Runtime dependencies
| Section | Dependency | What it brings in | Ticket that first uses it |
|---|---|---|---|
| D | `spring-boot-starter-webmvc` | Spring MVC, embedded Tomcat, Jackson. In Boot 4, this replaces the old `-web` name. | E0-05 |
| D | `spring-boot-starter-validation` | Hibernate Validator for `@Valid` and `@NotBlank` on the request DTOs (NFR-11) | Epic 1 |
| E | `spring-boot-starter-data-jpa` | Hibernate, Spring Data repositories and the HikariCP connection pool | E0-04 |
| E | `spring-boot-starter-flyway` | Flyway core and Boot's auto-configuration, which runs migrations at startup | E0-04 |
| E | `flyway-database-postgresql` | Flyway's PostgreSQL support. Since Flyway 10 it's a separate module, and without it Flyway fails with "unsupported database". | E0-04 |
| E | `postgresql`, `runtime` | The JDBC driver. Your code never imports it, so it isn't on the compile classpath. | E0-04 |
| F | `spring-boot-starter-security` | The security filter chain. On its own it **locks everything** (see E0-04's pitfall). | E0-04 |
| F | `spring-boot-starter-oauth2-resource-server` | Validates JWTs: `JwtDecoder` and the bearer-token filter | E0-05 |
| G | `spring-boot-starter-actuator` | `/actuator/health/liveness` and `/readiness` (NFR-18) | E0-04 |
| H | `springdoc-openapi-starter-webmvc-ui` | The OpenAPI spec and Swagger UI | E0-11 |
| I | `spring-boot-devtools`, `runtime` + `optional` | Restarts on class changes during development. The repackager leaves it out of the final jar, and `optional` stops it leaking to anything that depends on this project. | dev override |

### (J) Test dependencies
| Dependency | Gives you | Used for |
|---|---|---|
| `spring-boot-starter-test` | JUnit Jupiter, AssertJ, Mockito, Spring Test, JSONassert | Every test |
| `spring-boot-starter-webmvc-test` | The `@WebMvcTest` slice and MockMvc auto-configuration | Controller slice tests |
| `spring-boot-starter-data-jpa-test` | The `@DataJpaTest` slice | Repository tests |
| `spring-boot-starter-flyway-test` | Flyway support inside test slices | Migrations run in slice tests |
| `spring-boot-starter-security-test` | `jwt()`, `@WithMockUser` | Security rules in every controller test |

In Boot 4, test support is split per feature: the slice annotations live in their feature's test starter. If `@WebMvcTest` won't resolve, the matching test starter is missing.

### (K) The Spring Boot Maven plugin
- It **repackages** the plain jar into an executable "fat" jar, with `BOOT-INF/lib` and a launcher. The Dockerfile in E0-04 runs that jar.
- It also provides `./mvnw spring-boot:run`.
- It needs no version and no configuration: the parent handles both.

---

## 3. Added in E0-07 (Spike: Testcontainers)

### Dependencies (all `test`, versions from the BOM)
```xml
<dependency>
    <groupId>org.springframework.boot</groupId>
    <artifactId>spring-boot-testcontainers</artifactId>
    <scope>test</scope>
</dependency>
<dependency>
    <groupId>org.testcontainers</groupId>
    <artifactId>testcontainers-postgresql</artifactId>
    <scope>test</scope>
</dependency>
<dependency>
    <groupId>org.testcontainers</groupId>
    <artifactId>testcontainers-junit-jupiter</artifactId>
    <scope>test</scope>
</dependency>
```
- `spring-boot-testcontainers` adds `@ServiceConnection`, which replaces setting `spring.datasource.url` and its friends by hand.
- Use the 2.x artifact names with the `testcontainers-` prefix. The old `org.testcontainers:postgresql` is the 1.x name and won't resolve to 2.0.5.

### The Failsafe plugin (runs the `*IT` classes)
```xml
<plugin>
    <groupId>org.apache.maven.plugins</groupId>
    <artifactId>maven-failsafe-plugin</artifactId>
</plugin>
```
- **Correction to E0-07's technical note:** `spring-boot-starter-parent` already binds Failsafe's `integration-test` and `verify` goals in its `<pluginManagement>`. Declaring the plugin, as shown, is enough. Check it with `./mvnw help:effective-pom`.
- Naming does the routing:
  - **Surefire** (the `test` phase) runs `**/*Test.java` (also `*Tests` and `Test*`).
  - **Failsafe** (the `integration-test` and `verify` phases) runs `**/*IT.java`.
- `./mvnw verify` runs both. `./mvnw test` runs only the unit and slice tests, which is fast and needs no Docker.

---

## 4. Added in E0-10 (backend CI)

### Spotless: formatting
```xml
<plugin>
    <groupId>com.diffplug.spotless</groupId>
    <artifactId>spotless-maven-plugin</artifactId>
    <version>3.11.0</version>
    <configuration>
        <java>
            <googleJavaFormat/>   <!-- plugin's default google-java-format version, as pinned -->
        </java>
    </configuration>
</plugin>
```
- Not bound to any phase. CI calls `spotless:check` explicitly, and you run `spotless:apply` before committing.
- Run `spotless:apply` once on the whole codebase in E0-10, so the first check doesn't fail on old code.

### JaCoCo: the coverage gate (NFR-23)
```xml
<!-- in <properties> -->
<jacoco.version><!-- PIN IN E0-10: a JaCoCo release that officially supports Java 25 --></jacoco.version>

<!-- in <build><plugins>, declared AFTER maven-failsafe-plugin -->
<plugin>
    <groupId>org.jacoco</groupId>
    <artifactId>jacoco-maven-plugin</artifactId>
    <version>${jacoco.version}</version>
    <configuration>
        <!-- one data file for unit + integration tests -->
        <destFile>${project.build.directory}/jacoco.exec</destFile>
        <dataFile>${project.build.directory}/jacoco.exec</dataFile>
        <excludes>
            <exclude>org/viators/harbor/HarborApplication.class</exclude>
            <exclude>**/config/**</exclude>
            <exclude>**/dto/**</exclude>
        </excludes>
    </configuration>
    <executions>
        <execution>
            <id>agent-unit</id>
            <goals><goal>prepare-agent</goal></goals>
        </execution>
        <execution>
            <id>agent-it</id>
            <goals><goal>prepare-agent-integration</goal></goals>
        </execution>
        <execution>
            <id>report</id>
            <phase>verify</phase>
            <goals><goal>report</goal></goals>
        </execution>
        <execution>
            <id>check</id>
            <phase>verify</phase>
            <goals><goal>check</goal></goals>
            <configuration>
                <rules>
                    <rule>
                        <element>BUNDLE</element>
                        <limits>
                            <limit>
                                <counter>LINE</counter>
                                <value>COVEREDRATIO</value>
                                <minimum>0.80</minimum>
                            </limit>
                        </limits>
                    </rule>
                </rules>
            </configuration>
        </execution>
    </executions>
</plugin>
```
**Things to understand before you copy this:**
- **How the agent attaches.** `prepare-agent` puts the JaCoCo Java agent into the `argLine` property, and Surefire and Failsafe pass `argLine` to the forked test JVM. If you ever set your own `<argLine>` on Surefire or Failsafe, write `@{argLine} your-flags`, or coverage silently drops to 0%.
- **Order matters.** `report` and `check` run in the `verify` phase, the same phase as Failsafe's `verify`. Within one phase, Maven runs plugins in the order they're declared, so JaCoCo has to come **after** Failsafe. Otherwise it measures before the integration tests have run.
- **Excludes are paths to class files, not package names.** That's why it's `org/viators/harbor/...` with slashes. Packages named `config` or `dto` are excluded wherever they are. That only works if you keep to that naming in the feature packages.
- **The ratio is computed over everything that isn't excluded,** so controllers and mappers count too. That fits the Definition of Done, which already requires endpoint tests. If the gate turns out too strict for controllers, change the excludes in a ticket. Don't lower 0.80.
- **Empty-project caveat:** while there are almost no classes, the ratio can swing wildly. The gate means more from Epic 1 onwards.
- **The version is deliberately left blank** here. Pin it in E0-10, after checking JaCoCo's changelog for Java 25 support, and add it to the tech-stack table.

---

## 5. Final picture after Epic 0
| Area | Dependencies and plugins | Version source |
|---|---|---|
| Runtime | webmvc, validation, data-jpa, flyway (+ postgresql module), postgresql driver, security, oauth2-resource-server, actuator, devtools | Boot BOM |
| API docs | springdoc-openapi-starter-webmvc-ui | `springdoc.version` = 3.2.0 |
| Tests | starter-test, webmvc-test, data-jpa-test, flyway-test, security-test, spring-boot-testcontainers, testcontainers-postgresql, testcontainers-junit-jupiter | Boot BOM |
| Build plugins | spring-boot-maven-plugin, maven-failsafe-plugin | Boot `pluginManagement` |
| Quality plugins | spotless-maven-plugin | 3.11.0 |
| Quality plugins | jacoco-maven-plugin | `jacoco.version`, pinned in E0-10 |

**Not in the POM on purpose:** Lombok (we use records), MapStruct (a later, deliberate refactor), H2 (never, because tests always use PostgreSQL), Envers (decided against in the NFRs) and any WebFlux starter (servlet stack only).

---

## 6. Checks
| Check | Command (PowerShell: `.\mvnw.cmd`) | Expected |
|---|---|---|
| Maven and JDK | `./mvnw -v` | Maven 3.10.2, Java 25.x |
| Compile target | `./mvnw help:evaluate -Dexpression=maven.compiler.release -q -DforceStdout` | `25` |
| Build | `./mvnw -DskipTests package` | `BUILD SUCCESS` |
| Managed versions | `./mvnw dependency:tree -Dincludes=org.hibernate.orm,org.flywaydb,org.springdoc` | Hibernate 7.4.15, Flyway 12.11.0, springdoc 3.2.0 |
| No hidden overrides | `./mvnw help:effective-pom -Doutput=target/effective-pom.xml`, then search for your dependencies | Versions match the stack table |
| Dependency conflicts | `./mvnw dependency:tree -Dverbose` | No surprising "omitted for conflict" lines on core libraries |

## 7. Common mistakes
1. **Writing `<version>` on a Boot-managed dependency,** "just to be explicit". It silently breaks the tested combination the next time Boot is upgraded.
2. **Forgetting `flyway-database-postgresql`.** The app fails at startup with an "unsupported database" error from Flyway.
3. **Giving the PostgreSQL driver `compile` scope.** Not fatal, but it lets you accidentally import driver classes into your code.
4. **Using `spring-boot-starter-web`,** the Boot 3 name, instead of `-webmvc`.
5. **Using the Testcontainers 1.x artifact names** (`org.testcontainers:postgresql`).
6. **Adding H2 "only for tests".** That's against the project rules: tests run on PostgreSQL, the same engine as production.
7. **A `JAVA_HOME` that isn't JDK 25.** You get `release version 25 not supported`. Fix the environment, not the POM.

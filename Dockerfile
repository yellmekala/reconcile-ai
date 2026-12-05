# Multi-stage build: build the UI with node, compile with Maven on JDK 21, run on a slim JRE as a non-root user.
# Build:  docker build -t reconcile-ai:local .
# Stage 1: build the Angular console (production configuration). Nothing here reaches the final image except the
# static output, which stage 2 places on the classpath so Spring Boot serves the UI same-origin with the API.
FROM node:22-slim AS ui
WORKDIR /ui
COPY ui/package.json ui/package-lock.json ./
RUN npm ci --no-audit --no-fund
COPY ui/ ./
RUN npx ng build --configuration production

FROM maven:3.9-eclipse-temurin-21 AS build
WORKDIR /src
COPY pom.xml .
RUN mvn -B -q dependency:go-offline
COPY src ./src
# Local `mvn` never needs node: the UI is only added to the jar here, under classpath:/static.
COPY --from=ui /ui/dist/ui/browser ./src/main/resources/static
RUN mvn -B -q -DskipTests -DskipITs package && mv target/reconcile-ai-*-SNAPSHOT.jar /app.jar

FROM eclipse-temurin:21-jre
RUN useradd --system --uid 10001 --no-create-home reconcile
# The base image ships /usr/bin/pebble (a Go service manager). The app starts java directly and never runs it,
# and its Go stdlib (v1.27.3) carries HIGH CVE-2026-97054 (fixed in 1.27.4). Remove the unused binary so the
# image carries no code that is not needed; re-check when the base image is rebuilt with a patched Go.
RUN rm -f /usr/bin/pebble
WORKDIR /opt/reconcile
COPY --from=build /app.jar app.jar
USER 10001
EXPOSE 8080
# Container-aware heap sizing so the JVM respects the pod memory limit.
ENV JAVA_TOOL_OPTIONS="-XX:MaxRAMPercentage=70 -XX:+ExitOnOutOfMemoryError"
ENTRYPOINT ["java", "-jar", "app.jar"]

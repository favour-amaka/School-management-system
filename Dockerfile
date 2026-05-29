# =========================
# BUILD STAGE
# =========================
FROM eclipse-temurin:17-jdk-alpine AS build

WORKDIR /app

# Install Maven
RUN apk add --no-cache maven

# Copy only pom first (cache dependencies)
COPY pom.xml .

RUN mvn dependency:go-offline

# Copy source code
COPY src ./src

# Build jar
RUN mvn clean package -DskipTests

# =========================
# RUNTIME STAGE
# =========================
FROM eclipse-temurin:17-jre-alpine

WORKDIR /app

# Security + updates
RUN apk update && apk upgrade --no-cache

# Non-root user (best practice)
RUN addgroup -S spring && adduser -S spring -G spring

# Copy built jar
COPY --from=build /app/target/*.jar app.jar

# Permissions
RUN chown spring:spring app.jar

USER spring

# IMPORTANT: Render assigns port dynamically
EXPOSE 8080

# Health check (Render uses this)
HEALTHCHECK --interval=30s --timeout=10s --start-period=40s --retries=3 \
CMD wget --quiet --spider http://localhost:8080/actuator/health || exit 1

# JVM optimization for containers
ENTRYPOINT ["java",
"-XX:+UseContainerSupport",
"-XX:MaxRAMPercentage=75.0",
"-XX:+UseG1GC",
"-Djava.security.egd=file:/dev/./urandom",
"-jar",
"app.jar"]
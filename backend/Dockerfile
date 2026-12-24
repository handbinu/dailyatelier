# Build stage
FROM eclipse-temurin:17-jdk-jammy AS build
WORKDIR /workspace

COPY gradlew ./
COPY gradle ./gradle
COPY build.gradle settings.gradle ./
RUN chmod +x ./gradlew && ./gradlew dependencies --no-daemon

COPY src/main ./src/main
RUN ./gradlew bootJar --no-daemon -x test

# Runtime stage (512MB container & TiDB TLS ready)
FROM eclipse-temurin:17-jre-jammy
WORKDIR /app

# Verify system CA bundle and Java truststore contain ISRG Root X1 for TiDB Cloud TLS (sslMode=VERIFY_IDENTITY)
RUN test -f /etc/ssl/certs/ca-certificates.crt \
    && test -s "$JAVA_HOME/lib/security/cacerts" \
    && keytool -list -cacerts -storepass changeit | grep -qiE "isrgrootx1|letsencryptisrgx1"

RUN groupadd --system --gid 10001 appgroup \
    && useradd --system --uid 10001 --gid appgroup --no-create-home appuser

COPY --from=build /workspace/build/libs/*.jar /app/app.jar
RUN chown appuser:appgroup /app/app.jar

USER appuser

ENV PORT=8080 \
    TZ=Asia/Seoul \
    JAVA_TOOL_OPTIONS="-Xms128m -Xmx256m -XX:MaxMetaspaceSize=112m -XX:+UseSerialGC" \
    SPRING_FLYWAY_LOCATIONS=classpath:db/migration-tidb \
    SPRING_DATASOURCE_HIKARI_MAXIMUM_POOL_SIZE=5 \
    SPRING_DATASOURCE_HIKARI_MINIMUM_IDLE=1 \
    SPRING_DATASOURCE_HIKARI_IDLE_TIMEOUT=120000 \
    SPRING_DATASOURCE_HIKARI_MAX_LIFETIME=300000

EXPOSE 8080

ENTRYPOINT ["java", "-jar", "/app/app.jar"]

FROM eclipse-temurin:25-jdk AS builder

WORKDIR /workspace

COPY gradlew gradlew
COPY gradle gradle
COPY build.gradle.kts settings.gradle.kts ./
RUN chmod +x gradlew && ./gradlew dependencies --no-daemon --quiet >/dev/null

COPY src src
RUN ./gradlew bootJar -x test --no-daemon \
    && cp "$(find build/libs -maxdepth 1 -type f -name '*.jar' ! -name '*-plain.jar' | head -n 1)" /workspace/app.jar

FROM eclipse-temurin:25-jre

RUN useradd --system --uid 10001 --create-home jobup
WORKDIR /app
COPY --from=builder --chown=jobup:jobup /workspace/app.jar /app/app.jar

USER jobup
EXPOSE 8080

ENTRYPOINT ["java", "-jar", "/app/app.jar"]

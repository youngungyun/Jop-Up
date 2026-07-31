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

ARG DD_JAVA_AGENT_VERSION=1.64.0
ARG DD_JAVA_AGENT_SHA256=aeb74b05314e21211b55af13240723dd9014e18dd70422f8501fa180b1b3113b
ARG DD_VERSION=dev
ENV DD_VERSION=${DD_VERSION}
LABEL com.datadoghq.tags.version=${DD_VERSION}

RUN useradd --system --uid 10001 --create-home jobup
WORKDIR /app
COPY --from=builder --chown=jobup:jobup /workspace/app.jar /app/app.jar
ADD https://repo1.maven.org/maven2/com/datadoghq/dd-java-agent/${DD_JAVA_AGENT_VERSION}/dd-java-agent-${DD_JAVA_AGENT_VERSION}.jar /app/dd-java-agent.jar
RUN echo "${DD_JAVA_AGENT_SHA256}  /app/dd-java-agent.jar" | sha256sum -c - \
    && chown jobup:jobup /app/dd-java-agent.jar \
    && chmod 0444 /app/dd-java-agent.jar

USER jobup
EXPOSE 8080

ENTRYPOINT ["java", "--enable-native-access=ALL-UNNAMED", "-javaagent:/app/dd-java-agent.jar", "-jar", "/app/app.jar"]

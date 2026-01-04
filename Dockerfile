
# =========================
# BUILD STAGE (CentOS Stream 9 + OpenJDK 17 + Maven)
# =========================
FROM quay.io/centos/centos:stream9 AS build

# Install OpenJDK 17 + jmods + Maven + binutils (objcopy used by --strip-debug)
RUN dnf -y --setopt=install_weak_deps=False --nodocs        install java-17-openjdk-devel java-17-openjdk-jmods maven binutils     && dnf clean all && rm -rf /var/cache/dnf

WORKDIR /workspace

# Copy only pom first to leverage Maven cache
COPY pom.xml ./
RUN mvn -q -e -DskipTests dependency:go-offline

# Then copy sources and build
COPY src ./src
RUN mvn -B -DskipTests clean package

# Resolve actual JDK home and symlink to /opt/jdk (stable path)
RUN JDK_DIR="$(dirname "$(dirname "$(readlink -f "$(which javac)")")")"  && echo "Resolved JDK_DIR: ${JDK_DIR}"  && ln -s "${JDK_DIR}" /opt/jdk

ENV JAVA_HOME=/opt/jdk
ENV PATH="${JAVA_HOME}/bin:${PATH}"

# Optional sanity checks
RUN java -version && javac -version && mvn -version  && test -d "${JAVA_HOME}/jmods" && ls -1 "${JAVA_HOME}/jmods" | head -n 10

# ---- Create trimmed Java 17 runtime with jlink ----
# Modules needed by Spring Boot (Web MVC + embedded Tomcat/Thymeleaf):
#  - java.desktop        (PropertyEditor API)
#  - java.management     (JMX)
#  - java.naming         (JNDI)
#  - java.security.jgss  (GSSAPI/Kerberos)
#  - java.instrument     (for some libraries)
#  - jdk.unsupported     (Unsafe, internals used by libs)
#  - jdk.crypto.ec       (TLS/ECDSA)
#  - java.sql            (JDBC)
#  - java.net.http       (HTTP client)
#  - jdk.zipfs           (Zip FileSystem; often helpful for fat JARs)
RUN jlink     --module-path "${JAVA_HOME}/jmods"     --add-modules java.base,java.logging,java.xml,java.desktop,java.management,java.naming,java.security.jgss,java.instrument,jdk.unsupported,jdk.crypto.ec,java.sql,java.net.http,jdk.zipfs     --compress=2 --strip-debug --no-header-files --no-man-pages     --output /opt/jre

# Optional: remove Maven cache to shrink build stage
RUN rm -rf /root/.m2


# =========================
# RUNTIME STAGE (UBI9-micro)
# =========================
FROM registry.access.redhat.com/ubi9-micro AS runtime

# Custom JRE
COPY --from=build /opt/jre /opt/jre
ENV JAVA_HOME=/opt/jre
ENV PATH="${JAVA_HOME}/bin:${PATH}"

# Create 'appuser' without shadow-utils
RUN mkdir -p /home/appuser  && echo 'appuser:x:1001:1001:Application User:/home/appuser:/sbin/nologin' >> /etc/passwd  && echo 'appuser:x:1001:' >> /etc/group  && mkdir -p /app && chown -R 1001:1001 /home/appuser /app

WORKDIR /app
COPY --from=build /workspace/target/customer-service-0.0.1-SNAPSHOT.jar /app/app.jar
RUN chown -R 1001:1001 /app

USER 1001
EXPOSE 8080

# Keep JAVA_OPTS available (memory-friendly defaults for containers)
ENV JAVA_OPTS="-XX:MaxRAMPercentage=75.0 -Djava.security.egd=file:/dev/./urandom"

# correct (no inner quotes + exec)
ENTRYPOINT ["java","-jar","/app/app.jar"]

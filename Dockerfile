# ---------------------------------------------------------------------
# (1) build stage
# ---------------------------------------------------------------------
FROM observabilitystack/graalvm-maven-builder:21.0.1-ol9 AS builder

ADD . /build
WORKDIR /build

# Build application
RUN mvn -B native:compile -P native --no-transfer-progress -DskipTests=true && \
    chmod +x /build/target/geoip-api

# ---------------------------------------------------------------------
# (2) run stage
# ---------------------------------------------------------------------
FROM debian:bookworm-slim
ARG CREATED_AT
ARG VERSION
ARG GIT_REVISION

# Add labels to identify release
LABEL org.opencontainers.image.authors="Torsten B. Köter <tbk@thiswayup.de>" \
      org.opencontainers.image.url="https://github.com/observabilitystack/geoip-api" \
      org.opencontainers.image.licenses="Apache-2.0" \
      org.opencontainers.image.title="Geoip-API" \
      org.opencontainers.image.description="A JSON REST API for Maxmind GeoIP databases" \
      org.opencontainers.image.created="${CREATED_AT}" \
      org.opencontainers.image.version="${VERSION}" \
      org.opencontainers.image.revision="${GIT_REVISION}"

# install curl for healthcheck
RUN apt-get update && \
    apt-get install -y curl && \
    apt-get clean

# place app and data
COPY --from=builder "/build/target/geoip-api" /srv/geoip-api

# 直接从本地复制数据库文件
COPY GeoLite2-City.mmdb /srv/GeoLite2-City.mmdb
COPY GeoLite2-ASN.mmdb /srv/GeoLite2-ASN.mmdb

ENV CITY_DB_FILE /srv/GeoLite2-City.mmdb
ENV ASN_DB_FILE  /srv/GeoLite2-ASN.mmdb

HEALTHCHECK --interval=5s --timeout=1s CMD curl -f http://localhost:8080/actuator/health
EXPOSE 8080
CMD exec /srv/geoip-api

# syntax=docker/dockerfile:1

ARG KEYCLOAK_VERSION=26.8.4

# janus-iam/keycloak-theme has no tags or GitHub releases. Pin the commit that
# matches package version 0.1.0 (Maven iam.janus:keycloak-theme:0.1.0).
# renovate: datasource=git-refs depName=janus-iam/keycloak-theme
ARG KEYCLOAK_THEME_REF=920900f5221d463773f4925aae2d3791d78ab75f

FROM docker.io/oven/bun:1.5.0 AS theme
ARG KEYCLOAK_THEME_REF
USER root
RUN apt-get update \
    && apt-get install -y --no-install-recommends git ca-certificates openjdk-21-jdk-headless \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /src
# BuildKit secret keeps the token out of image layers and build history.
# Pass it as: --secret id=keycloak_theme_token,env=KEYCLOAK_THEME_TOKEN
RUN --mount=type=secret,id=keycloak_theme_token,required=true \
    set -eu; \
    token="$(tr -d '\n' < /run/secrets/keycloak_theme_token)"; \
    if [ -z "$token" ]; then \
      echo "keycloak_theme_token secret is empty" >&2; \
      exit 1; \
    fi; \
    git init; \
    git remote add origin https://github.com/janus-iam/keycloak-theme.git; \
    auth="$(printf 'x-access-token:%s' "$token" | base64 -w0)"; \
    GIT_TERMINAL_PROMPT=0 git -c http.extraHeader="Authorization: Basic ${auth}" \
      fetch --depth 1 origin "${KEYCLOAK_THEME_REF}"; \
    git checkout --detach FETCH_HEAD; \
    actual="$(git rev-parse HEAD)"; \
    if [ "$actual" != "${KEYCLOAK_THEME_REF}" ]; then \
      echo "theme checkout ${actual} does not match KEYCLOAK_THEME_REF ${KEYCLOAK_THEME_REF}" >&2; \
      exit 1; \
    fi; \
    rm -rf .git; \
    bun install --frozen-lockfile; \
    bun run package; \
    set -- dist/janus-theme-*.jar; \
    if [ "$#" -ne 1 ] || [ ! -f "$1" ]; then \
      echo "theme package did not produce exactly one dist/janus-theme-<version>.jar" >&2; \
      exit 1; \
    fi; \
    cp "$1" /janus-theme.jar

FROM quay.io/keycloak/keycloak:${KEYCLOAK_VERSION} AS builder

# renovate: datasource=github-releases depName=janus-iam/keycloak-totp-admin-api
#ARG TOTP_ADMIN_API_VERSION=1.2.0

# renovate: datasource=github-releases depName=FortuneN/kete
ARG KETE_VERSION=2026.03.23.23.48

# ADD --chown=keycloak:keycloak --chmod=644 https://github.com/janus-iam/keycloak-totp-admin-api/releases/download/v${TOTP_ADMIN_API_VERSION}/keycloak-totp-admin-api-${TOTP_ADMIN_API_VERSION}.jar /opt/keycloak/providers/keycloak-totp-admin-api-${TOTP_ADMIN_API_VERSION}.jar

ADD --chown=keycloak:keycloak --chmod=644 https://github.com/FortuneN/kete/releases/download/${KETE_VERSION}/kete.jar /opt/keycloak/providers/kete.jar
COPY --from=theme --chown=keycloak:keycloak --chmod=644 /janus-theme.jar /opt/keycloak/providers/janus-theme.jar

# Build-time options passed only to `kc.sh build` are dropped when the container
# starts without `--optimized`. Keycloak then rebuilds with defaults, which
# turns these features back on. Keeping the same values in the image environment
# makes a normal start and an optimized start agree.
ENV KC_DB=postgres \
    KC_HEALTH_ENABLED=true \
    KC_METRICS_ENABLED=true \
    KC_TRACING_ENABLED=true \
    KC_SPI_EVENTS_LISTENER__KETE__ENABLED=true \
    KC_SPI_EVENTS_LISTENER__KETE__METRICS_ENABLED=true \
    KC_FEATURES_DISABLED=organization,workflows,impersonation,authorization,scripts,admin-fine-grained-authz,identity-brokering-api,twitter-broker,kerberos,jwt-authorization-grant,scim-api,ciba,step-up-authentication-saml,workflows,scripts,user-event-metrics,log-mdc

RUN /opt/keycloak/bin/kc.sh build

FROM quay.io/keycloak/keycloak:${KEYCLOAK_VERSION}
COPY --from=builder /opt/keycloak/ /opt/keycloak/

ENV KC_DB=postgres \
    KC_HEALTH_ENABLED=true \
    KC_METRICS_ENABLED=true \
    KC_TRACING_ENABLED=true \
    KC_SPI_EVENTS_LISTENER__KETE__ENABLED=true \
    KC_SPI_EVENTS_LISTENER__KETE__METRICS_ENABLED=true \
    KC_FEATURES_DISABLED=organization,workflows,impersonation,authorization,scripts,admin-fine-grained-authz,identity-brokering-api,twitter-broker,kerberos,jwt-authorization-grant,scim-api,ciba,step-up-authentication-saml,workflows,scripts,user-event-metrics,log-mdc

ENTRYPOINT ["/opt/keycloak/bin/kc.sh"]

# syntax=docker/dockerfile:1
# Worker image: the bridge runs the entrypoint on every action. This image adds the MariaDB
# client (talks to Azure Database for MySQL over TLS) and yq (scripts read values.yaml).
# bash, jq, np, curl and the CA bundle ship in the base.
FROM public.ecr.aws/nullplatform/scopes/worker-bridge:2.0.11

RUN apk add --no-cache mariadb-client yq-go

# --chown: np chmods the action script in place, so the tree must belong to the runtime uid.
COPY --chown=10001:10001 . /app/pkg
ENV NP_PACKAGE_NAME=azure-mysql \
    NP_SERVICE_PATH=/app/pkg/azure-mysql \
    NP_SCOPE_ENTRYPOINT=/app/pkg/azure-mysql/entrypoint/entrypoint

# Numeric so runAsNonRoot admission can verify it; worker-bridge 2.0.0+ ships this user and a writable HOME.
USER 10001:10001

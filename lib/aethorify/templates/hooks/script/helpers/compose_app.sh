#!/usr/bin/env bash
set -euo pipefail

# Purpose: Shared helpers to exec into this app's Compose service.
# Preconditions: Docker CLI; stack up (`docker compose up -d`) with this service running.
# Arguments: none (source from other scripts).
#
# Override service name with COMPOSE_APP_SERVICE when the directory name differs
# from the Compose service alias.

compose_app_root() {
  cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd
}

compose_app_service() {
  printf '%s' "${COMPOSE_APP_SERVICE:-$(basename "$(compose_app_root)")}"
}

# @return container id on stdout; exits non-zero when the service is not running
compose_app_container_id() {
  local service id
  service="$(compose_app_service)"
  id="$(docker ps -q --filter "label=com.docker.compose.service=${service}" | head -n1 || true)"
  if [[ -z "${id}" ]]; then
    printf 'No running Compose service "%s". Start the stack (docker compose up -d) and retry.\n' "${service}" >&2
    return 1
  fi
  printf '%s' "${id}"
}

# Derive test DATABASE_URL from the container's injected development URL.
compose_app_test_database_url() {
  local cid="$1"
  local url
  url="$(docker exec "${cid}" printenv DATABASE_URL)"
  if [[ -z "${url}" ]]; then
    printf 'Container has no DATABASE_URL; cannot derive the test database URL.\n' >&2
    return 1
  fi
  if [[ "${url}" != *_development ]]; then
    printf 'DATABASE_URL does not end with _development: %s\n' "${url}" >&2
    return 1
  fi
  printf '%s' "${url%_development}_test"
}

# @param $1 a DATABASE_URL set on the host
# @return the URL of its `_test` database when it names a `_development` one, the URL as it is otherwise
compose_app_test_url() {
  local url="$1"
  if [[ "${url}" == *_development ]]; then
    printf '%s' "${url%_development}_test"
  else
    printf '%s' "${url}"
  fi
}

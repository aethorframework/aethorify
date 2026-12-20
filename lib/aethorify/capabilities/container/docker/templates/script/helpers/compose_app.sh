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

# @return the ids of the running containers of the service, one per line (none when it is not running)
compose_app_container_ids() {
  docker ps -q --filter "label=com.docker.compose.service=$(compose_app_service)" || true
}

# More than one stack can run a service of this name (an aethor sandbox, a second workspace), so the
# container is the one that runs this checkout, not the first one listed.
#
# @return the id of the container that bind-mounts this checkout, on stdout; exits non-zero when none does
compose_app_container_id() {
  local id
  while IFS= read -r id; do
    if [[ -n "${id}" ]] && compose_app_mounts_checkout "${id}"; then
      printf '%s' "${id}"
      return 0
    fi
  done < <(compose_app_container_ids)
  printf 'No running Compose service "%s" that mounts this checkout. Start the stack (docker compose up -d) and retry.\n' \
    "$(compose_app_service)" >&2
  return 1
}

# @param $1 container id
# @return the host directories the container bind-mounts, one per line
compose_app_mount_sources() {
  docker inspect --format '{{range .Mounts}}{{if eq .Type "bind"}}{{println .Source}}{{end}}{{end}}' "$1"
}

# A container runs this checkout only when it bind-mounts it: a stack of another clone (an aethor
# sandbox, a second workspace) answers to the same service name but runs other code.
#
# @param $1 container id
# @return 0 when the container bind-mounts this checkout, non-zero otherwise
compose_app_mounts_checkout() {
  local source root
  root="$(cd "$(compose_app_root)" && pwd -P)"
  while IFS= read -r source; do
    [[ -n "${source}" && "$(cd "${source}" 2>/dev/null && pwd -P)" == "${root}" ]] && return 0
  done < <(compose_app_mount_sources "$1")
  return 1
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

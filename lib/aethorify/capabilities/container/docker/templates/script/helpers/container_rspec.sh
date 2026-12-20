#!/usr/bin/env bash
set -euo pipefail

# Purpose: Run RSpec inside the running Compose app service; without one, on the host against
#          the database in DATABASE_URL; with neither, skip with a notice (CI runs the suite).
#          A service that mounts another clone of the app counts as no service.
# Preconditions: either Docker with the app service up (`docker compose up -d`) bind-mounting this
#                checkout, or DATABASE_URL set on the host to a reachable PostgreSQL over TCP.
# Arguments: forwarded to `bundle exec rspec` (e.g. --fail-fast, spec paths).
#
# Env:
#   COVERAGE / COVERAGE_FILES — forwarded to RSpec (SimpleCov).
#   COMPOSE_APP_SERVICE — override Compose service alias (default: repo directory name).
#   DATABASE_URL — host fallback only: the database the specs use. A URL ending in
#                  `_development` is turned into its `_test` sibling, as in the container.
#   SKIP_DB_PREPARE=1 — skip `bin/rails db:prepare` before rspec.

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck source=compose_app.sh
source "${ROOT_DIR}/script/helpers/compose_app.sh"

cd "${ROOT_DIR}"

run_in_container() {
  local cid="$1" test_url
  shift
  test_url="$(compose_app_test_database_url "${cid}")"

  if [[ "${SKIP_DB_PREPARE:-0}" != "1" ]]; then
    docker exec -e RAILS_ENV=test -e "DATABASE_URL=${test_url}" "${cid}" ./bin/rails db:prepare
  fi

  exec docker exec \
    -e RAILS_ENV=test \
    -e "DATABASE_URL=${test_url}" \
    -e "COVERAGE=${COVERAGE:-}" \
    -e "COVERAGE_FILES=${COVERAGE_FILES:-}" \
    "${cid}" \
    bundle exec rspec "$@"
}

run_on_host() {
  local test_url
  test_url="$(compose_app_test_url "${DATABASE_URL}")"
  printf 'No running Compose service "%s": running RSpec on the host with DATABASE_URL.\n' "$(compose_app_service)" >&2

  export RAILS_ENV=test DATABASE_URL="${test_url}"
  if [[ "${SKIP_DB_PREPARE:-0}" != "1" ]]; then
    ./bin/rails db:prepare
  fi
  exec bundle exec rspec "$@"
}

# A service of this name that runs another clone of the app (an aethor sandbox, a second workspace)
# would not see the files of this checkout, so it counts as no service.
CID="$(compose_app_container_id 2>/dev/null || true)"
if [[ -z "${CID}" && -n "$(compose_app_container_ids)" ]]; then
  printf 'The running Compose service "%s" does not mount %s, so its specs would not run your changes.\n' \
    "$(compose_app_service)" "${ROOT_DIR}" >&2
fi

if [[ -n "${CID}" ]]; then
  run_in_container "${CID}" "$@"
elif [[ -n "${DATABASE_URL:-}" ]]; then
  run_on_host "$@"
else
  # No PostgreSQL to run against: skip rather than block the commit or push. CI (verify.yml)
  # runs the suite against a PostgreSQL service, so it stays the gate.
  cat >&2 <<MESSAGE
Skipping RSpec: no running Compose service "$(compose_app_service)" that mounts this checkout, and no DATABASE_URL.
CI runs the suite against PostgreSQL. To run it here:
  - start the stack that runs this checkout (the aethor workspace whose clone this is, or your own compose.yml), or
  - set DATABASE_URL to a PostgreSQL reachable over TCP, e.g.
    DATABASE_URL=postgres://user:password@localhost:5432/$(compose_app_service)_test
MESSAGE
  exit 0
fi

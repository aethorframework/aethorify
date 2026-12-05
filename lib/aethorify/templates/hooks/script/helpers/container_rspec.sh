#!/usr/bin/env bash
set -euo pipefail

# Purpose: Run RSpec inside the running Compose app service (not on the host).
# Preconditions: Docker engine; app service up (`docker compose up -d`); bind-mounted source.
# Arguments: forwarded to `bundle exec rspec` (e.g. --fail-fast, spec paths).
#
# Env:
#   COVERAGE / COVERAGE_FILES — forwarded into the container (SimpleCov).
#   COMPOSE_APP_SERVICE — override Compose service alias (default: repo directory name).
#   SKIP_DB_PREPARE=1 — skip `bin/rails db:prepare` before rspec.

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck source=compose_app.sh
source "${ROOT_DIR}/script/helpers/compose_app.sh"

cd "${ROOT_DIR}"

CID="$(compose_app_container_id)"
TEST_URL="$(compose_app_test_database_url "${CID}")"

if [[ "${SKIP_DB_PREPARE:-0}" != "1" ]]; then
  docker exec \
    -e RAILS_ENV=test \
    -e "DATABASE_URL=${TEST_URL}" \
    "${CID}" \
    ./bin/rails db:prepare
fi

exec docker exec \
  -e RAILS_ENV=test \
  -e "DATABASE_URL=${TEST_URL}" \
  -e "COVERAGE=${COVERAGE:-}" \
  -e "COVERAGE_FILES=${COVERAGE_FILES:-}" \
  "${CID}" \
  bundle exec rspec "$@"

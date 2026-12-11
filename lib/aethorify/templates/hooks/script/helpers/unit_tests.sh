#!/usr/bin/env bash
set -euo pipefail

# Purpose: Pre-commit unit-test gate for staged Ruby files.
# Preconditions: git repo; Docker; app Compose service running (`docker compose up -d`); invoked by lefthook.
# Arguments: staged Ruby file paths (lefthook {staged_files}).
#
# Flow:
#   1. Reject new app/*.rb files that lack a matching *_spec.rb (staged or on disk).
#   2. Map staged app/spec paths to existing specs; skip when none match.
#   3. Run those specs in-container via container_rspec.sh (--fail-fast + COVERAGE_FILES).

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "${ROOT_DIR}"

is_app()  { [[ "$1" =~ ^app/.+\.rb$ ]]; }
is_spec() { [[ "$1" =~ ^spec/.+_spec\.rb$ ]]; }

# Bases that Rails or `aethorify init` install without logic of their own (the logic of the Aethor
# ones lives in the aethorify gem, and its suite tests it): no companion spec needed.
is_exempt_app() {
  case "$1" in
    app/models/application_record.rb|\
    app/mailers/application_mailer.rb|\
    app/jobs/application_job.rb|\
    app/controllers/application_controller.rb|\
    app/contracts/application_contract.rb|\
    app/operations/application_operation.rb|\
    app/operations/application_organizer.rb|\
    app/blueprints/application_blueprint.rb)
      return 0
      ;;
    *)
      return 1
      ;;
  esac
}

app_to_spec() {
  echo "$1" | sed -e 's|^app/|spec/|' -e 's|\.rb$|_spec.rb|'
}

unique_lines() {
  if [[ "$#" -eq 0 ]]; then
    return 0
  fi
  printf '%s\n' "$@" | sort -u
}

# Fail when a newly added app file has no matching spec staged or on disk.
require_specs_for_new_app_files() {
  local added spec
  local staged_names
  local -a missing=()

  staged_names="$(git diff --cached --name-only)"

  while IFS= read -r added; do
    is_app "${added}" || continue
    is_exempt_app "${added}" && continue
    spec="$(app_to_spec "${added}")"
    if ! printf '%s\n' "${staged_names}" | grep -qxF "${spec}" && [[ ! -f "${spec}" ]]; then
      missing+=("  - ${added} -> ${spec}")
    fi
  done < <(git diff --cached --name-only --diff-filter=A)

  if [[ "${#missing[@]}" -gt 0 ]]; then
    printf 'Missing unit tests for new files:\n%s\n' "$(printf '%s\n' "${missing[@]}")"
    exit 1
  fi
}

# Single pass over staged paths -> specs to run + app files to measure.
collect_specs_and_coverage_targets() {
  local file spec line
  local -a raw_specs=()
  local -a raw_coverage=()

  specs=()
  coverage_files=()

  for file in "$@"; do
    if is_spec "${file}"; then
      [[ -f "${file}" ]] && raw_specs+=("${file}")
    elif is_app "${file}"; then
      is_exempt_app "${file}" && continue
      spec="$(app_to_spec "${file}")"
      if [[ -f "${spec}" ]]; then
        raw_specs+=("${spec}")
        raw_coverage+=("${file}")
      fi
    fi
  done

  if [[ "${#raw_specs[@]}" -gt 0 ]]; then
    while IFS= read -r line; do
      [[ -n "${line}" ]] && specs+=("${line}")
    done < <(unique_lines "${raw_specs[@]}")
  fi

  if [[ "${#raw_coverage[@]}" -gt 0 ]]; then
    while IFS= read -r line; do
      [[ -n "${line}" ]] && coverage_files+=("${line}")
    done < <(unique_lines "${raw_coverage[@]}")
  fi
}

run_specs() {
  if [[ "${#specs[@]}" -eq 0 ]]; then
    echo "No matching spec files for staged changes; skipping unit tests."
    return 0
  fi

  local coverage_env=""
  if [[ "${#coverage_files[@]}" -gt 0 ]]; then
    coverage_env="$(IFS=:; printf '%s' "${coverage_files[*]}")"
  fi

  COVERAGE_FILES="${coverage_env}" bash script/helpers/container_rspec.sh "${specs[@]}" --fail-fast
}

require_specs_for_new_app_files
collect_specs_and_coverage_targets "$@"
run_specs

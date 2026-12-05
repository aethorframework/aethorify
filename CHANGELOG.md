## [Unreleased]

## [0.1.0] - 2026-12-07

### Added

- `aethorify new NAME`: create a Rails API microservice. It runs `rails new` with `--api`, PostgreSQL and without Kamal, Thruster, Solid, Action Mailer, Action Cable, Action Mailbox and Action Text (Active Storage stays), checks the options against the installed Rails, offers to install Rails when missing, then runs `init`, `bundle install`, `lefthook install` and `rubocop --autocorrect-all`.
- `aethorify g COMMAND [ARGS]` (alias of `generate`): `resource` (Rails `scaffold`), `entity` (Rails `resource`), `page` (Rails `controller`) and `endpoint VERB PATH` add the Aethor layer to Rails' generators: a Blueprinter blueprint that renders JSON:API, Dry::Validation contracts (`app/contracts`), an rswag request spec and a controller that uses them, written by the `aethor:endpoint` and `aethor:page` generators. Any other generator goes to Rails as it is. `endpoint` documents its action in the existing request spec, adding only the missing operations and schemas. `-o` (`--operations`) makes `resource`, `entity` and `endpoint` also write one dry-operation class per action in `app/operations/`, with its spec in `spec/operations/`, and have the controller call them. Generated specs take their data from FactoryBot factories. Files written by the generators are corrected with RuboCop.
- `aethorify init`: turn a Rails API app into a microservice by applying six domains. Each one is idempotent (`--force` re-applies every domain, `--dry-run` previews, `-v` lists per-file status), and files marked `skip_existing` are never overwritten.
  - `scaffold`: `Dockerfile.dev` and `bin/docker-entrypoint.dev`, `docs/containers.md`, and the RSpec harness (`spec/spec_helper.rb`, `spec/rails_helper.rb`) with `rspec-rails` and `factory_bot_rails`. Test data comes from factories, not fixtures, and `spec/factory_bot_spec.rb` lints every factory and trait. The production `Dockerfile`, `bin/docker-entrypoint`, `.dockerignore` and `config/database.yml` are the ones Rails generates.
  - `ruby`: `mise.toml`, a Gemfile that reads the Ruby version from `.ruby-version`, and the production `Dockerfile` taking its Ruby version from a build argument instead of the default Rails writes. `.ruby-version` itself is never written.
  - `hooks`: `lefthook.yml`, RuboCop and Reek configuration, helper scripts to run RSpec inside the Compose app service, SimpleCov setup, and the quality gems (`brakeman`, `bundler-audit`, `lefthook`, `reek`, the `rubocop-*` set, `simplecov`, `vcr`, `webmock`).
  - `context`: `AGENTS.md`, `doc/standards.md`, `doc/architecture.md` and `doc/context.md` as starting points for agents and contributors, and `app/operations/application_operation.rb`, the base of the business operations, with the `dry-operation` gem (steps that stop at the first `Failure`, and `transaction` that rolls back on a `Failure`), plus `ApplicationOrganizer` and `OperationContext`: compose small operations into one transactional flow with `expects` and `promises` checked before and during the run.
  - `docs`: OpenAPI with `rswag-api` and `rswag-specs`, a RapiDoc home page, `swagger/v1/swagger.yaml`, the JSON:API conventions (`JsonApi` concern, which also renders the `Failure` of an operation as a 404 or 422, `ApplicationBlueprint`, `ApplicationContract`, `application/vnd.api+json`), the `blueprinter` and `dry-validation` gems, the `aethor:endpoint` and `aethor:page` generators in `lib/generators`, and the matching RuboCop, Reek and test-host adjustments (including `generators` in the directories that `autoload_lib` ignores, so eager loading does not try to load them).
  - `deploy`: GitHub Actions `verify.yml` (RuboCop, Reek and RSpec, plus Brakeman and bundler-audit unless another workflow already runs Brakeman) and `image.yml` (production image build and push to GHCR).
- `aethorify gems update`: `bundle update` within the current Gemfile constraints (newest patch and minor releases).
- `aethorify gems upgrade`: rewrite `~>` pins to the newest stable versions (majors included), then `bundle update`.
- `aethorify actions update`: move version-pinned GitHub Actions (`@vN.M.P`) to the newest release of the same major.
- `aethorify actions upgrade`: move GitHub Actions to the newest stable version, majors included (floating `@vN` to the newest major, `@vN.M.P` to the newest release). Soft-skips known-breaking bumps.
- Identity derivation (`--alias`) from the `…/{workspace}/{alias}` path layout.
- Command-line interface built on Thor, with `--dry-run`, `-v` and `--help` on every command.
- Maintainer tooling: `bin/bump` and `bin/release`.

### Notes

- The generated files are tool-neutral: they assume Docker Compose and GitHub Actions, and do not require any other CLI or platform.
- Aethorify builds on what Rails generates. It does not ship its own production `Dockerfile`, entrypoint, `.dockerignore`, `database.yml` or CI workflow for Rails, and relies on `DATABASE_URL` taking precedence over `config/database.yml`.
- `aethorify` runs from an installed gem without `bundle exec`, and does not load the Gemfile of the app it runs in.
- Generated Dockerfiles use a plain `bundle install`. Private-registry credentials are not injected.

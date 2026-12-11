# Workspace app standardization templates

Source of truth for **managed file** bodies applied by
`Aethorify::Standardize::Applicator`.

- Root constant: `Aethorify::Standardize::Templates::ROOT`
- Layout: capability subdirectories (`hooks/`, `ruby/`, `context/`, `docs/`, `deploy/`, `scaffold/`, …)
- `contract.yml` — shared SoT for `Standardize::Contract` (`hooks` files/gems + `ruby` pin/mise/Dockerfiles + `context` agent bootstrap files + `docs` OpenAPI/RapiDoc files/gems + `deploy` GitHub Actions L0/L1 workflows + `scaffold` container/RSpec files/gems)
- `hooks/` — Lefthook files + Rails `app/` helper scripts. `coverage.rb.tt` is named so tools that glob `lib/**/*.rb` (RuboCop, Reek, Zeitwerk) do not treat it as library code. RuboCop/Reek templates are `rubocop.yml` / `reek.yml` (no leading dot) so the gemspec `templates/**/*` glob packages them; destinations remain `.rubocop.yml` / `.reek.yml`.
- `context/` — ERB templates for `AGENTS.md` + `doc/{standards,architecture,context}.md` + `operations/{application_operation,application_organizer}.rb.tt` → `app/operations/` (thin subclasses of the gem's `Aethorify::Operation` and `Aethorify::Organizer`) (the `context` domain of `aethorify init`; skip_existing)
- `docs/` — RSwag + RapiDoc templates for the `docs` domain of `aethorify init` (skip_existing). `DocsController` subclasses `ActionController::Base` (API-only apps have no `http_basic_authenticate_with` / HTML views on `ApplicationController`). Ruby sources use `.tt` / `.erb` so tools that glob `lib/**/*.rb` (RuboCop, Reek, Zeitwerk) do not treat them as library code. Destinations remain `*.rb` / `index.html.erb`. Vendored `public/rapidoc/rapidoc-min.js` is RapiDoc 9.3.8.
- `deploy/` — GitHub Actions templates for the `deploy` domain of `aethorify init` (skip_existing). L0 `workflows/verify.yml.erb` (lint + RSpec, plus Brakeman and bundler-audit unless another workflow already runs Brakeman, as the `ci.yml` Rails generates does) and L1 `workflows/image.yml` (GHCR). Does not seed any runtime-platform deploy.
- `scaffold/` — container contract + RSpec harness for the `scaffold` domain of `aethorify init` (`Dockerfile.dev`, `bin/docker-entrypoint.dev`, `docs/containers.md.erb`, `spec/{spec,rails}_helper.rb.tt`, and `spec/factory_bot_spec.rb.tt`, which lints every factory). RSpec helpers use `.tt` so tools that glob `lib/**/*.rb` (RuboCop, Reek, Zeitwerk) do not treat them as library code.
- `ruby/` — `mise.toml` only; `.ruby-version` is never written; the app's own file stays the single source of the Ruby version
- File operations use a template key relative to this directory, or an absolute path
- `.erb` files are rendered with the applicator `vars` hash

Symlink operations do not use this tree; they point at an absolute SoT path
(for example an absolute path outside the app checkout).

# Capabilities

What `aethorify init` sets up in an app, one capability at a time, each with the adapter (the tool)
that provides it. `Aethorify::Capabilities::ADAPTERS` lists every adapter, grouped by capability
in the order `init` applies them, and `DEFAULTS` the default of each. An app chooses another adapter
than the default in `.aethorify.yml`. Each capability's README says what its adapter writes, adds and
patches.

| Capability | Default adapter | What it adds |
|---|---|---|
| [`container`](container/README.md) | `docker` | `Dockerfile.dev`, its entrypoint, the helpers that run the app and its specs in a container |
| [`ruby`](ruby/README.md) | `mise` | `mise.toml`; the Gemfile and Dockerfiles read `.ruby-version`, which is never written |
| [`quality`](quality/README.md) | `rspec_rubocop` | RSpec, RuboCop, Reek, SimpleCov, Brakeman, bundler-audit: config, spec helpers, gems |
| [`guides`](guides/README.md) | `agents` | `AGENTS.md`, `docs/architecture.md`, `docs/agents/standards.md`, `docs/workflows/`, the README |
| [`operations`](operations/README.md) | `dry_operation` | `ApplicationOperation`, `ApplicationOrganizer`, the aethorify gem |
| [`api`](api/README.md) | `json_api` | `ApplicationBlueprint`, `ApplicationContract`, `include Aethorify::JsonApi` |
| [`api_docs`](api_docs/README.md) | `rswag_scalar` (or `rswag_rapidoc`) | rswag, `swagger/v1/swagger.yaml`, the page of aethor-docs-engine at the root, with Scalar (or RapiDoc) |
| [`service`](service/README.md) | `aethor_yml` | `aethor.yml`, the manifest an Aethor orchestrator reads, with `spec.api` kept in step with the API versions |
| [`automation`](automation/README.md) | `lefthook_github_actions` | `lefthook.yml`, the `verify` (L0) and `image` (L1) workflows |

Each adapter is a directory, `<capability>/<adapter>/`, with its `adapter.yml` (files and gems),
`templates/` (what it writes) and `adapter.rb` (what needs code).
[`docs/workflows/adding-an-adapter.md`](../../../docs/workflows/adding-an-adapter.md) explains each part.

A file "written once" (`skip_existing`) is the app's after `init` writes it; `init` replaces it only
while it is a version an earlier aethorify wrote, or the one the installer of another gem wrote
(`upstream:`), and the app never changed it. A file that is "the gem's"
(`convention`) is kept as its template is now. Files that only work together (`together:`) are updated as
one: when the app changed some of them, `init` leaves them all and says so. Files an earlier aethorify wrote that
others now replace (`superseded:`) go when the app never changed them, and stay, whole and in place of their
replacement, when it changed one. When a template or an `adapter.yml` changes, run
`bundle exec rake file_history` so `init` still recognises the versions earlier releases wrote.

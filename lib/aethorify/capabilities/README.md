# Capabilities

What `aethorify init` sets up in an app, one capability at a time, each with the adapter (the tool)
that provides it. `Aethorify::Capabilities::DEFAULTS` lists the default adapter of each capability,
in the order `init` applies them.

| Capability | Default adapter | What it adds |
|---|---|---|
| `container` | `docker` | `Dockerfile.dev`, its entrypoint, the helpers that run the app and its specs in a container |
| `ruby` | `mise` | `mise.toml`; the Gemfile and Dockerfiles read `.ruby-version`, which is never written |
| `quality` | `rspec_rubocop` | RSpec, RuboCop, Reek, SimpleCov, Brakeman, bundler-audit: config, spec helpers, gems |
| `guides` | `agents` | `AGENTS.md`, `doc/{standards,architecture,context}.md`, the README |
| `operations` | `dry_operation` | `ApplicationOperation`, `ApplicationOrganizer`, the aethorify gem |
| `api` | `json_api` | `ApplicationBlueprint`, `ApplicationContract`, `include Aethorify::JsonApi` |
| `api_docs` | `rswag_rapidoc` | rswag, `swagger/v1/swagger.yaml`, the RapiDoc page at the root |
| `automation` | `lefthook_github_actions` | `lefthook.yml`, the `verify` (L0) and `image` (L1) workflows |

Each adapter lives in `<capability>/<adapter>/`:

- `adapter.yml`: its files (app `path`, `source` under `templates/`, `force`: `convention` is always
  written, `skip_existing` only once, `executable`) and its gems by Gemfile group, with the major
  each is capped at (`constraint`).
- `templates/`: what it writes. `.erb` files are rendered with the app's vars; Ruby sources end in
  `.tt` and dotfiles have no leading dot (`rubocop.yml`), so tools that glob `lib/**/*.rb` do not
  treat them as library code and the gemspec packages them.
- `adapter.rb`: the adapter class (`MANIFEST = Manifest.load(__dir__)`), with what needs code:
  patches of the app's own files, readiness checks, warnings. The patches live next to it.

When a template or an `adapter.yml` changes, run `bundle exec rake file_history` so `init` still
recognises the versions earlier releases wrote.

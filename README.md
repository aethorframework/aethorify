# Welcome to Aethorify

## What's Aethorify?

Aethorify turns a Rails app into an API microservice. It applies the conventions a service needs, and keeps them current:

- **Containers:** a development image and entrypoint, and the production `Dockerfile` that Rails generates, tied to `.ruby-version`. The database runs in its own container and is reached through `DATABASE_URL`.
- **Quality:** RuboCop, Reek, Brakeman, bundler-audit, SimpleCov and Lefthook hooks.
- **API documentation:** OpenAPI with `rswag` and an API reference home page ([aethor-docs-engine](https://github.com/aethorframework/docs-engine), Scalar or RapiDoc).
- **Context:** `AGENTS.md` and `docs/` (architecture, standards, workflows) for contributors and coding agents.
- **CI:** GitHub Actions to verify the code and publish the production image to GHCR.

Aethorify builds on Rails and does not replace it: `aethorify new` runs `rails new` with the options a service needs, and `aethorify init` only adds what Rails does not generate.

It works on one app at a time and needs no other tool. It is part of the [Aethor](https://aethorframework.org/) ecosystem, where the `aethor` gem can manage a set of such services, but an app aethorified on its own is a regular Rails API app.

## Getting Started

1. Install Aethorify at the command prompt if you haven't yet:

   ```bash
   $ gem install aethorify
   ```

   It requires Ruby 4.0 or later.

2. Create a new service:

   ```bash
   $ aethorify new billing
   ```

   where "billing" is the app name (lowercase letters and digits, 2 to 32 characters, starting with a letter). It needs Rails 8 (`~> 8.0`, the versions the templates are written for): it runs the newest Rails 8 installed even when a later major is installed too, and if none is, Aethorify offers to install the newest Rails 8. Run with `--dry-run` to see what it would do.

3. Change directory to `billing` and follow the generated `AGENTS.md` and `docs/agents/standards.md` to start developing your service.

To apply the conventions to an existing Rails app instead, run Aethorify from its root (it must have a `config/application.rb` and a `Gemfile`, and run Rails 8: `init` stops when `Gemfile.lock` resolves another major):

```bash
$ cd myapp
$ aethorify init --dry-run
$ aethorify init
```

Run `aethorify COMMAND help` (or `--help`, `-h`, `aethorify help COMMAND`) for the options of a command.

## Commands

| Command | What it does |
|---|---|
| `aethorify new NAME` | Creates a service: runs `rails new` with `--api`, PostgreSQL and without what a service does not own (see [What `new` does](#what-new-does)), then `init`, `actions upgrade` (every workflow, the ones Rails writes included, to the newest release of each action), `bundle install` (every gem pinned to the newest release it allows) and a RuboCop autocorrect pass. `-y` installs Rails without asking, and options after `--` go to `rails new` |
| `aethorify g COMMAND [ARGS]` | Generates code: `resource`, `entity`, `page` and `endpoint` run a Rails generator and add the Aethor layer (see [Generators](#generators)). Any other generator (`model`, `migration`, ...) goes to `bin/rails generate` as it is. Put the options of `aethorify` (`--dry-run`, `-v`) before the command, and the options of Rails after it |
| `aethorify init` | Applies the conventions the app is missing. `--force` re-applies all of them, and `--alias NAME` sets the app name used in the templates (default: the app directory name). `--dry-run --json` prints what it would change as one JSON document, for tools that read it: `{"version": 1, "adapters": [{"adapter": "container/docker", "status": "missing" or "present", "changes": [{"path": "...", "action": "update" or "remove"}]}], "warnings": [], "holds": [{"adapter": "...", "paths": [...], "changed": [...]}], "gaps": [{"adapter": "...", "path": "...", "missing": [...]}]}`. A hold is a group of files that only work together, left as they are because the app changed some of them; a gap is a file the app changed that lacks what the files `init` writes use |
| `aethorify gems update` | Updates gems to the newest patch and minor releases the Gemfile constraints allow (`bundle update`) |
| `aethorify gems upgrade` | Upgrades gems to the latest stable versions, majors included: rewrites `~>` pins, then runs `bundle update` |
| `aethorify actions update` | Moves version-pinned actions (`@vN.M.P`) in `.github/workflows` to the newest release of the same major. Floating `@vN` pins already follow their major |
| `aethorify actions upgrade` | Moves actions to the latest stable version, majors included: floating `@vN` pins to the newest major and `@vN.M.P` pins to the newest release. It warns and skips known-breaking bumps |

Every command accepts `--dry-run` to report without writing and `-v` (`--verbose`) for per-file status lines. SHA pins are never touched.

`aethorify actions upgrade` collapses a stack of Dependabot `github_actions` PRs into one local commit, and the deploy templates already track the same safe majors.

## What `new` does

`aethorify new` runs `rails new NAME` with these options, which you can extend after `--`:

| Option | Why |
|---|---|
| `--api` | A service exposes an API. It has no views or assets |
| `--database=postgresql` | PostgreSQL, running in its own container and reached through `DATABASE_URL` |
| `--skip-test` | Tests are written with RSpec, which `init` sets up |
| `--skip-rubocop` | `init` installs its own RuboCop configuration and the `rubocop-*` gems |
| `--skip-kamal`, `--skip-thruster` | Deployment and the HTTP proxy belong to the ecosystem, not to each service |
| `--skip-solid` | Cache, queue and cable are provided at the ecosystem level, not per service |
| `--skip-action-mailer`, `--skip-action-cable`, `--skip-action-mailbox`, `--skip-action-text` | Notifications and real-time channels are services of their own |
| `--skip-bundle` | Gems are installed once, after `init` edits the Gemfile |

Active Storage stays. The options are checked against the installed Rails, and `new` stops with a message if one does not exist in that version.

## What `init` adds

`init` applies nine capabilities, each with the adapter (the tool) that provides it. By default it only runs the ones whose files are missing or out of date, and it never overwrites a file marked `skip_existing` that you changed. A `skip_existing` file you never changed, one an earlier aethorify wrote, gets the current template (`spec/swagger_helper.rb` with its named schemas, for example), and a file the gem owns (`convention`, such as `lefthook.yml`) is kept as its template is now. It keeps what Rails generates and only adds what is missing, so a Rails 8 app is expected: the production `Dockerfile`, `bin/docker-entrypoint`, `.dockerignore`, `config/database.yml` and `.github/workflows/ci.yml` stay as Rails wrote them. `init -v` reports each one (`Standardizing quality/rspec_rubocop`, `Skipping api_docs/rswag_scalar (already present)`), and [lib/aethorify/capabilities/](lib/aethorify/capabilities/README.md) has a README for each.

| Capability | Adapter | What it adds |
|---|---|---|
| `container` | `docker` | `Dockerfile.dev`, `bin/docker-entrypoint.dev`, `docs/containers.md`, and scripts that run the app and its specs in the Compose app service (or on the host with `DATABASE_URL` when none runs) |
| `ruby` | `mise` | `mise.toml`, a Gemfile that reads the Ruby version from `.ruby-version`, and the production `Dockerfile` with the version Rails baked into `ARG RUBY_VERSION` removed so the build takes it from `.ruby-version`. It never writes `.ruby-version` |
| `quality` | `rspec_rubocop` | The RSpec harness (`rspec-rails`, and `factory_bot_rails` as the only source of test data, with a spec that lints every factory), RuboCop and Reek configuration, SimpleCov, and the quality gems (`brakeman`, `bundler-audit`, `reek`, `rubocop-*`, `vcr`, `webmock`) |
| `guides` | `agents` | `README.md` (in place of the stub Rails writes; a README you wrote is kept), `AGENTS.md`, `docs/architecture.md`, `docs/agents/standards.md`, `docs/workflows/` |
| `operations` | `dry_operation` | The `aethorify` gem in the Gemfile, and `app/operations/`: `ApplicationOperation < Aethorify::Operation`, the base class of operations built on [dry-operation](https://hanakai.org/learn/dry/dry-operation/), and `ApplicationOrganizer`, which includes `Aethorify::Organizer` to compose small operations with `expects` and `promises` when one grows too large |
| `api` | `json_api` | The JSON:API conventions: `Aethorify::JsonApi` included in `ApplicationController`, `ApplicationBlueprint < Aethorify::Blueprint` and `ApplicationContract` |
| `api_docs` | `rswag_scalar` (or `rswag_rapidoc`) | OpenAPI with `rswag-api` and `rswag-specs`, the API spec at `/api-docs`, and the home page at `/`: `aethor-docs-engine` drawing it with Scalar (RapiDoc with `rswag_rapidoc`) |
| `service` | `aethor_yml` | `aethor.yml`, the manifest that tells an Aethor orchestrator what the service is and needs ([schema](https://schema.aethorframework.org/service/v1.json)). It is written once, with the app's alias; `init` keeps its `spec.api` (the API versions, from `swagger/v*/swagger.yaml`) in step and reports what the schema rejects |
| `automation` | `lefthook_github_actions` | `lefthook.yml`, GitHub Actions `verify.yml` (RuboCop, Reek and RSpec, plus Brakeman and bundler-audit when no other workflow runs Brakeman) and `image.yml` (production image to GHCR). The actions of the workflows Rails generates (`ci.yml`) move to the majors these templates use |

The adapters in the table are the defaults. An app that wants another adapter of a capability names it in `.aethorify.yml`, at its root, and runs `aethorify init` again:

```yaml
adapters:
  api_docs: rswag_rapidoc
```

`init` then writes that adapter's files, replaces the ones the other adapter wrote and removes those the new one does not use, as long as you never changed them. It also takes out of the Gemfile the gems only the other adapter added, and undoes the edits it made to your files when it can; an edit it cannot undo stays, and `init` names the file. `aethorify g` writes what the adapters you chose need. A capability or an adapter that does not exist stops `init` with the names it accepts. Without `.aethorify.yml`, or without a capability in it, the default applies.

Like Rails, the gem stays in the app: `gem "aethorify"` gives the base classes the app's own classes inherit from (`Aethorify::Operation`, `Aethorify::Organizer`, `Aethorify::OperationContext`, `Aethorify::JsonApi`, `Aethorify::Blueprint`), registers the JSON:API media type, and brings its generators and the gems they rely on (dry-operation, dry-validation, Blueprinter). A new aethorify fixes them with `bundle update aethorify`. An app that an older aethorify set up has copies of those files: `init` removes the copies the app never changed and the generators, and keeps a copy you changed, which goes on working.

When `init` adds gems, it runs `bundle install` so each one resolves to its newest release inside the range aethorify is tested with, then pins it in the Gemfile to the minor it got and installs again to record the pin in `Gemfile.lock`. Gems that aethorify's configuration, templates or generated code depend on (RuboCop and its plugins, Reek, RSpec, FactoryBot, rswag, Blueprinter, dry-rb, SimpleCov) are capped at a major (`gem "rubocop", "~> 1.0"` becomes `"~> 1.93"`); tools aethorify only runs (Brakeman, bundler-audit, Lefthook, VCR, WebMock) have no cap. A version you set yourself, or a `git:` or `path:` source, is left alone. `aethorify new` pins the gems Rails wrote the same way (`gem "pg", "~> 1.1"` becomes `"~> 1.7"`), so a new app starts with the Gemfile `aethorify gems upgrade` would leave; `init` on an existing app leaves those lines alone. From then on the versions are yours: `aethorify gems update` moves them within their pins and `aethorify gems upgrade` moves the pins. Brakeman and bundler-audit run on `pre-push` and in CI.

## Generators

`aethorify g` keeps what Rails generates and adds the layer a service needs: a [Blueprinter](https://github.com/procore-oss/blueprinter) blueprint that renders [JSON:API](https://jsonapi.org/format/), [Dry::Validation](https://dry-rb.org/gems/dry-validation/) contracts that validate the request body, an rswag spec that documents the endpoint, and a controller that uses them. Errors are JSON:API errors (404, 422 and 500). The model must exist for `endpoint`. Every endpoint belongs to an API version, in its path: `/v1/orders`, `V1::OrdersController` in `app/controllers/v1/`, `namespace :v1` in `config/routes.rb` and `spec/requests/v1/`. The blueprint, the contracts, the operations and the model are shared by every version.

| Command | Runs in Rails | Aethor layer |
|---|---|---|
| `aethorify g resource Group name:string` | `model` | A blueprint, create and update contracts, the full rswag spec, and a controller with the five actions: `index`, `show`, `create`, `update` and `destroy`, routed under `/v1/groups` |
| `aethorify g entity Order total:decimal group:references` | `model` | A blueprint. Add `--actions index show` to also get those actions, their contracts, the spec and the routes |
| `aethorify g page Health show` | `controller` (as `v1/health`) | An rswag spec with one request per action. For controllers without a model |
| `aethorify g endpoint post orders` | none | One action of an existing model: `get orders` is `index`, `get orders/:id` is `show`, `post orders` is `create`, `patch orders/:id` (or `put`) is `update` and `delete orders/:id` is `destroy`. It adds the action, its contract and its route, and documents it in the request spec of the resource: it adds the operation (and the schemas it needs) to the spec that exists, or writes the spec, and never changes what is already there. Run `bin/rails db:migrate` first so the generator sees the columns |

`--api-version v2` writes the controller, the route and the request spec of another version (`v1` by default). `spec/swagger_helper.rb` gives each folder of `spec/requests/` (`v1/`, `v2/`...) its OpenAPI document, `swagger/v2/swagger.yaml`, so the first spec of `v2` adds the version and `rake rswag:specs:swaggerize` writes its document. In an app whose `swagger_helper.rb` predates this, the generator writes `openapi_spec: "v2/swagger.yaml"` in the spec and warns while `config.openapi_specs` lacks that entry. An app that routes `resources :orders` outside a version keeps working, but `aethorify g` no longer extends that route: it adds the endpoint to `/v1`.

Add `-o` (`--operations`) to `resource`, `entity` or `endpoint` to put the logic in operations. The generator writes one [dry-operation](https://hanakai.org/learn/dry/dry-operation/) class per action in `app/operations/<plural>/` (`Orders::Create`, ...), and a spec for each one in `spec/operations/<plural>/`, and the controller renders their result with `render_result`: a `Failure(:not_found)` becomes a 404 and a `Failure([:invalid, errors])` a 422. The operations and their specs are starting points: put the business logic in them and extend the specs with it. It needs `app/operations/application_operation.rb`, which `init` installs. Without `-o`, the controller calls the model directly.

```bash
aethorify g resource Order total:integer -o
```

Generated specs take their data from [FactoryBot](https://github.com/thoughtbot/factory_bot) factories, never from fixtures: Rails writes a factory with each model, and `spec/factory_bot_spec.rb` checks that every factory creates a valid record.

The generators give every operation an `operationId` and declare the schemas of each resource by name in `spec/openapi/<plural>.rb`, so SDKs built from the document get named types. To refresh `swagger/v1/swagger.yaml` after generating, run `bundle exec rake rswag:specs:swaggerize`; the `Verify` workflow fails when it is out of date. Generated files go through `rubocop --autocorrect-all`. `--dry-run` shows what would be written. The generators come with the gem, like Rails' own: with `aethorify` in the Gemfile they also work as `bin/rails g aethor:endpoint` and `bin/rails g aethor:page`. To change what they write, copy a template from the gem's `lib/generators/aethor/endpoint/templates/` to `lib/templates/aethor/endpoint/` in your app; templates read the generator's `plan` (`plan.names`, `plan.fields`, `plan.layout`). `aethorify g scaffold` and `aethorify g controller` are plain Rails generators; `resource` and `page` are the Aethor commands that replace them.

The app name and the Compose network name used in the templates come from the directory layout `…/{workspace}/{alias}`: the app directory and its parent.

## Contributing

We encourage you to contribute to Aethorify. Please check out [CONTRIBUTING.md](CONTRIBUTING.md) for guidelines about how to proceed. Contributions are made under the [Contributor License Agreement](CLA.md).

Trying to report a possible security vulnerability? Please follow the instructions in [CONTRIBUTING.md](CONTRIBUTING.md#reporting-security-issues).

Everyone interacting in Aethorify's codebase and issue trackers is expected to follow the [Code of Conduct](CODE_OF_CONDUCT.md).

## License

Licensed under the [Apache License 2.0](LICENSE.txt).

"Aethor", "Aethor Framework", "Aethorify" and the Aethor logo are trademarks of Aethor Framework and are not covered by the code license; see [TRADEMARKS.md](TRADEMARKS.md) and [NOTICE](NOTICE).

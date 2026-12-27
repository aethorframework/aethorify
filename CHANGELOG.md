## [Unreleased]

## [0.10.1] - 2026-12-27

### Fixed

- `init` says, on every run, when it keeps `bin/docker-entrypoint.dev` because a `Dockerfile.dev` the app changed
  still starts it, and how to let it go (point the `ENTRYPOINT` at `/rails/bin/entrypoint.dev` and run `init`
  again). It kept the script silently.

## [0.10.0] - 2026-12-27

### Changed

- The development image's start script is `bin/entrypoint.dev`, in place of `bin/docker-entrypoint.dev`;
  `Dockerfile.dev` stays as it is and starts the new path. The `aethor.yml` schema accepts `spec.build.file` and
  `spec.build.target`, and keeps `spec.build.dockerfile` as deprecated.

### Migration

An app set up by 0.9.0 or earlier starts `bin/docker-entrypoint.dev`. `init` removes it, writes
`bin/entrypoint.dev` and updates `Dockerfile.dev` while the app never changed that file. When it changed it, `init`
keeps the earlier script while `Dockerfile.dev` still starts it; point `Dockerfile.dev` at `bin/entrypoint.dev`
and the next `init` removes it. `aethor migrate` renames `spec.build.dockerfile` of the app's `aethor.yml`.

## [0.9.0] - 2026-12-25

### Changed

- The API reference page at the root of the app is [aethor-docs-engine](https://github.com/aethorframework/docs-engine), a gem the app mounts, instead of files `init` copied into it. `api_docs` adds the gem (`~> 0.1.1`), mounts it last in `config/routes.rb` (at `/`, or at `/docs` when the app has its own root, which `init` says), and writes `config/initializers/aethor_docs.rb` and `spec/requests/docs_spec.rb`. The page is the one it was: Scalar with the Aethor brand, one document per API version with a selector, the same access by environment (`DOCS_BASIC_AUTH_USER` and `DOCS_BASIC_AUTH_PASSWORD` in staging, 404 in production), nothing loaded from another host. A new viewer or brand now reaches the app with a `bundle update aethor-docs-engine`.
- `rswag_rapidoc` is the same files with `config.viewer = :rapidoc`. The RapiDoc page now has the version selector and the Aethor brand too.
- aethorify no longer ships the viewers' bundles and fonts (about 5.5 MB), and `THIRD_PARTY_LICENSES.md` goes with them: the engine and `aethor-design-system` ship them, with their licences.

### Migration

An app set up by 0.8.0 or earlier has the page in its own tree. `init` moves it to the engine:

- It removes each file of the old page the app never changed: `app/controllers/docs_controller.rb`, `app/views/docs/index.html.erb`, `app/lib/openapi_documents.rb` (`app/lib/api_reference.rb` before 0.7.2), their specs, and `public/scalar/`, `public/aethor/` and `public/rapidoc/rapidoc-min.js`.
- It replaces `root "docs#index"` with the engine's mount.
- When the app changed the controller, the view, the documents class or their specs, `init` keeps all of them, the files under `public/` they load and the root, does not mount the engine nor write its initializer and request spec, and says so on every run (`init --dry-run --json` lists them under `holds`). To move to the engine, delete those files and `root "docs#index"`, and run `aethorify init` again; a page of your own goes in `app/views/aethor_docs/pages/show.html.erb`.
- The excludes `init` added for `DocsController` to `.reek.yml` and `.rubocop.yml` stay; delete them once the controller is gone.

## [0.8.0] - 2026-12-21

### Added

- `init` says when it keeps a file the app changed that lacks what the files it writes use: a `spec/swagger_helper.rb` without `OpenapiComponents`, a `config/initializers/rswag_api.rb` without `swagger_filter`, a `spec/rails_helper.rb` without `SpecCoverage`. The warning names what is missing and how to take the current template, on every run. `init --dry-run --json` lists those files under `gaps` (the document stays at version 1).

### Fixed

- `init` replaces the files the installers of rswag and RSpec write (`config/initializers/rswag_api.rb`, `spec/swagger_helper.rb`, `spec/rails_helper.rb`, `spec/spec_helper.rb`) when the app never changed them. It used to keep them, since the app had them before `init` ran, so an app that had run `rails g rswag:install` never got the workspace's name and description in its OpenAPI document, nor one document per API version, and nothing said so. They are compared by their code, so an app that only reformatted them (`rubocop -a`) or edited their comments still gets the current template, and the comments it added to them go.

### Changed

- The `spec/controllers/docs_controller_spec.rb` that `init` writes names its example service `Cart & Co`. `init` updates the file in an app that never changed it.

## [0.7.2] - 2026-12-20

### Fixed

- The API docs page failed with `uninitialized constant ApiReference` in an app whose inflections declare the acronym `API` (`inflect.acronym("API")`): Zeitwerk then expects `api_reference.rb` to define `APIReference`. The class is now `OpenapiDocuments` (`app/lib/openapi_documents.rb`), a name no acronym touches. `init` removes the old `app/lib/api_reference.rb` and its spec when the app never changed them. When the app changed a docs file, `init` leaves the group alone as before, and keeps the old class and spec with it, since the files it keeps still call them. When the app changed only the old class or its spec, `init` leaves the group alone and names that file.

## [0.7.1] - 2026-12-20

### Changed

- The warning about a group of files `init` leaves alone is easier to read: it opens with what happened and what to do, then lists the files one to a line (`- app/views/docs/index.html.erb`), instead of one sentence that began with five paths. With `aethor-cli-kit` 0.1.1 the lines wrap under their own text.

### Fixed

- `script/helpers/container_rspec.sh` (the pre-commit and pre-push test hooks) only runs the specs in a Compose service that bind-mounts the checkout it is in. A service of the same name that runs another clone of the app (an aethor sandbox, a second workspace) used to answer, and the specs failed with `cannot load such file` for every file the checkout had and the clone did not. Now the script says which service does not mount the checkout and goes on as without a service: the host with `DATABASE_URL`, or the skip notice.

## [0.7.0] - 2026-12-20

### Added

- `init --dry-run --json` has a `holds` list (the document stays at version 1): each group of files that only work together that `init` leaves as they are because the app changed some of them, with the adapter, all its files (`paths`) and the ones the app changed (`changed`). Until now it was only a warning, so a tool that read the document could not tell an app whose API docs page never updates from one that is up to date. `aethor doctor` reads it.

## [0.6.0] - 2026-12-19

### Changed

- Each command has a help page with what it does and examples (`init`, `new`, `generate`, `actions update`, `actions upgrade`, `gems update`, `gems upgrade`, `help`), and its options are listed as they are typed (`-a, --alias NAME`, `--dry-run`), without Thor's `[--no-x], [--skip-x]` forms. The texts of the options are shorter.
- Every command has a help page in the layout of `aethor`: `aethorify init help`, `aethorify init --help` and `aethorify help init` show the same page, and so do `aethorify actions update help`, `aethorify help gems upgrade` and `aethorify gems help` for the commands of a group (the commands of the group are listed with what is typed, `gems update`). On a terminal the titles are in violet, the examples and options in bold and the option descriptions in grey. `aethorify init help` used to stop with an error.
- The mark shows the wordmark and the version in one line (`A E T H O R I F Y · 0.6.0`), with the usage and the options one row higher, and `More at https://aethorframework.org/` on the last row of the mark.
- `aethorify -v` and `aethorify --version` print only the version (`0.6.0`), with no logo. `aethorify --help` has the layout of `aethor help`: the Aethor mark with the wordmark and the version, the usage and the global options beside it on a wide terminal, the section titles in violet, the commands in bold and their descriptions in grey. The commands that act on an application (`init`, `new`, `generate`, `help`) are under `Applications:` (it was `Commands:`); the flags `-h, --help` and `-v, --version` still work but are no longer listed; the verbs of `actions` and `gems` are listed in a section each (`Actions:`, `Gems:`), labelled with what is typed (`actions update`) instead of nested under `Domain Commands:`; the footer line is gone; and the descriptions of the commands are shorter. Without color the text has the same layout.
- **Breaking (output):** the status lines (`ok`, `warn`, `error`, `run`, `skip`) take the layout of every Aethor tool: the status word right-aligned in a column of twelve, then two spaces and the message (`          ok  Updated Dockerfile.dev`; they were `ok     Updated Dockerfile.dev`). A script that reads those lines has to read the new layout. `--json` is unchanged.
- The command takes its terminal identity from the new runtime dependency `aethor-cli-kit`, shared with `aethor`. On a terminal, `aethorify` and `aethorify --help` draw the Aethor mark with the wordmark, the version and the summary beside it; the status word is bold and takes the palette of the brand; and the activity indicator of a quiet step is the amber bolt with the seconds elapsed. In a pipe, with `NO_COLOR` or `TERM=dumb`, there is no color or logo.

## [0.5.1] - 2026-12-17

### Changed

- The schema `init` checks `aethor.yml` against is `service/v1.json` v1.2.0: it accepts `metadata.displayName` (1 to 80 characters), how people name the service, which v1.1.0 rejected.

### Fixed

- `init` no longer leaves the API docs page half updated. The controller, the view, `ApiReference` and their specs only work together, and `init` updated each one the app never changed on its own: an app whose `DocsController` it kept got a view that reads `@api_title`, which that controller does not set, and an empty page title. An adapter now lists such files under `together:` in its `adapter.yml`. When the app changed some of them, `init` leaves them all as they are, keeps the files of the capability's other adapter they may still load (switching between `rswag_scalar` and `rswag_rapidoc`), and says, on every run, which file holds them back and how to take the current templates (delete them and run `init` again).

## [0.5.0] - 2026-12-16

### Added

- The `service` capability, with the `aethor_yml` adapter: `init` writes `aethor.yml` at the root of the app, the manifest that tells an Aethor orchestrator what the service is and needs (`apiVersion: aethorframework.org/v1`, `kind: Service`, `metadata.name` = the app alias, `spec.runtime: rails`; the rest has defaults). The file is written once and is then the operator's, except `spec.api`: `init` lists `swagger/v*/swagger.yaml` and writes `spec.api.versions` (one `name` and `openapi` path each, oldest first) and `spec.api.openapi` (the newest), editing only those two keys as text so the rest of the file and its comments stay. A `v2` that appears makes the next `init` update it. `init` also reports what the schema rejects in the file; the schema is the copy of `service/v1.json` (v1.1.0) that the gem ships, and `json_schemer` is a new runtime dependency.
- `aethorify init --dry-run --json` prints what `init` would change as one JSON document (`version`, `adapters` with `status` `missing` or `present` and their `changes`, `warnings`) and nothing else, so a tool can ask an app what it is missing. `--json` without `--dry-run` is an error.

## [0.4.0] - 2026-12-14

### Changed

- **Breaking:** the endpoints `aethorify g` and `aethor:endpoint` write belong to an API version, in their path. `aethorify g resource Order` now writes `V1::OrdersController` in `app/controllers/v1/`, routes it in `namespace :v1` of `config/routes.rb` (`/v1/orders`) and writes its request spec in `spec/requests/v1/`. `--api-version v2` picks another version; a request spec of a version other than `v1` says `openapi_spec: "v2/swagger.yaml"`, and the generator warns when `spec/swagger_helper.rb` does not declare that document. The blueprint, the contracts, the operations and the model stay unversioned: every version shares them. `aethorify g page Health` asks Rails for `v1/health`, so the controller is `V1::HealthController`. Routes are found and extended inside their `namespace` block, so the same resource can be routed in several versions, and a resource in a namespace (`Admin::Order`) is routed in it (`/v1/admin/orders`), which it was not. An app with unversioned routes keeps working: `aethorify g` adds new endpoints to `/v1` and does not extend a `resources` line outside a namespace.
- `aethorify g resource` and `entity` run Rails' `model` generator, not `scaffold` and `resource`: Rails no longer writes a controller, a route or a routing spec of its own, which would sit next to the versioned ones. `resource` no longer passes `--replace-controller`: a controller that already exists gets the missing actions and is not rewritten.
- The guides `agents` adapter writes the agent and team docs of an app under `docs/`, next to `docs/containers.md`, and not under `doc/`: `docs/architecture.md`, `docs/agents/standards.md` (was `doc/standards.md`) and `docs/workflows/` (new: an index and one procedure each for adding an endpoint, finishing a task and updating dependencies). `AGENTS.md` is now an index with what to read before each kind of work, and `README.md` links the new paths. `doc/context.md` is gone: it was a sprint tracker that went stale, and its documentation-sync checklist is now `docs/workflows/finishing-a-task.md`. `init` removes the `doc/` files an app never changed. One it changed stays, and `init` warns with where its content goes.

### Added

- `spec/swagger_helper.rb` derives the API versions from the folders of `spec/requests/` (`API_VERSIONS`, `v1` from the start) and declares one OpenAPI document per version, `swagger/<version>/swagger.yaml`, alike but for `info.version`. Each request spec goes into the document of its folder (`define_derived_metadata`), so the first spec `aethorify g ... --api-version v2` writes adds `v2`, and `rake rswag:specs:swaggerize` writes its document with no edit of `swagger_helper.rb`. Each document is titled with its version (`orders API V2`); the reference page names the service without it. In an app whose `swagger_helper.rb` has no `API_VERSIONS`, the generator still names the document in the spec (`openapi_spec: "v2/swagger.yaml"`) and warns while it is missing.
- The API reference page of `rswag_scalar` lists the API versions: it finds `swagger/v*/swagger.yaml`, opens the newest one and, with more than one version, shows Scalar's selector at the top of the sidebar (`/#v1`, `/#v2`). A service with one version looks as before. The versions come from the new `app/lib/api_reference.rb`; `DocsController::DOCUMENT` is gone. The name at the top of the sidebar and the page `<title>` come from the newest version's document without the version its title ends with (`orders API V2` is `orders API`), so they do not change, nor name the wrong version, when the reader picks another one. In the credit at the foot, only "Aethor" is a link, underlined on hover as "Scalar" is. The `rswag_rapidoc` page still opens `v1` only.
- `docs/workflows/adding-an-api-version.md` in new apps: how to publish `v2` (its OpenAPI document, what is shared, how to retire a version), and §6.0 of `docs/agents/standards.md`, which sets the versioning rule.
- Inside an Aethor workspace, the API docs show the name and description the workspace declares for the service. When `AETHOR_SERVICE_DISPLAY_NAME` or `AETHOR_SERVICE_DESCRIPTION` is set (Aethor injects them from `.aethor/workspace.yml`), `DocsController` uses the name for the page `<title>` and a `swagger_filter` in `config/initializers/rswag_api.rb` replaces `info.title` and `info.description` of the served OpenAPI document. Without the variables the document is served as written.

## [0.3.1] - 2026-12-13

### Fixed

- `script/helpers/container_rspec.sh` no longer passes the container id to RSpec when it runs the suite in the Compose service: `bundle exec rspec <id> --fail-fast` failed with `cannot load such file -- /rails/<id>`, so the `tests` command of the `pre-push` hook always failed.
- The `brakeman` command of `lefthook.yml` runs with `--no-pager`. Lefthook gives commands a PTY, Brakeman opened `less` on its report and `git push` waited for a key until GitHub closed the connection. `init` updates both files in an app that never changed them.

## [0.3.0] - 2026-12-13

### Changed

- The `api_docs` capability renders the API with [Scalar](https://scalar.com/) in place of RapiDoc. Its adapter is `api_docs/rswag_scalar` (was `api_docs/rswag_rapidoc`): rswag still generates `swagger/v1/swagger.yaml`, and the page at `/` loads `public/scalar/standalone.js` (Scalar API Reference 1.88.0, vendored, nothing from a CDN) with telemetry, developer tools and the AI agent turned off, and the Aethor look and feel: the palette, the Exo 2 typeface (SIL OFL 1.1) and the crystal mark of aethorframework.org, in light and dark mode (`public/aethor/`: `brand.css`, `aethor-logo.svg`, `fonts/`, which any viewer can use; `public/scalar/aethor.css` and `aethor.js` put them on Scalar). Exo 2 is the typeface of the whole page (code keeps its monospace), and the page hides Scalar's "Open API Client" button. Try it sends requests straight to the API, through no proxy (`proxyUrl` is empty). The sidebar shows the floating crystal of the site, which links to it ("Powered by Aethor" on hover), the app's name, the title of its OpenAPI document, which `DocsController` reads from `swagger/v1/swagger.yaml` (also the page's `<title>`), and "Powered by Aethor · Scalar" at its foot, a link to each. `spec/swagger_helper.rb` and `swagger/v1/swagger.yaml` get an `info.description`, shown under the title. An app set up by an earlier aethorify gets the Scalar page, its controller spec and the updated guides (`doc/context.md`, `doc/standards.md`...) when it never changed them, and `init` removes `public/rapidoc/rapidoc-min.js` when it is the copy `init` wrote. A changed copy stays. `init -v` reports `Standardizing api_docs/rswag_scalar`. The guides (`AGENTS.md`, `doc/*.md`, the README) name the API reference page without naming its viewer.

### Added

- An app chooses the adapter of a capability in `.aethorify.yml` (`adapters: { api_docs: rswag_rapidoc }`); without it, or without that capability, `init` applies the default. RapiDoc stays available as `api_docs/rswag_rapidoc`. When an app switches adapter, `init` writes the new adapter's files in place of the other's and removes the files the new one does not write, when the app never changed them. A capability or an adapter that does not exist stops `init` with the names it accepts. When the app still has one of the other adapter's files as `init` wrote it, `init` also removes the gems only that adapter added and undoes its edits of the app's files that can be undone (a patch that extends `Aethorify::Capabilities::Revertible`); it warns about the ones that stay. `aethor:endpoint` writes the parts of the adapters the app chose, not only the defaults'.
- An `adapter.yml` says `default: true` for the adapter a capability uses by default, and an adapter can `extends:` another of its capability and list only the files that differ (`omit:` drops one). `Aethorify::Capabilities::ADAPTERS` lists every adapter; `DEFAULTS` is now derived from it.

## [0.2.1] - 2026-12-12

### Added

- `Aethorify::Operation#all_records(model)` returns `Success(model.all)`, as `find_record` does for one record. The `index` operation `aethor:endpoint -o` writes uses it: `step(all_records(Order))`.

### Changed

- `aethorify -v` and `aethorify --version` print the version; the hidden `aethorify version` command is gone. After a command, `-v` is still `--verbose` (`aethorify init -v`).
- `init` sets up an app one capability at a time, each through the adapter that provides it, in place of its six domains: `container/docker`, `ruby/mise`, `quality/rspec_rubocop`, `guides/agents`, `operations/dry_operation`, `api/json_api`, `api_docs/rswag_rapidoc` and `automation/lefthook_github_actions`. It writes the same files; `init -v` reports `Standardizing quality/rspec_rubocop` and `Skipping api_docs/rswag_rapidoc (already present)`. Each adapter lives in `lib/aethorify/capabilities/<capability>/<adapter>/`, and `aethor:endpoint` asks the adapters what to write. The hint to run `bundle exec lefthook install -f` shows only when `lefthook.yml` or the Gemfile changed. `doc/standards.md`, `DocsController` and the `verify` and `image` workflows name the capability and its `adapter.yml` instead of the old domains and `templates/contract.yml`; `init` updates them in an app that never changed them.

### Fixed

- `init` updates the files it writes only once (`skip_existing`) when the app never changed them. A file that is one of the versions an earlier aethorify wrote, rendered with the app's name, gets the current template; a file you changed stays. An app set up before 0.2.0 now gets `spec/swagger_helper.rb` with the named schemas (`OpenapiComponents`) and the OpenAPI 3.0.3 `swagger/v1/swagger.yaml`, which `init --force` used to keep. `init` without `--force` also runs a capability that has such a file. The versions come from the git history of the templates, in `lib/aethorify/apply/file_history.yml` (`rake file_history`), which also lists the copies `init` removes because they moved into the gem.
- The code `aethorify g resource|entity|endpoint` writes passes Reek. The blueprint, the contracts and the operations come with a comment that describes them, and the model and the controller, which Rails writes without one, get one when they have none (IrresponsibleModule). The `index` operation no longer reads like a function that ignores its object (UtilityFunction). An app that customized the templates in `lib/templates/aethor/endpoint/` keeps its own.
- `init` without `--force` runs a capability whose edits of the app's own files are missing, not only one whose files are. An app with its own `ApplicationBlueprint` and `ApplicationContract` but an `ApplicationController` without `include Aethorify::JsonApi` gets the include. An untouched `verify.yml` from an earlier aethorify is recognised and updated: its versions are now rendered with the vars the workflow templates get (`security`).
- `init` without `--force` updates the files the gem owns (`convention`: `lefthook.yml`, the `script/helpers/` scripts, `bin/docker-entrypoint.dev`) when they differ from the current template. An app set up by 0.1.x kept its old `script/helpers/unit_tests.sh`, because `init` only checked that the file was there.

## [0.2.0] - 2026-12-11

### Changed

- The gem stays in the app, as Rails does: `init` adds `gem "aethorify"` to the Gemfile instead of copying code into the app. The generators (`aethor:endpoint`, `aethor:page`) live in the gem's `lib/generators/`, and the logic of the base classes in `Aethorify::Operation`, `Aethorify::Organizer`, `Aethorify::OperationContext`, `Aethorify::JsonApi` and `Aethorify::Blueprint`, tested in the gem's suite. The app keeps thin bases to extend: `ApplicationOperation < Aethorify::Operation`, `ApplicationOrganizer < ApplicationOperation` with `include Aethorify::Organizer`, `ApplicationBlueprint < Aethorify::Blueprint`, and `ApplicationController` includes `Aethorify::JsonApi`. A Railtie registers the JSON:API media type, the test encoder and the Dry::Validation monads extension, in place of `config/initializers/json_api.rb`. dry-operation, dry-validation and Blueprinter are dependencies of the gem and no longer lines `init` adds. `aethorify g resource|entity|page|endpoint` needs the gem in the Gemfile. Generator templates are overridden in `lib/templates/aethor/endpoint/` and read the generator's `plan`. The pre-commit companion-spec rule exempts the thin bases.
- `init` on an app an older aethorify set up removes the copies that now live in the gem: the generators always, and the base classes, the JsonApi concern, the initializer and their specs when they are a version `init` wrote (by SHA-256). A copy you changed stays and keeps working; an `OperationContext` copy stays while a changed `ApplicationOrganizer` uses it, and `include JsonApi` becomes `include Aethorify::JsonApi` once the concern copy is gone. Customized generator templates under `lib/generators/aethor/` are no longer used: move them to `lib/templates/aethor/endpoint/` and read `plan`.
- The `aethorify` command loads `aethorify/command_line`; `require "aethorify"` loads only the runtime classes and the Railtie.

### Fixed

- `init` no longer puts gems inside a nested block of the Gemfile. A new gem is sorted among the direct entries of its section, and a block (`source "..." do`, `platforms ... do`) counts as one entry, sorted by its first gem, so `dry-operation` goes in front of a `source "https://rubygems.pkg.github.com/acme" do` block instead of inside it, where Bundler would look for it in that source. Lines that open a block with a quoted argument are now counted as blocks too.
- The gem installs on any Ruby 4 (`required_ruby_version >= 4.0`). It required the exact Ruby of `.ruby-version` or later (`>= 4.0.10`), so `gem update aethorify` failed on Ruby 4.0.7. `.ruby-version` still pins the Ruby the gem is developed and tested with.

### Changed

- The OpenAPI document is ready to be gathered with the other services of a workspace and to generate SDKs. Every operation `aethor:endpoint` documents has an `operationId` (`listOrders`, `createOrder`, `showOrder`, `updateOrder`, `deleteOrder`; `listAdminOrders` for `Admin::Order`), which SDK generators turn into method names. The JSON:API errors document is declared once in `components.schemas.JsonApiErrors`, and request specs refer to it with `$ref`. The document is OpenAPI 3.0.3, and its server is `/`, so it works on whatever host serves it, in place of `www.example.com`. Request specs written before keep their inline errors schema and no `operationId`; add them by hand, or remove the spec and rerun the generator.
- Resources have named schemas in the OpenAPI document, so SDKs get named types (`Order`) in place of anonymous ones. `aethor:endpoint` writes `spec/openapi/<plural>.rb` with `Order`, `OrderAttributes`, `OrderDocument`, `OrderCollection` and `OrderPayload`, and the request spec refers to them with `$ref`. `init` adds `spec/support/openapi_components.rb`, which `spec/swagger_helper.rb` uses to load them into `components.schemas`, sorted by name so the document does not change with load order. An app whose `swagger_helper.rb` does not load `OpenapiComponents` keeps inline schemas, and the generator says so.
- The `Verify` workflow regenerates the OpenAPI document after the tests and fails when `swagger/` differs from what is committed. `init` writes the workflow only once, so an existing app adds the step by hand.

## [0.1.5] - 2026-12-10

### Fixed

- The production `Dockerfile` and `Dockerfile.dev` of a new app build again. `init` left `ARG RUBY_VERSION` without a default and a FROM that needs the build arg (`ruby:$RUBY_VERSION-slim`, `ruby:${RUBY_VERSION:?}-slim`), which BuildKit's `InvalidDefaultArgInFrom` check rejects, and the `# check=error=true` of both files turns that into a build error even when the build arg is passed. The FROM is now `ruby:${RUBY_VERSION:-slim}${RUBY_VERSION:+-slim}`: `ruby:4.0.10-slim` with the build arg, a valid `ruby:slim` without it (and then `bundle install` stops, because the Gemfile reads its Ruby from `.ruby-version`). The version still lives only in `.ruby-version`, and no check is skipped. `init --force` aligns existing Dockerfiles.
- The production `Dockerfile` copies `.ruby-version` with `Gemfile` and `Gemfile.lock` before `bundle install`: the Gemfile reads its Ruby from it (`ruby file: ".ruby-version"`), and without it Bundler stopped with `Could not find version file .ruby-version`. `init` adds it to the COPY Rails writes, keeping its flags.
- The Canary workflow builds `Dockerfile.dev` too.

## [0.1.4] - 2026-12-10

### Added

- `init` writes a `README.md` for the service in place of the stub Rails generates: name and workspace, stack, setup inside the workspace and on the host, where to read the API documentation (RapiDoc on `/`, OpenAPI at `/api-docs/v1/swagger.yaml`, and how to regenerate it), the generators, tests and hooks, CI, dependency updates, project layout and the documentation map. A README the operator wrote is left as it is.

### Changed

- `aethorify new` pins every gem of the new app to the minor Bundler resolved, the ones Rails wrote included (`gem "pg", "~> 1.1"` becomes `"~> 1.7"`, `gem "puma", ">= 5.0"` becomes `"~> 8.2"`), so the app starts with the Gemfile `aethorify gems upgrade` would leave. `init` on an existing app still pins only the gems it adds.
- `aethorify new` runs `aethorify actions upgrade` on the new app, so every workflow, the `ci.yml` Rails generates included, starts with the newest release of each action, whatever the templates pin. Without network it warns and keeps the pins below.
- `init` moves the floating action pins of the workflows Rails generates (`ci.yml`: `actions/checkout@v6`) to the majors its own templates use (`@v7`), offline. Dotted and SHA pins are left as they are.
- After installing, `aethorify new` warns about any gem release newer than its pin allows (`warn   Held back by its pin: rubocop 2.0.0`): a major a catalog cap or Rails holds back on purpose. The Canary workflow turns those warnings into annotations of the run.
- `AGENTS.md`, `doc/standards.md`, `doc/architecture.md` and `doc/context.md` describe the service as `aethorify new` leaves it: the real directory map and request flow, unversioned routes in `config/routes.rb` with request specs in `spec/requests/<plural>_spec.rb` (as the generators write them), the test fallback without PostgreSQL, Brakeman in `ci.yml` or `verify.yml`, the pin policy, and a starting point in `doc/context.md`. The references to `config/routes/v1.rb`, a default `es-MX` locale and `lib/discovery.rb`, which nothing sets up, are gone.
- aethorify's own workflows use `actions/checkout@v7` and `softprops/action-gh-release@v3`.

### Fixed

- `aethorify gems upgrade` (and the pins of `new`) replace every version requirement of a Gemfile line: `gem "puma", ">= 5.0"` became `"~> 8.2", ">= 5.0"`.
- `verify.yml` prepares the test database with `bin/rails db:prepare`: `db:schema:load` failed on the first push of every new app, which has no `db/schema.rb` until its first migration.
- `image.yml` (and the `docker build` commands in `Dockerfile.dev` and `docs/containers.md`) strip the `ruby-` prefix Rails writes in `.ruby-version`: the build asked for the image `ruby:ruby-4.0.10-slim`, which does not exist.
- The Canary workflow builds the production image of the new app, as its `image.yml` does on the first push.

## [0.1.3] - 2026-12-09

### Fixed

- `aethorify init` moves the `gem "image_processing", "~> 1.2"` line that `rails new` writes to `~> 2.0`, so a new app no longer fails `bundler-audit` on its first push (GHSA-jm85-wxjw-3vv5 and GHSA-v99p-m5vm-fqqc, critical, fixed in 2.0.3). Because image_processing 2 brings no processor, it also declares `ruby-vips` with `require: false`: Active Storage loads it, and the libvips system library, only to process a variant. Both are pinned to the resolved minor like the rest of the catalog. A Gemfile that already declares `ruby-vips` or another `image_processing` series is left as it is.

### Changed

- The weekly Canary workflow runs `bundle-audit check --update` on the new app.
- `bin/sandbox shell [NAME]` opens a shell in a sandbox app (or the apps directory) with the sandbox `aethorify` first in `PATH`; `exit` returns to the checkout.

## [0.1.2] - 2026-12-09

### Fixed

- `bin/bump` no longer leaves an empty line at the end of `CHANGELOG.md`.
- `aethorify new`: when the installed Rails cannot run (for example, a gem it depends on is missing), `new` says so with the error Ruby printed, instead of reporting every `rails new` option as unsupported.

### Changed

- The `unit-tests` (pre-commit) and `tests` (pre-push) hooks skip RSpec with a notice when there is no running Compose service and no `DATABASE_URL`, instead of failing: a new app can make its first commit without PostgreSQL. CI (`verify.yml`) still runs the suite against PostgreSQL. The companion-spec check of `unit_tests.sh` still runs.

## [0.1.1] - 2026-12-09

### Changed

- `aethorify new`: on a terminal, the quiet steps (`bundle install`, `rubocop --autocorrect-all`) show a spinner with the seconds elapsed under the step line, so a long step no longer looks stuck. It disappears when the step ends, and nothing is drawn when the output is not a terminal or with `--verbose`.
- The gemspec reads the minimum Ruby version from `.ruby-version` (`Aethorify::Support::RubyVersion`), so `required_ruby_version` follows the pin instead of a hardcoded `>= 4.0.0`.
- `init` adds a descriptive comment to the classes Rails generates without one (`ApplicationController`, `ApplicationJob`, `ApplicationRecord` and the app's `Application` class), so Reek no longer reports `IrresponsibleModule` in a new app. No Reek rule is relaxed.
- The pre-commit unit-test gate (`script/helpers/unit_tests.sh`) no longer asks for a companion spec for the bases without logic of their own: `application_controller` and `application_contract`, besides the Rails ones. `doc/standards.md` lists the exemptions.
- `init` installs specs for the bases with logic, which live in the app and can be extended: `JsonApi` (`spec/controllers/concerns/json_api_spec.rb`), `ApplicationBlueprint` (`spec/blueprints/`), and `ApplicationOperation`, `ApplicationOrganizer` and `OperationContext` (`spec/operations/`).
- The generators (`aethorify g`) no longer write a comment above the classes they create (controller, blueprint, contracts and operations): Reek's `IrresponsibleModule` asks for one that describes what the class actually does. `doc/standards.md` says so.
- `config/initializers/json_api.rb` registers the `jsonapi` encoder for tests, so `response.parsed_body` decodes `application/vnd.api+json` responses and `as: :jsonapi` encodes request bodies.
- The `rubocop` and `reek` pre-commit hooks in `lefthook.yml` pass `--force-exclusion`: lefthook gives them the staged files by name, and without it both tools ignored their exclusions, so the first commit of a new app reported the `lib/generators/` that Reek excludes.
- `script/helpers/container_rspec.sh` (used by the `unit-tests` pre-commit and the `tests` pre-push hooks) runs RSpec on the host against `DATABASE_URL` when no Compose service runs the app, turning a `_development` URL into its `_test` sibling. With neither, it stops and says how to provide one. An app created outside an aethor workspace can now commit. `docs/containers.md` and `doc/standards.md` describe the fallback.
- `spec/support/coverage.rb` uses `minimum N, per: :file`, which replaces the deprecated `minimum_per_file` of SimpleCov; the catalog asks for `simplecov ~> 1.3`.

### Gems

- Rails is capped at `~> 8.0` (`RailsCli::REQUIREMENT`), the versions the templates are written for. `aethorify new` runs the newest installed Rails 8 even when a later major is installed, and installs the newest Rails 8 when none is (`gem install rails --version "~> 8.0"`). `aethorify init` stops, before writing anything, when the app's `Gemfile.lock` resolves Rails outside the cap.
- The gem catalog of `init` caps the gems that aethorify's configuration, templates or generated code depend on at the major it is tested with (`~> 1.0`), and leaves the tools it only runs (Brakeman, bundler-audit, Lefthook, VCR, WebMock) without a version. `init` (and `new`) run `bundle install`, so every gem it adds resolves to its newest release inside its cap, then pin it in the Gemfile to the resolved minor (`~> 1.0` becomes `~> 1.93`) and install again so `Gemfile.lock` records the pin. A version the operator set, or a `git:` or `path:` source, is left as it is. `brakeman` and `bundler-audit` get pinned too, also when Rails declared them. `aethorify gems update` and `gems upgrade` move the pins afterwards.
- A weekly `Canary` workflow runs `aethorify new` and `aethorify g resource -o` with the newest gems inside the caps, then RuboCop, Reek and RSpec on the app, so a gem release that breaks new apps shows up before a user hits it.
- `aethorify init` installs the gems itself when it changed the Gemfile (not with `--dry-run`), so `bundle install` is no longer a manual step.
- `Init` no longer takes `workspace_name:`; nothing passed it.

### Documentation

- `bin/sandbox` (and `rake sandbox`) builds the gem from the checkout, installs it in `~/.cache/aethorify/sandbox` (or `$AETHORIFY_SANDBOX`) apart from the gems of the machine, and runs `aethorify` from there, so maintainers can try a change as users get it. `CONTRIBUTING.md` explains it. Built `.gem` files in the root are ignored by git.

- Releases publish on merge: the **Release** workflow runs on every push to `main` and, when `lib/aethorify/version.rb` names a version without its `vX.Y.Z` tag, runs RSpec and RuboCop and then `rubygems/release-gem` (`rake release`), which tags the version and pushes the gem with trusted publishing, and creates the GitHub Release. `bin/release` and `bin/bump --release` are gone. `Gemfile.lock` lists `x86_64-linux`, so installing on the runner leaves the tree clean. `CONTRIBUTING.md` describes the flow.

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

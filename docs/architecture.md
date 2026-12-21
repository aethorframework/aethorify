# Architecture

How aethorify is built, for a person or an agent who has not read the code. The rules for changing it
are in [`agents/standards.md`](agents/standards.md) and the step-by-step tasks in
[`workflows/`](workflows/README.md).

## What it is

aethorify is one Ruby gem with two faces:

| Face | What it is | Runs where |
|---|---|---|
| The **`aethorify` command** | `new`, `init`, `g` (generate), `gems`, `actions`. It sets up a Rails API app so it follows the Aethor conventions | On the developer's machine, plain Ruby, no Rails |
| The **runtime** | Base classes an app inherits from or includes (`Aethorify::Operation`, `Organizer`, `OperationContext`, `JsonApi`, `Blueprint`) and the Rails generators `aethor:endpoint` and `aethor:page` | Inside the app, with Rails |

The command writes files into an app; the runtime is what those files rely on. The gem ships only
`lib/` and `exe/`; everything else in the repository (`dev/`, `spec/`, `docs/`) is for maintainers.

## The idea: capabilities and adapters

Everything `init` adds to an app is a **capability**: something the service gets (tests and quality
checks, API docs, CI...). Each capability is provided by one **adapter**: the tool that provides it
(Scalar, GitHub Actions, RSpec...). An app uses the default adapter of each capability, or the one it
names in `.aethorify.yml`.

There are nine: `container`, `ruby`, `quality`, `guides`, `operations`, `api`, `api_docs`, `service` and
`automation`. [`lib/aethorify/capabilities/README.md`](../lib/aethorify/capabilities/README.md) lists each
with its default adapter and what it adds, and each capability has its own README.

## Where things are

```
exe/aethorify                       entry point of the command
lib/
  aethorify.rb                      runtime entry: autoloads the base classes, loads the Railtie
  aethorify/
    operation.rb  organizer.rb      RUNTIME: what an app inherits from or includes
    operation_context.rb  json_api.rb  blueprint.rb  railtie.rb
    command_line.rb  cli.rb         entry of the command (called by exe/aethorify)
    cli/                            THE COMMAND: Thor app, commands, reporter, prompts, identity (`kit.rb` gives `aethor-cli-kit` the version and wordmark)
      commands/                     one file per command (init, new_app, generate, update_*, upgrade_*)
    capabilities/                   WHAT INIT SETS UP: one directory per capability
      <capability>/<adapter>/       adapter.yml (files, gems), templates/, adapter.rb (code, if needed)
    apply/                          HOW FILES ARE WRITTEN: the engine every adapter uses
    gemfile/                        Gemfile and lockfile parsing and editing
    generators/                     logic of the Rails generators (endpoint)
    support/                        small plain-Ruby helpers (processes, YAML)
  generators/aethor/<name>/         what Rails looks up: generator class, USAGE, templates
dev/                                maintainer tools (bump, sandbox, file_history); never shipped
spec/                               mirrors lib/ and dev/; fixtures/init holds the init snapshots
docs/                               this documentation
```

The command is the top layer: it calls capabilities, which use `apply` and `gemfile`, which use
`support`. The runtime classes do not use the command, and the command never loads Rails.

### Where does a file go?

| It is | It goes in |
|---|---|
| A class an app inherits from or includes (`Aethorify::Operation`, `Aethorify::JsonApi`) | `lib/aethorify/<name>.rb` |
| A command of `aethorify`, or what only the command uses (reporter, prompts, identity) | `lib/aethorify/cli/`, commands in `lib/aethorify/cli/commands/` |
| A color, the logo, a spinner frame, the status column or the layout of the help | The gem `aethor-cli-kit` (its own repository), never a copy here. `lib/aethorify/cli/kit.rb` gives it the version and the wordmark |
| Something every capability uses to write files (dry runs, skip rules, file history) | `lib/aethorify/apply/` |
| Gemfile or lockfile parsing and editing | `lib/aethorify/gemfile/` |
| A file, gem or edit one tool adds to an app | `lib/aethorify/capabilities/<capability>/<adapter>/` ([adding an adapter](workflows/adding-an-adapter.md)) |
| A Rails generator | `lib/generators/aethor/<name>/` (what Rails looks up: the generator, `USAGE`, `templates/`), and its logic in `lib/aethorify/generators/<name>/` |
| A maintainer tool | `dev/` |
| A helper shared by plain-Ruby code (processes, YAML) | `lib/aethorify/support/` |

## What `aethorify init` does

1. **Checks the app.** It must be a Rails app, in a Rails major the gem supports
   (`CLI::SupportedRails`). `.aethorify.yml` must name only adapters that exist.
2. **Decides what to apply.** `CLI::Presence` asks each adapter whether the app already has it, or
   `--force` plans all of them.
3. **Applies adapters in a fixed order** (`Capabilities::ADAPTERS`): `container`, `ruby`, `quality`,
   `guides`, `operations`, `api`, `api_docs`, `automation`. The order matters: `ruby` pins what the
   container writes, `quality` comments classes that `api` then patches, `automation` reads the workflows
   the app already has.
4. **For each adapter:** removes the files of an adapter it replaces (`Capabilities::Switch`), writes
   its files, edits the app's own files through its patches, and adds its gems to the Gemfile.
5. **Installs the gems** that were added, and reports each step.

`aethorify new NAME` creates the Rails app (`rails new` with the options the platform needs) and then
runs `init`. `--dry-run` runs the same path and writes nothing.

## Who owns a file in the app

Each file an adapter writes has a policy in its `adapter.yml`:

| Policy | Meaning |
|---|---|
| `convention` | The gem owns it. `init` rewrites it whenever it differs from the template |
| `skip_existing` | Written once, then the app's. `init` replaces it only while it is a version an earlier aethorify wrote and the app never changed. Files an adapter lists under `together:` are replaced as a group, and none of them when the app changed some (`Capabilities::FileGroup`) |

To recognise "a version an earlier aethorify wrote", `apply/file_history.yml` records every version of
every such file, generated from the git history by `rake file_history`. It is never edited by hand. A
file whose `upstream:` names the installer of another gem (`rails g rspec:install`, `rails g
rswag:install`) also records what each release of that installer wrote, fetched from RubyGems. Those are
compared by their code (`Apply::RubyCode`, Prism tokens without comments or layout), so an app that only
reformatted them still gets the current template. A file the app changed whose code lacks a name in its
`needs:` is reported on every run (`Capabilities::Gap`).

An adapter can also **patch** a file the app owns (for example, make `ApplicationController` include
`Aethorify::JsonApi`). A patch is a class with `.apply(body)` that returns the edited body, and it is
idempotent: when there is nothing left to change, the adapter counts as present.

## Switching an adapter

An app that changes `.aethorify.yml` from one adapter to another of the same capability (Scalar to
RapiDoc, for instance) gets the old adapter's files removed, its gems dropped, and its revertible
patches undone, but only when the app still has a file that old adapter alone writes, as it wrote it.
A file both adapters write says nothing about which one the app had. `Capabilities::Switch` does this.

## The generators

`aethorify g endpoint` and `aethor:endpoint` (the same generator, called from outside or inside the
app) write a blueprint, a contract, a controller action, a route, an operation, and request specs. Which
parts they write comes from the adapters the app chose: each adapter lists its `ENDPOINT_PARTS`, so
changing an adapter changes what the generator produces. `aethor:page` documents the actions of a
controller that has no model with an rswag request spec (`aethorify g page` runs it after
`rails g controller`).

## Packaging, checks and releases

- The gemspec ships the files git tracks under `lib/` and `exe/`, plus the license and notice files.
- CI (`.github/workflows/ci.yml`) runs RSpec, RuboCop and Reek, and regenerates `file_history.yml` to
  check it is committed as generated.
- A release is a merged version bump: the Release workflow publishes to RubyGems with trusted
  publishing. Canary builds a new app with the gem every Monday to catch breakage from new gem majors.
- `bin/sandbox` builds the gem from the checkout and installs it in `~/.cache/aethorify/sandbox`, so a
  change is tried the way a user gets it. A gem the `Gemfile` takes from a local path is built and
  installed there first.

## Public API, kept stable for apps

`Aethorify::Operation`, `Organizer`, `OperationContext`, `JsonApi`, `Blueprint`, `require "aethorify"`,
the `aethor:endpoint` and `aethor:page` generators and the overrides in `lib/templates/aethor/endpoint/`.
Moving anything else is free; moving these breaks apps.

# Contributing to aethorify

Thanks for your interest in contributing. This document explains how to propose changes and the sign-off every commit needs.

By participating you agree to follow the [Code of Conduct](CODE_OF_CONDUCT.md).

## Before you start

- Open an issue to discuss non-trivial changes before writing code.
- Keep pull requests focused: one change, with tests and a note under `## [Unreleased]` in `CHANGELOG.md`.

## Development setup

```bash
bin/setup
bundle exec rspec
bundle exec rubocop
```

The Ruby version is pinned in `.ruby-version`. Pull requests must pass RSpec, RuboCop and Reek (`bundle exec reek lib spec dev`), which CI runs. RuboCop and Reek keep their default configuration: fix an offense in the code, not in `.rubocop.yml` or `.reek.yml`.

`dev/` holds the maintainer tools (`bin/bump`, `bin/sandbox`, `rake file_history`), under a `Dev` module; the gem ships only `lib/` and `exe/`, so none of it reaches users. Their specs live in `spec/dev/`.

## Where things go

| It is | It goes in |
|---|---|
| A class an app inherits from or includes (`Aethorify::Operation`, `Aethorify::JsonApi`) | `lib/aethorify/<name>.rb` |
| A command of `aethorify`, or what only the command uses (reporter, prompts, identity) | `lib/aethorify/cli/`, commands in `lib/aethorify/cli/commands/` |
| Something every capability uses to write files (dry runs, skip rules, file history) | `lib/aethorify/apply/` |
| Gemfile or lockfile parsing and editing | `lib/aethorify/gemfile/` |
| A file, gem or edit one tool adds to an app | `lib/aethorify/capabilities/<capability>/<adapter>/` (see [Adding an adapter](#adding-an-adapter)) |
| A Rails generator | `lib/generators/aethor/<name>/` (what Rails looks up: the generator, `USAGE`, `templates/`), and its logic in `lib/aethorify/generators/<name>/` |
| A maintainer tool | `dev/` |
| A helper shared by plain-Ruby code (processes, YAML) | `lib/aethorify/support/` |

Specs mirror these paths: the spec of `lib/aethorify/apply/applicator.rb` is `spec/aethorify/apply/applicator_spec.rb`, and the one of `dev/bump.rb` is `spec/dev/bump_spec.rb`. A class nested in another one of the same file gets a directory named after it, as RuboCop's `RSpec/SpecFilePathFormat` asks: `RubyPin::Dockerfile`, in `ruby_pin.rb`, is specified in `ruby_pin/dockerfile_spec.rb`. The command is plain Ruby and runs without Rails; the runtime classes and the generators run inside a Rails app, which is why only they are under RuboCop's Rails cops (see `.rubocop.yml`).

## Adding an adapter

`aethorify init` sets up an app one capability at a time (`quality`, `api_docs`...), each with the adapter, the tool, that provides it. `Aethorify::Capabilities::ADAPTERS` (`lib/aethorify/capabilities.rb`) lists every adapter, grouped by capability in the order `init` applies them. A capability's default is the adapter whose `adapter.yml` says `default: true`, or its only adapter, and an app chooses another one in `.aethorify.yml` (`Capabilities::Selection`); `lib/aethorify/capabilities/README.md` lists them and each capability's README says what its adapter writes. An adapter is a directory, `lib/aethorify/capabilities/<capability>/<adapter>/`:

- `adapter.yml`: the capability, the adapter's name, `default: true` when a capability has more than one adapter and this is the one apps get, its `files` and its `gems`. An adapter that differs from another of its capability in a few files says `extends: <adapter>` and lists only those: a file with the same app path replaces the other adapter's, `omit:` lists the app paths it does not write, and its gems replace the other adapter's group by group (`api_docs/rswag_rapidoc` extends `rswag_scalar`); its `adapter.rb` then inherits the other adapter's class, patches included. Each file has the app `path`, its `source` under `templates/`, a `force` policy (`convention`: the gem owns it and `init` keeps it as the template is; `skip_existing`: written once, then the app's) and `executable: true` for scripts. Gems go under their Gemfile group (`default`, `development`, `test`, `development_test`), with a `constraint` when aethorify's templates or generated code depend on their major.
- `templates/`: what it writes. `.erb` files are rendered with the app's vars (`app_alias`, `workspace_name`). Ruby sources end in `.tt` and dotfiles drop their leading dot (`rubocop.yml` for `.rubocop.yml`), so RuboCop, Reek and Zeitwerk do not take them for library code.
- `adapter.rb`: `class Adapter < Capabilities::Adapter` with `MANIFEST = Manifest.load(__dir__)`. That is enough for an adapter that only writes files and adds gems. Override what needs code, and nothing else:
  - `patches` (public): the app's own files the adapter edits, each with a class whose `.apply(body)` returns the edited body (put them next to `adapter.rb`). When another adapter of its capability may replace it, a patch that `extend Capabilities::Revertible` and defines `.revert(body)` is undone on the switch; any other patch stays, and `init` warns about it;
  - `extra_outcomes`: anything else it writes; `gemfile_patch`: an edit of the Gemfile before its gems go in;
  - `ready_error`: why it cannot apply to an app (`:missing_routes`), and `ready_after` when another capability removes that error;
  - `present?`: when the app already has it, if its files and patches do not tell (`ruby/mise`). By default an adapter is present when `init` would leave the app as it is: its files are as `init` leaves them, rendered with the vars its templates get (`file_context`), and its patches have nothing left to change. So an edit `init` must make goes in `patches`, not in `extra_outcomes`, or `init` skips it on an app that has the files;
  - `warnings`: what to tell the operator after it ran (call `super`: it carries the edits of a replaced adapter that stay);
  - `ENDPOINT_PARTS`: what `aethor:endpoint` writes for it (`:blueprint`, `:request_spec`...). The generator reads the parts of the adapters the app chose in its `.aethorify.yml`.

Then register it in `Capabilities::ADAPTERS`, next to the other adapters of its capability, add its spec under `spec/aethorify/capabilities/<capability>/<adapter>/` and its row in the capabilities README. If it replaces files an earlier aethorify wrote, or writes an app path another adapter of its capability writes too, run `bundle exec rake file_history`, so `init` recognises the versions apps never changed. When an app switches adapter, `init` replaces the files the other adapter wrote and removes the ones the new adapter does not write, as long as the app never changed them. If the app still has one of the other adapter's own files as its template writes it, `init` also removes the gems only that adapter added (not those of another capability's adapter) and undoes its revertible patches (`Capabilities::Switch`). Check it end to end with `bin/sandbox new`: the `init` snapshots in `spec/fixtures/init/` show what changes in a new app and in one set up by 0.1.5 (`UPDATE_SNAPSHOTS=1 bundle exec rspec spec/aethorify/cli/commands/init_spec.rb -e snapshot` rewrites them; review their diff).

### Trying the packaged gem

`bin/sandbox` builds the gem from your checkout and installs it in a sandbox, `~/.cache/aethorify/sandbox` (or `$AETHORIFY_SANDBOX`), apart from the gems of your machine, so you try a change the way a user gets it. Run it again after every change: it rebuilds and reinstalls. The sandbox lives outside the checkout because RuboCop skips every file under a `tmp/` directory, so an app created there would not be linted like a real one.

```bash
bin/sandbox new core                      # build, install, then `aethorify new core` in the sandbox
bin/sandbox shell core                    # a shell in the app, with the sandbox `aethorify` first
aethorify g resource Order name:string -o
exit                                      # back to the checkout
bin/sandbox clean                         # remove the sandbox
```

`bin/sandbox shell` without a name opens the apps directory; the shell sets `AETHORIFY_SANDBOX_SHELL` to its directory, for a prompt that shows you are inside. To use the sandbox `aethorify` in the current shell instead, run `eval "$(bin/sandbox env)"`.

`new NAME` replaces an app left by an earlier run. `rake "sandbox[new core]"` does the same as `bin/sandbox new core`. The gemspec only ships files git tracks, so `bin/sandbox` warns about untracked files under `lib/` and `exe/`: `git add` them to try them. The `unit-tests` pre-commit hook of the app runs RSpec in its Compose service, so start Docker and `docker compose up -d` before committing in a sandbox app.

## Licensing of contributions

This project is licensed under the [Apache License 2.0](LICENSE.txt), and Aethor Framework also develops separate commercial editions that build on it. To make that possible, every contributor agrees to the [Contributor License Agreement](CLA.md) (CLA) before a contribution is merged.

In short, the CLA means that:

- Your contribution becomes part of the project, and Aethor Framework may use, modify, sublicense and distribute it under any license terms, including commercial ones.
- You confirm that the work is yours, or that you have the right to submit it.
- You keep the right to use your own work for any purpose.
- You get credit in the commit history.

Read [CLA.md](CLA.md) for the exact terms. To accept it, comment this on your first pull request:

```
I have read the CLA and I agree to it
```

Contributions on behalf of a company need a corporate agreement: write to <dev@aethorframework.org> first.

## Trademarks

The Aethor names and logo are not covered by the code license. See [TRADEMARKS.md](TRADEMARKS.md) before naming a fork, package or product.

## Releasing (maintainers)

Releases are published to [RubyGems.org](https://rubygems.org/gems/aethorify) by the **Release** workflow (`.github/workflows/release.yml`) when `main` receives a version that has no `vX.Y.Z` tag yet. Merging the pull request that bumps the version is the release: there is no manual tag or local command. A push to `main` that keeps the version publishes nothing. A published version cannot be reused, only yanked.

Publishing uses RubyGems.org [trusted publishing](https://guides.rubygems.org/trusted-publishing/) (OIDC) through [rubygems/release-gem](https://github.com/rubygems/release-gem), so no API key is stored in the repository. The workflow creates the tag itself, as `github-actions[bot]`.

### Setup

The trusted publisher of `aethorify` on RubyGems.org names the workflow `release.yml` and the environment `release`: renaming either breaks publishing until the publisher is updated. The `release` environment must allow the `main` branch.

### Cutting a release

`main` is protected: it requires a pull request, passing checks and signed commits, so nothing is committed or pushed to it directly.

1. Add notes under `## [Unreleased]` in `CHANGELOG.md`. If a template or an `adapter.yml` changed since the last release, run `bundle exec rake file_history` (in a full clone, not a shallow one, with the repository's `main` fetched) and commit `lib/aethorify/apply/file_history.yml`: it holds every version of the app files earlier releases wrote, which is how `init` recognises the files apps never changed, to update them or, once they move into the gem, remove them. It takes the history apps get: the `main` of the remote that points to `aethorframework/aethorify` (`origin` in a clone of it; in a clone of a fork, add it as `upstream` and fetch it) up to where your branch left it (`FILE_HISTORY_BASE` picks another base), then your working tree. Your branch's commits are left out, since a squash merge drops them; the working tree stands for the last one. So you can regenerate it before committing, and commit it with the templates. CI (the `file-history` job) regenerates it from the pushed commit and fails when it differs, so a version that only existed in an intermediate commit never gets in, and the file stays valid once squashed into `main`. The file is marked `linguist-generated` in `.gitattributes`, so GitHub collapses its diff and Bugbot skips it.

The context for coding and review agents (generated files, templates as app code, what `init` may change, the conventions) is in `AGENTS.md`, which most agents read. Keep it in step with this guide. `.cursor/BUGBOT.md` only points Bugbot to it, and repeats the rule about `file_history.yml`.
2. On a branch, run `bin/bump patch` (or `minor`, `major`, or an exact `X.Y.Z`). It rewrites `lib/aethorify/version.rb`, folds `## [Unreleased]` into a dated section, and updates the pins in `README.md` and `Gemfile.lock`. Commit those files.
3. Open a pull request, wait for the checks and the CLA job, and merge it.
4. The workflow sees the untagged version, runs RSpec, RuboCop and Reek, then `rake release`: it builds the gem, tags `vX.Y.Z`, pushes the tag and the gem, and creates the GitHub Release with the `.gem` attached.

If the workflow fails after the merge, fix the cause and run **Release** again from the Actions tab (`workflow_dispatch`): it releases as long as the tag is still missing.

### Raising a gem cap

The gem catalog, the `gems:` of each `lib/aethorify/capabilities/<capability>/<adapter>/adapter.yml`, caps each gem that aethorify's configuration, templates or generated code depend on at a major (`constraint: "~> 1.0"`). Rails has its own cap, `CLI::RailsCli::REQUIREMENT` in `lib/aethorify/cli/rails_cli.rb` (`~> 8.0`): `new` installs and runs the newest Rails inside it, and `init` refuses an app whose `Gemfile.lock` resolves Rails outside it. When a new major comes out:

1. On a branch, raise the cap and adapt the templates (`.rubocop.yml`, `.reek.yml`, the base classes, the generators) to it.
2. Run the **Canary** workflow on that branch (`workflow_dispatch`). It creates an app with `aethorify new`, generates a resource with operations, and runs RuboCop, Reek and RSpec on it.
3. Release it as a minor of aethorify, with the new cap in `CHANGELOG.md`.

Canary also runs every Monday on `main`. A failure there means a release inside a cap broke new apps: fix the templates, or lower the cap, in a patch release.

## Reporting security issues

Do not open a public issue for a vulnerability. Write to <dev@aethorframework.org> with the details and we will respond privately.

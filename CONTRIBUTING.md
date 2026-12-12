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

The Ruby version is pinned in `.ruby-version`. Pull requests must pass RSpec and RuboCop.

`dev/` holds the maintainer tools (`bin/bump`, `bin/sandbox`, `rake file_history`), under a `Dev` module; the gem ships only `lib/` and `exe/`, so none of it reaches users. Their specs live in `spec/dev/`.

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

1. Add notes under `## [Unreleased]` in `CHANGELOG.md`. If a template or an `adapter.yml` changed since the last release, run `bundle exec rake file_history` (in a full clone, not a shallow one) and commit `lib/aethorify/apply/file_history.yml`: it holds every version of the app files earlier releases wrote, which is how `init` recognises the files apps never changed, to update them or, once they move into the gem, remove them.
2. On a branch, run `bin/bump patch` (or `minor`, `major`, or an exact `X.Y.Z`). It rewrites `lib/aethorify/version.rb`, folds `## [Unreleased]` into a dated section, and updates the pins in `README.md` and `Gemfile.lock`. Commit those files.
3. Open a pull request, wait for the checks and the CLA job, and merge it.
4. The workflow sees the untagged version, runs RSpec and RuboCop, then `rake release`: it builds the gem, tags `vX.Y.Z`, pushes the tag and the gem, and creates the GitHub Release with the `.gem` attached.

If the workflow fails after the merge, fix the cause and run **Release** again from the Actions tab (`workflow_dispatch`): it releases as long as the tag is still missing.

### Raising a gem cap

The gem catalog, the `gems:` of each `lib/aethorify/capabilities/<capability>/<adapter>/adapter.yml`, caps each gem that aethorify's configuration, templates or generated code depend on at a major (`constraint: "~> 1.0"`). Rails has its own cap, `RailsCli::REQUIREMENT` in `lib/aethorify/rails_cli.rb` (`~> 8.0`): `new` installs and runs the newest Rails inside it, and `init` refuses an app whose `Gemfile.lock` resolves Rails outside it. When a new major comes out:

1. On a branch, raise the cap and adapt the templates (`.rubocop.yml`, `.reek.yml`, the base classes, the generators) to it.
2. Run the **Canary** workflow on that branch (`workflow_dispatch`). It creates an app with `aethorify new`, generates a resource with operations, and runs RuboCop, Reek and RSpec on it.
3. Release it as a minor of aethorify, with the new cap in `CHANGELOG.md`.

Canary also runs every Monday on `main`. A failure there means a release inside a cap broke new apps: fix the templates, or lower the cap, in a patch release.

## Reporting security issues

Do not open a public issue for a vulnerability. Write to <dev@aethorframework.org> with the details and we will respond privately.

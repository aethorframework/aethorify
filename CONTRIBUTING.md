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

`dev/` holds the maintainer tools (`bin/bump`, `bin/sandbox`, `rake file_history`), under a `Dev` module; the gem ships only `lib/` and `exe/`, so none of it reaches users. Their specs live in `spec/dev/`. `bin/sandbox` has `build [--reset]`, `shell [NAME]`, `pwd`, `env`, `reset` and `clean`; any other arguments run `aethorify` from the sandbox install (see [trying the packaged gem](docs/workflows/trying-the-packaged-gem.md)).

## Where things go, and how to do common changes

`docs/architecture.md` explains how the gem is built and where each kind of file goes. `docs/workflows/` has one document per task: [adding an adapter](docs/workflows/adding-an-adapter.md), [changing a template](docs/workflows/changing-a-template.md), [adding a command](docs/workflows/adding-a-command.md), [trying the packaged gem](docs/workflows/trying-the-packaged-gem.md) and the rest. `docs/agents/standards.md` has the conventions (lint, specs, generated files). Specs mirror the paths of `lib/` and `dev/`.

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

`main` is protected: it requires a pull request, passing checks and signed commits. The steps (notes, file history, `bin/bump`, pull request, what the workflow does and how to rerun it) are in [`docs/workflows/releasing.md`](docs/workflows/releasing.md), and raising the cap of a gem or Rails in [`docs/workflows/raising-a-gem-cap.md`](docs/workflows/raising-a-gem-cap.md).

### Context for coding and review agents

`AGENTS.md` is a short index that most agents read, and the documents it links: `docs/architecture.md`, `docs/agents/standards.md` and `docs/workflows/`. `.cursor/BUGBOT.md` only points Bugbot to it, and repeats the rule about `file_history.yml`. Keep them in step with this guide.

## Reporting security issues

Do not open a public issue for a vulnerability. Write to <dev@aethorframework.org> with the details and we will respond privately.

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

Releases are published to [RubyGems.org](https://rubygems.org/gems/aethorify) by the **Release** workflow when an annotated `vX.Y.Z` tag whose commit is on `main` is pushed. Tags such as `v1` or `v-test` do not match and do not publish. A published version cannot be reused, only yanked.

Publishing uses RubyGems.org [trusted publishing](https://guides.rubygems.org/trusted-publishing/) (OIDC), so no API key is stored in the repository.

### One-time setup

1. On RubyGems.org, create a pending trusted publisher for `aethorify` with owner `aethorframework`, repository `aethorify`, workflow `release.yml` and environment `release`.
2. Create the GitHub environment `release`.
3. Set the repository variable `RUBYGEMS_OWNER_ID` to the account ID shown on the pending publishers page.

### Cutting a release

1. Add notes under `## [Unreleased]` in `CHANGELOG.md`.
2. From a clean `main`, run:

   ```bash
   bin/bump patch --release
   ```

   This bumps the version, commits, then tags and pushes through `bin/release`. To do it in steps, run `bin/bump patch`, commit `lib/aethorify/version.rb`, `CHANGELOG.md`, `README.md` and `Gemfile.lock`, push `main`, then run `bin/release`. When the version is already bumped and committed, `bin/release` alone tags and pushes.

3. `bin/release` requires the `main` branch, a clean worktree and no existing `vX.Y.Z` tag.
4. The workflow runs RSpec and RuboCop, builds the gem, pushes it to RubyGems.org and creates the GitHub Release.

## Reporting security issues

Do not open a public issue for a vulnerability. Write to <dev@aethorframework.org> with the details and we will respond privately.

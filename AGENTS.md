# Agent context for aethorify

aethorify is a Ruby gem: a CLI (`aethorify init`, `new`, `g`) that sets up Rails API apps one
capability at a time, each through an adapter (`lib/aethorify/capabilities/<capability>/<adapter>/`),
and the runtime classes and generators those apps use. This file is for any coding or review agent;
`CONTRIBUTING.md` is the full guide ("Where things go", "Adding an adapter", releasing) and
`lib/aethorify/capabilities/README.md` maps the capabilities.

## Checks

```bash
bundle exec rspec
bundle exec rubocop
bundle exec reek lib spec dev
bin/sandbox new core      # build and install the gem, then create an app with it
```

The gem ships only files git tracks: `bin/sandbox` needs new files under `lib/` and `exe/` added to git.

## Generated and vendored files

- `lib/aethorify/apply/file_history.yml` is written by `dev/file_history.rb` (`bundle exec rake
  file_history`) from the git history, and CI checks it (the `file-history` job). Never edit it; change
  the generator and its specs (`spec/aethorify/apply/file_history_spec.rb`, `spec/dev/file_history*`).
  It lists the versions of app files that the commits of `main` wrote, up to where the branch left it,
  plus the working tree: releases come from `main`, and a squash merge drops the branch's commits. Run it
  before committing, and commit it with the templates. A version that existed only in an intermediate
  commit, or in an earlier working tree, never reached an app; its absence is not a bug.
- `spec/fixtures/init/*.snapshot.yml` are characterization snapshots of `init`, rewritten with
  `UPDATE_SNAPSHOTS=1 bundle exec rspec spec/aethorify/cli/commands/init_spec.rb -e snapshot`. They change
  whenever a template does; review the template.
- Files under `lib/aethorify/capabilities/*/*/templates/public/` (Scalar's `standalone.js`, RapiDoc's
  `rapidoc-min.js`, the Exo 2 fonts) are third-party builds, vendored as published, with their licences
  next to them and in `THIRD_PARTY_LICENSES.md`.

## Templates are app code

Files under `templates/` (`.tt`, `.erb`, dotfiles without their dot) are what `init` writes into an app.
They run in that app, under its own RuboCop and Reek configuration, not under the gem's. Judge and test
them as Rails app code, in an app from `bin/sandbox new`.

## What init may change in an app

- A file is written once (`skip_existing`) or owned by the gem (`convention`, kept as its template).
  `init` never overwrites a `skip_existing` file the app changed: it replaces one only while it is a
  version a commit of aethorify wrote (`Apply::FileHistory`).
- When an app switches adapter (`.aethorify.yml`), `Capabilities::Switch` removes the other adapter's
  files, gems and revertible edits only when the app still has a file that adapter alone writes, as it
  wrote it. Paths both adapters write tell nothing about which one the app had.

## Conventions

- RuboCop and Reek run at their strict defaults. Fix offenses in the code or the specs, never by
  relaxing a cop or adding a suppression comment.
- Specs mirror `lib/` and `dev/`.
- Public behaviour changes go in `CHANGELOG.md`.
- Moves use `git mv`, to keep the history.

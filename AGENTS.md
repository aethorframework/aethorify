# Agent context for aethorify

aethorify is a Ruby gem: a CLI (`aethorify new`, `init`, `g`) that sets up Rails API apps one capability
at a time, each through an adapter, plus the runtime classes and generators those apps use. This file
is the index; the detail is in `docs/`.

## Commands

```bash
bundle exec rspec
bundle exec rubocop
bundle exec reek lib spec dev     # always with a path: without one it checks nothing
bin/sandbox new cart              # build and install the gem, then create an app with it
bin/sandbox build [--reset]       # only build and install (--reset: remove the installed gems first)
bin/sandbox reset                 # remove the sandbox apps; `clean` removes the whole sandbox
```

All three checks must pass with zero failures and offenses before a change is done. The gem ships only
files git tracks, so `bin/sandbox` needs new files under `lib/` and `exe/` tracked.

## What to read, and when

| Before you... | Read |
|---|---|
| Touch anything and do not know where it lives | [`docs/architecture.md`](docs/architecture.md) |
| Write or review code, templates or specs | [`docs/agents/standards.md`](docs/agents/standards.md) |
| Do a task that comes back (add an adapter, change a template, add a command, change the generator, update a vendored build, raise a gem cap, try the gem, release) | [`docs/workflows/`](docs/workflows/README.md): one document per task, with an index |
| Need the full guide for contributors (CLA, releasing setup) | [`CONTRIBUTING.md`](CONTRIBUTING.md) |
| Need what each capability writes | [`lib/aethorify/capabilities/README.md`](lib/aethorify/capabilities/README.md) |

## Rules that decide what is a bug

- `lib/aethorify/apply/file_history.yml` and `spec/fixtures/init/*.snapshot.yml` are generated: never edit
  them by hand. Change the template or the generator, then regenerate (see `docs/workflows/changing-a-template.md`). A version
  that existed only in an intermediate commit never reached an app, so its absence is not a bug.
- Files under `templates/` are app code: they run in the app, under its RuboCop and Reek, not the gem's.
- Files under `templates/public/` are vendored third-party builds. Do not edit them.
- RuboCop and Reek stay at their strict defaults. Fix the code or the spec; never relax a cop or add a
  suppression comment.
- Plain-Ruby code (everything but the runtime classes and generators) runs without Rails or ActiveSupport.
- A tool's knowledge lives in its adapter directory (`lib/aethorify/capabilities/<capability>/<adapter>/`),
  never in a shared file.
- Specs mirror `lib/` and `dev/`. Moves use `git mv`. Public behaviour changes go in `CHANGELOG.md`.
- After a bulk rename, `grep -rn 'require_relative "\."' lib`, check `lib/generators/`, and run a real
  generator in the sandbox.

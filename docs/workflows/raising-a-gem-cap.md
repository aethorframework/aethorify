# Raising a gem cap

The gem catalog, the `gems:` of each `lib/aethorify/capabilities/<capability>/<adapter>/adapter.yml`,
caps each gem that aethorify's configuration, templates or generated code depend on at a major
(`constraint: "~> 1.0"`). Rails has its own cap, `CLI::RailsCli::REQUIREMENT` in
`lib/aethorify/cli/rails_cli.rb` (`~> 8.0`): `new` installs and runs the newest Rails inside it, and
`init` refuses an app whose `Gemfile.lock` resolves Rails outside it.

When a new major comes out:

1. On a branch, raise the cap and adapt the templates (`.rubocop.yml`, `.reek.yml`, the base classes, the
   generators) to it. Follow [changing a template](changing-a-template.md).
2. Run the **Canary** workflow on that branch (`workflow_dispatch`). It creates an app with
   `aethorify new`, generates a resource with operations, and runs RuboCop, Reek and RSpec on it.
3. [Release it](releasing.md) as a minor of aethorify, with the new cap in `CHANGELOG.md`.

Canary also runs every Monday on `main`. A failure there means a release inside a cap broke new apps: fix
the templates, or lower the cap, in a patch release.

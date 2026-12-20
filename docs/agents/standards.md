# Standards

Rules for changing aethorify. Read this before writing code, templates or specs. How the gem is built
is in [`../architecture.md`](../architecture.md); the task checklists are in [`../workflows/`](../workflows/README.md).

## Lint and style

- RuboCop and Reek run at their **default strict configuration**. Fix an offense in the code or the
  spec. Never relax a cop in `.rubocop.yml` or `.reek.yml`, and never add `# rubocop:disable` or
  `# :reek:`. The gem has none today.
- Run Reek with a path: `bundle exec reek lib spec dev`. Without one it reads stdin and checks nothing.
- One concern per class and per method. If a method needs a comment to separate two parts, split it.
- Public methods and classes carry a YARD comment with `@param`, `@return` and `@raise` when they apply.
- `# frozen_string_literal: true` on every Ruby file.
- Plain-Ruby code (`cli/`, `apply/`, `capabilities/`, `gemfile/`, `support/`, `dev/`) must run **without
  Rails or ActiveSupport**: no `blank?`, `present?`, `delegate`, `index_with`. Only the runtime classes,
  the Railtie and the generators may use them, and `.rubocop.yml` applies the Rails cops only to those.
- Code under `lib/aethorify/cli`, `apply`, `capabilities`, `gemfile`, `support` loads with
  `require_relative`. The runtime classes load with `autoload` in `lib/aethorify.rb`.

## Terminal style

- The palette, the logo, the report writer, the spinners and the help layout belong to `aethor-cli-kit`,
  which `aethor` uses too. Change them there, never in `aethorify`: a copy here drifts from the other tool.
- `aethorify` supplies only its version and wordmark (`lib/aethorify/cli/kit.rb`). Its reporter
  (`lib/aethorify/cli/reporter.rb`) writes through `AethorKit::Report::Writer`.
- A change in the kit that alters output changes every line `aethorify` prints. Take the new version in
  its own change, note it in the CHANGELOG and review the `init` snapshot diff.
- The kit comes from RubyGems (`~> 0.x` in `aethorify.gemspec`). To try an unreleased kit, point the
  `Gemfile` at a checkout with `path:` for that branch only.

## Specs

- Specs mirror paths: `lib/aethorify/apply/applicator.rb` is specified in
  `spec/aethorify/apply/applicator_spec.rb`; `dev/bump.rb` in `spec/dev/bump_spec.rb`. A class nested in
  another one of the same file gets a directory named after it (`ruby_pin/dockerfile_spec.rb`), as
  RuboCop's `RSpec/SpecFilePathFormat` asks.
- A new behaviour comes with a spec that fails without it.
- Use temporary directories (`spec/support/tmp_root.rb`) and the real classes. Doubles only where the real
  one would run a process, touch the network or need Docker.
- A change to a template or to an `adapter.yml` changes the `init` snapshots. Review their diff; do not
  regenerate them blindly.

## Templates are app code

Files under `templates/` (`.tt`, `.erb`, dotfiles written without their dot, such as `rubocop.yml`) are
what `init` writes into an app. They run in that app under **its own** RuboCop and Reek configuration,
not the gem's.

- Test them in a real app from `bin/sandbox new`, not only in specs.
- Ruby sources end in `.tt` and dotfiles drop their leading dot, so RuboCop, Reek and Zeitwerk do not
  take them for library code. Keep that naming.
- A template for an app file that Rails or another gem also generates must say, in its adapter, who
  owns it (`convention` or `skip_existing`).

## Files never edited by hand

| File or directory | Why | What to change instead |
|---|---|---|
| `lib/aethorify/apply/file_history.yml` | Generated from git history by `dev/file_history.rb`; CI regenerates and compares it | The generator or the templates, then `bundle exec rake file_history` |
| `spec/fixtures/init/*.snapshot.yml` | Characterisation snapshots of `init` | The template, then `UPDATE_SNAPSHOTS=1 bundle exec rspec spec/aethorify/cli/commands/init_spec.rb -e snapshot`; review the diff |
| `lib/aethorify/capabilities/*/*/templates/public/` (Scalar `standalone.js`, RapiDoc `rapidoc-min.js`, Exo 2 fonts) | Third-party builds, vendored as published | Replace with a newer official build, keep its licence next to it and in `THIRD_PARTY_LICENSES.md` |

`file_history.yml` lists the versions of app files that `main`'s commits wrote, up to where the branch
left it, plus the working tree. A version that existed only in an intermediate commit never reached an
app, so its absence is not a bug.

## Patterns to avoid

- **Bulk renames and moves without checking.** A script that rewrites paths or constants has left
  `require_relative "."` in `lib/aethorify/command_line.rb` (should be `"../aethorify"`) and has
  renamed the generator's own `EndpointRoute` into a CLI class, which broke `aethor:endpoint` only in a
  real app. After a bulk change: `grep -rn 'require_relative "\."' lib`, check `lib/generators/`
  separately, and run a real generator in `bin/sandbox`.
- **Moving a file by copy.** Use `git mv` so history stays.
- **Putting a tool's knowledge in a shared file.** A tool belongs to its adapter directory. Editing a
  shared registry to add a tool is a sign the code is in the wrong place.
- **Using the same name for different things.** `Aethorify::Operation` (an app's base class) must never
  share a name with an internal class. Keep one term per concept.
- **Hardcoding a tool outside its adapter** (RSpec, Scalar, Lefthook, GitHub Actions in `cli/` or
  `apply/`). The command must work with whichever adapter the app chose.
- **A Scalar environment as a map.** In `x-scalar-environments`, `variables` is a list of
  `{name, value}` items; a map renders a blank page.
- **A patch that is not idempotent.** `.apply(body)` on a body it already edited must return it as is.
- **Editing with a shell script containing Ruby `#{}` inside `ruby -e '...'`.** Ruby interpolates the
  text inside the script and the edit silently does not happen. Use an editor or the file tools.

## Language and documents

- Code, comments, commit messages, `CHANGELOG.md`, `CONTRIBUTING.md` and the README are in English.
- A public behaviour change adds a line under `## [Unreleased]` in `CHANGELOG.md`.
- `docs/architecture.md`, `lib/aethorify/capabilities/README.md` and each capability's README describe
  the code as it is. Change them in the same commit as the behaviour.

# Adding an adapter

An adapter is the tool that provides a capability for an app (Scalar for `api_docs`, Lefthook and GitHub
Actions for `automation`...). Adding one is adding a directory and registering it, not editing the
shared files. Read [`../architecture.md`](../architecture.md) first for what capabilities and adapters are.

## 1. Create the directory

`lib/aethorify/capabilities/<capability>/<adapter>/`, with:

| Part | What it holds |
|---|---|
| `adapter.yml` | The capability, the adapter's name, its `files` and its `gems` |
| `templates/` | What it writes into the app |
| `adapter.rb` | `class Adapter < Capabilities::Adapter` with `MANIFEST = Manifest.load(__dir__)`. That is enough for an adapter that only writes files and adds gems |

### `adapter.yml`

- `capability` and `name`.
- `default: true` when the capability has more than one adapter and this is the one apps get. A
  capability's default is the adapter that says so, or its only adapter.
- `files`: each has the app `path`, its `source` under `templates/`, a `force` policy and
  `executable: true` for scripts.
  - `convention`: the gem owns the file and `init` keeps it as the template is.
  - `skip_existing`: written once, then the app's.

  A `skip_existing` file can also have:
  - `upstream:` the installer of another gem that writes the same file (`gem`, the `template` in that
    gem, and the first release to look at, `since`), such as `rails g rspec:install` for
    spec/rails_helper.rb. An app that ran it before `init` has that file. `init` replaces it while the app
    has not changed its code (comments and `rubocop -a` reformatting do not count).
  - `needs:` the names a Ruby file must use for the adapter's other files to work (`[swagger_filter]`).
    When `init` keeps the file because the app changed it and its code lacks one of them, `init` says so
    on every run, and `init --dry-run --json` lists it under `gaps`.
- `gems`: under their Gemfile group (`default`, `development`, `test`, `development_test`), with a
  `constraint` when aethorify's templates or generated code depend on the gem's major.
- `extends: <adapter>`: for an adapter that differs from another of its capability in a few files. List
  only the differences. A file with the same app path replaces the other adapter's, `omit:` lists the app
  paths it does not write, and its gems replace the other adapter's group by group. Its `adapter.rb`
  inherits the other adapter's class, patches included. `api_docs/rswag_rapidoc` extends
  `api_docs/rswag_scalar`, and inherits its `together:` groups without the files it omits, and its
  `superseded:` groups.
- `together:`: groups of `skip_existing` files that only work together, such as a controller, the view
  it renders and their specs. `init` updates a group as one: when the app changed some of its files, it
  leaves the whole group as it is and warns on every run (`Capabilities::FileGroup`). While it does, it
  does not remove the files of the other adapters of its capability, which the files it keeps may load.
  Each path must be one of the adapter's `files`.
- `superseded:`: groups of files an earlier aethorify wrote and no longer writes (retired in
  `file_history.yml`), with the files of this adapter that replace them (`by:`) and the files they load
  (`loads:`). `init` removes each one the app never changed; when the app changed one of `paths:`, it keeps
  them and the files they load, does not write the files of `by:`, and warns on every run
  (`Capabilities::SupersededGroup`). The adapter's code can ask whether it does
  (`manifest.superseded_holds`): `api_docs/rswag_scalar` then keeps the routes of the old page.

### `templates/`

`.erb` files are rendered with the app's vars (`app_alias`, `workspace_name`). Ruby sources end in `.tt`
and dotfiles drop their leading dot (`rubocop.yml` for `.rubocop.yml`), so RuboCop, Reek and Zeitwerk do
not take them for library code.

### `adapter.rb`

Override only what needs code:

| Hook | Use it for |
|---|---|
| `patches` (public) | The app's own files the adapter edits. Each is a class whose `.apply(body)` returns the edited body, next to `adapter.rb`. When another adapter of the capability may replace it, make the patch `extend Capabilities::Revertible` and define `.revert(body)`: it is undone on a switch. Any other patch stays, and `init` warns about it |
| `extra_outcomes` | Anything else it writes |
| `gemfile_patch` | An edit of the Gemfile before its gems go in |
| `ready_error` | Why it cannot apply to an app (`:missing_routes`), and `ready_after` when another capability removes that error |
| `present?` | When the app already has it and its files and patches do not tell (`ruby/mise`) |
| `warnings` | What to tell the operator after it ran. Call `super`: it carries the edits of a replaced adapter that stay |
| `ENDPOINT_PARTS` | What `aethor:endpoint` writes for it (`:blueprint`, `:request_spec`...). The generator reads the parts of the adapters the app chose in `.aethorify.yml` |

By default an adapter is present when `init` would leave the app as it is: its files are as `init` leaves
them, rendered with the vars its templates get (`file_context`), and its patches have nothing left to
change. So an edit `init` must make goes in `patches`, not in `extra_outcomes`, or `init` skips it on an
app that has the files.

## 2. Register it

Add it to `Capabilities::ADAPTERS` in `lib/aethorify/capabilities.rb`, next to the other adapters of its
capability. The list is in the order `init` applies them: `ruby` pins what `container` writes, `quality`
comments the classes `api` then patches, and `automation` reads the workflows the app already has.

## 3. Specs and docs

- Its spec under `spec/aethorify/capabilities/<capability>/<adapter>/`.
- Its section in the capability's `README.md` and its row in `lib/aethorify/capabilities/README.md`.

## 4. File history

If it replaces files an earlier aethorify wrote, writes an app path another adapter of its capability
writes too, or declares an `upstream:`, run `bundle exec rake file_history`, so `init` recognises the
versions apps never changed. It fetches an `upstream:` from RubyGems the first time and when its source
changes, and keeps the versions it recorded otherwise; `bundle exec rake file_history UPSTREAM=refresh`
fetches them all again, for a new release of the gem.

## 5. Check the switch

When an app switches adapter, `init` replaces the files the other adapter wrote and removes the ones the
new adapter does not write, as long as the app never changed them. If the app still has one of the other
adapter's own files as its template writes it, `init` also removes the gems only that adapter added (not
those of another capability's adapter) and undoes its revertible patches (`Capabilities::Switch`).

Check it end to end with [`bin/sandbox new`](trying-the-packaged-gem.md), switching with
`.aethorify.yml`. The `init` snapshots in `spec/fixtures/init/` show what changes in a new app and in one
set up by 0.1.5; rewrite them as described in [changing a template](changing-a-template.md) and review
their diff.

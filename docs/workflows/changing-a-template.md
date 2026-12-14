# Changing a template or an `adapter.yml`

Templates are what `init` writes into an app, so a change reaches every app that runs `init` again.
Three things keep that safe: the file history, the snapshots, and a try in a real app.

1. **Edit** the template under `lib/aethorify/capabilities/<capability>/<adapter>/templates/`, or the
   adapter's `adapter.yml`.
2. **Record the history.** Run `bundle exec rake file_history`, so `init` still recognises the versions
   earlier releases wrote and can update the files apps never changed. It is generated from git: run it in
   a full clone, with `main` fetched, and commit `lib/aethorify/apply/file_history.yml` with the
   templates. CI regenerates it and fails when it differs. Never edit it by hand.
3. **Rewrite the snapshots and read their diff:**
   `UPDATE_SNAPSHOTS=1 bundle exec rspec spec/aethorify/cli/commands/init_spec.rb -e snapshot`. The diff
   must show exactly the change you meant.
4. **Try it in a real app.** [`bin/sandbox new core`](trying-the-packaged-gem.md), then run the app's own
   checks. Templates run under the app's RuboCop and Reek, not the gem's.
5. **Note it** under `## [Unreleased]` in `CHANGELOG.md`.

## How `file_history.yml` is built

It lists every version of the app files that the commits of `main` wrote, up to where your branch left it
(`FILE_HISTORY_BASE` picks another base), plus your working tree. Your branch's commits are left out,
since a squash merge drops them; the working tree stands for the last one. That is why you can regenerate
it before committing. A version that existed only in an intermediate commit, or in an earlier working
tree, never reached an app, so its absence is not a bug. The remote that points to
`aethorframework/aethorify` must exist (`origin` in a clone of it; `upstream` in a fork).

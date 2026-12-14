# Releasing (maintainers)

Merging a version bump is the release: there is no manual tag or local command. The one-time setup of
the publisher is in [`CONTRIBUTING.md`](../../CONTRIBUTING.md#releasing-maintainers).

`main` is protected: it requires a pull request, passing checks and signed commits, so nothing is
committed or pushed to it directly.

1. **Notes.** Add them under `## [Unreleased]` in `CHANGELOG.md`.
2. **File history.** If a template or an `adapter.yml` changed since the last release, regenerate and
   commit `lib/aethorify/apply/file_history.yml` as in [changing a template](changing-a-template.md). CI
   (the `file-history` job) fails when it differs from the generated one.
3. **Bump.** On a branch, run `bin/bump patch` (or `minor`, `major`, or an exact `X.Y.Z`). It rewrites
   `lib/aethorify/version.rb`, folds `## [Unreleased]` into a dated section, and updates the pins in
   `README.md` and `Gemfile.lock`. Commit those files.
4. **Pull request.** Open it, wait for the checks and the CLA job, and merge it.
5. **Publish.** The workflow sees the untagged version, runs RSpec, RuboCop and Reek, then
   `rake release`: it builds the gem, tags `vX.Y.Z`, pushes the tag and the gem, and creates the GitHub
   Release with the `.gem` attached.

A published version cannot be reused, only yanked. A push to `main` that keeps the version publishes
nothing.

If the workflow fails after the merge, fix the cause and run **Release** again from the Actions tab
(`workflow_dispatch`): it releases as long as the tag is still missing.

Choosing the version: a change that raises a gem cap is a minor ([raising a gem
cap](raising-a-gem-cap.md)); replacing a default adapter is breaking and goes in a minor while the gem
is 0.x.

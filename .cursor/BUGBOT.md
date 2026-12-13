# Bugbot review rules for aethorify

The project's context for agents, reviewers included, is in `AGENTS.md` at the root: read it first.

Repeated here because it decides what is a bug:

- `lib/aethorify/apply/file_history.yml` is generated from the git history by `dev/file_history.rb` and
  checked by CI. Review the generator, not this file. It holds the versions of `main`'s commits and the
  branch's last commit. A version that existed only in a working tree, or in a branch commit a squash
  merge drops, never reached an app; its absence is not a bug.

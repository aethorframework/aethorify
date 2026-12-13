# Bugbot review rules for aethorify

The project's context for agents, reviewers included, is in `AGENTS.md` at the root: read it first.

Repeated here because it decides what is a bug:

- `lib/aethorify/apply/file_history.yml` is generated from the git history by `dev/file_history.rb` and
  checked by CI. Review the generator, not this file. It holds the versions of `main`'s commits, up to
  where the branch left it, and of the working tree. A version that existed only in a branch commit a
  squash merge drops, or in an earlier working tree, never reached an app; its absence is not a bug.

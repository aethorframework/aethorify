# Bugbot review rules for aethorify

The project's context for agents, reviewers included, is in `AGENTS.md` at the root: read it first.

Repeated here because it decides what is a bug:

- `lib/aethorify/apply/file_history.yml` is generated from the git history by `dev/file_history.rb` and
  checked by CI. Review the generator, not this file. A version that existed only in a working tree, and
  is gone after a regeneration, never reached an app; its absence is not a bug.

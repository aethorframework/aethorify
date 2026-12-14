# Adding or changing a command

The `aethorify` command is plain Ruby: it runs without Rails or ActiveSupport.

1. **Declare it** in the Thor app, `lib/aethorify/cli/app.rb`, with `desc` and its options. Keep that
   class thin.
2. **Write the logic** as a class in `lib/aethorify/cli/commands/`. Something only the command uses
   (reporter, prompts, identity, tool runner) lives in `lib/aethorify/cli/`. Something shared with the
   adapters lives in `apply/`, `gemfile/` or `support/`.
3. **Help text.** When its output or options change, update `lib/aethorify/cli/help_text.rb`.
4. **Specs.** The command's in `spec/aethorify/cli/commands/`, mirroring its path, and the whole path
   through `spec/aethorify/cli_spec.rb` when it changes what the user types.
5. **Run it from the sandbox**, not from the checkout: [`bin/sandbox`](trying-the-packaged-gem.md).
6. **Document it** in `README.md` ("Commands") and under `## [Unreleased]` in `CHANGELOG.md`.

A command must work with whichever adapter the app chose: it never names RSpec, Scalar, Lefthook or any
other tool. If it needs to know about one, ask the adapter.

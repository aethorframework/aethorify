# quality

The checks every change goes through: specs, style, smells, coverage and security scans.

## rspec_rubocop (default)

RSpec, RuboCop, Reek, SimpleCov, Brakeman and bundler-audit.

| App file | Policy |
|---|---|
| `.rubocop.yml`, `.reek.yml` | written once |
| `spec/spec_helper.rb`, `spec/rails_helper.rb` | written once |
| `spec/factory_bot_spec.rb` (lints every factory) | written once |
| `spec/support/coverage.rb` | written once |
| `script/helpers/unit_tests.sh` | the gem's, executable |

An app that ran `rails g rspec:install` before `init` has the installer's `spec/spec_helper.rb` and
`spec/rails_helper.rb` (`upstream:` in `adapter.yml`). `init` replaces them while the app has not changed
their code; reformatting and comments do not count, and the app's own comments go with them. When the app
changed `spec/rails_helper.rb` and it does not call `SpecCoverage`, `init` keeps it and says so on every
run, since coverage stays off until it does.

Gems, each in its group of the Gemfile: `rspec-rails` and `factory_bot_rails` (development and test);
RuboCop with its plugins, Reek, Brakeman and bundler-audit (development); SimpleCov, VCR and WebMock
(test).

Patches of the app's files (`adapter.rb`):

- `ImageProcessingPatch`: the `image_processing` line `rails new` writes moves to the 2.x series,
  with `ruby-vips`, before the gems go in (the 1.x series has advisories bundler-audit reports);
- `ModuleCommentPatch`: a comment above `ApplicationController`, `ApplicationJob`,
  `ApplicationRecord` and `Application`, which Rails writes without one, for Reek's
  IrresponsibleModule;
- `ReekExcludePatch`: `.reek.yml` excludes `vendor/bundle/`, the generated directories and
  `lib/generators/`.

It needs a Gemfile.

`aethor:endpoint` comments, for it, the model and the controller of the resource when they have none,
since Rails writes both without one (`ENDPOINT_PARTS`: `class_comments`).

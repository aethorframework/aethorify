# ruby

One pin of the Ruby version, `.ruby-version`, that every tool reads. `init` never writes
`.ruby-version`: the app's own file stays the single source of the version.

## mise (default)

It writes no file of its own (`files: []` in `adapter.yml`). `adapter.rb`, with the rewrites in
`ruby_pin.rb`:

- points the Ruby line of `mise.toml` at `.ruby-version`, or writes `templates/mise.toml` when the app
  has no `mise.toml`;
- writes `ruby file: ".ruby-version"` in the Gemfile;
- makes `Dockerfile`, `Dockerfile.dev` and `Dockerfile.review`, those the app has, take the version
  as a build argument;
- warns about any other file that still names a Ruby version (`Hardcoded Ruby pin in ...`).

It needs a Gemfile. It is present when `mise.toml` exists and the Gemfile reads `.ruby-version`.

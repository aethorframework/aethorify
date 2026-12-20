# Trying the packaged gem

`bin/sandbox` builds the gem from your checkout and installs it in a sandbox, `~/.cache/aethorify/sandbox`
(or `$AETHORIFY_SANDBOX`), apart from the gems of your machine. You try a change the way a user gets it.
Run it again after every change: it rebuilds and reinstalls.

```bash
bin/sandbox new core                      # build, install, then `aethorify new core` in the sandbox
bin/sandbox shell core                    # a shell in the app, with the sandbox `aethorify` first
aethorify g resource Order name:string -o
exit                                      # back to the checkout
bin/sandbox pwd                           # print the apps directory (`apps` is an alias)
bin/sandbox build --reset                 # reinstall from scratch: remove the installed gems first
bin/sandbox reset                         # remove the apps, keep the installed gems
bin/sandbox clean                         # remove the whole sandbox
```

- `bin/sandbox shell` without a name opens the apps directory. The shell sets `AETHORIFY_SANDBOX_SHELL`
  to its directory, for a prompt that shows you are inside.
- `bin/sandbox build` only builds and installs, without running `aethorify`.
- When the `Gemfile` takes a gem from a local path (`gem "aethor-cli-kit", path: "../cli-kit"`), `build`
  first builds that checkout, its own path gems first, and installs it in the sandbox gems, so the build
  works before the dependency is published.
- To use the sandbox `aethorify` in the current shell instead, run `eval "$(bin/sandbox env)"`.
- `new NAME` replaces an app left by an earlier run. `rake "sandbox[new core]"` does the same as
  `bin/sandbox new core`.

## Things to know

- **The sandbox lives outside the checkout** because RuboCop skips every file under a `tmp/` directory,
  so an app created there would not be linted like a real one.
- **The gemspec ships only files git tracks**, so `bin/sandbox` warns about untracked files under `lib/`
  and `exe/`. A new file there must be tracked before the sandbox can see it.
- **The `unit-tests` pre-commit hook of the app** runs RSpec in its Compose service: start Docker and
  `docker compose up -d` before committing in a sandbox app.
- Specs do not cover every path of a generator or of a bulk rename. Run the real command here after such
  a change.

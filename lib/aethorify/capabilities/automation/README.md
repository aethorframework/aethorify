# automation

What runs on its own: before each commit, and on each push.

## lefthook_github_actions (default)

| App file | Policy |
|---|---|
| `lefthook.yml` | the gem's |
| `.github/workflows/verify.yml` (L0: lint, tests and security scans) | written once |
| `.github/workflows/image.yml` (L1: builds the production image, pushes it to GHCR) | written once |

It adds `lefthook` (development) and asks to run `bundle exec lefthook install -f` when `lefthook.yml` or
the Gemfile changed. When another workflow already runs Brakeman (the `ci.yml` Rails generates),
`verify.yml` keeps only lint and tests. `WorkflowPinsPatch` moves the floating action pins of the
workflows it does not own (`actions/checkout@v6`) up to the majors of its templates.

It needs the production `Dockerfile`; a dry run, which does not write it, only warns while `container` is
to be applied too. It does not deploy anywhere.

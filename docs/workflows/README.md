# Workflows

Step-by-step procedures for the tasks that come back, for people and for agents. Each is one document.
Read [`../architecture.md`](../architecture.md) to know where things are and
[`../agents/standards.md`](../agents/standards.md) before writing code.

| I want to... | Read |
|---|---|
| Add a tool for a capability (a new adapter) | [adding-an-adapter.md](adding-an-adapter.md) |
| Change what `init` writes in an app (a template or an `adapter.yml`) | [changing-a-template.md](changing-a-template.md) |
| Add or change an `aethorify` command | [adding-a-command.md](adding-a-command.md) |
| Change `aethorify g endpoint` or `aethor:endpoint` | [changing-the-endpoint-generator.md](changing-the-endpoint-generator.md) |
| Replace a vendored build (Scalar, RapiDoc, fonts) | [updating-a-vendored-build.md](updating-a-vendored-build.md) |
| Raise the cap of a gem or of Rails | [raising-a-gem-cap.md](raising-a-gem-cap.md) |
| Try my change the way a user gets the gem | [trying-the-packaged-gem.md](trying-the-packaged-gem.md) |
| Publish a version | [releasing.md](releasing.md) |

Every change ends with the same checks, at zero failures and offenses:

```bash
bundle exec rspec
bundle exec rubocop
bundle exec reek lib spec dev     # always with a path: without one it checks nothing
```

To add a workflow, create `docs/workflows/<verb-the-task>.md`, with numbered steps and links to the
documents it depends on, and add its row here.

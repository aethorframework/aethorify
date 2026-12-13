# guides

What a person, or a coding agent, reads first to work on the app.

## agents (default)

| App file | Policy |
|---|---|
| `AGENTS.md` | written once |
| `doc/standards.md`, `doc/architecture.md`, `doc/context.md` | written once |
| `README.md` | written when the app has none, or has the stub `rails new` writes |

The templates are ERB, rendered with the app's name and workspace. A README the operator wrote is never
touched. It adds no gems.

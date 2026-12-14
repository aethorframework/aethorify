# guides

What a person, or a coding agent, reads first to work on the app.

## agents (default)

| App file | Policy |
|---|---|
| `AGENTS.md` | written once |
| `docs/architecture.md`, `docs/agents/standards.md` | written once |
| `docs/workflows/README.md` and one document per task (`adding-an-endpoint.md`, `finishing-a-task.md`, `updating-dependencies.md`) | written once |
| `README.md` | written when the app has none, or has the stub `rails new` writes |

The templates are ERB, rendered with the app's name and workspace. A README the operator wrote is never
touched. It adds no gems.

`AGENTS.md` is the index: commands, what to read before each kind of work, and what an agent may edit.
`docs/architecture.md` maps the service, `docs/agents/standards.md` holds the rules (the operator owns
it) and `docs/workflows/` has one procedure per task that comes back, with an index.

Earlier releases wrote `doc/standards.md`, `doc/architecture.md` and `doc/context.md`. `init` removes the
ones the app never changed. One it changed stays, and `init` warns with where its content goes: the
rules into section 9 of `docs/agents/standards.md`, the map into `docs/architecture.md`; `doc/context.md`
has no successor, since `plans/` and `docs/workflows/finishing-a-task.md` cover it.

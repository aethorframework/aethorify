# container

How the app runs in a container while you develop it, and how its specs run there.

## docker (default)

| App file | Policy |
|---|---|
| `Dockerfile.dev` | written once |
| `bin/entrypoint.dev` | the gem's, executable |
| `docs/containers.md` | written once |
| `script/helpers/compose_app.sh` | the gem's, executable |
| `script/helpers/container_rspec.sh` | the gem's, executable |

The production `Dockerfile`, `bin/docker-entrypoint`, `.dockerignore` and `config/database.yml` are the
ones Rails generates and stay as Rails wrote them; the `ruby` capability pins the Ruby version of the
Dockerfiles.

An app of an earlier version starts `bin/docker-entrypoint.dev`: `init` removes it and updates `Dockerfile.dev`
while the app never changed that file. When it changed it, `init` keeps the earlier script while `Dockerfile.dev`
still starts it, and says so on every run; once `Dockerfile.dev` starts `bin/entrypoint.dev`, the next `init`
removes it.

It adds no gems and needs nothing of the app. It is present when its files are there, the ones the gem
owns as their templates are now.

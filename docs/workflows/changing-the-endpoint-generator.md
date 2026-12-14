# Changing the endpoint generator

`aethorify g endpoint` and `rails g aethor:endpoint` are the same generator, called from outside or
inside the app.

| Part | Where |
|---|---|
| What Rails looks up: the generator class, `USAGE`, `templates/` | `lib/generators/aethor/endpoint/` |
| Its logic: plan, fields, names, model, controller, routes, request specs | `lib/aethorify/generators/endpoint/` |
| How `aethorify g` parses its arguments | `lib/aethorify/cli/commands/generate/` |
| What it writes for each tool (blueprint, contract, request spec, operation...) | The `ENDPOINT_PARTS` of the adapters the app chose, not the generator |

1. The API version is part of the layout: `Layout#api_version` puts the controller, the request spec and the
   route under `v1/` (or the `--api-version` given), and `Names#controller_class` in its module
   (`V1::OrdersController`). Blueprints, contracts and operations are shared by every version and never
   carry it. Routes are found and edited inside their `namespace` block (`Endpoint::NamespaceBlocks`), so the
   same resource can be routed in several versions.
2. A change in what a tool produces goes in that tool's adapter, not in the generator. A change in the
   order or the shared flow goes in the generator.
3. Generators run inside Rails, so the Rails cops and `spec/runtime_helper.rb` apply to them and to their
   specs.
4. Specs are in `spec/aethorify/generators/`. They do not cover every path, so after any change or
   rename, run `aethorify g endpoint` in a [sandbox app](trying-the-packaged-gem.md).
5. Override points apps rely on, which must not move: `lib/templates/aethor/endpoint/` in the app.
6. Update the `USAGE` files and the "Generators" section of `README.md` when options change.

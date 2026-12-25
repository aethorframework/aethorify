# api_docs

The OpenAPI document of the app's API, and the page that renders it.

## rswag_scalar (default)

The request specs document the API with [rswag](https://github.com/rswag/rswag);
`rails rswag:specs:swaggerize` writes `swagger/v1/swagger.yaml` (and one document per API version: `swagger/v2/swagger.yaml`...),
rswag-api serves each one at `/api-docs/<version>/swagger.yaml`, and
[aethor-docs-engine](https://github.com/aethorframework/docs-engine) shows them at the root of the app with
[Scalar](https://scalar.com/) and the Aethor brand: the palette, the Exo 2 typeface and the crystal mark of
[aethorframework.org](https://aethorframework.org/), in light and dark mode. The page opens the newest version and,
with several, shows a selector. Its title is the name the workspace gives the service (`AETHOR_SERVICE_DISPLAY_NAME`),
else the newest document's `info.title` without its version. Anyone reads it in development and test; staging asks
for `DOCS_BASIC_AUTH_USER` and `DOCS_BASIC_AUTH_PASSWORD` (404 without them); production answers 404. The page sends
no telemetry and loads nothing from another host. The engine's README has every setting.

| App file | Policy |
|---|---|
| `spec/swagger_helper.rb`, `spec/support/openapi_components.rb` | written once |
| `swagger/v1/swagger.yaml` | written once |
| `config/initializers/rswag_api.rb` | written once |
| `config/initializers/aethor_docs.rb` (`config.viewer = :scalar`) | written once |
| `spec/requests/docs_spec.rb` (the page answers in test) | written once |

An app that ran `rails g rswag:install` before `init` has the installer's `spec/swagger_helper.rb` and
`config/initializers/rswag_api.rb` (`upstream:` in `adapter.yml`). `init` replaces them while the app has
not changed their code; reformatting and comments do not count, and the app's own comments go with them.
When the app changed one, `init` keeps it and, on every run, says what it lacks: `OpenapiComponents` in
`spec/swagger_helper.rb` (the named schemas of `spec/openapi/`), `swagger_filter` in the initializer (the
name and description the workspace gives the service).

**An app set up by 0.8.0 or earlier** has the page in its own tree: `DocsController`, its view,
`OpenapiDocuments` (`ApiReference` before 0.7.2), their specs, and the viewer's files under `public/scalar/`,
`public/aethor/` and `public/rapidoc/` (`superseded:` in `adapter.yml`). `init` removes each one the app never
changed, and gives the page's `root "docs#index"` to the engine. When the app changed the controller, the view,
the documents class or their specs, `init` keeps all of them and the files they load, with that root; it does not
write `config/initializers/aethor_docs.rb` nor `spec/requests/docs_spec.rb`, nor mount the engine, and it says so
on every run, with the files to delete to move to the engine. A file under `public/` the app changed stays, and
the engine's page does not use it.

Gems: `rswag-api` and `aethor-docs-engine`, and `rswag-specs` (development and test).

Patches of the app's files (`adapter.rb`):

- `RoutesPatch`: mounts `Rswag::Api::Engine` at `/api-docs` and, last, `AethorDocs::Engine` at `/`, or at `/docs`
  when the app has its own root, which `init` then says (`PageRoutesPatch`, for an app whose earlier page `init`
  keeps: `/api-docs` and `root "docs#index"`, no engine);
- `RubocopPatch`: the exclude rswag's request specs need, and the staging and review environments;
- `TestHostsPatch`: `www.example.com` in the hosts of `config/environments/test.rb`.

It needs a Gemfile and `config/routes.rb`.

## rswag_rapidoc

The same as `rswag_scalar` (`extends: rswag_scalar`: its files, gems and patches), with
[RapiDoc](https://rapidocweb.com/) as the viewer. Choose it in the app's `.aethorify.yml`:

```yaml
adapters:
  api_docs: rswag_rapidoc
```

| App file | Policy |
|---|---|
| `config/initializers/aethor_docs.rb` (`config.viewer = :rapidoc`) | written once |

Switching between the two adapters replaces the initializer when the app never changed it.

## Both adapters

`aethor:endpoint` writes, for either, the named schemas of the resource (`spec/openapi/<plural>.rb`) and the
request spec (`ENDPOINT_PARTS`: `openapi_schemas`, `request_spec`).

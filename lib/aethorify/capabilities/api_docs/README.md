# api_docs

The OpenAPI document of the app's API, and the page that renders it.

## rswag_rapidoc (default)

The request specs document the API with [rswag](https://github.com/rswag/rswag);
`rails rswag:specs:swaggerize` writes `swagger/v1/swagger.yaml`, and [RapiDoc](https://rapidocweb.com/)
renders it at the root of the app.

| App file | Policy |
|---|---|
| `spec/swagger_helper.rb`, `spec/support/openapi_components.rb` | written once |
| `swagger/v1/swagger.yaml` | written once |
| `config/initializers/rswag_api.rb` | written once |
| `app/controllers/docs_controller.rb`, `app/views/docs/index.html.erb` | written once |
| `spec/controllers/docs_controller_spec.rb` | written once |
| `public/rapidoc/rapidoc-min.js` (RapiDoc 9.3.8, licence next to it) | written once |

Gems: `rswag-api`, and `rswag-specs` (development and test).

Patches of the app's files (`adapter.rb`):

- `RoutesPatch`: mounts `Rswag::Api::Engine` at `/api-docs` and the docs at the root, unless the app
  has its own root, which `init` then warns about;
- `ReekPatch`, `RubocopPatch`: the excludes `DocsController` needs, and the staging and review
  environments;
- `TestHostsPatch`: `www.example.com` in the hosts of `config/environments/test.rb`.

It needs a Gemfile and `config/routes.rb`.

`aethor:endpoint` writes, for it, the named schemas of the resource (`spec/openapi/<plural>.rb`) and the
request spec (`ENDPOINT_PARTS`: `openapi_schemas`, `request_spec`).

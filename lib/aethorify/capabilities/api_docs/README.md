# api_docs

The OpenAPI document of the app's API, and the page that renders it.

## rswag_scalar (default)

The request specs document the API with [rswag](https://github.com/rswag/rswag);
`rails rswag:specs:swaggerize` writes `swagger/v1/swagger.yaml` (and one document per API version: `swagger/v2/swagger.yaml`...), and [Scalar](https://scalar.com/)
renders it at the root of the app with the Aethor look and feel: the palette, the Exo 2 typeface and
the crystal mark of [aethorframework.org](https://aethorframework.org/), in light and dark mode (it
follows the system until the reader picks one). The top of the sidebar shows the floating crystal of the site, a link
to it ("Powered by Aethor" on hover), and the title of the OpenAPI document (`info.title` in `spec/swagger_helper.rb`, which `DocsController` reads from
the newest version's document, without the version it ends with: "orders API V2" is "orders API", since the
version selector sits under it), the page opens with its `info.description`, and the foot of the sidebar
reads "Powered by Aethor · Scalar", where "Aethor" and "Scalar" are the links, next to the light/dark toggle. The page turns off Scalar's telemetry, developer tools,
AI agent and "Open API Client" button, sends Try it requests through no proxy (`proxyUrl` is empty),
and loads nothing from a CDN.

| App file | Policy |
|---|---|
| `spec/swagger_helper.rb`, `spec/support/openapi_components.rb` | written once |
| `swagger/v1/swagger.yaml` | written once |
| `config/initializers/rswag_api.rb` | written once |
| `app/controllers/docs_controller.rb`, `app/views/docs/index.html.erb`, `app/lib/openapi_documents.rb` | written once |
| `spec/controllers/docs_controller_spec.rb`, `spec/lib/openapi_documents_spec.rb` | written once |
| `public/scalar/standalone.js` (Scalar API Reference 1.88.0, licence next to it) | written once |
| `public/aethor/brand.css`, `public/aethor/aethor-logo.svg` (the brand any viewer can use: palette, typeface, floating mark, credits) | written once |
| `public/aethor/fonts/exo-2-latin-{400,600}.woff2` (Exo 2, SIL OFL 1.1, `OFL-Exo2.txt` next to them) | written once |
| `public/scalar/aethor.css`, `public/scalar/aethor.js` (the brand on Scalar: its colors, the mark and the credits in its sidebar) | written once |

An app that ran `rails g rswag:install` before `init` has the installer's `spec/swagger_helper.rb` and
`config/initializers/rswag_api.rb` (`upstream:` in `adapter.yml`). `init` replaces them while the app has
not changed their code; reformatting and comments do not count, and the app's own comments go with them.
When the app changed one, `init` keeps it and, on every run, says what it lacks: `OpenapiComponents` in
`spec/swagger_helper.rb` (the named schemas of `spec/openapi/`), `swagger_filter` in the initializer (the
name and description the workspace gives the service).

`app/lib/api_reference.rb` and `spec/lib/api_reference_spec.rb` (0.7.1 and earlier) are the same two files under their old names (`renamed:` in `adapter.yml`): the app's changes to them count as changes to the group, and `init` removes them only when it updates the group.

An app set up with RapiDoc (0.2.x and earlier) that does not choose `rswag_rapidoc` gets the Scalar
page and its controller spec when it never changed them, and loses `public/rapidoc/rapidoc-min.js` when
it is the copy `init` wrote.

**Versions.** `OpenapiDocuments` finds the documents `swagger/v*/swagger.yaml`. With one version Scalar opens it. With several it gets one source per version, the newest first and the default, and shows a selector at the top of the sidebar; the version goes in the URL (`/#v1`, `/#v2`), so each one has a link. Every document is also served at `/api-docs/<version>/swagger.yaml`.

Gems: `rswag-api`, and `rswag-specs` (development and test).

Patches of the app's files (`adapter.rb`):

- `RoutesPatch`: mounts `Rswag::Api::Engine` at `/api-docs` and the docs at the root, unless the app
  has its own root, which `init` then warns about;
- `ReekPatch`, `RubocopPatch`: the excludes `DocsController` needs, and the staging and review
  environments;
- `TestHostsPatch`: `www.example.com` in the hosts of `config/environments/test.rb`.

It needs a Gemfile and `config/routes.rb`.

## rswag_rapidoc

The same as `rswag_scalar` (`extends: rswag_scalar`: its gems, patches and other files), with
[RapiDoc](https://rapidocweb.com/) as the page at the root. Choose it in the app's `.aethorify.yml`:

```yaml
adapters:
  api_docs: rswag_rapidoc
```

| App file | Policy |
|---|---|
| `app/views/docs/index.html.erb` (the RapiDoc page) | written once |
| `spec/controllers/docs_controller_spec.rb` | written once |
| `public/rapidoc/rapidoc-min.js` (RapiDoc 9.3.8, licence next to it) | written once |

RapiDoc's page opens one document, `/api-docs/v1/swagger.yaml`, with no version selector: that is Scalar's. It does not write `public/scalar/` nor `public/aethor/` (`omit:`): the brand is Scalar's only, for now. Switching between the two adapters replaces the
page and its spec, and removes the other viewer's script, when the app never changed them.

## Both adapters

`aethor:endpoint` writes, for either, the named schemas of the resource (`spec/openapi/<plural>.rb`) and the
request spec (`ENDPOINT_PARTS`: `openapi_schemas`, `request_spec`).

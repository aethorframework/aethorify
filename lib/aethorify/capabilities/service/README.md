# service

What describes the service to an Aethor orchestrator: one file, `aethor.yml`, at the root of the app.

## aethor_yml (default)

Writes `aethor.yml` once, with the app's alias as `metadata.name` and `spec.runtime: rails`. Every other
field has a default in the schema, so the operator adds only what differs (`spec.http.port`,
`spec.build`, `spec.database`, `spec.requires`...). The first line points editors at the
[schema](https://schema.aethorframework.org/service/v1.json).

From then on the file is the operator's, except `spec.api`, which `init` keeps in step with the API
versions of the app:

- It lists `swagger/v*/swagger.yaml`, the documents rswag writes (the same rule as the API reference page),
  and writes `spec.api.versions` (one `name` and `openapi` path each, oldest first) and `spec.api.openapi`
  (the newest). With one version it writes `openapi` alone. While no document exists yet it assumes `v1`,
  as the page does: `api_docs` writes `swagger/v1/swagger.yaml` in the same run, and `init` decides what to
  apply before it does.
- It edits only those two keys, as text, so the rest of the file and its comments stay. Other keys under
  `api` stay.
- It does not run on `aethorify g`: a version exists when `rake rswag:specs:swaggerize` writes its
  document, not when the generator writes the controller.
- It is present when the file exists and `spec.api` matches the documents, so `init` plans the adapter
  again after a `v2` appears.

`init` also reports what the schema rejects in the file (`aethor.yml /spec/runtime: ...`). The schema is
the copy of `service/v1.json` of [`aethorframework/schema`](https://github.com/aethorframework/schema) in
`aethor_yml/schema/service-v1.json`, so it works offline. To move to a newer schema, copy the file from that
repository and check it with the spec of the adapter.

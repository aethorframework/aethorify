# Updating a vendored build

Some files under `lib/aethorify/capabilities/*/*/templates/public/` are third-party builds, vendored as
published: Scalar's `standalone.js`, RapiDoc's `rapidoc-min.js` and the Exo 2 fonts. Never edit them.
Replace them with a newer official build.

1. Download the official build and replace the file.
2. Update its version and its licence next to it, and in `THIRD_PARTY_LICENSES.md`.
3. Follow [changing a template](changing-a-template.md): `rake file_history`, snapshots, and a try in a
   [sandbox app](trying-the-packaged-gem.md).
4. Open the API docs page of that app in a real browser. A blank page means a configuration error in
   the OpenAPI document. In Scalar's `x-scalar-environments`, `variables` must be a list of
   `{name, value}` items; a map renders only the background.
5. Note the new version under `## [Unreleased]` in `CHANGELOG.md`.

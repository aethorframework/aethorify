# api

How the app's endpoints read requests and write responses.

## json_api (default)

[JSON:API](https://jsonapi.org/) documents, with Blueprinter for the resources and Dry::Validation for
the input.

| App file | Policy |
|---|---|
| `app/blueprints/application_blueprint.rb` (`< Aethorify::Blueprint`) | written once |
| `app/contracts/application_contract.rb` | written once |

Patches of the app's files (`adapter.rb`):

- `ApplicationControllerPatch`: `ApplicationController` includes `Aethorify::JsonApi`; an app that
  changed its own `JsonApi` concern keeps including it;
- `AutoloadLibPatch`: `config.autoload_lib` ignores `lib/generators`, which Zeitwerk cannot load.

It removes the copies an older aethorify wrote of what is now in the gem: the generators always, and the
JSON:API concern, its initializer and their specs when the app never changed them.

`aethor:endpoint` writes, for it, the blueprint, the contracts, the controller and its routes
(`ENDPOINT_PARTS`).

The controller and its routes belong to an API version (`V1::OrdersController`, `namespace :v1`, `/v1/orders`);
the blueprint and the contracts are shared by every version.

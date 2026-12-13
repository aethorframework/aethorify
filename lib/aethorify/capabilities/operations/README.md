# operations

Where the app's business logic lives: one operation per use case, and organizers that chain them.

## dry_operation (default)

| App file | Policy |
|---|---|
| `app/operations/application_operation.rb` (`< Aethorify::Operation`) | written once |
| `app/operations/application_organizer.rb` (`include Aethorify::Organizer`) | written once |

It adds the `aethorify` gem itself, which brings dry-operation, dry-validation and Blueprinter, and the
base classes the app's thin bases inherit from. It is present only when the Gemfile declares it, as an
app an older aethorify set up does not. It removes the copies of `OperationContext` and the operation
specs an older aethorify wrote, when the app never changed them.

`aethor:endpoint -o` writes one operation per action, with its spec (`ENDPOINT_PARTS`: `operations`).

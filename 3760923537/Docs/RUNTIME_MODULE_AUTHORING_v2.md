# Runtime Module Authoring v2

This v2 draft is superseded by the current public third-party SDK documents.
Keep this file as a compatibility redirect for old links.

Current entry points:

- `Docs/ThirdPartyRuntimeSdk.md`
- `Docs/ExternalSDK_P1_Usage_Guide.md`
- `Samples/ThirdPartyRuntimeSkeleton/README.md`
- `Docs/ThirdPartyRuntimeTestingChecklist.md`

## What Changed

The public third-party path no longer asks add-ons to follow the main mod's
internal runtime tutorial directly. Instead, add-ons register public API objects
and let the main mod host them:

1. Register a profile contributor, runtime system, command handler, or panel
   provider from C#.
2. Bind XML to stable full keys such as `my.cool.mod/alien-scanner-runtime`.
3. Store runtime values in the main mod's external key-value state envelope.
4. Use copied SDK snapshots and facade methods for read/cargo/launch data.
5. Route writes through commands or documented SDK transactions.

## Compatibility Note

This v2 draft has been replaced by the current third-party SDK documents. Use
`Docs/ThirdPartyRuntimeSdk.md` as the main entry point, and read
`Docs/ExternalSDK_P1_Usage_Guide.md` when you need copied snapshots, cargo
transactions, or launch quotes.

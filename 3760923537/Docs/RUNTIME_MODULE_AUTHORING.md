# Runtime Module Authoring

This file is kept as a redirect for older links. The previous contents described
the main mod's internal runtime-system style; third-party authors should now
start from the public SDK documents below.

Use the current documents instead:

- `Docs/ThirdPartyRuntimeSdk.md` for third-party runtime modules, state,
  commands, UI panels, and boundaries.
- `Docs/ExternalSDK_P1_Usage_Guide.md` for copied read snapshots, cargo
  transaction facades, launch read/quote, and launch rule providers.
- `Samples/ThirdPartyRuntimeSkeleton/README.md` for a compact working example.
- `Docs/ThirdPartyRuntimeTestingChecklist.md` before releasing an add-on.

## Short Guidance

Third-party add-ons should use the public registration APIs instead of copying
the main mod's internal runtime-system pattern. Bind those registrations from
XML with stable keys.

Use:

- `ShuttleProfileAPI.RegisterProfileContributor`
- `ShuttleRuntimeAPI.RegisterRuntimeSystem`
- `ShuttleCommandAPI.RegisterCommandHandler`
- `ShuttleUIAPI.RegisterModulePanelProvider`
- `ShuttleExternalSDK` facade methods for copied SDK data

Avoid:

- direct `ShuttleController` access,
- live `ShuttleRuntimeState` or `ShuttleAssemblyState`,
- cargo backend or holder reflection,
- launch service mutation,
- runtime system activation from XML class names.

## Compatibility Note

This file remains only as a redirect for older links. Third-party authors should
start with `Docs/ThirdPartyRuntimeSdk.md` and
`Samples/ThirdPartyRuntimeSkeleton/README.md`. The core model is: add-ons
declare capabilities, read snapshots, and submit controlled requests; the main
mod owns state and performs the actual writes.

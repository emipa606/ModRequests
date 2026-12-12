# SDK QA Third-Party Runtime v1 Candidate ExecPlan

## Goal

Freeze the currently exposed third-party Profile/Runtime/Command/UI SDK as a verifiable
v1 candidate by updating samples, documentation, and public API comments without adding
new runtime hooks or UI capabilities.

## Scope

This plan does:

- Update `Samples/ThirdPartyRuntimeSkeleton` to cover profile contributor, runtime system,
  panel provider, panel command contribution, command handler, XML binding, and README.
- Add SDK documentation for profile, runtime, state, launch, command, UI panel, panel
  commands, metrics, and forbidden boundaries.
- Update the third-party runtime testing checklist.
- Add missing XML summary comments to the existing public SDK types where needed.

This plan does not:

- Add new public APIs or change API shapes.
- Add runtime hooks, UI zones, windows, metrics types, or cross-owner command/panel support.

## Progress

- 2026-05-14: Started SDK-QA v1 candidate pass.
- 2026-05-14: Updated third-party runtime skeleton sample with profile contributor, runtime system, panel provider, panel command contribution, command handler, XML keys, and README.
- 2026-05-14: Added `Docs/ThirdPartyRuntimeSdk.md` covering Profile, Runtime, state envelope, launch hooks, commands, UI panels, panel command contributions, metrics, and forbidden boundaries.
- 2026-05-14: Rewrote `Docs/ThirdPartyRuntimeTestingChecklist.md` for the full SDK chain from baseline through save/load and missing third-party mod recovery.
- 2026-05-14: Added missing public XML summaries and refreshed early-phase comments on existing SDK public types without changing API shapes.

## Verification

- 2026-05-14: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- 2026-05-14: Checked sample C# namespace usage; sample code references public API namespaces plus the public profile extension interfaces only.

## Decision Log

- 2026-05-14: SDK-QA is documentation/sample/comment-only for public surface stability.
- 2026-05-14: Cross-owner panel/command operation remains forbidden for v1 candidate documentation.
- 2026-05-14: Metrics are documented as framework-measured diagnostics, not a third-party reporting interface.

## Outcome

- Third-party SDK v1 candidate documentation and sample coverage are complete.
- Main project still compiles; no new runtime hooks, UI zones, or public API shapes were added.

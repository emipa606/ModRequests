# Core Assembly Profile ExecPlan

## Scope

Land the first current-`Source/` core orchestration loop:

- add a thin `CompModularShuttleCore`
- add a thin `ShuttleController`
- let the controller own `ShuttleAssemblyState`
- let the controller rebuild a non-persistent `ShuttleProfile`
- keep the implementation limited to assembly orchestration and profile derivation

Out of scope:

- runtime systems
- bridge sync
- read model / command
- real control UI window
- cargo runtime truth
- launch/world travel behavior

## Decisions

- `Building_ModularShuttle` remains the host object and UI/gizmo surface.
- `CompModularShuttleCore` is only a lifecycle seam between the host and the controller.
- `ShuttleController` currently orchestrates only assembly state and profile rebuild.
- `ShuttleProfile` remains non-persistent and is rebuilt on demand from `ShuttleAssemblyState`.
- Current profile sections stay minimal and reflect only stats already expressible by the current segment/module defs.
- Module contribution aggregation is dispatched by module type handlers instead of hard-coded type-cast chains in the main build loop.
- Battery-derived flight support is currently exposed as battery capacity, matching the project terminology that it is a load/range conversion budget rather than runtime electrical storage.
- Mass capacity is currently derived from battery capacity, and install-time mass admission is checked by the controller against the current derived profile before mutations are applied.
- Profile build diagnostics are now structured records (`ProfileBuildIssue`) instead of raw strings so they can be reused by logging, read models, and future UI surfaces.
- Host/control UI wiring is exposed as a seam now, but real UI integration remains out of scope for this pass.
- Until richer segment defs exist, current profile aggregation intentionally centers on layout plus module-driven stats such as module mass, reactor output, battery-derived complexity capacity, and cargo-group count.

## Progress

- [completed] Add thin core comp and controller for assembly/profile orchestration
- [completed] Add minimal non-persistent shuttle profile and profile builder
- [completed] Connect `Building_ModularShuttle` to the core/controller seam
- [completed] Refactor module contribution aggregation into module-type handler dispatch
- [completed] Add mass-capacity profile aggregation and controller-side install admission checks
- [completed] Replace raw string profile issues with reusable structured issue records

## Validation

- Not run yet. This pass is structure-first.

# P2C Non-CE Reload Job ExecPlan

## Progress

- [x] Scope CE out for this implementation pass.
- [x] Change reload command semantics to request reload instead of directly starting runtime reload.
- [x] Add manual reload state and command toggle.
- [x] Add first-pass pawn WorkGiver/JobDriver for cargo-backed manual reload.
- [x] Tune point-defense and CIWS firing cadence.
- [x] Clean active ammo XML to current 6mm/30mm/70mm resources and project-owned textures.

## Verification

- [x] `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- [x] XML parse smoke check for English/Chinese Keyed files and new weapon reload Job/WorkGiver defs.
- [x] Verified no `BaseResource`, retired future ammo defNames, old 20mm recipe, or invalid vanilla resource texture paths remain under active Def/Language/Source search scope.
- Pending: RimWorld manual playtest for automatic priority, pawn job fallback, cancel behavior, and high-rate firing.

## Decision Log

- CE compatibility is unsupported in this version. Main DLL keeps no CE hard reference and no CE bridge.
- Manual reload job v1 only consumes ammunition already available through the shuttle cargo broker. It does not scan or steal map-ground ammo.
- Automatic reload has priority: WorkGiver skips weapons that the current automatic/logistics path can handle.
- Burst weapons author `ammoPerShot` to match burst projectile count so magazine cost tracks projectile count at fire-cycle start.
- Ammo ThingDefs inherit `ResourceBase`; visuals use existing project texture paths to avoid missing vanilla resource texture errors.

## Outcome

- Implemented the non-CE reload request/manual job path, manual reload toggle, unsupported CE scope note, and first-pass PD/CIWS cadence tuning.
- Release build passes; RimWorld in-game validation remains pending.

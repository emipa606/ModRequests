# Prison/Medical UI Admission Performance Hardening

This ExecPlan is a living document. Keep `Progress`, `Surprises & Discoveries`, `Decision Log`, `Verification`, and `Outcome` current while the work proceeds.

## Purpose / Big Picture

In large mod lists, opening or interacting with the shuttle control window must not trigger repeated map path searches for every possible prisoner/patient and carrier pair. A player who clicks a prisoner or Medical Bay admission order twice must also not silently restart the same pawn job. After this change, module summaries remain available to navigation and issue panels, while expensive action detail is generated only for the active Prison Cell or Medical page. Exact reachability and reservation checks remain authoritative at command/job start, so the optimization must not allow invalid admission or change holder, save/load, cargo, or launch-transfer truth.

## Scope and Guardrails

- Keep profile, assembly, runtime, holder, cargo, and launch-transfer ownership unchanged.
- Keep UI read-only and route all orders through existing commands/services/jobs.
- Do not add a broad manager or superclass. Use a small read-detail request and focused builder overloads.
- Do not persist caches or add save-schema fields.
- Do not run candidate scans or surgery-option generation when their page is closed.
- Do not use pathfinding or reservation probes while building candidate/worker lists. Commands and job pre-reservations perform exact validation.
- Make same actor/target/shuttle admission orders idempotent for Prison Cell and Medical Bay.
- Replace per-tick full admission revalidation in admission JobDrivers with cheap continuation checks; retain exact checks at reservation and final admission boundaries.

## Progress

- [x] (2026-08-26) Created checkpoint commit `fbfb1bd8` before the fix.
- [x] (2026-08-26) Correlated Player.log and save evidence: the prisoner carry job completed, but `Source.ControlModel` reached roughly 1.3 seconds per rebuild while the job travelled.
- [x] (2026-08-26) Identified repeated candidate/carrier path and reservation probes in Prison Cell and analogous Medical Bay read-model construction.
- [x] (2026-08-26) Added page-scoped control read detail and preserved lightweight summaries.
- [x] (2026-08-26) Removed pairwise path/reservation probes from Prison Cell and Medical Bay display builders.
- [x] (2026-08-26) Added admission/care-order idempotency and cheap JobDriver continuation validation.
- [x] (2026-08-26) Audited Habitat and Mech Charger builders; both only project installed/held state and do not run candidate-to-worker pathfinding.
- [x] (2026-08-26) Built successfully and ran content validation with zero failures; final diff hygiene remains recorded below.

## Surprises & Discoveries

- `ShuttlePrisonCellReadModelBuilder` validates up to 64 prisoner candidates against up to 32 carriers in both directions; each exact validator can call `CanReach`, `CanReserve`, and a full spawned-pawn job scan.
- The Medical Bay read model has the same candidate/carrier pattern and additionally creates every supported surgery/body-part option for every held human patient during every control-model refresh.
- Habitat and Mech Charger read-model builders only project held occupants and need values; neither performs candidate-to-worker pathfinding.
- The observed capture showed the Prison Cell runtime tick itself was cheap; the stall was on the UI control-model source read.

## Decision Log

- 2026-08-26: Page availability and issue summaries remain part of the base control model. Only action-detail lists (admission candidates/carriers and surgery options) become page-scoped.
- 2026-08-26: Candidate lists may show a statically eligible pawn before exact path/reservation validation. This matches vanilla-style command authority: failure is reported when the player selects the concrete order, avoiding speculative pathfinding during repaint/cache refresh.
- 2026-08-26: No holder-transfer, cargo-transfer, launch, rollback, or save/load structure will be modified by this plan.
- 2026-08-26: Prison care availability is exact only while the Prison Cell page requests action detail. Other pages keep occupancy/need summaries and suppress speculative "care blocked" warnings rather than running worker/path checks in the background.
- 2026-08-26: Same prisoner/patient admission and care orders are rejected before `TryTakeOrderedJob`, so repeated clicks do not reset travel progress. Medical assignment failures release the admission reservation created by the service.
- 2026-08-26: Running admission jobs keep exact validation at initial reservation and final holder admission. Per-tick continuation checks retain actor/patient/module/power/transfer validity but do not rerun pathfinding, reservation probes, or full admission-user scans.

## Implementation Plan

1. Add a small internal detail-flags enum at the presentation/read-port boundary. Pass the active page through the UI read-model source/cache and request Medical or Prison action details only for their pages.
2. Overload the Medical Bay builder so summary/patient health remains available, but surgery options and admission candidates are omitted unless Medical detail is requested. Build display carrier eligibility without path/reservation calls and compute current admission use once per detail build.
3. Overload the Prison Cell builder so profile, supply policy, counts, and held-prisoner state remain available, but candidate/worker action lists are omitted outside the Prison page. Within the page, use static worker eligibility; exact pair validation remains in the command/service.
4. Reject/no-op duplicate same-order assignment before replacing an existing job. Check `TryTakeOrderedJob` and release Medical Bay admission reservations when assignment fails.
5. Add cheap continuation methods for the Prison and Medical admission drivers. Use exact validators for initial reservations and final holder admission, not every travel tick.
6. Validate the old-style project includes if any file is added, then run diff hygiene, Release build, and content validation.

## Concrete Steps

From the repository root:

    git diff --check
    dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
    powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1

Manual checks:

- Open Main/Cargo/Defense/Settings and confirm no Prison/Medical candidate scan or surgery list is constructed.
- Open Prison Cell with many pawns; candidate and worker lists appear without a long UI stall.
- Assign a carry order, click it again, and confirm the original job start/path is not restarted.
- Confirm unreachable prisoner/carrier pairs fail at command time with the existing reason.
- Repeat the same checks for Medical Bay self-admit and carried-admit.
- Confirm a valid carry still admits exactly one pawn and releases reservations on success/failure.
- Confirm Crew page still shows Habitat, Medical, Mech Charger, and Prison occupants.
- Confirm issue/navigation panels retain module availability, occupancy, food, power, and treatment summaries.

## Verification

- 2026-08-26: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors after the final code changes.
- 2026-08-26: `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures after final localization and code polish; English and Chinese keyed validation each scanned 3526 unique keys.
- 2026-08-26: `git diff --check` passed; output contained only the repository's existing LF-to-CRLF conversion warnings.
- 2026-08-26: Static audit found no `CanReach` or `CanReserve` calls in any `Source/Core/**/*ReadModelBuilder.cs`, and no admission-user/path/reservation scan remains in the Prison/Medical admission JobDrivers' per-tick continuation path.
- In-game 400-mod-list timing and admission behavior remain manual verification items for the user.

## Outcome

- The captured 1.3-second control-model failure mode has been removed from background control-model refresh: closed pages no longer build Prison/Medical action matrices, open-page lists no longer perform pairwise path/reservation probes, and surgery options are Medical-page-only.
- Prison Cell and Medical Bay admission travel no longer reruns exact path/reservation/admission-user checks every tick. Repeated admission, prisoner care, and Medical Bay treatment orders no longer replace the same active order.
- Habitat and Mech Charger did not contain the same map-wide pairwise validation pattern, so no behavior change was made to those builders.

## Idempotence and Recovery

The changes are read-side/cache and job-assignment guards. Rebuilding the project is repeatable. No persisted data migration is involved. If a page-detail regression appears, the detail flags can be reverted without touching holders or saves. Existing in-progress jobs keep their JobDefs/targets and should remain loadable; continuation predicates only reduce repeated validation work.

## Interfaces and Dependencies

- `IShuttleCachedControlReadPort` receives an internal detail request alongside the cached cargo snapshot.
- `ShuttleControlReadModelCache` keys its control-model cache by requested detail.
- `ShuttleMedicalBayReadModelBuilder` and `MedicalBayPatientSnapshotBuilder` receive focused booleans for action/surgery detail.
- `ShuttlePrisonCellReadModelBuilder` receives a focused boolean for action detail.
- Existing `MedicalBayAdmissionValidator` and `PrisonCellAdmissionValidator` remain the exact command/reservation/final-admission authorities.

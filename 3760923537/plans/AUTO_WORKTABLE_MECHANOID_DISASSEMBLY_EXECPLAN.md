# Auto WorkTable Mechanoid Disassembly ExecPlan

## Goal

Add first-pass Auto WorkTable support for shredding loaded cargo mechanoid corpses through the existing shuttle processing pipeline.

## Scope

- Support only the vanilla `ButcherCorpseMechanoid` recipe from `TableMachining`.
- Keep ingredient consumption and product deposit inside the existing cargo broker staging / pending product transaction.
- Generate products from the staged corpse's `InnerPawn.def.butcherProducts`.
- Do not use vanilla jobs, bills, spawned workbenches, map stockpiles, live mechs, downed mechs, or non-mechanoid corpses.

## Progress

- [x] Read current Auto WorkTable catalog, ingredient, product, runtime, cargo broker, read model, and UI paths.
- [x] Add narrow catalog support for `ButcherCorpseMechanoid`.
- [x] Add mechanoid corpse ingredient availability/resolution.
- [x] Add staged corpse product generation from `butcherProducts`.
- [x] Add minimal Processing read-model/UI labels.
- [x] Build validation.
- [x] Content validation.
- [x] Replace string-based special product check with `SpecialProductType.Butchery` enum comparison.
- [x] Add Processing read-model/UI preview for available mechanoid corpse count, candidate corpse, and estimated products.
- [x] Match vanilla TargetCount behavior by rejecting DoUntilStock for dynamic mechanoid disassembly products.

## Verification

- PASS: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- PASS: `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`
- PASS: AWT-M2 `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- PASS: AWT-M2 `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`
- PASS: AWT-M3 `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- PASS: AWT-M3 `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`

## Decision Log

- Use a hybrid approach: reuse vanilla `ButcherCorpseMechanoid` selection/work amount, but execute it through shuttle-owned cargo staging and product creation.
- First implementation handles only cargo-held dead mechanoid corpses. Other corpse types and `SmashCorpseMechanoid` are out of scope.
- The cargo broker remains unchanged. The ingredient resolver resolves the vanilla mechanoid corpse filter to a concrete loaded corpse `ThingDef`; final mechanoid validation and products are based on the staged `Corpse.InnerPawn`.
- Build validation confirms direct `SpecialProductType.Butchery` comparison is available in the current RimWorld API.
- AWT-M2 preview remains read-only. It uses the cargo inventory snapshot's matching corpse `ThingDef` counts, resolves generated corpse defs back to `ingestible.sourceDef`, and previews that mech pawn def's `butcherProducts` without touching staged ingredients or cargo holders.
- Vanilla `ButcherCorpseMechanoid` has `specialProducts=Butchery`, no fixed `products`, and no special `RecipeWorkerCounter`, so vanilla TargetCount is not available. AWT follows that behavior by allowing one-shot/repeat/forever and rejecting DoUntilStock for this dynamic-output recipe.

## Outcome

AWT-M1 is implemented. Processing can expose/select `ButcherCorpseMechanoid`
from the machining table source bench, stage one loaded mechanoid corpse from
shuttle cargo, generate products from the staged corpse's
`InnerPawn.def.butcherProducts`, consume the staged corpse only after products
are durable in pending output, and then deposit products through the existing
cargo broker retry path.

AWT-M2 adds clearer Processing page preview data for the same recipe: stock
count, first candidate corpse label, estimated products when the generated
corpse def exposes its mech pawn source, and a vary-by-corpse notice when
multiple corpse defs are loaded. Runtime transaction behavior is unchanged.

AWT-M3 prevents dynamic-output mechanoid disassembly from being configured as
DoUntilStock. Runtime command validation rejects the policy with a localized
reason, the production loop fails closed for old saves already in that mode,
and the Processing policy dialog greys out DoUntilStock for the selected
recipe. Fixed-product recipes keep their existing DoUntilStock behavior.

# Auto Kitchen CK2 Animal Butchery ExecPlan

## Goal

Add ordinary animal corpse butchery to the existing Auto WorkTable / Auto Kitchen processing pipeline.

## Scope

- Support only vanilla `ButcherCorpseFlesh`.
- Stage one fresh non-humanlike non-mechanoid animal corpse from loaded shuttle cargo.
- Generate meat/leather/body products into pending products and deposit through the existing cargo broker retry path.
- Keep mechanoid disassembly on its existing AWT-M1 path.
- Do not support humanlike corpses, mechanoid corpses, rotten corpses, live/downed animals, map stockpiles, vanilla jobs/bills, `GenRecipe.MakeRecipeProducts(...)`, thoughts, precepts, tales, or blood side effects.

## Progress

- [x] Inspect current Auto WorkTable catalog, ingredient resolver, product factory, runtime transaction, cargo broker, read model, and UI paths.
- [x] Add animal butchery utility and read-only preview helper.
- [x] Add predicate-based cargo staging for a real corpse instance.
- [x] Add catalog and runtime support for `ButcherCorpseFlesh`.
- [x] Add animal butchery product creation from staged corpse data.
- [x] Add Processing read-model/UI display and translations.
- [x] Build validation.
- [x] Content validation.

## Verification

- PASS: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- PASS: `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`

## Decision Log

- CK2 uses a shuttle-specific animal butchery product path instead of vanilla `GenRecipe.MakeRecipeProducts(...)` because vanilla butchery can depend on worker pawn/map context and trigger humanlike-related side effects.
- Predicate-based staging is required for runtime correctness because freshness and race checks belong to the actual cargo-held corpse, not only the aggregate corpse `ThingDef`.
- Read-model preview remains best-effort from the cargo inventory snapshot. Runtime predicate staging remains the authoritative filter for rotten/humanlike/mechanoid rejection.
- Processing tooltip explicitly calls out that rotten corpses can be over-counted by the snapshot preview but are ignored at runtime; no cargo snapshot expansion was added for CK2.
- Dynamic-output butchery rejects DoUntilStock for now. RepeatForever/RepeatCount/OneShot are the supported policies until a cargo-aware counter is designed.

## Outcome

CK2 is implemented and statically validated. Auto Kitchen now sources `TableButcher`
alongside `ElectricStove`; the generic Auto WorkTable runtime can expose
`ButcherCorpseFlesh`, stage one fresh supported animal corpse by predicate from loaded
cargo, create meat/leather/body products from the staged corpse, destroy the corpse only
after pending products are durable, and deposit products through the existing retry path.
Humanlike, mechanoid, and rotten corpses are rejected by the runtime predicate. No
vanilla job/bill, `GenRecipe.MakeRecipeProducts(...)`, pawn side-effect, CK1 cooking
transaction change, or mechanoid disassembly rewrite was added.

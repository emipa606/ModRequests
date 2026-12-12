# Auto Kitchen CK1 ExecPlan

## Goal

Add a first-pass Auto Kitchen module variant that reuses the existing Auto WorkTable runtime to cook fixed-product food recipes from loaded shuttle cargo ingredients.

## Scope

- Add an Auto Kitchen `ShuttleAutoWorkTableModuleDef` variant.
- Source recipes from the vanilla `ElectricStove`.
- Use Cooking virtual skill so stove recipes with skill requirements are available.
- Reuse the existing Auto WorkTable runtime, cargo broker, staged ingredient owner, pending product owner, and deposit retry flow.
- Register staged ingredient defs on products with `CompIngredients`.
- Do not add ordinary butchery, corpse processing, pawn jobs, map stockpile access, vanilla workbenches, or vanilla food poisoning.

## Progress

- [x] Inspect Auto WorkTable module def, catalog, ingredient resolver, product factory, runtime, and Processing read model paths.
- [x] Add `CT_Shuttle_AutoKitchen_Basic` module def.
- [x] Configure `ElectricStove` recipe source and Cooking virtual skill.
- [x] Add `CompIngredients` registration for fixed products using staged ingredients.
- [x] Show Auto Kitchen workbenches as Kitchen in the Processing page read model.
- [x] Remove pending/unavailable workbench tooltip copy from implemented Kitchen workbenches.
- [x] Add English and Chinese translation keys.
- [x] Build validation.
- [x] Content validation.

## Verification

- PASS: CK1 `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- PASS: CK1 `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`
- PASS: CK1 tooltip follow-up `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- PASS: CK1 tooltip follow-up `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`

## Decision Log

- CK1 treats Auto Kitchen as sealed standardized equipment. It does not call `GenRecipe.MakeRecipeProducts(...)` and does not trigger vanilla food poisoning, because vanilla food poisoning depends on a real cook pawn and room cleanliness. If balancing needs a failure chance later, it should be a separate shuttle-specific system.
- CK1 keeps the current ingredient resolver limitation: each `IngredientCount` is satisfied by one cargo `ThingDef`; it does not mix multiple ingredient defs to satisfy one nutrition requirement.
- CK1 does not expose or implement `ButcherCorpseFlesh`; corpse handling remains reserved for a later CK2 plan.

## Outcome

CK1 is implemented and validated. The new Auto Kitchen module sources fixed-product
recipes from `ElectricStove`, uses the existing Auto WorkTable processing pipeline,
records staged ingredient defs on products with `CompIngredients`, and appears as a
Kitchen workbench in the Processing read model without the pending workbench tooltip.
No CK2 butchery, corpse handling, vanilla job/bill execution, or vanilla food
poisoning path was added.

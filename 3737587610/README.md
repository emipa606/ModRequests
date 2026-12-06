# Ghosts (RimWorld mod scaffold)

When your colonists die, some of them don't leave. A ghost here is **the actual
deceased pawn** — same name, backstory, skills, and relationships — not a
generic spook. Whether they pass on or linger depends on how they died and how
you treated them.

This is an **early, build-ready scaffold**, not a finished Workshop mod. The
core loop works; several richer features are deliberately stubbed with clear
extension points. Read "What's wired up vs. stubbed" before you start.

---

## Why this isn't just another ghost mod

Existing ghost mods (e.g. *Hauntings and Ghosts*, *Cybranian – Anomaly Ghosts*)
spawn **generic** spooks that haunt a room and get exorcised. The gap they all
leave open — and what this mod targets — is **identity**: this is *Hank, who you
let bleed out in the freezer*, lingering with his grudges and bonds intact.

---

## Folder structure

```
Ghosts/
├─ About/About.xml                      Mod metadata (no dependencies)
├─ Defs/
│  ├─ HediffDefs/Hediffs_Ghosts.xml     The "spectral" hediff (marker + comp)
│  └─ ThoughtDefs/Thoughts_Ghosts.xml   How the living react
├─ Languages/English/Keyed/             Letter + inspect strings
├─ Assemblies/                          Build output goes here (empty until built)
└─ Source/                              C# — build this into Assemblies/
   ├─ Ghosts.csproj
   └─ Ghosts.cs                         ALL C# in one file (Harmony-free):
        #region MapComponent ...        - detects deaths by polling corpses
        #region Core logic   ...        - qualification, disposition, business
        #region HediffComp   ...        - per-tick aura, needs, passing-on
        #region GameComponent...        - tracks ghosts for escalation
```

## Building

You need the .NET SDK and (on your own machine) internet for NuGet restore.
No Harmony reference is required.

```bash
cd Ghosts/Source
dotnet build -c Release
```

The DLL lands in `Ghosts/Assemblies/Ghosts.dll`. Put the whole `Ghosts/` folder
in `RimWorld/Mods/` and enable **Ghosts**. No load-order requirements.

The `.csproj` pulls one reference from NuGet (`Krafs.Rimworld.Ref`). Set its
`Version` to match your RimWorld build. If you'd rather reference your local
install, the csproj has a commented `HintPath` block — uncomment and fix paths.

---

## What's wired up vs. stubbed

**Working core loop**
- Death detection WITHOUT Harmony: a `MapComponent` polls for fresh corpses
  each interval (the game auto-instantiates it; no patching, no registration).
  A `processed` set + first-load seeding + a freshness window prevent
  double-ghosting or ghosting pre-existing/hauled-in corpses.
- Qualification gate: violent death and/or close bonds or a grievance, with a
  configurable chance. All toggleable in mod settings.
- Disposition: **Friendly** (beloved), **Vengeful** (wronged — killed by a
  colonist or organ-harvested), or **Restless**.
- Ghost spawns as a copy of the deceased: name, backstory, skills/passions, and
  direct relationships carried over; "spectral" hediff applied.
- Ongoing aura via `HediffComp_Ghost`: friendly ghosts comfort survivors who
  loved them; vengeful ghosts disturb the living (and hit their killer harder).
- Unfinished business + passing on: avenge death / reunite with lover / proper
  burial. When resolved, the ghost moves on and bonded survivors get closure.
- Letters on appearance and on passing.

**Stubbed / extension points (search the code for these)**
- **Escalation** — `GameComponent_Ghosts.GameComponentTick` counts vengeful
  ghosts but does nothing with it yet. Hook ambient dread here (flickering
  power, temperature drops, a custom incident when the count climbs).
- **Séance / medium system** — not built. Add a shrine `ThingDef` + a job to
  let a high-Social/psychic pawn negotiate with or resolve a ghost.
- **Recruiting the dead** — friendly ghosts are spawned on the player faction
  but have no special "incorporeal colonist" job set; they use the normal think
  tree. Decide if you want them assignable to work.
- **Ectoplasm resource**, **grave-desecration anger**, **death-anniversary
  manifestations** — all clean adds on top of the existing comp.

## Known-hard parts (need real C#/in-game iteration)

- **Walk through walls** — true wall-phasing needs custom pathing
  (`PawnPathFollower` / region-cost overrides). Not attempted here.
- **Semi-transparent rendering** — needs a `PawnRenderer` Harmony patch or a
  graphic override; the closest existing ghost mod flagged this as a C#-only
  problem too. Currently ghosts render as normal pawns.
- **Hard-to-hit incorporeality** — approximated with high armour in the hediff
  stage, not a real damage-immunity system.
- **`PawnGenerationRequest` signature** shifts between game versions. If
  `SpawnGhost` won't compile, adjust the named args to your target version —
  that constructor is the single most version-sensitive line.
- **Relationship copy** in `CopyIdentity` is the fiddliest live-behaviour piece;
  expect to iterate it in-game.
- **Killer lookup is reflection-based and best-effort.** With no Harmony there's
  no `DamageInfo`, so `FindKillerBestEffort` mines the battle log via reflection
  (private, version-dependent field names) wrapped in try/catch. If it can't
  find a killer, the ghost just falls back from "avenge death" to another
  business. This is the soft spot to verify in-game.
- **No-Harmony tradeoffs:** if a body is destroyed (no corpse), there's no ghost;
  and "violent vs peaceful" death is inferred from the corpse's injuries rather
  than a real `DamageInfo`.

## Vanilla base vs. Anomaly (the fork you didn't pick)

This is built **vanilla-friendly** — no DLC. If you later want an Anomaly
flavour, the natural swaps are: drive manifestations through Anomaly's entity /
psychic-ritual systems, reframe disposition as a corruption track, and tie
"passing on" to a containment/study loop instead of unfinished business.

## License / attribution

Your project — set your `packageId`, author, and Harmony id (`yourname.ghosts`)
before publishing.

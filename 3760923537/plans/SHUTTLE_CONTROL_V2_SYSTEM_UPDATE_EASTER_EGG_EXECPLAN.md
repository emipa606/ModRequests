# Shuttle Control V2 System Update Easter Egg ExecPlan

## Goal

Add a per-shuttle, persisted Shuttle Control V2 system auto-update sequence:

- Opening the V2 control panel compares the current mod version against the
  per-shuttle last-shown version when no update is already pending.
- The first known version is recorded without playing the update animation.
- A later version mismatch schedules the update for the next open and appends
  a one-time system message to the current message list.
- The next open plays an 8 second SystemUpdate animation using the first boot self-check layout without tips.
- Completing or skipping the animation marks the pending version as shown and
  clears the pending state.

## Constraints

- Pure UI/version-notice sequence only.
- Do not change gameplay, cargo, medical, defense, launch, assembly, command, or shader behavior.
- Persist pending update state per shuttle instance in the core comp.
- Player-facing text must be localized.
- Random update steps are chosen only when scheduling, then saved. Random
  chance no longer decides whether to schedule.

## Progress

- [x] Extend boot animation mode and boot animation port.
- [x] Persist pending system update state in `CompModularShuttleCore`.
- [x] Add centralized system update chance/step utility.
- [x] Add SystemUpdate animation drawing.
- [x] Append prepared message to current V2 messages when scheduling.
- [x] Add localization.
- [x] Add DevMode force-roll entry for deterministic testing.
- [x] Build.
- [x] Replace random chance scheduling with version-gated scheduling.
- [x] Share mod version resolution with the Settings page.
- [x] Persist last-shown and pending system-update versions.

## Verification

- Pending state survives save/load.
- First boot animation and normal short animation remain unchanged unless pending SystemUpdate exists.
- SystemUpdate clears when finished or skipped.
- Build command:
  `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- Result: passed, 0 warnings, 0 errors.
- Version-gated trigger update build:
  `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- Result: passed, 0 warnings, 0 errors.
- Content validation after version-gated trigger update:
  `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`
- Result: passed.

## Decision Log

- Use a small code utility for trigger chance and step selection instead of adding a new Def, keeping the easter egg isolated from gameplay data.
- Store the scheduled step keys in the shuttle core comp so each shuttle has independent pending state.
- Use the existing first boot self-check visual layout for SystemUpdate, but omit tips and swap in the saved 4-step update sequence.
- The DevMode entry forces the next panel open to schedule the prepared notice, matching the real random-hit flow; the update animation then plays on the following open.
- Version changes, not random chance, now schedule normal system updates.
- The current implementation remains per-shuttle because the existing boot
  animation state lives on `CompModularShuttleCore`; a global once-per-save or
  once-per-player policy would need a separate settings/world component later.
- Dev forced scheduling remains available and uses the same pending animation
  flow without reintroducing normal random scheduling.

## Outcome

Implemented. Shuttle Control V2 now supports a persisted per-shuttle pending system update sequence. It records the first known mod version without playing, schedules a prepared update notice when a later version is detected, plays on the next open, and marks that version shown when the update animation finishes or is skipped. The old random daily trigger has been removed from the normal path.

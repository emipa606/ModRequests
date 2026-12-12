# COCKPIT_CREW_AND_LOGISTICS_NOTICE

## Purpose

Add two small readiness/notice improvements without changing cargo, medical, habitat,
refrigerated cargo, or production gameplay flows.

## Scope

- Launch validation requires at least one living colonist already loaded in the shuttle
  transporter/cockpit contents.
- V2 shared system messages warn when installed automatic cargo-dependent work cannot run
  because no enabled cargo logistics core is available.
- User-visible text uses Keyed translations.

## Non-Goals

- No new automatic logistics behavior.
- No direct mutation of cargo holders, ThingOwners, AssemblyState, or runtime buckets.
- No UI writes outside existing command/service paths.
- No changes to medical treatment, habitat dining, cold transfer, or auto worktable state machines.

## Progress

- [x] Created plan.
- [x] Add launch colonist validation.
- [x] Add V2 logistics dependency notices.
- [x] Add Chinese/English translation keys.
- [x] Build verification.

## Verification

- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- Passed with 0 warnings / 0 errors.

## Decision Log

- Treat "cockpit" as currently loaded transporter contents, matching the existing Crew page
  projection that labels loaded pawns as inside cockpit.
- V2 logistics notices are display-only warnings. They do not enforce new gameplay blocks.
- The launch crew requirement reads `ShuttleCargoSnapshot` only; it does not inspect or mutate
  CompTransporter.innerContainer directly.
- Logistics dependency detection uses installed module Def types and refrigerated cargo snapshots
  rather than hardcoded user-facing text.

## Outcome

- Launch targeting and final launch confirmation now require at least one loaded living colonist
  when the cargo snapshot is available.
- V2 system messages warn when Habitat cargo food, Medical cargo medicine, refrigerated
  auto-transfer, or AutoWorkTable cargo ingredients cannot run because no enabled cargo
  logistics core is available.

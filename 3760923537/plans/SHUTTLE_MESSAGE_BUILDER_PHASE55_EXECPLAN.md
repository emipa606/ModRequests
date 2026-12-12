# Phase 55: ShuttleControlV2MessageBuilder Split

## Scope

Split shared V2 message aggregation and formatting helpers out of
`ShuttleControlV2MessageBuilder` without changing gameplay, controller APIs,
action routers, XML, Defs, save keys, or language XML credits.

## Progress

- Extracted cargo and operational notice construction to
  `ShuttleCargoMessageBuilder`.
- Extracted system message append/deduplication helper logic to
  `ShuttleControlSystemMessageBuilder`.
- Extracted issue formatting, display-name replacement, tooltip, and time chip
  formatting to `ShuttleMessageFormattingHelper`.
- Moved `ShuttleSystemMessageTracker` to its own file under `UI/V2/Messages`.
- Kept `ShuttleControlV2MessageBuilder` as the orchestration entry for:
  `Build`, `BuildSystemMessageCandidates`, and `ToMessageRows`.

## Verification

- Release build passed:
  `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- Final validation for this phase should also run:
  `git diff --check`

## Decision Log

- Dedicated defense, medical, processing, and external runtime message builders
  were not created because the current message builder does not contain
  separate page-specific message sections for those subsystems. Existing
  medical/prison/processing checks are resource/logistics notices and remain
  grouped with cargo operational notices.
- Helper classes are `internal static`; no controller/runtime/public API was
  exposed or changed.
- `ShuttleSystemMessageTracker` remains `internal sealed` with the same type
  name and namespace, preserving existing callers.

## Outcome

- Message order, severity, text, translation keys, tooltip content, duplicate
  suppression, and null fallback behavior are intended to remain unchanged.
- No gameplay/runtime, cargo backend, medical runtime, launch/holder transfer,
  XML, Def, save key, or language XML credits were changed by this phase.

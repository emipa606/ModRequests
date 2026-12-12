# Progress UI 01 Video Edit

## Purpose / Big Picture

Create a repeatable local media pipeline for a RimWorld mod development progress video that demonstrates the current UI and assembly flow without modifying the original NVIDIA recording.

## Scope

- Create `_DevMedia/ProgressVideos/ui_01/raw`, `output`, and `tmp` media workspace folders.
- Add `tools/video/edit_progress_ui_01.py` to copy source media, probe video metadata, generate ASS subtitles, and render preview/final MP4 outputs with FFmpeg.
- Generate `progress_ui_01_edit_plan.json` describing copied paths, clip timing, speed changes, freezes, DEV overlay masking, and subtitles.

## Non-Goals

- Do not modify source gameplay, architecture, save/load, cargo, launch, holder transfer, or runtime systems.
- Do not edit the original NVIDIA recording in place.
- Do not add new third-party Python dependencies.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- User-provided video brief in the current task.

## Architecture Constraints

- This is a developer media tooling task only.
- No `AssemblyState`, `ShuttleProfile`, `RuntimeState`, UI command, bridge, cargo, holder, or launch behavior is changed.

## Touched Files

- `tools/video/edit_progress_ui_01.py`: repeatable Python + FFmpeg edit pipeline.
- `plans/PROGRESS_UI_01_VIDEO_EXECPLAN.md`: task execution record.
- `_DevMedia/ProgressVideos/ui_01/raw/*`: copied input media.
- `_DevMedia/ProgressVideos/ui_01/output/*`: generated videos, subtitles, and edit plan.
- `_DevMedia/ProgressVideos/ui_01/tmp/*`: generated temporary render files.

## Migration / Save-Load Risk

No save/load risk. This task does not change defs, Scribe labels, persisted fields, runtime state buckets, holder records, world objects, or skyfaller payloads.

## Implementation Plan / Milestones

### Milestone 1

- Action: Create media workspace directories and add the repeatable script.
- Verification: Inspect script arguments and generated path conventions.

### Milestone 2

- Action: Run the script against the selected NVIDIA recording and `About/preview.png`.
- Verification: Confirm copied raw files, ffprobe metadata, Chinese font detection, ASS generation, and both MP4 outputs.

### Milestone 3

- Action: Validate repository hygiene for the tool changes.
- Verification: Run `git diff --check`.

## Verification Commands

```powershell
python tools\video\edit_progress_ui_01.py --project-root . --source-video "<recording>" --cover-image About\preview.png
```

```powershell
git diff --check
```

Source build and content validation are not required for this media-only tooling task; no game source, defs, or language files are changed.

## Manual Test Matrix

Not required for this task; no holder/cargo/launch behavior changed.

## Progress

- [x] Created media workspace directories.
- [x] Added initial ExecPlan.
- [x] Added repeatable video edit script.
- [x] Copied project cover to `raw/ui_01_cover.png`.
- [x] Confirmed user-copied recording and normalized it to `raw/ui_01_raw.mp4`.
- [x] Rendered preview/final outputs.
- [x] Generated contact sheet.
- [x] Applied second-pass subtitle/style/mask-only adjustments.
- [x] Re-rendered preview/final outputs after second-pass adjustments.
- [x] Generated 5-second contact sheet for subtitle alignment review.
- [x] Ran repository hygiene check.

## Surprises & Discoveries

- `python` is available.
- `ffmpeg` and `ffprobe` were not found on PATH during initial inspection.
- `About/preview.png` is available as the local cover image.
- The requested recording exists in raw media as both `RimWorld 2026.06.18 - 13.08.41.06.mp4` and normalized `ui_01_raw.mp4`.
- FFmpeg local tool check passed:
  - `_DevMedia/ProgressVideos/ui_01/tmp/ffmpeg/bin/ffmpeg.exe`: present, version `8.1.1-essentials_build-www.gyan.dev`.
  - `_DevMedia/ProgressVideos/ui_01/tmp/ffmpeg/bin/ffprobe.exe`: present, version `8.1.1-essentials_build-www.gyan.dev`.
- Source duration reported by ffprobe is `191.898144s`, slightly shorter than the nominal `03:12.0` plan endpoint.
- Round 2 updated subtitle text and schedule only; no clip structure, intro lore, source ranges, speed settings, or freeze frames were changed.

## Decision Log

- Use hard cuts instead of decorative transitions to match the requested restrained style.
- Keep subtitles in a left-bottom ASS information card to avoid RimWorld's bottom command UI and top shuttle controls.
- The script now also auto-detects FFmpeg binaries placed under `_DevMedia/ProgressVideos/ui_01/tmp/ffmpeg/bin` so a local extracted FFmpeg bundle can be used without modifying system PATH.
- Applied one technical-only fix during first render: clamp the final source segment to actual source duration when the recording ends a fraction of a second before `03:12.0`. The creative plan, subtitles, and segment order were not changed.
- Round 2 removed the DEV/log masking layer entirely. The intro cover's dark overlay remains because it belongs to the requested title card, not the DEV mask.
- Round 2 removed the ASS blue decorative line and orange text emphasis. Original-video subtitles now use a plain left-bottom semi-transparent black info card with white text.
- Round 2 changed original-video subtitle `InfoCard` font size from `38` to `46`; intro subtitles keep `IntroCard` size `38`.
- Round 2 replaced the inaccurate fast-build subtitle with `加速建造过程。`.

## Outcome / Handoff

- Actual render command:

```powershell
python tools\video\edit_progress_ui_01.py --project-root . --source-video "_DevMedia\ProgressVideos\ui_01\raw\ui_01_raw.mp4" --cover-image "_DevMedia\ProgressVideos\ui_01\raw\ui_01_cover.png" --output-dir "_DevMedia\ProgressVideos\ui_01\output" --keep-tmp
```

- Output files:
  - `_DevMedia/ProgressVideos/ui_01/output/progress_ui_01_preview_720p.mp4`
  - `_DevMedia/ProgressVideos/ui_01/output/progress_ui_01_final_1080p.mp4`
  - `_DevMedia/ProgressVideos/ui_01/output/progress_ui_01_subtitles.ass`
  - `_DevMedia/ProgressVideos/ui_01/output/progress_ui_01_edit_plan.json`
  - `_DevMedia/ProgressVideos/ui_01/output/progress_ui_01_contact_sheet.jpg`
  - `_DevMedia/ProgressVideos/ui_01/output/progress_ui_01_contact_sheet_5s.jpg`
- ffprobe results:
  - Preview video: `1280x720`, `30/1`, duration `183.333008s`.
  - Preview audio: `aac`, `2` channels.
  - Final video: `1920x1080`, `30/1`, duration `183.333008s`.
  - Final audio: `aac`, `2` channels.
- Round 2 output sizes:
  - Preview: `18,058,516` bytes.
  - Final: `55,351,389` bytes.
  - ASS subtitles: `3,000` bytes.
- Contact sheet path: `_DevMedia/ProgressVideos/ui_01/output/progress_ui_01_contact_sheet_5s.jpg`.
- Checkpoints:
  - The original prerequisite section is present after the intro.
  - The construction source section is present as a `x4` fast-forward segment.
  - Subtitles render in a larger left-bottom info card and avoid the top controls, right module list, and bottom command bar.
  - DEV/log masking has been removed; the source image is visible without any masking or blur in that region.
  - Blue subtitle line decoration has been removed.
  - Settings subtitle mentions weapon values, colors, and data refresh frequency.
  - Intro uses `_DevMedia/ProgressVideos/ui_01/raw/ui_01_cover.png`.
- Secondary adjustment needed: not from the current 5-second contact sheet and keyframe check.

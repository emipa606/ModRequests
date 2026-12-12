# Shuttle Integrations Layout

This mod package keeps optional third-party integrations inside the main shuttle
mod directory, while compiling their C# code into a separate assembly.

Active integration files are organized as follows:

- `Source/Integrations/CT_Shuttle_Integrations.csproj`
  - Builds `Assemblies/CeleTech_Shuttle_Integrations.dll`.
  - References the main `CeleTech_Shuttle.dll` but is not part of the main
    shuttle assembly.
  - The main `Source/CMC_Shuttle_Extension.csproj` builds this project after the
    main assembly, so the normal main build produces both DLLs.
- `Defs/Integrations/<integration-name>/`
  - Defs owned by integration modules.
- `Patches/Integrations/<integration-name>/`
  - Optional mod patches and compatibility rewrites.
- `Languages/<language>/.../CT_Shuttle_Integrations*.xml`
  - Translation files for integration-owned defs and keyed UI text.
- `Textures/...`
  - Shared integration textures that must be loaded by the main mod package.

Runtime and panel registration keys use the stable owner prefix:

`celetech.shuttle.extension.integrations`

The old separate additional-module metadata and generated release artifacts are
kept only as a local ignored archive under `Integrations/LegacyAdditionalModule`.

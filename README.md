# Stronghold Architect 3D — Foundation Alpha v0.01.1

Independent native Godot project. No HTML, browser wrapper, cloud service or login required.

## Run
1. Extract this ZIP into a new folder.
2. Open Godot 4 (tested with 4.7.2), choose Import, and select project.godot.
3. Press F5. Enter a numeric world seed, then choose New settlement.

WASD pans, Q/E rotates, wheel zooms, Space pauses, 1/2/3 sets clock speed, Esc opens menu.
Use Save in the HUD and Load saved settlement in the menu. Settings persist locally.
Seeded landscape, starter fortress, open gate, three buildings, crops, trees and ten static placeholder residents are included. Primitive original geometry is a blockout, not final semi-realistic art. This is not yet an RTS simulation.

## Windows release
Install matching Godot export templates in Editor > Manage Export Templates. Create build/ if needed and export the existing Windows Desktop preset via Project > Export. Or run:
```
godot --headless --path . --export-release "Windows Desktop" build/StrongholdArchitect3D.exe
```
The preset embeds the project data. Windows export was attempted here but the matching templates were not installed; no EXE is included. No Windows runtime verification was performed.

## Verification
```
godot --headless --path . --editor --import --quit
godot --headless --path . -- --smoke-test
```
Expected result: PHASE1_SMOKE_PASS. Test covers initial world, resident count, regenerating the seed, saving/loading, menu navigation and settings panel.

## Scope and provenance
Both original repositories were read only. No original source or third-party assets were copied into this prototype; procedural placeholder art and scripts are original. The FDFD map-editor shared-builder approach and Stronghold Architect ten-minute clock informed the architecture. See docs/INTEGRATION.md. A new remote repo was not created: authenticated creation capability was unavailable. This source can be committed to an independent repository.

### Save hotfix v0.01.1
Save settlement or F5 shows a visible confirmation. Load restores seed, time, camera, and speed, then pauses for inspection. Existing version 1 saves remain compatible. The previous save is retained as a backup. Cross-process persistence and backup recovery are checked during CI.

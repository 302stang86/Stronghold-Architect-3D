# Stronghold Architect 3D — Foundation Alpha v0.30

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

### Phase 2 map editor (v0.10)
Open Map editor from main menu. WASD pans, wheel zooms, Tab changes top-down/3D view, Q/E rotates 3D view. Choose seed, size and biome, then Generate. Select Place and a medieval asset, click terrain; Select picks nearby placed objects, right-click moves the selected object; Apply changes rotation/scale. Raise/Lower/Smooth/Flatten use a click brush. Ctrl+Z/Y undo/redo; Delete removes selected prop. Export/import versioned JSON maps or Preview as settlement; save the preview with F5. Custom map saves include terrain and props. The editor uses original procedural blockout assets and visual water pieces; physical water, navigation, NPCs on custom maps and detailed construction are future phases.

### Highlands hotfix (v0.10.1)
New Highlands generation uses broader, smoother landforms and approximately 75% fewer sampled peaks. Existing map files without a terrain generation marker retain legacy terrain. Other biomes are unchanged.

### Phase 3 construction (v0.20)
In a settlement press B or Build. Choose part, floor, direction and action. Click the terrain on the 4 m grid. Floors support walls, doors, windows, stairs, roofs and furniture. Upper floors require floors below. Enclose floor cells with walls/doorways/windows to assign room purposes. Show selected floor for interior visibility. Costs consume initial wood and stone; no refunds. Saves include construction data; old saves remain supported. This is an immediate-placement construction prototype: physical workers, structural engineering, navigable stairs, and economic production are later phases.

### Riverlands and Coastal terrain fix (v0.20.1)
New maps use continuous carved riverbeds or coastlines with a connected ocean, sand banks, and dry-land vegetation. Saved generation versions 1 and 2 retain original terrain. Regenerate to use the new terrain. Water is visual; swimming, boats and water pathfinding are future work.

### Phase 4 residents (v0.30)
People (N) opens resident profiles and customization: name, profession, outfit, hair, color, skin, height, body width, personality, and assignment. Apply changes, then use Control selected or C for direct camera and WASD movement; Q/E rotates, C returns to strategy. Residents have prototype idle/walking animations and simple courtyard movement; jobs influence rally locations and rest behavior. Save stores profiles and positions. Models remain procedural blockout geometry. Full pathfinding, animated work, character combat, recruitment and economic production remain future work.

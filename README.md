# Stronghold Architect 3D — v2.41

The current Windows build adds the 2,048 × 2,048 m Act I map, the field journal and explored-area map, wildlife coats and rabbit burrows, and the courtyard tutorial boundary.

- [Download the v2.41 Windows release](https://github.com/302stang86/Stronghold-Architect-3D/releases/tag/Windows-1cfe31ec4e3a).
- To edit the game, open `project.godot` in Godot **4.7.2**. Press F5 and select **New game · Shattered Horizon**. Use **Frontier sandbox · New settlement** to start the separate strategy mode.
- In Act I, press **J** for the field journal. Press **Tab** to free the cursor and click the book icon.

The editable project was restored using available project sources and scripts and assets recovered from the published v2.41 executable. Some recovered scripts have regenerated formatting and some imported art was converted back into editable assets. The Windows release contains the original verified executable.

## Earlier project documentation

Independent native Godot project. No HTML, browser wrapper, cloud service or login required.

## Run
1. Extract this ZIP into a new folder.
2. Open Godot 4 (tested with 4.7.2), choose Import, and select project.godot.
3. Press F5. Enter a numeric world seed, then choose New settlement.

Settlements open in third person. WASD moves, the mouse turns, Space jumps, Shift sprints, P pauses, and F or right-click attacks. Left-click or E interacts. Hold Alt for the pointer and press B to switch between the ruler and the strategy/build camera.
Use Save in the HUD and Load saved settlement in the menu. Settings persist locally.
Seeded landscape, starter fortress, open gate, three buildings, crops, trees and ten customizable residents are included. Primitive original geometry is a blockout, not final semi-realistic art. The settlement economy is an early RTS simulation prototype.

## Windows release
Install matching Godot export templates in Editor > Manage Export Templates. Create build/ if needed and export the existing Windows Desktop preset via Project > Export. Or run:
```
godot --headless --path . --export-release "Windows Desktop" build/StrongholdArchitect3D.exe
```
The preset embeds the project data. The Windows build workflow exports and packages the executable for native Windows field testing.

## Verification
```
godot --headless --path . --editor --import --quit
godot --headless --path . -- --smoke-test
```
Expected result: PHASE1_SMOKE_PASS. Test covers initial world, resident count, regenerating the seed, saving/loading, menu navigation and settings panel.

## Scope and provenance
Both original repositories were read only. No original source or third-party assets were copied into this prototype; procedural placeholder art and scripts are original. The FDFD map-editor shared-builder approach and Stronghold Architect ten-minute clock informed the architecture. See docs/INTEGRATION.md. Development is published in the independent Stronghold-Architect-3D repository.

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


### Phase 5 settlement economy (v0.40)
Open Economy (M). Each ten simulated seconds, active workers generate supplies; pause stops cycles and 2x/3x speeds them up. General workers cover farming, lumber and mining. Assign specialist professions using People (N): cooks turn grain into food, blacksmiths smelt ore and make tools, scholars generate research, servants generate gold, and healers restore health. Kitchens and libraries improve output. Treasury and workshop room cells increase per-resource capacity; existing stock above capacity is retained. Wood, stone and gold are the same stock used by castle construction.

Choose limited, normal or generous food rations. Food shortages lower resident hunger and morale; severe hunger damages health. Rest restores energy. Recruit a new worker for 20 gold and 10 food when morale is at least 40 and housing permits. Starter capacity is 12, with two extra places per bed in an enclosed bedroom/barracks, capped at 50 residents. Economy state is saved in settlement version 6; older saves migrate with default economy supplies.

Resources are generated by role-based simulation, not physical collection and delivery yet. Research, tools, cloth and leather are tracked inventory for future gameplay systems; they do not yet unlock technology or equip characters. Production rates, ration costs, and housing are provisional balance values. Windows CI artifact is named Phase 5 (downloaded as Phase 5.zip).


### Phase 6 military and combat (v0.50)
Open Military (K). Select a resident to train as swordsman, spearman or archer using gold and materials (costs shown in panel). Existing guards are ready to defend. Select a soldier or All soldiers to issue Defend, Hold or Rally to map terrain. Automatic raiders arrive after 60 simulated seconds, then 120 seconds between defeated waves. Disable automatic raids or start a test raid in Military. Attack in direct control with F; the nearest clear enemy within weapon range is targeted. Combat uses cooldowns, weapon range, armor damage reduction and simple line-of-sight checks. Defeating a wave grants gold. Fallen residents stop moving and producing; recruitment can replace fallen roster slots. Save version 7 retains raid state, enemy positions/health, cooldowns and orders; versions 1–6 remain supported.

Combat is a prototype: ranged attacks are instantaneous with a brief tracer; navigation uses steering and collision rays with a starter castle gate approach, not full navmesh routing. No destruction or siege engines yet. Models are procedural placeholders, and training/raid timing and damage values are provisional. Windows artifact is Phase 6.zip.

### Phase 6 training hotfix (v0.50.1)
Military (K) now has separate trainee and command selectors. The trainee picker defaults to a living non-ruler civilian; the command picker lists only trained soldiers and All soldiers. Live training costs and immediate success/failure messages are next to the Train button. A one-time starter equipment allowance (40 gold, 10 wood, 6 iron, 4 cloth) is available in the Military panel in new or existing settlements. It may temporarily exceed normal stock capacity. Claim state persists across saves; older military snapshots retain their progress and can claim once. Normal training costs are unchanged. Automated tests exercise the actual UI button signals for all three classes rather than only the training method.

### Gameplay overhaul Phase 6A–D (v0.60)
New settlements use a world-based economy and start with ten residents (ruler, two guards, two builders, two farmers and three gatherers), a small keep, starter supplies including six iron, a farm, stockpile, granary and treasury. Two farmers and two gatherers begin assigned. Resource nodes are seeded, renewable and labeled; highlands have additional mineral veins, coastal/river maps have additional clay/food and shoreline fish. Wood/stone/ore/gold/silver/copper/clay and food are physically carried to dedicated storage before stock is credited. Smelters, blacksmiths, kitchens and libraries require assigned specialists; their outputs are delivered. Shared stock totals are tracked per resource with storage capacity based on completed buildings. No passive resource generation; food consumption occurs every 30 simulated seconds. Build (B) opens prebuilt templates only; existing saved modular structures remain. Place a blueprint on open ground, with rotation and reserved materials; available workers travel and build over time. Houses add six housing places, capped at 75. Click a farm, resource vein or blueprint to assign matching professions; People (N) changes professions; click or drag-select residents, Shift-click extends selection, right-click a site assigns matching workers or right-click terrain moves selected units. Ctrl+1–9 creates control groups; 1–9 selects them; speed buttons remain on HUD. Tab toggles top-down camera. Barracks must be constructed before selecting troop class and quantity; existing unassigned civilians travel to the barracks, then sequentially train for 15 simulated seconds each. Old K panel still issues military commands but direct training is disabled. Difficulty selector on New settlement offers Peaceful, Easy, Normal and Hard; first raids start after 600/360/180 simulated seconds on Easy/Normal/Hard, and repeat at corresponding intervals. Ten real minutes per in-game day at 1x. Save v8 preserves sites, deposits, cargo, assignments, training queues and difficulty; previous saves load with legacy structures and a new set of resource sites.

Prototype limitations: building meshes/crops are blockout models, physical work uses timers and visible carried crates rather than detailed mining/farming animations. Grid routing and collision steering support starter paths, but complex player layouts and all custom biomes require field testing. Construction is timed, not animated piece-by-piece. Processing inputs use shared delivered inventory, not a separate hauler network. Dedicated storage capacity is pooled by type rather than individual inventories. Control groups and temporary move commands are session-only; queued multi-step orders, minimap, direct enemy click targeting, disband UI and seasonal crop cycles remain follow-up polish. Existing standalone modular construction and old economy regression tests are preserved in test-only compatibility mode. New gameplay tests exercise physical timber delivery, builder and trainee movement, all three classes, farming, regeneration and save/load.

### Phase 7 — siege warfare (v0.70)
Starter castle walls, towers, gatehouse and houses plus player-built templates have structural health. Below 50% health geometry darkens; at zero health the structure becomes passable rubble. Destroyed buildings cease production and training, storage capacity and housing can be lost, and training queues at destroyed barracks are cancelled without refund. Click a damaged or destroyed structure for health and repair costs, then choose Repair / rebuild; available builders physically travel to the site, spend proportional materials and restore health at 12 HP per worker per simulated second. Existing starter wall segments collapse as groups, while player-built wall sections collapse independently. Raids from wave two include a ram or catapult; manual Start siege test raid in K can also be used in Peaceful mode. Enemy siege attacks target nearby structures; infantry can seek a destroyed wall breach. Build Battering ram, Catapult or Trebuchet templates, then assign workers as crew. These stationary defensive engines engage nearby raiders; catapult/trebuchet consume one stone per shot. Save v9 persists structural health, rubble, repair tasks, crew, siege cooldowns and enemy types. Prior saves migrate to intact structures while preserving existing settlements.

Prototype boundaries: siege engines are stationary defensive installations, not mobile attack units yet; projectiles use immediate damage plus a visual arc, not ballistic physics. Damage tint and rubble are procedural placeholders rather than fracture simulation. Starter geometry and functional templates are damageable; arbitrary decorative objects in custom editor maps and old modular pieces remain non-siege objects. Complex navigation, siege balancing and Windows gameplay still require field testing.

### Phase 8 — Dungeon exploration (v0.80)
Three seeded entrances appear on the world map: Forgotten Crypt (Tier I), Bandit Catacombs (Tier II), Deep Citadel (Tier III). Open Dungeons (J), choose a tier and Locate entrance, then click the physical stone entrance to discover it. Select one to four living residents (Ctrl-click; trainees cannot depart), then Enter discovered dungeon. The settlement simulation pauses during exploration. Control the leader with WASD; Q/R rotate the camera, F attacks the nearest visible enemy in reach, E opens a cleared chamber's chest or exits at the entry marker, Tab switches living leaders, Space pauses. Followers navigate the room grid and assist in combat. Enemies and final guardians scale with tier. Recover gold, iron, food and final-chest armor/weapon damage upgrades; supplies are added to settlement stock only upon returning through the entrance. Abandoning or losing the party loses unbanked loot; resident injuries and fatalities persist. Defeated enemies and opened chests persist, including after retreat, and cannot be farmed repeatedly. Unfinished enemy health resets on re-entry. Save from the settlement after returning, not during an active expedition. Save version 10 preserves dungeon discovery, cleared encounters, loot history and equipment bonuses; earlier saves are supported.

Dungeon art, animations and combat are prototype geometry, with connected seeded chambers and grid-based movement rather than handcrafted levels or advanced combat AI. The automated test checks entry via party UI, all three tiers' connectivity, walking/collision, combat, duplicate loot prevention, armor/weapon rewards, return delivery and save/load. Windows manual field testing intentionally skipped per user instruction; automated regression and Windows export remain mandatory.

## Phase 9 — Kingdom expansion
Press **L** or select **Kingdom** in the settlement HUD. Each seed generates 7–13 connected territories. Green is owned, tan neutral, red rival, blue allied. Select a territory to negotiate an alliance (20 gold), establish a neutral outpost (40 wood, 30 stone, 20 gold), buy/sell batches of 20 resources, or dispatch available soldiers against an unallied rival (5 food per soldier). Conquest is disabled in Peaceful mode. Expeditions use actual soldiers, remove them from home defense and dungeon selection until they return, and apply simulated battle damage. Outposts send renewable regional resources via timed caravans, which wait for home storage capacity. The kingdom layer is strategic/abstract: regional battles and settlements are not separate playable 3D scenes. Existing saves initialize a seeded kingdom on first load; version 11 preserves territories, alliances and pending missions. Press Space to pause/resume and F5 to save.

## Phase 9.1 — Controls foundation
Settings → Customize controls: choose Strategy, Character, Dungeon or Editor, select an action and press a replacement key. Conflicts and reserved keys are rejected; controls and mouse sensitivity are saved independently of settlements. Defaults: F1–F3 game speed, 1–9 recall groups and Ctrl+1–9 assign groups, Home centers the map, R rotates an active blueprint, H holds selected troops. Escape cancels placement/rally/drag, closes panels, clears selection, then returns to menu; right-click cancels a blueprint. Shift-click toggles unit selection and allows repeated blueprint placement; middle mouse drag rotates/tilts the strategy camera (rotates the dungeon camera). Direct and dungeon combat support left-click or F, and the direct follow camera supports wheel zoom. Barracks remain the training interface. The larger HUD redesign, minimap, orders/formation systems, advanced character movement, and other optional gameplay systems remain scheduled for subsequent updates.

## Phase 9.2 — Settlement interface
The top bar shows resources, population, clock, pause, speed, save, and menu. Click the resource totals for the economy panel. The bottom bar opens settlement tools and shows the names and health of selected residents. Click a resident entry to inspect their profile. The command buttons move residents or hold and defend with soldiers. Right-click world orders remain available.

Click the minimap to recenter the camera. Gold marks deposits, pale squares mark structures, green marks residents, red marks enemies, and the white outline indicates the approximate area in view.

Building templates can be filtered by category. A rotating footprint appears during placement and changes color based on the same checks used to place the blueprint.

## Phase 9.3 — Settlement and unit orders
Select soldiers and choose Line, Column, Wedge, or Box before issuing a move order. Attack move engages visible enemies en route. Shift-right-click open ground to add a waypoint, or hold Shift when confirming a destination from the command bar. Stop clears queued movement. Select a completed barracks and use Set rally point to send newly trained troops to that location.

Idle workers cycles through residents with no active work order. Automatic builder assignment can be toggled in Build. Construction and repair priorities decide which sites receive free builders first, and existing crews stay on their assignments. Explicit worker counts override automatic staffing for that site. Saves retain queues, rally points, priorities, and the automatic builder setting.

## Phase 10 — Graphics and performance
The settlement and map editor use procedural masonry, timber, roof tiles, and terrain materials. Coastal and river water have moving surface detail. Buildings have pitched roofs and facade details, and residents use work poses for tasks. The settlement clock drives daylight, dusk, and night. Dungeons use their local lighting.

Generated forests use instanced rendering. Resident geometry and materials are reused, and the graphics menu provides separate switches for dynamic shadows and detailed surfaces and atmosphere. Existing settlement saves and map files load into the updated presentation.

## Phase 11 — Playability and reliability
Open **Saved settlements** from the main menu or **Saves** in-game. The original save is Slot 1. Saving or loading a manual slot makes it the target for the quick-save key. The separate Autosave entry updates every 90 seconds of unpaused settlement play when enabled. If a primary is damaged, the load screen shows when a backup can be recovered. Existing saves stay compatible.

The site panel lists workers' current activity, including blocked routes, unavailable storage and training time. Barracks show eligible recruits and can use an alternative approach when the preferred entrance is obstructed. Move and attack-move use the same arrival distance as physical navigation. A waypoint that remains obstructed reports the problem and advances the queue.

## Phase 12 — Scenarios and Windows edition
Choose Scenarios from the main menu. First Settlement teaches housing, construction, and troop training. Hold the Keep starts a siege on command. The Lost Cache requires banking the final guardian chest. Beyond the Walls requires an alliance, an outpost, and a delivered trade. Difficulty changes the siege force, dungeon tier, or starting funds where applicable. Scenario progress is saved with the settlement. The Windows ZIP contains the game executable and a quick-start guide.

## Phases 13–15 — Field-test build
Phase 13 adds Shift sprint, stamina meters, and nearby interactions in direct control. The Character defaults are now Q/R to rotate and E to interact, matching dungeon interaction.
Phase 14 adds local scenario completion and best-difficulty records. Every scenario remains playable independently.
Phase 15 adds Performance, Balanced, and High detail presets plus a copyable field-test report. The Windows ZIP includes START-HERE.txt and FIELD-TEST.txt.

## Phases 16–20
Phase 16 adds two-point soldier patrols and selected-unit movement routes on the minimap. Phase 17 adds the resource capacity and inbound ledger, linked camp inspections, and site work pause/resume. Phase 18 adds variable caravan trade quantities and a kingdom-wide mission board. Phase 19 adds an expedition ledger and makes unbanked dungeon chests recoverable after abandonment. Phase 20 refreshes the Windows release and field-test checklist, and reduces repeated inspector and military work per frame.

## Phase 21 — Frontier scouting
New frontier settlements generate terrain, forty deposits, three dungeon entrances and regional strongholds from the world seed. Deposit allocation is 20% nearby, 35% mid-range and 45% distant. Nearby wood and stone support the initial settlement. Residents and watchtowers reveal terrain. Explored ground stays dim when no friendly unit is nearby, and rivals must be discovered before kingdom actions can target them. The fog state saves with the settlement. Existing saves, scenarios, and custom map previews use their original rules.

The ruler is selected when a settlement opens. Select another resident in People and choose Control selected to switch. The same shoulder controls are available in dungeons, including clicking chests and exits.

## Windows updates without ZIP files
The Windows release offers the executable and a SHA-256 checksum. For the existing `Downloads\Phase 20` installation, keep `Play-StrongholdArchitect3D.cmd` on your desktop and launch through it. The launcher checks the project's verified build, replaces only `StrongholdArchitect3D.exe` after download verification, and keeps one previous executable alongside it. If the update is unavailable, it launches the existing game. Saves remain in the game's normal local storage.

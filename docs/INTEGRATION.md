# Integration roadmap

Phase 1: independent foundation, menu, settings, strategy camera, seeded 256m blockout, local persistence.
Phase 2: extract compatible FDFD map_editor.gd / map_layout.gd / map_terrain.gd patterns, replace urban asset registry with medieval modules; retain versioned layout data and validate resource access.
Phase 3: construction jobs, openings, collision, multistory navigation, room types and build costs.
Phase 4: profile schema and compatible character builder / animation components; medieval meshes, NPC jobs, direct control.
Phase 5+: port JS economy and time rules, then combat, destructible buildings, dungeons and kingdom simulation.
Audit asset licenses and dependencies before importing. Pin source revisions and record adapted files. Never commit to either original game from this project.

Current limitations: original geometry is primitive blockout art; no collisions, NPC movement, full economics, character control, editor, battle or dungeon gameplay yet. Save stores seed, time and camera, not a full entity simulation. Headless only verification.

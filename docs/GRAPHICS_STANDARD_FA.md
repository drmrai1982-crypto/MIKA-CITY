# MIKA CITY — Final Graphics Standard (FA)

Status: approved by project owner on 2026-11-23.

## Visual direction
Use a professional, grounded hybrid style: realistic proportions, convincing silhouettes, physically plausible materials and restrained cinematic presentation, while keeping geometry, materials and rendering suitable for mid-range Android devices. The target is not photorealism at any cost and must never drift into toy-like, cartoon or low-poly presentation.

## Non-negotiable priorities
1. Mid-range Android smoothness and stable frame time.
2. Premium appearance at normal gameplay camera distance.
3. Offline-first: all shipped assets are local; no runtime asset downloads.
4. Free assets only, with exact per-file licence and creator attribution recorded.
5. Preserve vehicle physics, input, camera, race, pedestrian and networking systems while replacing visual assets in isolated steps.

## Asset quality tiers

### Player / showroom vehicles
- Six selectable slots remain flexible; exact make/model labels must match the actual approved asset.
- Target 25k–60k triangles after cleanup; higher only after device profiling.
- Distinct body, glass, lamps, tyres and rims; separate wheel pivots; usable cabin preferred.
- 1K textures by default; 2K only for a justified close-up asset.
- Only the selected premium vehicle is loaded into active gameplay.

### Ambient traffic
- Separate assets from showroom/player models.
- Target 3k–8k triangles for nearby traffic; 500–2k triangles or impostors at distance.
- No detailed interior requirement; reuse materials and texture atlases.
- Distance-based visibility/LOD and simple collision proxies.

### Buildings and streets
- Foreground buildings must use inspected, textured 3D assets or modular facade geometry with real depth, varied windows, entrances, roofline and material breakup. Repeated plain boxes are not acceptable as final foreground architecture.
- Use a consistent modern-city architectural language, with controlled variation in height, frontage and facade materials.
- Roads: asphalt material with subtle roughness/variation, clear lane markings, believable curb transitions, sidewalks, crossings and parking bays.
- Use shared 1K PBR materials for asphalt, concrete, brick/plaster, glass and metal where supported.
- Distant skyline may use simplified meshes, but silhouettes and proportions must remain credible.

### Public spaces and street life
- Central park must read as a designed public space: varied trees, planted areas, paths, seating, lighting and a focal feature.
- Pedestrians and street props should have coherent scale and restrained detail; avoid decorative clutter.

## Rendering and performance policy
- Keep GL Compatibility as the baseline until device profiling proves another renderer is better.
- Prefer shared materials, mesh reuse, static/baked lighting where practical, simple collision and LOD/visibility ranges.
- Avoid volumetric effects, excessive transparent surfaces, many real-time lights and expensive post-processing on the mobile baseline.
- Do not claim an FPS target until measured on a real mid-range Android device.
- Profile frame time, draw calls, triangle count, texture memory, CPU and GPU.

## Delivery gates
### Gate A — visual benchmark block
Build one representative block with two or three genuinely textured buildings, a finished road/crossing, sidewalk props, parked premium vehicle(s), lightweight traffic and a small pedestrian sample. Capture street-level and aerial views from Godot.

### Gate B — asset approval
For every third-party asset, retain source URL, exact licence, creator/attribution, original file, optimized GLB and import notes. Reject unclear, NC, ND, ripped or incompatible redistribution licences.

### Gate C — device validation
Import cleanly in the project's Godot version, run the preview and gameplay scenes, then profile on a real mid-range Android phone. Keep procedural fallbacks until the replacement passes all checks.

### Gate D — district rollout
Only after Gate A-C pass, reuse the approved building/material/vehicle kits across the wider city. Do not multiply unfinished placeholder assets across the map.

## Current known blockers (2026-11-23)
- Main gameplay environment in `scripts/city_demo.gd` is still predominantly procedural primitive geometry.
- `scripts/street_block_preview.gd` is also a procedural preview scaffold; facade detail built from boxes is not a substitute for finished architectural assets.
- The Tevy apartment LOD0 candidate is CC0 according to embedded metadata and the audit, but the converted local GLB still needs an actual Godot import/runtime inspection and screenshots.
- No premium player vehicle model has yet passed the complete licence, import, visual and device acceptance gates. Existing procedural vehicles remain fallbacks, not final quality.
- The current branch's successful smoke tests prove scene startup only; they do not prove premium visual quality or Android performance.

## Immediate next sequence
1. Verify the converted apartment GLB in Godot 4.4.1; inspect scale, orientation, textures and appearance.
2. Make that building the first approved foreground asset only after inspection.
3. Select one compatible CC0/clearly commercial street material and a small prop set; record licences.
4. Acquire and inspect one premium player-car model and one separate traffic model; do not wait for all six slots.
5. Replace the benchmark block's placeholder foreground assets, capture evidence, then profile on device.

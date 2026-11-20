# MIKA CITY — Realistic Mobile City Upgrade

## Goals
- Professional, grounded urban visuals; avoid cartoon/low-poly presentation.
- Free assets only, with licence terms recorded before inclusion.
- Godot 4 and Android-first performance.
- Preserve existing vehicle handling, camera, race, pedestrian, and touch-control logic while upgrading the environment in isolated steps.
- Keep the game playable offline; no runtime asset downloads or cloud dependencies.

## Existing baseline
The current gameplay world is generated in `scripts/city_demo.gd` from primitive boxes and spheres. It contains the road layout, buildings, traffic, park, vehicle, motorcycle, pedestrian mode, race checkpoints, cameras, HUD, and touch controls in one script. Environment work must be isolated from the driving systems.

The project currently uses the Godot GL Compatibility renderer in `project.godot`. Keep this as the initial broad-compatibility baseline until actual Android device profiling justifies a renderer change.

## Free asset candidates (reviewed 2026-11-21)
- **Hidden Alley Props** — 39 photorealistic CC0 glTF models, 1K textures; street lamps, cameras, shutters, utility boxes, bins, tyres, modular facades and fences. Source: https://hydethebooty98.itch.io/hidden-alley-props
- **City Street Props** — 14 lightweight GLB/glTF props, 4,824 triangles total; free personal and commercial use. Source: https://anass-damiri.itch.io/city-street-props-free-3d-godot
- **Street Kit: 10 Realistic Game-Ready Props** — free personal/commercial use; GLB source files, PBR maps and three LOD levels; verify the downloaded source package and licence file before import. Source: https://captured-worlds.itch.io/street-kit
- **ambientCG** — CC0 PBR surface materials for asphalt, concrete, brick and metal. Source: https://ambientcg.com/

Do not include paid packs. Do not use stylized low-poly packs for the prominent foreground buildings or player vehicles. Check each asset's actual licence file and attribution requirements before committing it.

## First playable visual slice
1. Create a separate environment scene or environment script for one compact street block; do not rewrite the complete gameplay script.
2. Replace the most visible placeholder building facades and street furniture first. Use real scale, restrained PBR materials, weathering, windows, entrances, sidewalks and road markings.
3. Keep the number of unique materials low; share materials and meshes where possible.
4. Use baked/static lighting where practical; avoid expensive real-time lights, volumetric effects and heavy screen-space effects on the mobile target.
5. Add mesh LOD and visibility ranges for distant buildings and props; test occlusion culling only where profiling shows a benefit.
6. Capture both street-level and aerial previews using `tools/capture_city.gd`.
7. Validate Android export and profile on a real mid-range phone before expanding the district.

## Acceptance checks
- The street-level preview reads as a believable modern city street, not a toy/blockout scene.
- No changes to vehicle physics or input behavior are included in the environment-only milestone.
- No asset is included without a verified free-use licence.
- No internet access is required at runtime.
- Performance is measured on device; do not claim a target frame rate until measured.

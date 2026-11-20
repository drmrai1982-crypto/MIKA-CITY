# MIKA CITY — Free Asset Audit

Reviewed: 2026-11-21

The game must remain free of paid asset dependencies. "Free to view" or a CC0 source collection does not mean every repackaged download is free.

## Primary building candidate — Tevy Apartment Block

- Source page: https://tevy.dev/models/apartment-block
- Pinned v2 GLB: https://tevy.dev/models/apartment-block/v2/lod0.glb
- Lower-detail versions: https://tevy.dev/models/apartment-block/v2/lod1.glb and https://tevy.dev/models/apartment-block/v2/lod2.glb
- The publisher states CC0 1.0, no attribution requirement.
- The model is presented as a modern six-storey mixed-use block with brick and rendered facade bays, balconies, black steel railings, ground-floor shops, entrance canopy, rooftop equipment and lit windows.
- Published LOD0: 53,690 triangles / 1.2 MB; LOD1: 20,050 triangles / 451 KB; LOD2: 836 triangles / 580 KB.
- Important dimensions discrepancy: the description says approximately 30 × 14 m and 20 m tall, while the metadata lists 30.24 × 22.32 × 17.3 m. Confirm imported bounds, orientation and scale in Godot before positioning.
- A catalogue preview image has been inspected, but the GLB binary could not be downloaded through the current tooling. The model has NOT been locally inspected or imported. It is a candidate, not an approved game asset.

## Isolated preview scaffold

- Added `scripts/apartment_asset_preview.gd` and `scenes/apartment_asset_preview.tscn`.
- The preview scene is separate from `gameplay.tscn` and does not change driving, traffic, vehicle physics, HUD, or touch controls.
- It expects the GLB at `res://assets/environment/apartment_block_lod0.glb`.
- Once the file is placed at that path, open `scenes/apartment_asset_preview.tscn` as the running scene in Godot to inspect the model under simple preview lighting.
- The scaffold has not yet been run in Godot. No screenshot or performance result is claimed.

## Other free source candidates

### 3DAssets.dev
- Source: https://3dassets.dev/
- API/search documentation: https://3dassets.dev/docs/api
- The catalogue states that published models are CC0 1.0 GLB downloads.
- Search results must be checked individually for visual style, scale, topology and mobile cost. Pixel-art and voxel results are not suitable for foreground use.

### Individual Poly Haven models
- Source: https://polyhaven.com/
- Original Poly Haven models and textures are CC0.
- Select individual assets from the original site.
- The third-party "Hidden Alley Props" itch.io repack currently displays a paid download price. Do not treat that repack as free.

### ambientCG materials
- Source: https://ambientcg.com/
- CC0 PBR textures for asphalt, concrete, brick, plaster and metal.
- Start with 1K textures; use 2K only for close-up surfaces if profiling permits.

### City Street Props — free sample
- Source: https://anass-damiri.itch.io/city-street-props-free-3d-godot
- The page lists 14 GLB/glTF props (4,824 triangles total) and free personal/commercial use.
- Supporting props only, not a complete city or building kit. Check the included LICENSE.txt before redistribution.

## Excluded from realistic foreground

- Low-poly / flat-colour city kits such as https://github.com/kayquer/kit-cidade-lowpoly: CC0 but untextured/stylized.
- Pixel-art and voxel city packs: free but visibly stylized and inconsistent with the agreed grounded realistic look.
- Any paid bundle, subscription-only model, unclear licence, or asset with redistribution restrictions incompatible with the repository workflow.

## Import and mobile budget rules

- Prefer GLB with embedded textures, shared materials and simple collision proxies.
- Use LODs and visibility ranges for larger objects; do not rely on file size alone.
- Begin with 1K PBR maps and reuse material instances.
- No runtime downloads: all shipped content must be local for offline play.
- Measure triangles, texture memory, draw calls, shader cost and frame time on a real Android device.
- Keep licence files in `assets/licenses/` when required.

## Acceptance gate

Do not replace the current city or merge the environment branch into main until:
1. The candidate GLB is downloaded and imported successfully.
2. Dimensions, orientation, materials and texture embedding are checked in Godot.
3. Compatible street props and PBR surfaces are selected and licences verified.
4. The isolated preview runs and street-level/aerial screenshots are captured from Godot.
5. Android profiling confirms acceptable performance.

No third-party binary assets have been committed.

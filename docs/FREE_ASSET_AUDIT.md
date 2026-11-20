# MIKA CITY — Free Asset Audit

Reviewed: 2026-11-21

The game must remain free of paid asset dependencies. "Free to view" or a CC0 source collection does not mean every repackaged download is free.

## Received candidate — Tevy Apartment Block LOD0

- Original source: https://tevy.dev/models/apartment-block
- User-provided file: `lod0.glb`, received and inspected in this work session.
- File size: 1,231,140 bytes (about 1.17 MiB).
- GLB version 2.0; generator metadata identifies tevy.dev; embedded copyright metadata says CC0 1.0.
- Two meshes: main apartment geometry = 53,306 triangles; illuminated-window mesh = 384 triangles; total = 53,690 triangles.
- Two materials and three embedded KTX2 images (normal, ORM, color/emissive).
- Node transforms include authored scale of about 15.12 and 14.8; keep the original scale initially and confirm bounds/orientation in Godot.
- The file declares these required extensions: `EXT_meshopt_compression`, `KHR_mesh_quantization`, and `KHR_texture_basisu`.
- Godot's published extension support matrix lists KHR_texture_basisu but does not list EXT_meshopt_compression or KHR_mesh_quantization. Therefore the received file must not be assumed to import directly in this project's Godot 4.4.1 setup. See https://digitalgarden.si/tools/gltf-extension-support-matrix/godot/ and the Godot 4.4 import documentation.
- A PowerShell conversion helper was added at `tools/convert_apartment_glb_for_godot.ps1`. It uses `gltfpack` with `-noq` and without meshopt compression flags, then checks that the output no longer requires the two problematic extensions.
- Download the Windows x64 `gltfpack` binary from https://github.com/zeux/meshoptimizer/releases and place `gltfpack.exe` beside the PowerShell script. The official tool documentation describes the input/output command and the `-noq` / compression options: https://github.com/zeux/meshoptimizer/blob/master/gltf/README.md.
- Expected converted output: `assets/environment/apartment_block_godot.glb`.
- The isolated preview scene now expects that converted output. The original file has not yet been converted or imported in Godot; no screenshot or runtime test is claimed.

## Isolated preview scaffold

- Added `scripts/apartment_asset_preview.gd` and `scenes/apartment_asset_preview.tscn`.
- The preview scene is separate from `gameplay.tscn` and does not change driving, traffic, vehicle physics, HUD, or touch controls.
- Run `tools/convert_apartment_glb_for_godot.ps1`, then open `scenes/apartment_asset_preview.tscn` as the running scene in Godot.
- The scaffold has not yet been run in Godot.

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
1. The received apartment model has been converted to a Godot-compatible GLB and imported successfully.
2. Dimensions, orientation, materials and texture embedding are checked in Godot.
3. Compatible street props and PBR surfaces are selected and licences verified.
4. The isolated preview runs and street-level/aerial screenshots are captured from Godot.
5. Android profiling confirms acceptable performance.

The original GLB is user-provided but has not yet been committed to the repository. No third-party binary asset has been committed.

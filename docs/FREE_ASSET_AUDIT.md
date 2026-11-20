# MIKA CITY — Free Asset Audit

Reviewed: 2026-11-21

The game must remain free of paid asset dependencies. "Free to view" or a CC0 source collection does not mean every repackaged download is free.

## Approved source candidates (verify the exact downloaded file before commit)

### 1. Tevy — Apartment Block (primary building candidate)
- Source page: https://tevy.dev/models/apartment-block
- Pinned v2 download URLs:
  - LOD0: https://tevy.dev/models/apartment-block/v2/lod0.glb
  - LOD1: https://tevy.dev/models/apartment-block/v2/lod1.glb
  - LOD2: https://tevy.dev/models/apartment-block/v2/lod2.glb
- The publisher states CC0 1.0, with no attribution requirement.
- Described as a modern six-storey mixed-use block: brick and rendered facade bays, stacked balconies, black steel railings, ground-floor shops, entrance canopy, rooftop equipment and night-lit windows.
- Published dimensions: 30.24 × 22.32 × 17.3 m. The page also describes it as approximately 30 × 14 m; verify actual imported bounds and orientation in Godot before placement.
- LOD0: 53,690 triangles / 1.2 MB; LOD1: 20,050 triangles / 451 KB; LOD2: 836 triangles / 580 KB.
- This is a promising first foreground building candidate because it includes multiple LODs and a more grounded facade description. It has NOT yet been downloaded, visually inspected locally, or imported into Godot. Do not treat it as approved for the build until those checks pass.

### 2. 3DAssets.dev — CC0 GLB catalogue
- Source: https://3dassets.dev/
- API/search documentation: https://3dassets.dev/docs/api
- The catalogue states that all published models are CC0 1.0, GLB, and downloadable without an account or payment.
- Search for individual modern architecture, street infrastructure, cars, and props. Prefer assets with real-world dimensions, PBR textures, low/medium triangle counts, and LODs.
- Search results also include stylized/pixel-art city packs. In particular, Pixel Modern City Street is explicitly pixel art and is rejected for foreground use because it conflicts with the requested realistic look.
- Download and inspect each model's metadata before importing. Do not add models solely because the catalogue is CC0; visual style and mobile cost still need review.

### 3. Individual Poly Haven models
- Source: https://polyhaven.com/
- Poly Haven models and textures are CC0.
- Select individual assets from the original Poly Haven site and download only what the starter street needs.
- Important: the third-party "Hidden Alley Props" itch.io repack page currently displays a paid download price. Do not use or link that repack as a free download. Its page says the original Poly Haven models are CC0 and can be obtained individually from Poly Haven.

### 4. ambientCG materials
- Source: https://ambientcg.com/
- CC0 PBR textures suitable for asphalt, concrete, brick, plaster and metal.
- Start with 1K textures; use 2K only for close-up hero surfaces if profiling allows.

### 5. City Street Props — free sample
- Source: https://anass-damiri.itch.io/city-street-props-free-3d-godot
- The page lists 14 GLB/glTF props (4,824 triangles total) and free personal/commercial use. It is a supporting prop set, not a complete city or realistic building kit.
- Check the included LICENSE.txt before redistribution or committing the source archive.

## Excluded from the realistic foreground
- Low-poly / flat-colour city kits such as https://github.com/kayquer/kit-cidade-lowpoly. They are CC0 and mobile-light, but their stated flat-colour, untextured low-poly style conflicts with the requested grounded realistic look. They may be used only for distant placeholder geometry if needed, not prominent streets or vehicles.
- Pixel-art and voxel city packs, including 3DAssets.dev's Pixel Modern City Street and Voxel City Districts. They are free but visibly stylized and do not meet the agreed visual direction.
- Any paid bundle, subscription-only model, unclear licence, or asset with redistribution restrictions incompatible with the planned repository workflow.

## Import and mobile budget rules
- Prefer GLB with embedded textures, shared materials, and simple collision proxies.
- Keep close-up props around a few thousand triangles where visual quality allows; use LODs and visibility ranges for larger objects.
- Begin with 1K PBR maps and reuse material instances.
- Avoid runtime downloads; all shipped content must be local so the game remains fully offline.
- Do not assume an asset is mobile-safe from file size alone. Measure triangles, texture memory, draw calls, shader cost, and frame time on a real Android device.
- Keep source attribution and licence files in `assets/licenses/` whenever required.

## Next implementation gate
Do not replace the current city or merge an environment branch into main until:
1. The Tevy apartment candidate has been downloaded and visually checked, or replaced by a better verified free model.
2. A small set of compatible street props and PBR surface materials have been selected from their original free sources.
3. Exact licences and redistribution permissions have been checked.
4. A separate Godot preview scene imports successfully.
5. Street-level and aerial screenshots have been captured from Godot itself.
6. Android profiling confirms the slice is acceptably light.

No third-party binary assets have been committed by this audit.

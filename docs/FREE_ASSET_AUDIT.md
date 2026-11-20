# MIKA CITY — Free Asset Audit

Reviewed: 2026-11-21

The game must remain free of paid asset dependencies. "Free to view" or a CC0 source collection does not mean every repackaged download is free.

## Approved source candidates (verify the exact downloaded file before commit)

### 1. 3DAssets.dev — CC0 GLB catalogue
- Source: https://3dassets.dev/
- API/search documentation: https://3dassets.dev/docs/api
- The catalogue states that all published models are CC0 1.0, GLB, and downloadable without an account or payment.
- Search for individual modern architecture, street infrastructure, cars, and props. Prefer assets with real-world dimensions, PBR textures, low/medium triangle counts, and LODs.
- Download and inspect each model's metadata before importing. Do not add models solely because the catalogue is CC0; visual style and mobile cost still need review.

### 2. Individual Poly Haven models
- Source: https://polyhaven.com/
- Poly Haven models and textures are CC0.
- Select individual assets from the original Poly Haven site and download only what the starter street needs.
- Important: the third-party "Hidden Alley Props" itch.io repack page currently displays a paid download price. Do not use or link that repack as a free download. Its page says the original Poly Haven models are CC0 and can be obtained individually from Poly Haven.

### 3. ambientCG materials
- Source: https://ambientcg.com/
- CC0 PBR textures suitable for asphalt, concrete, brick, plaster and metal.
- Start with 1K textures; use 2K only for close-up hero surfaces if profiling allows.

### 4. City Street Props — free sample
- Source: https://anass-damiri.itch.io/city-street-props-free-3d-godot
- The page lists 14 GLB/glTF props (4,824 triangles total) and free personal/commercial use. It is a supporting prop set, not a complete city or realistic building kit.
- Check the included LICENSE.txt before redistribution or committing the source archive.

## Excluded from the realistic foreground
- Low-poly / flat-colour city kits such as https://github.com/kayquer/kit-cidade-lowpoly. They are CC0 and mobile-light, but their stated flat-colour, untextured low-poly style conflicts with the requested grounded realistic look. They may be used only for distant placeholder geometry if needed, not prominent streets or vehicles.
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
1. At least one real building/facade asset and a small set of street props have been downloaded from their original free sources.
2. Their exact licences and redistribution permissions have been checked.
3. A separate Godot preview scene imports successfully.
4. Street-level and aerial screenshots have been captured from Godot itself.
5. Android profiling confirms the slice is acceptably light.

No third-party binary assets have been committed by this audit.

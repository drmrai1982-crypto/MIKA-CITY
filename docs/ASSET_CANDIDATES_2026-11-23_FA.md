# MIKA CITY — Asset Candidate Shortlist (FA)

Reviewed: 2026-11-23  
Status: research shortlist only — none of these candidates is imported or approved for release yet.

## Player / showcase vehicle candidates

### A. Vinish.dev — Mid-Engine Supercar
- Source: https://vinish.dev/free-3d-models/realistic-cars
- Candidate: Mid-Engine Supercar (yellow, unbranded original design).
- Format: GLB; 3.8 MB; 129,311 triangles before optimization.
- Useful structure: Body, Wheel_FL, Wheel_FR, Wheel_RL, Wheel_RR and Steering_Wheel nodes; full interior.
- Licence: CC BY 4.0; commercial use and modification allowed with creator credit.
- Assessment: strongest documented fit for a premium hero-car starting point, but the source mesh is above the approved mobile triangle budget. Must be reduced to approximately 25k–60k triangles, retain wheel pivots/material separation, and be visually checked before approval.
- Required credit: "Mid-Engine Supercar" by vinish.dev (https://vinish.dev/free-3d-models/), CC BY 4.0. Add a note if modified.

### B. Innerscene — Generic Mid-Engine Supercar
- Source: https://www.innerscene.com/tools/library/3d-parts/generic-mid-engine-supercar-73f252c5
- Format: GLB; listed file size 3.8 MB; real-world dimensions approximately 4.63 × 2.09 × 1.19 m.
- Licence: CC0; commercial use, modification and redistribution allowed.
- Assessment: useful alternative if its mesh density, wheel node structure and materials pass inspection. Triangle count and animation/pivot structure are not stated on the listing, so do not assume it is ready for the vehicle loader.

## Traffic vehicle candidates

- Do not use the premium hero car as the full traffic fleet.
- Traffic models must be separately optimized to approximately 3k–8k triangles nearby, with simpler materials and no detailed cabin requirement.
- A Kenney prototype vehicle is available as CC0 GLB at https://flockbay.com/assets/vehicle/ (860 triangles, 78.6 KB), but its prototype appearance is too simple for close traffic in the agreed visual style. It may be useful only as a distant placeholder/impostor if visually acceptable.
- Search for a better realistic low-poly traffic sedan/compact asset; inspect each model and licence individually.



### C. Vinish.dev — Low-poly Cars (traffic candidate)
- Source: https://vinish.dev/free-3d-models/low-poly-cars
- Set: 12 original unbranded vehicles, including sports car and city bus.
- Format: GLB; approximately 94–122 KB each; 2,479–3,093 triangles per vehicle.
- Construction: four separate rotating wheel parts; flat colours and no texture maps.
- Licence: CC BY 4.0; commercial use and modification allowed with creator credit.
- Assessment: strong performance candidate for medium/far traffic and background parking. Do not use as the selected player/showcase vehicle, and do not assume it meets the close-range visual target until previewed in Godot. If used, preserve the creator credit for each selected model.
- Example credit format: "Sports Car 01" by vinish.dev (https://vinish.dev/free-3d-models/), CC BY 4.0.

## City / architecture

- First priority remains the user-provided Tevy apartment candidate already recorded in `FREE_ASSET_AUDIT.md`. Its converted GLB must be visually verified in Godot before use.
- Poly Haven model library: https://polyhaven.com/models — CC0 library; inspect individual assets and do not assume every model is suitable.
- Do not use the CC0 Low Poly City Kit as foreground architecture: although extremely lightweight, its flat untextured low-poly style conflicts with the approved visual direction. It may be useful only for distant proxy geometry if needed.

## Acceptance checklist for every candidate

1. Download from the original creator/source page.
2. Save source URL, exact licence text, creator and required attribution in the project.
3. Inspect GLB in Blender or Godot: dimensions, orientation, node names, materials, textures and missing extensions.
4. Measure triangles, material count, texture sizes and draw calls.
5. Optimize to the project's player/traffic/environment budget.
6. Import into Godot 4.4.1 and capture an actual in-engine preview.
7. Test at gameplay distance and on Android before replacing any fallback.

**Important:** web listing details are not proof of successful Godot import, visual suitability or mobile performance. No binary asset is committed by this research note.
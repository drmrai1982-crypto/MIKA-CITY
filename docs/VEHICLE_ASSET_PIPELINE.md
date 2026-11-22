# MIKA CITY — Two-Tier Vehicle Asset Pipeline

## Decision
Keep two distinct quality tiers. The six showroom/player vehicles receive the best approved models; ambient traffic uses separate lightweight meshes. Do not reuse the current procedural traffic meshes as the final player-car visuals.

## Six approved vehicle slots
| Slot ID | In-game label | Current model key | Player tier |
|---|---|---|---|
| player_lamborghini | Lamborghini-inspired flagship | lamborghini | High |
| player_ferrari | Ferrari-inspired sports car | ferrari | High |
| player_peugeot_pars | Peugeot Pars | peugeot_pars | High |
| player_peugeot_206 | Peugeot 206 | peugeot_206 | High |
| player_pride | Pride | pride | High |
| player_nissan_pickup | Blue Nissan pickup | nissan_pickup | High |

The labels describe the intended game vehicles, not a claim that any third-party model has been licensed. Keep manufacturer badges, logos and exact branded geometry out unless the source and trademark permissions are clear.

## Asset intake gate
1. Obtain the original source page and exact licence for that individual model. Save licence text and creator attribution beside the asset.
2. Confirm commercial-game use, modification, redistribution inside a compiled game, and attribution requirements. Reject NC, ND, unclear, ripped or re-uploaded assets.
3. Prefer GLB/glTF 2.0. Confirm scale in metres, forward axis, origin, wheel pivots, material assignments and texture paths.
4. Inspect in Blender/Godot. Remove hidden geometry, duplicate interiors and unnecessary underside details. Keep wheels as separate nodes where possible.
5. Generate a mobile LOD chain and test silhouette/material quality at gameplay camera distances.
6. Run a Godot import and Android device test before marking the model approved.

## Initial mobile budgets (targets, not guarantees)
| Tier | Visible geometry target | Textures | Runtime policy |
|---|---:|---|---|
| Player/showroom | 25k–60k triangles per car after cleanup; higher only after device profiling | 1K–2K, shared where possible | Load selected vehicle plus nearby visible cars; use LODs |
| Traffic near player | 3k–8k triangles per car | Mostly shared 512–1K | Reuse a small set of variants; no detailed interior |
| Distant traffic | 500–2k triangles or impostor | Shared small atlas/materials | Simplify or hide by distance |

These are initial review budgets. Profile CPU, GPU, memory and frame time on a real mid-range Android device; adjust based on measurements rather than assuming a fixed FPS.

## Scene and runtime rules
- Keep vehicle physics/collision separate from render meshes. Use simple collision shapes, never per-triangle visual-mesh collision for normal driving.
- The player vehicle uses one approved high-tier GLB. Do not load all six high-tier models into active gameplay just because they are selectable.
- The showroom may display all six, but it should use a dedicated preview scene and can load models sequentially if memory requires it.
- Ambient traffic uses a separate low-tier asset path. Do not spawn detailed showroom meshes for traffic.
- Share materials and textures; avoid per-car unique real-time lights and expensive transparent effects.
- Use Godot mesh LOD and/or GeometryInstance3D visibility ranges with hysteresis. Keep shadows off for distant traffic where testing supports it.
- Keep all assets local in the APK/OBB; no runtime downloads or network dependency.
- Retain the current procedural car builder as a temporary fallback until a corresponding GLB is approved and validated.

## Candidate research (not yet approved for inclusion)
- Vinish.Dev realistic car set: 12 original, unbranded designs; GLB/glTF; reported 115,393–176,380 triangles and 3.0–4.8 MB each; CC BY 4.0 attribution required. Useful as a quality/format benchmark, but it does not provide the six exact real-world makes/models and is too heavy to ship unchanged as a mobile fleet. Source: https://vinish.dev/free-3d-models/realistic-cars
- Kenney prototype vehicle: CC0 GLB, approximately 860 triangles. Useful only as a traffic/prototype reference; its deliberately simple style is not suitable for the premium player tier. Source: https://flockbay.com/assets/vehicle/

No candidate above is silently promoted to a game asset. Each downloaded model must pass the individual asset intake gate.

## Directory convention
- assets/vehicles/player/<vehicle_id>/model.glb
- assets/vehicles/player/<vehicle_id>/LICENSE.txt
- assets/vehicles/player/<vehicle_id>/CREDITS.txt
- assets/vehicles/player/<vehicle_id>/source.txt
- assets/vehicles/traffic/<vehicle_family>/model.glb
- assets/vehicles/traffic/<vehicle_family>/LICENSE.txt

Do not add placeholder binary files or claim a vehicle is replaced until the real model, licence record, import check and in-game preview are present.
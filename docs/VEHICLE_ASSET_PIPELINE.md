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

## Specific model shortlist (research only; not yet imported)
| Target | Candidate | Reported geometry | Licence / concern | Current assessment |
|---|---|---:|---|---|
| Lamborghini player slot | [Lamborghini Sesto Elemento — ALIEEEN](https://sketchfab.com/3d-models/free-lamborghini-sesto-elemento-d96a03102e744dccae648c381a734d1c) | 54.2k triangles | Sketchfab reports CC Attribution; creator says commercial/personal use is allowed and asks not to resell the model alone. Preserve attribution and re-check the downloaded licence. | Closest current candidate to the player-tier budget; inspect materials, pivots and cabin before approval. |
| Ferrari player slot | [Ferrari BR20 — kulonee](https://sketchfab.com/3d-models/low-poly-ferrari-br20-de4aa652d422433bb20a06c4fae62439) | 6.3k triangles | CC Attribution reported. | Too low-detail for the premium player tier as-is; possible traffic fallback only if the visual review passes. Continue searching for a better detailed commercial-use model. |
| Peugeot 206 | [VEHICLE - PEUGEOT 206 — Thcyrax](https://sketchfab.com/3d-models/vehicle-peugeot-206-f342081c28304bf9a7c3322defc33e95) | 5.4k triangles | CC Attribution reported; creator describes separate body/wheels and 512px texture. | Strong low-tier traffic candidate; test GLB export, orientation and wheel pivots. Not premium player quality. |
| Nissan pickup | [Nissan Datsun Sunny Truck B20 — Thcyrax](https://lowpoly3d.com/en/library/vehicle-nissan-datsun-sunny-truck-b20-47ddb2) | 5,738 faces | CC BY 4.0 reported. | Potential traffic silhouette only; it is not confirmed to match the Iranian Nissan Junior pickup. |
| Nissan pickup alternative | [Crew-Cab Pickup — tevy](https://tevy.dev/models/pickup-truck) | 43,964 / 11,702 / 3,903 triangles across 3 LODs | CC0 1.0 reported. Generic, not a Nissan model. | Useful technical LOD reference or temporary generic traffic vehicle, not an exact selected vehicle. |
| Nissan pickup alternative | [Pickup Truck — Innerscene](https://www.innerscene.com/tools/library/3d-parts/pickup-truck-da45aa3f) | Not specified in the search listing | CC0 reported; generic exterior, no detailed cabin/suspension. | Not a player-car replacement; possible distant traffic after inspection. |

**Rejected for commercial release:** models marked CC BY-NC or CC BY-NC-SA, including the surfaced Ferrari SF90/F175 and Lamborghini V12 Vision results. A free download is not enough; non-commercial licences are not acceptable for the planned release.

**Still unresolved:** no acceptable, verified free downloadable model has yet been approved for Peugeot Pars, Saipa Pride, or a high-detail Ferrari. Do not substitute a generic sedan and label it as the real car. The six player slots remain the target roster; sourcing continues per slot.

## Runtime loader contract

The prototype now checks for optional local GLBs before building procedural vehicle geometry:
- Player flagship: `res://assets/vehicles/player/lamborghini/model.glb`
- Traffic variants: `res://assets/vehicles/traffic/<vehicle_id>/model.glb`

If a file is absent or cannot be instantiated as a Node3D scene, the existing procedural builder remains active. No model is considered approved merely because the loader can open it.

For the player GLB, export a Node3D root with the vehicle origin at ground center and forward along local -Z. Name front steering pivot nodes `front_left_wheel_pivot` and `front_right_wheel_pivot`; put the rotating wheel geometry under them as `MeshInstance3D` nodes named with `wheel`, `tire` or `tyre`. Do not include `steering` or `spare` in rolling wheel mesh names. The loader uses this naming convention to connect steering and rolling without accidentally rotating the cabin steering wheel or spare wheel. Normalize model dimensions to the current vehicle footprint before intake. Traffic GLBs use the same ground-center / -Z orientation but do not require wheel animation yet.

## Directory convention
- assets/vehicles/player/<vehicle_id>/model.glb
- assets/vehicles/player/<vehicle_id>/LICENSE.txt
- assets/vehicles/player/<vehicle_id>/CREDITS.txt
- assets/vehicles/player/<vehicle_id>/source.txt
- assets/vehicles/traffic/<vehicle_family>/model.glb
- assets/vehicles/traffic/<vehicle_family>/LICENSE.txt

Do not add placeholder binary files or claim a vehicle is replaced until the real model, licence record, import check and in-game preview are present.

## Additional candidate findings (2026-11-23; research only)

The following newly surfaced candidates are leads for inspection, not approved game assets:

- **Ferrari 458 Italia (giosassets)** — Sketchfab reports 144,066 triangles and a CC BY licence. The listing describes an exterior-only model and says tyres/doors are not rigged. It is above the current player-tier geometry target; if the downloadable package and licence file match the listing, test a decimated/LOD version and build wheel pivots separately. Do not import the full-resolution mesh into Android gameplay without profiling. Source: https://sketchfab.com/3d-models/low-poly-ferrari-458-italia-2010-6cdac367a3a746eeaa824aab99046338
- **Saipa 131 / Pride-inspired model (Dara_mehr)** — Sketchfab reports 3.7k triangles and CC BY. The creator describes it as inspired by Saipa 131/Kia Pride, not necessarily an exact production-accurate model. It may be suitable for lightweight traffic after silhouette/material review, but it is not suitable for the premium player tier as-is. Verify the downloadable files, licence and attribution before use. Source: https://sketchfab.com/3d-models/low-poly-coupe-car-saipa-131-a55dcf2069c947179bf2cf27be2f32d7
- **Peugeot Pars (Soroush Shokouhi)** — A matching vehicle listing exists, but the indexed page reports approximately 2.6M triangles and did not expose a clear licence in the available listing. Do not download/use it for the mobile build unless the creator provides a clear commercial-use permission; it would require substantial optimization regardless. Source: https://sketchfab.com/3d-models/peugeot-pars-62f046b9361242a9a06966489b8acf30

**Decision:** no candidate above is added to the repository as a binary asset or marked approved. The Pride-inspired model is a possible traffic-only candidate; the Ferrari is a possible optimization candidate; the Peugeot Pars remains blocked on licence clarity and extreme geometry. The asset intake gate above still applies.

# MIKA CITY — Sketchfab supercar and superbike shortlist

Research snapshot: 2026-11-30. These are candidate sources for the player garage, not yet imported binary assets.

## Selection rules

- Prefer models whose Sketchfab page shows **CC Attribution (CC BY)** or a more permissive license. Exclude CC BY-NC and CC BY-NC-SA from a game that may be distributed commercially.
- Avoid models whose uploader explicitly says that the mesh was taken from CSR2, Need for Speed, Ride, or another commercial game. A CC badge on an upload does not by itself establish the uploader's right to relicense a ripped asset.
- Preserve the model creator's name, model name, Sketchfab page URL, and license in the in-game credits. Also state that the vehicle assets were sourced from Sketchfab.
- Before a model enters the player garage, verify its GLB/glTF import, scale, forward axis, materials, texture memory, separate wheel pivots/nodes, and collision. The listed triangle count is the page-reported count, not a measured Godot import count.
- For Android, target roughly 20k–80k triangles for a player vehicle after optimization, with separate wheels preserved. High-detail originals may be retained as PC/high LOD sources; create mobile LODs and reduce 2K/4K textures to 1K/2K where visual quality allows.

## Candidate cars — 10

| Candidate | Creator | Triangles (page) | Sketchfab license | Integration note |
|---|---|---:|---|---|
| Ferrari Luce (game-ready, Italian-inspired supercar) | PrestigeModels | 4.6k | CC BY | Best mobile-first candidate; page states optimized topology, interior, centered pivot, and separate wheel objects. Creator says game-ready for real-time projects. |
| Kimera EVO37 | PrestigeModels | 6.5k | CC BY | Very light; PBR 2K/4K maps, real-world scale, named objects and separate wheel pivots are stated. |
| De Tomaso P72 | ROH3D | 21.5k | CC BY | Low-poly sports/hypercar candidate; inspect wheel pivots and texture set. |
| Bugatti Bolide | Sloftm_Carz | 35.0k | CC BY | Low-poly page description states realistic textures, interior, exterior and engine. Inspect ownership/origin and node layout before use. |
| Bugatti Chiron | ALIEEEN | 97.5k | CC BY | Creator explicitly permits personal and commercial project use; page says the model itself may not be sold alone or in a pack. |
| Lamborghini Revuelto | ALIEEEN | 91.7k | CC BY | Creator explicitly permits personal and commercial project use; page says the model itself may not be sold alone or in a pack. |
| Ferrari P4/5 | Kevin Love SketchFab | 137.3k | CC BY | Mid/high-poly source; optimize for mobile after verifying mesh and wheel setup. |
| McLaren MP4-12C Ultimate | COOL601 | 141.1k | CC BY | Creator says it is rigged; inspect the actual rig and wheel pivots before use. |
| Porsche 911 RAUH-Welt | autoNgraphic | 221.0k | CC BY | Detailed tuner-style alternative; reduce geometry for Android. |
| Generic Supercar 3D Model | Nordener | 299.3k | CC BY | Creator describes clean topology, tidy UVs, PBR materials, GLB/GLTF availability, and commercial/non-commercial suitability; reduce geometry for mobile. |

### Car source pages and model UIDs

1. Ferrari Luce — https://sketchfab.com/3d-models/ferrari-luce-game-ready-768dd381ab2944429f1a260c0880909a — UID: `768dd381ab2944429f1a260c0880909a`
2. Kimera EVO37 — https://sketchfab.com/3d-models/kimera-evo37-game-ready-for-roblox-studio-18ddb1c1fb3143b59cbb01b7e9c26e29 — UID: `18ddb1c1fb3143b59cbb01b7e9c26e29`
3. De Tomaso P72 — https://sketchfab.com/3d-models/low-poly-car-de-tomaso-p72-2020-ab85c302e652492196b600ee1eb7106a — UID: `ab85c302e652492196b600ee1eb7106a`
4. Bugatti Bolide — https://sketchfab.com/3d-models/bugatti-bolide-free-3d-low-poly-low-details-5269c8cbb5b1467a971c30ad0f562df2 — UID: `5269c8cbb5b1467a971c30ad0f562df2`
5. Bugatti Chiron — https://sketchfab.com/3d-models/free-bugatti-chiron-374890e62c5a44e9a739ca638b6e0a18 — UID: `374890e62c5a44e9a739ca638b6e0a18`
6. Lamborghini Revuelto — https://sketchfab.com/3d-models/free-lamborghini-revuelto-cf52245eb68f48daa909c7ad2a8deaa3 — UID: `cf52245eb68f48daa909c7ad2a8deaa3`
7. Ferrari P4/5 — https://sketchfab.com/3d-models/ferrari-p45-849094bd15a745419ad3d95b373668d3 — UID: `849094bd15a745419ad3d95b373668d3`
8. McLaren MP4-12C Ultimate — https://sketchfab.com/3d-models/mclaren-mp4-12c-ultimate-80f19f7f5aac428985356987769538fe — UID: `80f19f7f5aac428985356987769538fe`
9. Porsche 911 RAUH-Welt — https://sketchfab.com/3d-models/porsche-911-rauh-welt-free-0e1f5e1c0ddc4c3f88b8484461146a79 — UID: `0e1f5e1c0ddc4c3f88b8484461146a79`
10. Generic Supercar — https://sketchfab.com/3d-models/supercar-3d-model-e0d1c15886c443e3afce1347979d36fe — UID: `e0d1c15886c443e3afce1347979d36fe`

## Candidate superbikes — 5

| Candidate | Creator | Triangles (page) | Sketchfab license | Integration note |
|---|---|---:|---|---|
| Yamaha R1 (2020) | ejsnowy | 92.8k | CC BY | Page describes full detail and realistic texturing; strong first mobile test. |
| Honda CBR1000RR (2011 SBK) | Tahseen | 58.1k | CC BY | Fully textured UV model; page lists 11 texture files. Check wheel nodes and combine/reduce textures. |
| Sports Bike (camouflaged, original reference-based design) | Ezequiel Oliveira | 70.7k | CC BY | Creator says it is not prepared for animation; 37 2K textures total about 24 MB. Good geometry budget but needs wheel setup and texture consolidation. |
| Ducati Panigale V4 | ROY | 373.6k | CC BY | Creator describes detailed texturing/finish; high-poly source needs mobile LOD/decimation. |
| Ducati Panigale V4 R | IrfanMuaz | 291.5k | CC BY | Strong superbike silhouette and detailed component description; optimize and inspect separate wheel pivots. |

### Motorcycle source pages and model UIDs

1. Yamaha R1 — https://sketchfab.com/3d-models/yamaha-r1-7b3343ad0c0f4cbe94238c734e1b731a — UID: `7b3343ad0c0f4cbe94238c734e1b731a`
2. Honda CBR1000RR (2011 SBK) — https://sketchfab.com/3d-models/motorcycle-239e4ccb2bd440c995359db7adcbd184 — UID: `239e4ccb2bd440c995359db7adcbd184`
3. Sports Bike — https://sketchfab.com/3d-models/sports-bike-f1d8d0ba41be4fa7884e7b02c978668a — UID: `f1d8d0ba41be4fa7884e7b02c978668a`
4. Ducati Panigale V4 — https://sketchfab.com/3d-models/ducati-panigale-v4-47f87e3d70f644289e34cbff91255d0c — UID: `47f87e3d70f644289e34cbff91255d0c`
5. Ducati Panigale V4 R — https://sketchfab.com/3d-models/ducativ4r-3f1067a86c4c4c3bbfddf61ec0232446 — UID: `3f1067a86c4c4c3bbfddf61ec0232446`

## Models deliberately not selected

- 2021 McLaren Sabre, 1987 Ferrari F40 and 2014 LaFerrari uploads by Ddiaz Design: their pages disclose origins from CSR2 / Need for Speed sources. Do not rely on the uploader's CC BY tag for those game-derived meshes without the original rights holder's permission.
- 2019 Yamaha YZF-R3 and 2017 Suzuki GSX-R 600 uploads by dragos12_: the pages credit Milestone / Ride 4.
- BMW S1000RR 2019 by VTX and Honda CBR650R by VTX: CC BY-NC-SA; not suitable for a potentially commercial game.
- Models above 300k triangles are not rejected automatically, but they must not ship unoptimized as the default Android player asset.

## Download and integration requirement

Sketchfab's Download API requires authentication. The model pages' Download buttons do not provide a permanent public file URL: the client must call `GET https://api.sketchfab.com/v3/models/{UID}/download` with an authenticated API token/OAuth bearer token, then fetch the short-lived glTF archive URL and unzip the archive. The API archive URL expires quickly and must not be stored in the repository.

For automated import, add a GitHub Actions repository secret named `SKETCHFAB_API_TOKEN` (never paste the token into chat or commit it). The import workflow can then fetch the selected 15 UIDs, validate their CC BY metadata, unpack glTF + textures, convert/optimize for Godot, and commit the reviewed assets. The game credits must include each creator, model name, Sketchfab link, and CC BY license.

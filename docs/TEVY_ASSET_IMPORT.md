# MIKA CITY — Tevy asset import

The GitHub Actions workflow `.github/workflows/import-tevy-assets.yml` downloads a curated, pinned set of Tevy CC0 GLB assets and commits them under `assets/tevy/` after validating each file's GLB binary header.

Import batch refresh: 2026-12-11 — include the eight B08 park models listed below and four industrial facility models (substation, gas tanks, grain silos, refinery unit).

## Selected first batch

- Airport: Twin-Jet Airliner v1 LOD1, Light Helicopter v1 LOD1, Airport Control Tower v2 LOD1.
- City: Apartment Block v2 LOD1, Office Tower v2 LOD1, Corner Shop Block v2 LOD1, Hospital Building v2 LOD1, Fire Station v1 LOD1, Fuel Station v2 LOD1, City Taxi v1 LOD2, Family Minivan v1 LOD2.
- Harbour: Harbour Control Office v1 LOD1, Container Ship v1 LOD2, Car Ferry v1 LOD2.
- People: Casual Walker v1 LOD2 as a single-character animation/import prototype.

## Why these choices

The airport gets a recognizable passenger aircraft, helicopter and control tower. The city gets a varied skyline plus essential public-service and commercial buildings. Taxi and minivan are low-detail traffic prototypes. The harbour gets a control office and two large vessels, kept at LOD2 for distant viewing. A single pedestrian model is included only to test skeleton and animation import before any crowd system is attempted.

## Validation and Godot integration

The workflow pins model versions rather than using mutable latest URLs, downloads the selected LOD, checks the GLB magic header, and prints SHA-256 checksums. The downloaded files are source assets only: they are not yet placed in gameplay scenes.

Tevy documents Meshopt-compressed geometry and KTX2 textures. Before scene integration, verify that the exact files import correctly in the project's Godot 4.4 GL Compatibility renderer. If the importer rejects an extension or texture, convert a copy while preserving the original source file. Then verify scale, materials, skeleton/animation, collision, draw calls, memory and Android frame rate.

Source and license: https://tevy.dev/models and https://tevy.dev/docs. Each selected model page states CC0 1.0.


## Additional player supercars — vinish.dev (CC BY 4.0)

- Wedge Supercar — 130,450 triangles, approximately 3.8 MB; full interior, four separate wheels and steering wheel.
- GT Race Supercar — 127,209 triangles, approximately 3.8 MB; full interior, separate wheels and steering wheel.
- Electric Hypercar — 131,880 triangles, approximately 3.8 MB; full interior, separate wheels and steering wheel.

Source: https://vinish.dev/free-3d-models/supercars
Direct GLB files: https://vinish-models.pages.dev/supercars/wedge-supercar.glb, https://vinish-models.pages.dev/supercars/gt-race-supercar.glb, https://vinish-models.pages.dev/supercars/electric-hypercar.glb
License: Creative Commons Attribution 4.0. Commercial use and modification are permitted with attribution. Add these exact creator credits to the in-game credits:
- "Wedge Supercar" by vinish.dev (https://vinish.dev/free-3d-models/), CC BY 4.0
- "GT Race Supercar" by vinish.dev (https://vinish.dev/free-3d-models/), CC BY 4.0
- "Electric Hypercar" by vinish.dev (https://vinish.dev/free-3d-models/), CC BY 4.0

These are original unbranded designs, not licensed replicas of Lamborghini, Ferrari or other manufacturers. They are player/hero vehicles only until mobile LODs are produced and profiled; do not populate traffic with the 125k–132k triangle versions.


## Full Vinish supercar selection — CC BY 4.0

The player vehicle selector includes these eight original models from the supercars collection: Wedge Supercar, GT Race Supercar, Electric Hypercar, Electric Super GT, V12 Grand Tourer, Front-Engine Track Supercar, American V8 Supercar and Four-Door Super Saloon. The five additional GLBs are downloaded by the asset workflow using their exact slugs. All require creator attribution in the in-game About screen. These high-detail models are reserved for player use until mobile LODs are generated and profiled.

Source: https://vinish.dev/free-3d-models/supercars
License: Creative Commons Attribution 4.0 (CC BY 4.0).


## Touring, rally and stock race cars — CC BY 4.0

Six additional player-selectable race vehicles are imported by the asset workflow: Rallycross Car, Rally Raid Pickup, GT Endurance Car, Touring Race Car, Touring Race Sedan and Oval Stock Car. They range from 119,777 to 186,867 triangles and each has separate wheel and steering-wheel nodes plus a cockpit. They are reserved for player/race use until mobile LODs are generated and profiled. The Rally Raid Pickup is the most suitable for a future off-road/rally route; the touring, endurance and oval models are for a dedicated circuit/race mode.

Source: https://vinish.dev/free-3d-models/touring-and-stock-racers
License: Creative Commons Attribution 4.0; include model-specific creator credits in the in-game About screen.


## Female city pedestrians — CC0

- Hiker v1 LOD2: adult woman in outdoor casual clothing, rigged with idle, walk, wave and look-around animations; 1,800 triangles, approximately 246 KB.
- Cyclist v1 LOD2: adult woman in cycling clothing and helmet (the model does not include a bicycle), rigged with idle, walk, wave and look-around animations; 1,799 triangles, approximately 238 KB.

Both models are downloaded from https://tevy.dev/models/hiker and https://tevy.dev/models/cyclist, licensed CC0 1.0, and converted to Godot-compatible GLB before use. They are used as two distinct female pedestrian appearances in the park and outer residential district. Keep LOD2 for ambient pedestrians.


## B08 park attractions and outdoor fitness equipment — CC0

The following eight models are imported as Godot-compatible LOD2 GLBs under `assets/tevy/park/`, with pinned versions:
- Chain Swing Ride v2 — https://tevy.dev/models/swing-ride
- Playground Slide Tower v1 — https://tevy.dev/models/playground-slide-tower
- Outdoor Shoulder Wheel v1 — https://tevy.dev/models/outdoor-shoulder-wheel
- Two-Seat Playground Swing v1 — https://tevy.dev/models/playground-two-seat-swing
- Outdoor Leg Swing v1 — https://tevy.dev/models/outdoor-leg-swing
- Outdoor Back Stretcher v1 — https://tevy.dev/models/outdoor-back-stretcher
- Outdoor Waist Twister v1 — https://tevy.dev/models/outdoor-waist-twister
- Drop Tower v2 — https://tevy.dev/models/drop-tower

All eight individual model pages state CC0 1.0. The two large rides retain their published real-world dimensions; this import does not place models in B08 or change their scale. Placement and collision/clearance checks are a separate step.


## Industrial facilities — CC0 1.0 (2026-12-11)

- Electrical Substation v2 LOD2 — 3,016 triangles; 218 KB; 31 × 14.53 × 31 m.
- Gas Storage Tanks v2 LOD2 — 2,440 triangles; 132 KB; 47.25 × 22.5 × 28.25 m.
- Grain Silo Set v2 LOD2 — 3,616 triangles; 419 KB; 19.3 × 15.2 × 9.6 m.
- Refinery Column Unit v2 LOD2 — 3,090 triangles; 188 KB; 44 × 53.8 × 30 m.

These four assets are imported as source models only. Do not place, resize, or assign them to a city block until the industrial-zone layout and clearances are reviewed. LOD2 is selected to control mobile rendering cost. Pinned v2 source URLs:
- https://tevy.dev/models/substation/v2/lod2.glb
- https://tevy.dev/models/gas-tanks/v2/lod2.glb
- https://tevy.dev/models/grain-silos/v2/lod2.glb
- https://tevy.dev/models/refinery-unit/v2/lod2.glb

# MIKA CITY — Tevy CC0 asset pack

Source: https://tevy.dev/models
License: CC0 1.0 as stated on the individual Tevy model pages.
These are pinned CC0 GLB assets converted with the official meshoptimizer gltfpack v1.3 for Godot 4.4.1 compatibility. The downloaded source files are used only during the import workflow.

## Airport
- Twin-Jet Airliner v1 LOD1
- Light Helicopter v1 LOD1
- Twin-Engine Utility Helicopter v1 LOD2
- Tandem-Rotor Heavy Helicopter v1 LOD2 (4,632 triangles; 355 KB)
- Airport Control Tower v2 LOD1

## City
- Apartment Block v2 LOD1
- Office Tower v2 LOD1
- Corner Shop Block v2 LOD1
- Hospital Building v2 LOD1
- Fire Station v1 LOD1
- Fuel Station v2 LOD1
- City Taxi v1 LOD2
- Family Minivan v1 LOD2

## New city and civic landmarks
- Korean Apartment Tower v1 LOD2
- Office Tower v2 LOD2
- Corner Shop Block v2 LOD2
- Police Station v1 LOD2
- School Building v1 LOD2
- Roadside Motel v2 LOD2
- Truck Stop Canopy v1 LOD2
- Korean Villa Block v1 LOD2

## Hero vehicle
- Mid-Engine Supercar v2 LOD1 (44,632 triangles; CC0 1.0)

## Harbour
- Harbour Control Office v1 LOD1
- Container Ship v1 LOD2
- Car Ferry v1 LOD2
- Rowing Boat v1 LOD2
- Speedboat v1 LOD2 (3,261 triangles; 150 KB)

## Park vegetation
- Aspen v1 LOD1 (6,126 triangles)
- Bald Cypress v1 LOD2 (7,216 triangles)
- Bamboo Clump v1 LOD2 (2,508 triangles)
- Bracken Fern v1 LOD1 (4,170 triangles)
- Horse Chestnut v1 LOD2 (9,212 triangles; focal park trees)
- Common Juniper v1 LOD2 (1,184 triangles; shrubs and planting borders)
- Plane Tree v1 LOD2 (4,736 triangles; street and park perimeter trees)
- Young Norway Spruce v1 LOD2 (532 triangles; lightweight accent planting)
- Split Leaf Monstera v1 LOD2 (382 triangles; tropical accent planting)

## People and race staff
- Casual Walker v1 LOD1 (8,999 triangles; near player) and LOD2 (1,799 triangles; distant pedestrians)
- Dog Walker v1 LOD2 (1,800 triangles; dog is not included in this model)
- Race Marshal v1 LOD2 (1,799 triangles)
- Road Worker v1 LOD2 (1,799 triangles)
- Pit Crew Member v1 LOD1 (9,000 triangles; close race/pit scene) and LOD2 (1,800 triangles; distant staff)
All five characters are rigged with looping idle, walk, wave and look-around animations and are CC0 1.0.

## Import and performance policy
All downloads are checked for a GLB binary header, converted to regular Godot-compatible GLB files (meshopt compression decoded; KHR_mesh_quantization disabled), checked for unsupported required extensions, and SHA-256 is printed in the workflow log.
This pack contains source assets only. Verify GLB extensions, materials, scale, skeleton/animation,
collision, and Android GL Compatibility rendering in Godot before placing models in gameplay scenes.
Use LOD1 for the player hero supercar (44,632 triangles) and close pit crew/casual pedestrian; keep LOD0 out of the default mobile build. Use LOD2 for distant people and traffic
and large distant vessels. Do not create dense animated crowds from the pedestrian prototype.


## Additional player supercars — vinish.dev (CC BY 4.0)
- Wedge Supercar — 130,450 triangles; approximately 3.8 MB; full interior; separate wheels and steering wheel.
- GT Race Supercar — 127,209 triangles; approximately 3.8 MB; full interior; separate wheels and steering wheel.
- Electric Hypercar — 131,880 triangles; approximately 3.8 MB; full interior; separate wheels and steering wheel.

Source: https://vinish.dev/free-3d-models/supercars
Required attribution in game credits:
- "Wedge Supercar" by vinish.dev (https://vinish.dev/free-3d-models/), CC BY 4.0
- "GT Race Supercar" by vinish.dev (https://vinish.dev/free-3d-models/), CC BY 4.0
- "Electric Hypercar" by vinish.dev (https://vinish.dev/free-3d-models/), CC BY 4.0

These higher-detail vehicles are reserved for player selection. Create optimized LODs before using them as traffic or multiplayer crowds.


## Mountain and road infrastructure — CC0 1.0
- Forested Mountain Ridge v1 LOD2 (3,000 triangles; 136 KB): distant mountain backdrop.
- Tunnel Portal v1 LOD2 (846 triangles; 144 KB): modular two-lane road tunnel entrance.
- Stone Arch Bridge v1 LOD2 (718 triangles; 165 KB): three-arch country road bridge.
- Blasted Road Cutting v1 LOD2 (1,799 triangles; 225 KB): rocky road-side mountain pass.
All four are downloaded from pinned Tevy versions and converted for Godot 4.4.1 by the asset workflow. Use LOD2 for the distant/mobile environment; avoid loading LOD0 on mid-range Android devices.


## Additional player supercars — vinish.dev (CC BY 4.0)
- Wedge Supercar — 130,450 triangles; approximately 3.8 MB.
- GT Race Supercar — 127,209 triangles; approximately 3.8 MB.
- Electric Hypercar — 131,880 triangles; approximately 3.8 MB.
- Electric Super GT — 124,867 triangles; approximately 3.5 MB.
- V12 Grand Tourer — 131,056 triangles; approximately 3.8 MB.
- Front-Engine Track Supercar — 130,987 triangles; approximately 3.8 MB.
- American V8 Supercar — 143,721 triangles; approximately 4.0 MB.
- Four-Door Super Saloon — 143,049 triangles; approximately 3.8 MB.

Source: https://vinish.dev/free-3d-models/supercars
Direct GLB files are imported by the GitHub Actions workflow from https://vinish-models.pages.dev/supercars/ using each model's slug as the filename.
All eight models are original designs under CC BY 4.0. Required credit: each model name followed by `by vinish.dev (https://vinish.dev/free-3d-models/), CC BY 4.0`.
These detailed models are player-selectable hero cars only. They are not ambient traffic; create and profile optimized LODs before any traffic or multiplayer crowd use.


## Touring, rally and stock race cars — vinish.dev (CC BY 4.0)
- Rallycross Car — 119,777 triangles; 3.1 MB.
- Rally Raid Pickup — 186,867 triangles; 5.0 MB.
- GT Endurance Car — 134,173 triangles; 3.5 MB.
- Touring Race Car — 148,329 triangles; 3.9 MB.
- Touring Race Sedan — 145,092 triangles; 3.8 MB.
- Oval Stock Car — 149,216 triangles; 3.7 MB.

Source: https://vinish.dev/free-3d-models/touring-and-stock-racers
License: CC BY 4.0; add each exact model name followed by `by vinish.dev (https://vinish.dev/free-3d-models/), CC BY 4.0` to game credits. Each model has separate wheel and steering-wheel nodes and a detailed cockpit. These 120k–187k triangle assets are selectable race/player vehicles only; do not use them in ambient traffic before mobile LOD generation and profiling.

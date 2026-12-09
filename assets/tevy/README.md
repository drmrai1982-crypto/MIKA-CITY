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
- Wooden Lake Jetty v1 LOD2 (CC0 1.0; low-poly shoreline mooring pier)

## Mountain road infrastructure
- Tunnel Portal v1 LOD2 (846 triangles; 144 KB; aligned to the northern collector; 54 m complete tunnel run to the mountain-road endpoint, with four 10 m liner sections plus a 6.32 m end section; CC0 1.0)
- Stone Arch Bridge v1 LOD2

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

## Newly reviewed assets (2026-11-30)
- Town Hall v1 LOD2 (1,531 triangles; civic landmark)
- Public Housing Slab v1 LOD2 (1,205 triangles; use sparingly on large plots)
- Hazel Shrub v1 LOD2 (1,070 triangles; park/roadside shrub)
- Lawn Grass Tufts v1 LOD2 (256 triangles; ground cover)
- Blasted Road Cutting v1 LOD2 (1,799 triangles; mountain road scenery)

## Coastal rocks, city landmark and park/street props (2026-12-01)
- Mossy Granite Outcrop v1 LOD2 (900 triangles; 242 KB)
- Red Sandstone Mesa v1 LOD2 (900 triangles; 233 KB)
- Red Sandstone Hoodoo v1 LOD2 (399 triangles; 66 KB)
- Red Sandstone Arch v1 LOD2 (599 triangles; 137 KB)
- Lattice TV Tower v1 LOD2 (6,290 triangles; 139 KB)
- Ferris Wheel v2 LOD1 (23,676 triangles; 639 KB; 24 independently pivoted gondolas)
- Foam Box of Herbs v1 LOD2 (48 triangles; 31 KB)
All seven assets are CC0 1.0. Coastal rocks are placed only on the dry harbour/beach rim; the TV tower is a skyline landmark, the Ferris wheel occupies a cleared park pocket, and compact planters are placed at street-facing block edges.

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

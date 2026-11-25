# MIKA CITY — Tevy CC0 asset pack

Source: https://tevy.dev/models
License: CC0 1.0 as stated on the individual Tevy model pages.
These are pinned CC0 GLB assets converted with the official meshoptimizer gltfpack v1.3 for Godot 4.4.1 compatibility. The downloaded source files are used only during the import workflow.

## Airport
- Twin-Jet Airliner v1 LOD1
- Light Helicopter v1 LOD1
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

## Player-selectable vehicles
- Mid-Engine Supercar v2 LOD1 (44,632 triangles; CC0 1.0)
- Family Sedan v1 LOD1 (60,300 triangles; CC0 1.0)
- Muscle Car v1 LOD1 (14,135 triangles; CC0 1.0)
- Classic 1970s Coupe v1 LOD1 (15,051 triangles; CC0 1.0)
- Electric Grand Tourer v1 LOD1 (34,635 triangles; CC0 1.0)
- Dirt Bike v1 LOD1 (15,888 triangles; CC0 1.0)
- Cruiser Motorcycle v1 LOD1 (23,156 triangles; CC0 1.0)
- Sport Motorcycle v1 LOD1 (20,412 triangles; CC0 1.0)


## Harbour
- Harbour Control Office v1 LOD1
- Container Ship v1 LOD2
- Car Ferry v1 LOD2

## Park vegetation
- Aspen v1 LOD1 (6,126 triangles)
- Bald Cypress v1 LOD2 (7,216 triangles)
- Bamboo Clump v1 LOD2 (2,508 triangles)
- Bracken Fern v1 LOD1 (4,170 triangles)
- Horse Chestnut v1 LOD2 (9,212 triangles; focal park trees)
- Common Juniper v1 LOD2 (1,184 triangles; shrubs and planting borders)
- Plane Tree v1 LOD2 (4,736 triangles; street and park perimeter trees)
- Young Norway Spruce v1 LOD2 (532 triangles; lightweight accent planting)

## People
- Casual Walker v1 LOD2 (single animation/import prototype)

## Import and performance policy
All downloads are checked for a GLB binary header, converted to regular Godot-compatible GLB files (meshopt compression decoded; KHR_mesh_quantization disabled), checked for unsupported required extensions, and SHA-256 is printed in the workflow log.
This pack contains source assets only. Verify GLB extensions, materials, scale, skeleton/animation,
collision, and Android GL Compatibility rendering in Godot before placing models in gameplay scenes.
Use LOD1 for the player hero supercar (44,632 triangles); keep LOD0 out of the default mobile build. Use LOD2 for distant traffic
and large distant vessels. Do not create dense animated crowds from the pedestrian prototype.

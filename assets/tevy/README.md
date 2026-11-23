# MIKA CITY — Tevy CC0 asset pack

Source: https://tevy.dev/models
License: CC0 1.0 as stated on the selected individual Tevy model pages.
These are pinned source GLB files. Keep originals unchanged; convert copies for Godot if needed.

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

## Harbour
- Harbour Control Office v1 LOD1
- Container Ship v1 LOD2
- Car Ferry v1 LOD2

## People
- Casual Walker v1 LOD2 (single-character animation/import prototype)

## Import and performance policy
The workflow pins model versions, downloads selected LODs, checks the GLB binary header, and prints SHA-256 checksums.
These source files are not yet placed into gameplay scenes. Verify GLB extensions, materials, scale, skeleton/animation,
collision, and Android GL Compatibility rendering in Godot before scene integration.
Use LOD0 only for close-up hero assets where profiling allows it. Use LOD2 for distant traffic and large distant vessels.
Do not create dense animated crowds from the pedestrian prototype.

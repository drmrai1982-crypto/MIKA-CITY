# MIKA CITY — Tevy asset pack

Source: https://tevy.dev/models
License: CC0 1.0 (public domain dedication as stated on each Tevy model page).
Imported files are GLB. Keep the original filenames and do not overwrite source assets during Godot conversion.

## Included assets
- Airport: narrowbody airliner, light helicopter, control tower, aircraft hangar.
- City: apartment block, office tower, corner shop block, hospital, fire station, fuel station, taxi, family minivan.
- Harbour: harbour office, container ship, car ferry, three-high 20 ft container stack.
- People: casual walker.

## Performance/import policy
This initial pack deliberately uses LOD1 for major landmarks and LOD2 for distant/supporting assets.
The files are source assets only: they are not yet placed into gameplay scenes. Verify scale, materials,
skeleton/animation import, collision, and Android GL Compatibility rendering in Godot before scene integration.
Use MultiMesh/instance batching for repeated static props where appropriate; do not instantiate dense animated crowds.

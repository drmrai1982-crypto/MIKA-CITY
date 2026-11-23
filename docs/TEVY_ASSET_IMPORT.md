# MIKA CITY — Tevy asset import

This marker file triggers the GitHub Actions workflow `.github/workflows/import-tevy-assets.yml`.

The workflow downloads a curated, mobile-conscious first batch of CC0 GLB assets from Tevy and commits the validated files under `assets/tevy/` on `main`.

The first batch covers:
- Airport: passenger aircraft, light helicopter, control tower, hangar.
- City: apartment and office landmarks, shop block, hospital, fire station, fuel station, taxi, minivan.
- Harbour: harbour office, container ship, car ferry, container stacks.
- Pedestrians: one casual-walker prototype.

The workflow validates that each response is a real binary glTF file (GLB magic header) before committing. It does not yet place models into game scenes; Godot import, scale, materials, animations, collision, and Android performance must be checked before integration.

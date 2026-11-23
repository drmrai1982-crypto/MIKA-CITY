# MIKA CITY — Tevy asset import

The GitHub Actions workflow `.github/workflows/import-tevy-assets.yml` downloads a curated, pinned set of Tevy CC0 GLB assets and commits them under `assets/tevy/` after validating each file's GLB binary header.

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

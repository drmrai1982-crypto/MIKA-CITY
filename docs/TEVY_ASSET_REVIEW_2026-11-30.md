# Tevy Asset Review — 2026-11-30

Source: https://tevy.dev/ (all reviewed model pages declare CC0 1.0)

This is an intake/review record only. Binary GLB payloads were not added by this commit; the asset host's binary responses were not retrievable in the current execution environment. Do not reference any pending asset from a scene until its GLB is actually present and validated.

## Approved for a future import

| Asset | Recommended LOD | Intended use | Notes |
|---|---|---|---|
| town-hall | LOD1 near / LOD2 far | Civic landmark / central square | New asset; 30,508 / 13,678 / 1,531 tris across LOD0/1/2. Use sparingly as a landmark. |
| hazel-shrub | LOD2 | Park and roadside shrub clusters | New asset; 1,070 tris, 95 KB. Large source dimensions; scale and placement must be checked in Godot. |
| road-cutting | LOD2 | Mountain-road rock cut and shoulder scenery | New asset; 1,799 tris, 225 KB. Validate orientation and terrain seam before placement. |
| public-housing-slab | LOD1 near / LOD2 far | Limited residential variation | New asset; long 54 m slab. Use only in large clear plots; test LOD2 visual quality and avoid dense repetition. |
| lawn-tufts | LOD2 | Small park/lawn patches | New asset; 256 tris, 25 KB. Prefer merged patches or MultiMesh-style batching, not many independent nodes. |

## Already present — do not duplicate

- plane-tree: `assets/tevy/park/plane-tree_lod2.glb`
- office-tower: `assets/tevy/city/office-tower_lod1.glb`, `assets/tevy/city/office-tower_lod2.glb`
- korean-villa-block: `assets/tevy/city/korean-villa-block_lod2.glb`
- korean-apartment-tower: `assets/tevy/city/korean-apartment-tower_lod2.glb`
- hospital-building: `assets/tevy/city/hospital-building_lod1.glb`

## Rejected for current city use

- strangler-fig: giant tropical/jungle tree; 107,252 tris at LOD0 and approx. 27 m crown. Poor biome/style fit and unnecessary cost for the current city/mountain setting.
- office-floor-shell: interior office-floor module, not a useful exterior city building asset.

## Import and validation checklist

1. Download pinned versioned GLBs from the model pages (avoid floating latest URLs).
2. Keep original files in `assets/tevy/source/` only if needed for provenance; store runtime LOD files in the relevant `assets/tevy/` category.
3. Validate GLB import in Godot 4.4.1, textures/materials, forward/up axes, bounds, pivots, and scale.
4. Check LOD switching and Android rendering at realistic camera distances.
5. Add scene placement only after collision/road/sidewalk/park exclusion checks; then run the screenshot CI workflow.

# Autumn Trees — MIKA CITY

Approved source pack: https://vinish.dev/free-3d-models/autumn-trees

## Licence and attribution

The source page releases these models under Creative Commons Attribution 4.0 (CC BY 4.0). Commercial use and modification are permitted when attribution is retained.

Suggested game credit:
"Japanese Maple in Autumn", "Sweetgum in Autumn", "Golden Birch", and "Autumn Oak" by vinish.dev (https://vinish.dev/free-3d-models/), CC BY 4.0.

## Approved models for the first import

| Model | Source filename stem | Approx. triangles | Approx. GLB size | Intended use |
|---|---|---:|---:|---|
| Japanese Maple in Autumn | japanese-maple-in-autumn | 9,106 | 624 KB | Park focal points and picnic clearings |
| Sweetgum in Autumn | sweetgum-in-autumn | 12,652 | 956 KB | A few colourful focal trees in the mountain recreation area |
| Golden Birch | golden-birch | 8,772 | 678 KB | Small groups along recreation paths |
| Autumn Oak | autumn-oak | 13,452 | 785 KB | Sparse larger park specimens |

## Import destination

Place the original GLB files in this folder:

- `japanese-maple-in-autumn.glb`
- `sweetgum-in-autumn.glb`
- `golden-birch.glb`
- `autumn-oak.glb`

Do not rename internal GLB nodes. The source models separate `Trunk`, `Leaves`, and, for some trees, `FallenLeaves` nodes.

## Godot/mobile integration requirements

- Import as GLB scenes in Godot 4.4.1.
- Keep leaf materials alpha-masked (alpha scissor/clip), not transparent blended, to reduce overdraw.
- Disable realtime shadows on distant instances; keep only a small number of nearby shadow casters.
- Use the existing park/tree placement helper and add instances only in the central park and mountain recreation area.
- Preserve the existing lightweight vegetation as a fallback until the GLB files are present and validated.
- Check scale in the running scene before final placement: source dimensions are in metres and the models range from roughly 5.3 m to 15 m tall.

## Status

Approved for integration. The source pack has not yet been imported into the game scene. This manifest records the chosen assets and attribution so the binary files can be added without losing licence information. No placeholder paths should be referenced by gameplay code until the GLB files have been committed.

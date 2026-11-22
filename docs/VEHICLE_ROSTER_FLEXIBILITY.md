# MIKA CITY — Flexible Vehicle Roster Policy

## Purpose
The six originally requested vehicles are preferences, not release blockers. Vehicle sourcing must not stall gameplay or the mobile performance pipeline.

## Replacement rule
A requested make/model may be replaced when no suitable asset can be obtained within a reasonable search pass. A replacement must be a recognizable real-world production vehicle (or a clearly labelled generic design only when the real-world model cannot be licensed), and must pass the same asset intake checks as every other vehicle.

Do not keep a weak, inaccurate, or visibly low-quality model solely to preserve a requested name. Do not label a generic model as a real make/model.

## Selection priorities
1. Commercial-use permission and clear provenance for the exact downloadable asset.
2. Convincing exterior silhouette and materials at normal gameplay camera distance.
3. Separate wheels with usable transforms; a usable cabin is strongly preferred for player vehicles.
4. GLB/glTF import stability in Godot 4.
5. Mobile budget after cleanup: target 25k–60k triangles for a player vehicle, 3k–8k for nearby traffic, and 500–2k or impostor for distant traffic.
6. Low runtime cost: shared materials/textures, simple collision, LOD, and only the selected player vehicle loaded in active gameplay.

## Flexible roster
Keep six selectable showroom/player slots, but allow their display names and asset IDs to change independently. Candidate makes/models are not approved until the exact model file, source page, licence, attribution, and Godot import have been checked.

Possible real-world replacements to investigate include Honda Civic generations, Toyota Corolla generations, Volkswagen Golf, Ford Mustang, BMW 3 Series, and other recognizable models with a suitable individual asset licence. These are search directions, not promises that a particular free model is approved.

## Traffic
Traffic uses a separate lightweight asset tier. Prefer recognizable, varied silhouettes and shared materials over detailed interiors. A player-tier model must never be reused for every traffic car just because it is available.

## Current status
- The existing procedural player car and traffic builders remain fallbacks.
- The optional GLB loader is infrastructure only; no real-world replacement is considered integrated until its asset and licence records are committed and it passes import and gameplay checks.
- Automated Godot validation and screenshot capture succeeded for commit `2340a6b1aeeb00b1ae0ae8f257cfa0028c1c9417` (workflow run 45075982131). The captured preview still shows the current primitive/procedural vehicle appearance; it is not evidence of premium vehicle assets being integrated.
- Do not merge the vehicle asset PR or remove fallbacks solely because the automated smoke test passes.

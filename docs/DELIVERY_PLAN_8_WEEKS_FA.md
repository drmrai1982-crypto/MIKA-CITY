# MIKA CITY — 8-Week Delivery Plan (FA)

**Planning start:** 2026-11-23  
**Target delivery window:** by 2027-01-23 (two months)  
**Delivery principle:** ship a stable, attractive Android game first; expand only after the core build is reliable.

## Scope decision

Use licensed ready-made 3D assets as the primary content pipeline. Do not spend the schedule hand-modelling ordinary buildings, props or vehicles. Each candidate must pass licence, visual, import and mobile-cost checks before it becomes a shipped dependency.

Keep Godot 4.4 / GL Compatibility as the baseline until real-device profiling demonstrates a clear reason to change it.

## Must-have delivery (by the deadline)

- Android installable build that launches reliably.
- Persian-first menus and touch controls.
- Complete offline single-player loop: enter city, drive, switch camera, use car and motorcycle, and complete a short activity/race.
- One approved premium player vehicle with working wheels/materials; additional player cars are added only when they do not threaten the deadline.
- Separate lightweight traffic vehicle(s), basic traffic behaviour and collision-safe fallback.
- One visually approved representative city district: finished road, sidewalks/crossings, several textured buildings, street props and a completed central-park slice.
- Performance settings/presets suitable for mid-range phones, plus an on-device smoke/performance check.
- Credits/licence records for every shipped third-party asset.

## Stretch goals (only after must-haves pass)

- More selectable premium vehicles and expanded traffic variety.
- More city blocks and activities.
- LAN multiplayer prototype for a small group (2–4) if the single-player build and Android performance are already stable.
- Architecture that does not block a later 16-player target. Sixteen-player support is not to be advertised as delivered until tested under load.

## Weekly execution gates

### Week 1 — 23–29 Nov: lock the build path
- Verify the user-provided Tevy apartment GLB in Godot 4.4.1: import, scale, orientation, materials and texture appearance.
- Resolve the current preview issue (make sure the preview actually instances the converted GLB rather than showing only procedural placeholders).
- Select one CC0 street material set and a small, consistent prop set; record exact source/licence.
- Choose one premium player-car candidate and one distinct low-cost traffic-car candidate.
- Produce a first Godot-captured benchmark view. No asset is called approved before this gate.

### Week 2 — 30 Nov–6 Dec: first finished visual block
- Replace foreground placeholder buildings in the benchmark block with approved ready-made assets.
- Finish road markings, curb, sidewalk, crossing, lighting and a small park section using reusable materials/props.
- Import the first premium car and traffic car; verify wheel pivots, scale and materials.
- Keep old procedural fallbacks intact.

### Week 3 — 7–13 Dec: integrate the gameplay loop
- Connect the approved player vehicle to existing driving/camera/touch systems.
- Integrate traffic model(s) without changing proven vehicle physics unnecessarily.
- Check collisions, enter/exit, car/motorcycle switching and race flow.
- Fix blockers before expanding the map.

### Week 4 — 14–20 Dec: playable Android alpha
- Export and install an Android alpha.
- Test menu-to-game flow, touch controls, offline operation, scene transitions and resource use.
- Profile frame time, draw calls, triangles and texture memory on the available mid-range device.
- Reduce asset cost or view distance where measurements require it.

### Week 5 — 21–27 Dec: district quality pass
- Extend only the approved building/material kit to adjacent blocks.
- Complete the central-park slice and add restrained street life/props.
- Improve traffic variety with low-cost assets and LOD/visibility ranges.
- Do not add large new systems this week.

### Week 6 — 28 Dec–3 Jan: feature freeze candidate
- Add only high-value, low-risk polish: audio balance, UI feedback, camera tuning, collision fixes and save/settings essentials.
- Run offline regression tests.
- If the core build is stable, assess a small LAN session; otherwise defer multiplayer work.

### Week 7 — 4–10 Jan: beta and device validation
- Produce a beta APK and test repeated sessions, heat, memory, loading and crashes.
- Fix critical/high-severity issues; optimize assets based on measurements.
- Validate licences and package all required local assets for offline use.

### Week 8 — 11–17 Jan: release candidate
- Freeze features.
- Run clean import/export and install tests.
- Fix release blockers only; prepare credits, controls and known-limitations notes.
- Deliver the release APK and project snapshot by the end of the window.

## Time protection rules

1. One representative block first; do not populate the whole city with unapproved placeholders.
2. One premium player car first; do not wait for all six vehicle slots.
3. Reuse approved modular assets and shared materials.
4. No paid assets, unclear licences, ripped models or runtime asset downloads.
5. No major renderer/engine migration during the delivery window without measured evidence.
6. No promise of 16-player multiplayer, broad open-world scale or a specific FPS until validated.
7. If a task threatens the Android playable milestone, defer it to the stretch list.

## Current baseline and immediate blockers

- The project is a playable prototype, not a release-ready game.
- The main city and street preview still rely heavily on procedural primitive geometry.
- The Tevy apartment candidate has an audit entry and conversion workflow, but the user's converted GLB still needs visual confirmation inside Godot.
- No premium player vehicle has passed licence + import + visual + device acceptance.
- Existing smoke tests are not proof of visual quality or Android performance.

**Definition of done:** a real Android APK that installs and runs offline, has a coherent finished district and a premium drivable vehicle, and has passed a basic real-device stability/performance check.
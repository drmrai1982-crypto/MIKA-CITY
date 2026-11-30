# MIKA CITY

An original Android open-world driving and motorcycle game.

## Product decisions
- Single-player works fully offline.
- Local multiplayer target: 2–16 players over Wi-Fi / mobile hotspot, without internet.
- First-person and third-person camera modes.
- 3D visuals optimized for mid-range Android devices.
- Player-selectable vehicles include a CC0 hero supercar and three detailed CC BY 4.0 supercars with full interiors.
- Original or properly licensed characters, vehicles, environments, sounds, and UI.

## Technology
- Godot Engine 4.x
- GDScript
- Android APK export
- GitHub Actions for automated project validation

## Current status
**Prototype milestone — playable foundation in progress.** The project currently includes a Persian main menu, a separate gameplay scene, an expanded connected city district with a perimeter loop road, a drivable car, a switchable motorcycle prototype, touch controls, first-/third-person cameras, an aerial overview camera, a short checkpoint race, and a basic on-foot mode with enter/exit vehicle interaction. Vehicle handling and the city environment are still being developed. A larger world, a controllable on-foot character, LAN multiplayer, Android export, and real-device testing remain future milestones.

## Open the project
Open this folder in Godot Engine 4.x and run the project (F6/F5). The main scene opens the menu; select «شروع بازی» to load the gameplay scene.

## Prototype controls
- W / Up: accelerate
- S / Down: reverse
- A / Left and D / Right: steer
- Space: brake
- C: switch first-person / third-person camera
- V: switch car / motorcycle
- F: get out of / return to the vehicle (return when close)
- F1: third-person chase camera
- F2: aerial city overview
- F3: first-person camera
- Touch devices: steering, GAS, BRAKE, REV, CAM, VEH, and MAP buttons
- Main menu: Start Game, Controls, About, and Exit

## Development principles
1. Validate a small playable prototype before expanding the world.
2. Keep single-player independent from networking.
3. Implement LAN multiplayer as a separate subsystem; local sessions must not require cloud services or internet.
4. Treat 16 players as a design target that must be load-tested on real devices, not as proven capacity.
5. Profile performance on representative Android devices.
6. Use original or properly licensed assets.

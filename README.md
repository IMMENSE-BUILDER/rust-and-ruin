# Rust and Ruin

**Rust and Ruin** is a 3D top-down post-apocalyptic survival wave shooter built with **Godot 4.6 (`gl_compatibility` / WebGL 2.0)**, styled with a minimal **Pulp Comic-Noir 3D** aesthetic.

- **Live Web Build:** [https://rust-and-ruin-noir.vercel.app](https://rust-and-ruin-noir.vercel.app)
- **Engine:** Godot 4.6.1 (Forward/Compatibility WebGL 2.0)

---

## Features

### Combat & Arsenal
- **Dual-Slot Weapon System:** Equip a Primary (`SMG`, `Shotgun`, `Assault Rifle`, `LMG`, `Rocket Launcher`) and Secondary (`Tactical Pistol`), switching instantly with `Q` or Mouse Wheel.
- **Fiery Golden-Orange Tracers & Tactical Aim Laser:** Every firearm projects a subtle crimson laser sight from the barrel that stops cleanly on solid cover, defenses, and infected targets, paired with high-contrast golden-orange tracer rounds.
- **Back-Carried Sword & Manual 3-Hit Frontal Combo (`F`):** Operatives carry a katana strapped across their back during gameplay and unsheathe it on demand to execute a 3-hit hack-and-slash combo strictly within a **~120° frontal cone**, complete with dual-layer 3D crescent slash VFX and impact sparks.
- **Frag Grenades (`Right-Click` / `G`):** Always available during active waves for crowd control and armor-piercing blasts.

### Movement, Locomotion & Micro-Animations
- **Precision WASD Walk + Shift Sprint:** Smooth directional turning, distinct `walk_cycle` and athletic `sprint_cycle` skeletal animations, and reverse backpedaling while firing.
- **Spacebar Jump with Ground VFX (`Space`):** Parabolic vertical jump with airborne dodge grace, knee-tuck poise, takeoff/landing squash-and-stretch, and radial ground dust rings. A last-moment jump is a perfect dodge: time slows and the sword finisher is ready.
- **Spring-Physics Body Micro-Animations (`BodyMicroAnim`):** Custom `SkeletonModifier3D` layering non-repeating multi-frequency breathing, turn anticipation, landing compression, and (on the female operative) 2nd-order spring-damper secondary motion (`shaders/female_jiggle.gdshader`).

### Base Defenses & 3D Field Armory
- **Direct Scrap Economy (No Gacha):** Weapons and armor have three levels bought with Scrap; turrets, traps, and barricades always deploy at full power. Buy units directly with Scrap in the **3D Field Armory (`B`)** during Prep Phase and deploy them for **FREE** onto the map.
- **Prep-Only Placement & Clean Combat HUD:** Base placement controls and the 3D Armory are available before each wave (`PREP`). Once a wave begins (`PLAYING`), the HUD strips down to combat essentials + Frag Grenade.
- **Field Perks:** After every wave, pick one of three perks. Each has three ranks, and the third unlocks a capstone.
- **Wave-End Full Recovery:** Completing a wave automatically restores both the player and all active turrets to full health.

### Maps, Operatives & Performance
- **Two Playable Arenas:** **Ruined Intersection** (urban crossroads featuring four distinct Tripo Smart Mesh P2 wrecked vehicles: Yellow Taxi, Police Cruiser, Rusty Pickup, and 4x4 SUV) and **Frostbite Plaza** (winter square with snow lighting and wrecked vehicles).
- **Two Selectable Operatives & Tactical Skins:** Male Faceted Scout (`survivor.glb`) and Female Spec-Ops (`survivor_female.glb`), previewed cleanly on the dashboard turntable.
- **0% GPU/CPU Offload Mode (`F10` / Dashboard & Pause Buttons):** Pauses rendering and simulation (`low_processor_usage_mode`, 1 FPS sleep, muted audio) so the game consumes virtually zero background resources when stepped away.

---

## Controls

| Input | Action |
| :--- | :--- |
| `W` `A` `S` `D` | Walk |
| `Shift` + `WASD` | Run / Sprint |
| `Space` | Jump (with ground VFX & brief dodge grace) |
| `Mouse` | Aim (tactical laser sight) |
| `Left-Click` | Fire weapon (or place defense in Prep) |
| `Right-Click` / `G` | Throw Frag Grenade |
| `F` | Manual Sword Hack-and-Slash (~120° frontal cone) |
| `R` | Reload |
| `Q` / `Mouse Wheel` | Swap Primary / Secondary weapon |
| `1` – `8` | Deploy purchased defenses (Prep Phase only) |
| `B` | Open 3D Field Armory (Prep Phase only) |
| `X` | Salvage placed defense for 50% Scrap (Prep Phase only) |
| `ESC` | Pause Menu / Go to Menu / Offload |
| `F9` / `F10` | Toggle Noir Filter / Enter 0% GPU Offload Mode |

The game pauses when its window or tab loses focus.

### Gamepad

| Input | Action |
| :--- | :--- |
| Left stick (click) / Right stick | Move (sprint) / Aim |
| `RT` or `A` | Fire, or place the selected defense |
| `LB` / `RB` | Frag grenade / Sword |
| `X` / `Y` / `B` | Reload / Swap weapon / Jump, or cancel building |
| D-Pad left / right | Cycle traps and walls / turrets (Prep) |
| D-Pad up / down | Open armory / Salvage (Prep) |
| `Back` / `Start` | Start wave / Pause |

In the armory: D-Pad browses, `A` buys or equips, `Y` upgrades, `X` restocks ammo, D-Pad up repairs defenses, `B` returns to Prep.

---

## Project Structure

```text
├── assets/
│   ├── audio/          # SFX (.wav), music (.ogg), and Commander Vance voice lines
│   ├── fonts/          # UI bold/regular font resources
│   ├── icons/          # Weapon, defense, and HUD icons
│   ├── models/         # Tripo Smart Mesh P2 characters, 4 wrecked cars, turrets, enemies
│   ├── pulp_noir/      # Post-process & inverted-hull ink outline shaders
│   ├── textures/       # Road, concrete, snow, brick, and metal PBR maps
│   └── theme/          # Pulp Noir & Rust UI themes
├── docs/
│   ├── ARCHITECTURE.md # System architecture, autoloads, rendering & optimization notes
│   └── GAMEPLAY.md     # Detailed wave loop, weapons, defenses, and enemy roster
├── scenes/
│   ├── maps/           # ruined_intersection.tscn, frostbite_plaza.tscn
│   └── *.tscn          # main, player, hud, shop_3d, infected, turret, projectiles
├── scripts/            # GDScript gameplay, locomotion, VFX, UI, and state managers
├── shaders/            # Survivor skin recolor and female_jiggle.gdshader (spring vertex displacement)
├── tests/              # Headless smoke test (tests/run_smoke_test.sh)
├── tools/              # Generators for the survivor recolor masks and synthesized audio
└── project.godot       # Godot 4.6 project configuration & InputMap
```

---

## Running & Exporting Locally

1. Open `project.godot` in **Godot 4.6.1+**.
2. Press **F5** to play locally, or run headless checks via CLI:
   ```powershell
   Godot_v4.6.1-stable_win64_console.exe --headless --path . --quit-after 15
   ```
3. To export the WebGL 2.0 build (`gl_compatibility`), use the **Web** preset in `Project -> Export` (or `--export-pack "Web"`).

---

## Further Documentation
- [Gameplay & Combat Guide](docs/GAMEPLAY.md)
- [Technical Architecture & Performance](docs/ARCHITECTURE.md)

## Testing

```bash
godot --headless --path . --import
GODOT=godot tests/run_smoke_test.sh
```

Plays through a wave, perk, armory, placement, pause, gamepad, death and restart, checks weapon roles, armor breaking, dodging and enemy pathing on both maps. It runs in CI on every pull request.

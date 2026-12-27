# Technical Architecture & Performance

## Autoload Singletons (`project.godot`)
- **`GameState`** (`scripts/game_state.gd`) — Central source of truth for game phases (`TITLE`, `INTRO`, `PREP`, `PLAYING`, `UPGRADE`, `PAUSED`, `GAMEOVER`), Scrap economy, weapon/armor/defense catalogs, stock counts, wave progression, and persistent high-score storage.
- **`AudioManager`** (`scripts/audio_manager.gd`) — Pooled SFX playback, background music bus, and Commander Vance radio voice lines.
- **`CombatFeel`** (`scripts/combat_feel.gd`) — The only owner of `Engine.time_scale`: hit-stop and perfect-dodge slow motion.
- **`PulpNoirTheme`** (`scripts/pulp_noir_theme.gd`) — Minimal Pulp Comic-Noir 3D visual pipeline (shared inverted-hull ink outlines, optional 4-tap Roberts-Cross post-process filter, comic kill popups) and the **0% GPU/CPU Offload / Background Visibility Sleep** system.
- **`PillowfortGamepad` / `PillowfortStorage`** (`pillowfort/`) — Optional web touch/storage bridge with graceful fallback.

---

## Core Systems

### Character Rigging & Locomotion (`scripts/rig_helper.gd`, `scripts/player.gd`)
- Both playable operatives (`assets/models/survivor.glb`, `assets/models/survivor_female.glb`) are 78-bone Tripo Smart Mesh P2 biped rigs normalized to ~1.75m and scaled to `1.38×` in gameplay.
- **`_strip_horizontal_root_motion()`** locks `Hip` horizontal XZ translation per keyframe in `Skeleton3D` space so animations never cause cursor-lunging or drift.
- **`_build_locomotion_clips()`** synthesizes dedicated `walk_cycle` (calm upright posture, relaxed arms) and `sprint_cycle` (athletic leg drive, controlled arms) directly from `idle_001` and `run_001` at runtime with zero extra asset bloat.

### Spring-Physics Body Micro-Animations (`scripts/body_micro_anim.gd`, `shaders/female_jiggle.gdshader`)
- `BodyMicroAnim` extends **`SkeletonModifier3D`**, executing right after `AnimationPlayer` each frame without fighting clip playback.
- Combines non-repeating irrational-frequency breathing (`1.73`, `0.67`, `0.41` rad/s) with 2nd-order spring-damper oscillators driven by real velocity, acceleration, turn rate, jump takeoff, landing impact, and sword slashes.
- On the female operative, `BodyMicroAnim` also drives three independent 3D spring states (`chest_spring`, `hip_spring`, `hair_spring`) into `shaders/female_jiggle.gdshader` using smooth Gaussian spatial masks while preserving her full PBR albedo/normal/roughness/metallic maps.

### Tactical Aim Laser & Sword VFX (`scripts/player.gd`, `scripts/sword_vfx.gd`)
- **Aim Laser:** Dual-height raycast (`origin.y` + chest height `0.90m`, `collision_mask = 1 | 4 | 8`, `hit_from_inside = true`) so the subtle alpha-blended crimson beam terminates accurately on the first zombie, vehicle, barrier, defense, or wall.
- **Sword VFX:** Cached procedural `ArrayMesh` dual-layer crescent slash ribbons (~112°–120° frontal arc), per-hit diagonal/X-cut flashes, and expanding ground takeoff/landing rings for Spacebar jumps.

### Collision Layers
| Layer | Bit | Purpose |
| :---: | :---: | :--- |
| 1 | `1` | `WorldCover` (buildings, barriers, wrecked cars) |
| 2 | `2` | `Player` |
| 3 | `4` | `Enemies` (infected capsules) |
| 4 | `8` | `Defenses` (turrets, barricades, traps) |
| 6 | `32` | 3D Shop raycast pedestals |

---

## WebGL 2.0 Performance Optimizations
- Renderer: `gl_compatibility`, `run/max_fps = 60`, `msaa_3d = 0`, `1024×1024` shadow atlases.
- Cached dust meshes/materials (`RigHelper`), cached bullet tracer meshes (`bullet.gd`), cached crescent slash `ArrayMesh`es (`SwordVFX`).
- Smart Mesh P2 models (`5k–10k` quads, dequantized `.glb`, `1024px` PBR textures) for fast WebGL download and low GPU memory.
- Automatic background tab sleep + manual `F10` / UI **Offload Mode** (`OS.low_processor_usage_mode = true`, `Engine.max_fps = 1`, `get_tree().paused = true`).

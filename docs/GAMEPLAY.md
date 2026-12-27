# Gameplay & Combat Guide

## Core Wave Loop

1. **Dashboard / Onboarding (`TITLE`)**
   - Choose your **Operative** (`Male Faceted Scout` or `Female Spec-Ops`), **Tactical Skin**, and **Drop Zone** (`Ruined Intersection` or `Frostbite Plaza`).
   - Adjust audio/camera-shake settings or click **OFFLOAD (0% GPU)** to suspend the tab when idle.
2. **Helicopter Insertion (`INTRO`)**
   - Dynamic drop-in sequence transitioning into the gameplay camera (`Vector3(0, 12.2, 10.7)`).
3. **Prep Phase (`PREP`)**
   - Open the **3D Field Armory (`B`)** to buy weapons, armor, turrets, traps, barricades, grenades, or ammo with Scrap.
   - Deploy purchased defenses onto the arena for **FREE** (`1–8`), or salvage unwanted placements (`X`) for a 50% Scrap refund.
   - Click **START WAVE** when ready.
4. **Combat Wave (`PLAYING`)**
   - Base placement hotbars hide automatically so the screen stays focused on combat.
   - Use firearms (`LMB`), Frag Grenades (`RMB` / `G`), manual frontal sword slashes (`F`), Sprint (`Shift`), and Jump (`Space`) to survive the wave.
   - Heavy enemies and bosses drop bonus Scrap, Medkits, and Ammo packs.
5. **Wave Clear & Recovery (`UPGRADE`)**
   - Clearing all infected automatically restores **both the player and every active turret to 100% HP**, grants wave-clear Scrap + grenades + ammo refill, then offers a choice of **one of three field perks** (`PERK`) before opening the 3D Field Armory.
   - Perks have three ranks; the third adds a capstone bonus. *Salvage & Field Repair* can be taken any number of times.
   - The last three infected of a wave hunt you down and are marked at the screen edge.

---

## Arsenal & Defenses

Firearms and armor are bought at **Level 1** and upgraded to Levels 2 and 3 with Scrap in the armory. Turrets, traps and barricades always deploy at full power. Set `STARTING_ITEM_LEVEL` in `scripts/game_state.gd` to `3` to sell everything fully upgraded.

### Firearms
- **Tactical Pistol** *(Secondary)* — Precision: shots through the center of an enemy, or into the back of an armored one, crit for +60%.
- **SMG** *(Primary)* — High fire rate shredder: +35% damage within 4 m, fading to -20% past 11 m.
- **Shotgun** *(Primary)* — Eight pellets per shell with heavy flinch and knockback; fades past 4.5 m.
- **Assault Rifle** *(Primary)* — Burst fire: the first three shots after a short pause have no spread and deal +25% damage.
- **LMG** *(Primary)* — Suppression: hits slow the infected by 22% (heavies by 10%).
- **Rocket Launcher** *(Primary)* — High splash damage; blasts shatter armor plates at 4x speed.

### Melee & Ordnance
- **Back-Carried Katana (`F`)** — 3-hit frontal combo (Forehand -> Backhand -> Heavy Cross-Cleave) restricted to a ~120° forward cone with strong knockback and brief escape speed burst on Hit 3.
- **Perfect Dodge (`Space`)** — Jumping within 0.18 s before a hit lands slows time for half a second and readies the heavy finisher.
- **Frag Grenade (`RMB` / `G`)** — High-explosive area blast (cap 6, restockable for 10 Scrap).

### Deployable Defenses (Direct Purchase, Free Deployment)
| Defense | Hotkey | Field Cap | Role |
| :--- | :---: | :---: | :--- |
| Sentry Turret | `1` | 4 | Rapid-fire automated perimeter defense |
| Gatling Turret | `2` | 2 | High-RPM shredding turret for dense hordes |
| Rocket Turret | `3` | 2 | Explosive splash anti-armor turret |
| Shock Wire Trap | `4` | 5 | Slows & electrocutes crossing infected |
| Landmine | `5` | Uncapped | Proximity explosive trap |
| Wood Barricade | `6` | 5 (shared) | Quick choke-point blocker |
| Metal Barricade | `7` | 5 (shared) | Heavy reinforced cover |
| Laser Turret | `8` | 2 | High-precision beam anti-heavy turret |

---

## Infected Roster
- **Shambler & Runner:** Fast flankers and horde swarmers.
- **Acid Spitter:** Ranged corrosive projectile attacker.
- **Bloater:** Detonates in a toxic blast when close to the player or defenses.
- **Brute, Juggernaut & Siege Crusher:** Heavily armored elites with directional frontal armor and smash/charge attacks. Blocked shots spark and thud but wear the plates down; once they crack off, shots deal full damage. Turrets wear plates at half speed.
- **Plague Behemoth (Boss):** Massive boss with area slam telegraphs and minion summons.

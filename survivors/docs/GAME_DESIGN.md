# Game design

## Long-term vision

A 3D Survivors-like action roguelite set in a mythological dark fantasy underworld provisionally called the Abyss. Power scaling and hybrid combat anchor the experience. Future concepts include potentially endless descent through connected exploration nodes, encounters and rewards at points of interest, depth-based difficulty, temporal Abyss Pressure, risk-versus-reward choices, guardians and bosses, and persistent progression.

Creative references are Vampire Survivors for builds and power growth, Risk of Rain for temporal pressure, Path of Exile Delve for connected exploration, Made in Abyss for mystery and descent, Journey to Agartha for underworld atmosphere, and Valheim for low-poly 3D and pixelated textures.

## Approved first prototype

The prototype loop is **Move → Fight → Defeat Abyss creatures → Absorb Aether → Acquire or upgrade a skill.**

- One bounded arena with responsive planar movement and an elevated follow camera.
- Slash is the initial active skill. Dodge is a basic defensive move with an independent cooldown.
- Continuous configurable spawning grows the horde with active run time. Defeated Abyss creatures provide Aether for progression.
- Play until death or voluntary restart. There is no mandatory time limit. Elapsed time can be recorded for playtesting without changing difficulty.

The run starts directly with the manual sword and one continuously spawning skeleton type. WASD moves relative to the camera at the same speed on diagonals. The player faces the mouse independently of movement, including while idle. Click or hold the left mouse button to Slash toward the cursor. Holding uses the skill cooldown. After reward selection, a fresh click starts a new hold. The player can advance, backpedal, strafe, or move diagonally while aiming and attacking.

Skeletons telegraph a committed directional strike for 0.45 seconds, strike for 0.15 seconds, then recover for 0.5 seconds. Physical contact alone deals no damage. The HUD shows health, survival time, and defeated enemies. The player can restart during the run or from the death summary.

The provisional rate is one skeleton every two seconds during the first minute. At 1, 2, 3, 5, 7, 10, and 15 active minutes, the rate becomes ×1.5, ×2, ×3, ×5, ×8, ×12, and ×15 respectively. Pause freezes this clock. Skeleton stats and behavior stay constant across stages and builds. The initial safety limit is 150 enemy instances.

The WP-04 playtest passed all functional checks. The project owner found movement, mouse aiming, and manual attacks natural. Skeleton attacks were readable and avoidable, and their timing felt satisfactory. Combat was already enjoyable with the native placeholders. Animation polish can follow in later game-feel work.

## Current skills and Aether progression

- **Slash** starts equipped at level 1. It deals 14 damage with a cooldown of about 1.33 seconds. By its provisional level-50 cap it deals 1,400 damage, reaches five times the original linear attack dimensions, and has a 0.20-second cooldown. The sweep remains directional.
- Slash travels at 8 meters per second, up to 1.44 meters. The damage window lasts 0.18 seconds, and the visual fades over 0.18 seconds within a 0.27-second lifetime. The lingering visual stays at its final position after damage ends.
- Slash uses a muted golden-white crescent with a bright cutting rim, sharply tapered tips, moving ribbons, and drifting flecks. The shader exposes color, opacity, rim, trail, and fleck strength.
- WP-05.1 added Dodge. Left Shift dodges in the current WASD direction, or toward the mouse while stationary. Facing stays mouse-controlled. Dodge respects collision and grants neither damage nor invulnerability. Provisional tuning is one charge, 3 meters over 0.15 seconds, and a 2-second cooldown.
- WP-05.2 adds Aether absorption. A defeated skeleton releases one orb worth one Aether. Orbs wait at the death location and follow once the player comes within 2 meters. Provisional attraction speed is 8 meters per second, with absorption within 0.3 meters. Aether and uncollected orbs reset on restart.
- WP-05.3 starts the character at level 1 and caps character level at 100. The next level initially costs 9 Aether, then requirements grow by a factor of 1.085 per level before rounding up. A configurable multiplier supports accelerated playtests. Excess Aether carries forward, and one absorption can grant multiple levels. The pacing target is fast early progression and several hours to reach the cap. Exact pacing is open.
- Each gained character level grants one acquisition or one skill level. The run pauses for up to three distinct eligible choices and resumes once the queue or catalog is exhausted. Up to three skills can be equipped, with Slash and Orbiting Blade as the initial catalog. Character leveling continues up to 100 when skill rewards run out. Restart restores Slash at level 1 and clears acquired skills.
- **Orbiting Blade** becomes available through a level-up reward. It is weapon-independent, activates automatically, and follows the player through movement and Dodge. Level 1 starts with one blade, 15 damage, a 2-meter radius, and one revolution per second. The active phase lasts 3 seconds at every level, followed by an 8-second cooldown at level 1. Haste shortens the cooldown after the active phase. Hits on the same target are separated by 0.5 seconds per group. The initial cap is level 50.
- Progression uses configurable milestones with linear interpolation between them. Blade count rounds down to a whole blade. Stats hold at the final milestone, and the level caps and stat limits are editable prototype settings.

### Experimental WP-08 milestones

The Slash multipliers use the original bases of 7 damage, 1.24 m outer radius, and a cooldown of about 1.33 s. Orbiting Blade uses the listed absolute values at its default base tuning.

| Skill level | Slash damage | Slash linear size | Slash cooldown | Orbiting Blade damage | Blades | Orbit cooldown after active phase | Orbit rev/s |
|---|---|---|---|---|---|---|---|
| 1 | ×2 | ×1.0 | ×1.00 | 15 | 1 | 8 s | 1.0 |
| 5 | ×6 | ×1.5 | ×0.80 | 30 | 2 | 7 s | 1.2 |
| 10 | ×15 | ×2.0 | ×0.60 | 60 | 3 | 6 s | 1.5 |
| 20 | ×40 | ×3.0 | ×0.40 | 150 | 4 | 5 s | 2.0 |
| 30 | ×80 | ×4.0 | ×0.25 | 375 | 6 | 4 s | 2.5 |
| 50 | ×200 | ×5.0 | ×0.15 | 1,000 | 10 | 3 s | 4.0 |

The repository's experimental Aether requirement multiplier is 1.0. Lower it in the run's Level Curve for accelerated playtesting.

## Experimental global Resonances

- Skeletons have a 1% chance to drop a violet Resonance crystal. Collecting it offers up to three choices. The run holds up to three Resonances, each capped at level 10. Character level-ups continue to grant skills and skill levels.
- **Power** empowers every third original activation of each skill. Its damage multiplier grows from ×1.5 to ×2.4. **Expansion** adds 15% per level to Slash dimensions and Orbiting Blade radius. Expanded blades sweep a rotating radial strip toward the outer edge with their original sword size. **Haste** adds 15% activation frequency per level.
- **Echo** provides a 20% to 65% chance to repeat an activation after 0.12 seconds, with a five-percentage-point increase per level. The repeat inherits the original stats and Power bonus and leaves the normal cooldown and Power counter alone.
- Echo can overlap the original Orbiting Blade group and each group tracks hits independently. The original group alone controls when the next normal activation becomes available. The provisional technical ceiling is 24 simultaneous groups per runtime.

## Character and build overview

The combat HUD shows health, Dodge readiness, run time, defeated enemies, Aether progression, and an icon and cooldown indicator for each acquired skill. Tab opens the paused Character & Build overview. Tab, Escape, or the Close button returns to combat or to a pending reward. The Character, Skills, and Resonances tabs show detailed run stats, resolved skill values, and the current Resonance build.

## Art direction

**3D Pixelated Mythological Dark Fantasy.** Valheim is the primary visual and technical reference for low-poly geometry, pixelated textures on 3D surfaces, and atmospheric lighting. Use ancient mythological forms, strong silhouettes, and high contrast between gameplay and background. Native Godot placeholders are the default. Prioritize readable attacks, satisfying feedback, and replaceable assets.

## Experimental and open

- **Experimental.** Texture resolution, palette, lighting, shaders, spawn tuning, and performance workloads remain adjustable. See [architecture](ARCHITECTURE.md) for the provisional workloads.
- **Open design decisions.** Final enemy designs, stats, Resonance effects and values, and Aether progression curves remain open.

## Perceptible Power Growth

Every level-up upgrade should produce a noticeable gameplay improvement. Prototype and MVP power scaling may intentionally be exaggerated. Prioritize satisfying combat, distinct build identities, and powerful combinations over commercial balance.

Keep progression values, modifiers, and scaling curves configurable. Difficulty must not automatically compensate for player build strength. Final balancing follows gameplay validation.

## Validation

Playtests should establish whether movement responds promptly, skills and Dodge work well together, reward choices matter, and power growth is perceptible. Repeated runs should reveal meaningful build choices and remain readable and performant at representative loads.

## Deferred

Later milestones may explore modular descent, world and dungeon generation, depth scaling, Abyss Pressure, advanced difficulty directors, guardians and bosses, persistent progression, complex inventory, multiplayer, final commercial art, and a public demo. See the [roadmap](ROADMAP.md) for the current implementation sequence.

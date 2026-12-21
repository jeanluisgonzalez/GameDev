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

The run starts directly with the manual sword and a weighted mix of Skeleton Minions and Skeleton Mages. WASD moves relative to the camera at the same speed on diagonals. The player faces the mouse independently of movement, including while idle. Click or hold the left mouse button to Slash toward the cursor. Holding uses the skill cooldown. After reward selection, a fresh click starts a new hold. The player can advance, backpedal, strafe, or move diagonally while aiming and attacking.

Skeleton Minions telegraph a committed directional strike for 0.45 seconds, strike for 0.15 seconds, then recover for 0.5 seconds. Skeleton Mages have 14 HP and move at 2.8 m/s. They stop within 8 meters, light their staff for a 0.6-second windup, and aim at the player's position at release. The fireball travels in a straight line at 6 m/s, deals 10 damage on one player hit, and expires after 3 seconds. The Mage has 0.5 seconds of recovery and a 2.5-second cooldown from release. Physical contact alone deals no damage.

The provisional rate is one enemy every two seconds during the first minute. Spawn weights are 80% Minion and 20% Mage. At 1, 2, 3, 5, 7, 10, and 15 active minutes, the rate becomes ×1.5, ×2, ×3, ×5, ×8, ×12, and ×15 respectively. Pause freezes this clock. Enemy stats and behavior stay constant across stages and builds. The initial safety limit is 150 enemy instances.

The WP-04 playtest passed all functional checks. The project owner found movement, mouse aiming, and manual attacks natural. Skeleton attacks were readable and avoidable, and their timing felt satisfactory. Combat was already enjoyable with the native placeholders. Animation polish can follow in later game-feel work.

## Current skills and Aether progression

- **Slash** starts equipped at level 1 with 14 damage, 0.75 activations per second, a 1.24-meter outer radius, and a 1.44-meter travel range. Each level adds 5 damage, 0.015 activations per second, 2% of the original linear attack dimensions, and 3% of the original travel range. At level 50, size is ×1.98 and travel range is ×2.47 before Expansion.
- Slash travels at 8 meters per second. The base damage window lasts 0.18 seconds, and the visual fades over 0.18 seconds within a 0.27-second lifetime. Range increases extend the damage and presentation timelines while preserving speed. The visual remains visible during damaging travel and lingers at the endpoint.
- Slash uses a muted golden-white crescent with a bright cutting rim, sharply tapered tips, moving ribbons, and drifting flecks. The shader exposes color, opacity, rim, trail, and fleck strength.
- WP-05.1 added Dodge. Left Shift dodges in the current WASD direction, or toward the mouse while stationary. Facing stays mouse-controlled. Dodge respects collision and grants neither damage nor invulnerability. Provisional tuning is one charge, 3 meters over 0.15 seconds, and a 2-second cooldown.
- WP-05.2 adds Aether absorption. A defeated skeleton releases one orb worth one Aether. Orbs wait at the death location and follow once the player comes within 2 meters. Provisional attraction speed is 8 meters per second, with absorption within 0.3 meters. Aether and uncollected orbs reset on restart.
- WP-05.3 starts the character at level 1 and caps character level at 100. The next level initially costs 9 Aether, then requirements grow by a factor of 1.085 per level before rounding up. A configurable multiplier supports accelerated playtests. Excess Aether carries forward, and one absorption can grant multiple levels. The pacing target is fast early progression and several hours to reach the cap. Exact pacing is open.
- Each gained character level grants one acquisition or one skill level. The run pauses for up to three distinct eligible choices and resumes once the queue or catalog is exhausted. Slash, Orbiting Blade, and Reaping Axes can all be equipped in one run. Character leveling continues up to 100 when skill rewards run out. Restart restores Slash at level 1 and clears acquired skills.
- **Orbiting Blade** becomes available through a level-up reward. It is weapon-independent, activates automatically, and follows the player through movement and Dodge. Level 1 starts with one blade, 15 damage, a 2-meter radius, and one revolution per second. Each level adds 4 damage and 0.05 revolutions per second. Extra blades unlock at levels 5, 10, 20, 25, 30, 35, 40, 45, and 50. Each blade occupies a separate concentric orbit. A single blade uses the outer orbit. Multiple blades are evenly spaced from half the resolved radius to the outer orbit by default. The innermost blade turns clockwise and adjacent layers alternate direction at equal speed. The active phase lasts 3 seconds and the base cooldown is 5 seconds after that phase at every level. Haste shortens cooldown and Expansion increases radius and layer spacing. Hits on the same target are separated by 0.5 seconds per group.
- **Reaping Axes** replaces the proposed Aether Spear. It automatically aims at the nearest living enemy when ready and starts its 2.5-second cooldown only on a launch. Each axe pierces outward and then returns toward the player's current position, with one hit per enemy on each leg. At level 1 it deals 30 damage, travels 4 meters at 10 m/s, returns at 12 m/s, and spins at 3 rev/s. Each level adds 10 damage, 0.25 meters of range, and 0.25 m/s to each travel speed. Fan counts are 1 at levels 1–9, 2 at 10, 3 at 20, 4 at 30, and 6 at 50. The provisional fan spread is 50°, and axes have a 25-second lifetime limit.
- Skills cap at level 50. Their configurable flat gains provide steady improvement, and global Resonances add percentage bonuses and mechanics that drive larger changes in power.

### Experimental WP-09 skill progression

These values show the skills before Resonances. Orbiting Blade radius, duration, and cooldown are fixed across levels.

| Skill level | Slash damage | Slash activations/s | Slash cooldown | Orbiting Blade damage | Blades | Orbit rev/s |
|---|---|---|---|---|---|---|
| 1 | 14 | 0.750 | 1.33 s | 15 | 1 | 1.00 |
| 5 | 34 | 0.810 | 1.23 s | 31 | 2 | 1.20 |
| 10 | 59 | 0.885 | 1.13 s | 51 | 3 | 1.45 |
| 20 | 109 | 1.035 | 0.97 s | 91 | 4 | 1.95 |
| 30 | 159 | 1.185 | 0.84 s | 131 | 6 | 2.45 |
| 50 | 259 | 1.485 | 0.67 s | 211 | 10 | 3.45 |

The repository's experimental Aether requirement multiplier is 1.0. Lower it in the run's Level Curve for accelerated playtesting.

## Experimental global Resonances

- Skeleton Minions have a 1% chance to drop a violet Resonance crystal. Mages have a temporary 100% chance to accelerate playtesting. Both still drop one Aether. Collecting a crystal offers up to three choices. The experimental setup allows every Resonance to be equipped simultaneously and leveled separately to 100 in one run. The optional acquisition limit and each level cap are configurable. Character level-ups continue to grant skills and skill levels.
- **Power** empowers every third original activation of each skill. Its damage multiplier starts at ×1.5 and gains 0.1 per level up to ×11.4 at level 100.
- **Expansion** multiplies Slash dimensions and travel range, Orbiting Blade radius, and Reaping Axes dimensions and outbound range after skill levels resolve. Its bonus starts at +25% and gains 10 percentage points per level up to +1,015% at level 100. Orbiting Blade's curved cyan-white spectral blades extend inward and widen with the radial sweep. The outer edge remains the resolved orbital radius plus the original blade tip offset regardless of blade count. Each blade leaves a wake behind its direction of rotation. Multiple blades add decorative ribbons that leave the interior transparent. Power brightens the blades with gold, and Echo starts an independent group with offset angles and violet trails.
- **Haste** starts at +20% activation frequency and gains 10 percentage points per level up to +1,010% at level 100. For Orbiting Blade it affects only the cooldown after the 3-second active phase.
- **Echo** has a 20% repeat chance at level 1 and gains five percentage points per level through level 10, where it reaches 65%. It then rises linearly to 100% at level 100. A repeat occurs after 0.12 seconds and inherits the original resolved stats, count and Power bonus. Each repeat leaves the normal cooldown and Power counter alone and cannot roll its own Echo.
- Echo can overlap the original Orbiting Blade group and each group tracks hits independently. The original group alone controls when the next normal activation becomes available. The provisional technical ceiling is 24 simultaneous groups per runtime.

## Character and build overview

The combat HUD shows health, Dodge readiness, run time, defeated enemies, Aether progression, and an icon and cooldown indicator for each acquired skill. Tab opens the paused Character & Build overview. Tab, Escape, or the Close button returns to combat or to a pending reward. The Character, Skills, and Resonances tabs show detailed run stats, resolved skill values, and the current Resonance build. The scrollable Resonances tab shows the current and next-level effects for each acquired Resonance.

## Art direction

**3D Pixelated Mythological Dark Fantasy.** Valheim is the primary visual and technical reference for low-poly geometry, pixelated textures on 3D surfaces, and atmospheric lighting. Use ancient mythological forms, strong silhouettes, and high contrast between gameplay and background. Native Godot placeholders are the default. Prioritize readable attacks, satisfying feedback, and replaceable assets.

## Experimental and open

- **Experimental.** Texture resolution, palette, lighting, shaders, spawn tuning, and performance workloads remain adjustable. See [architecture](ARCHITECTURE.md) for the provisional workloads.
- **Open design decisions.** Final enemy designs, stats, Resonance effects and values, and Aether progression curves remain open.

## Perceptible Power Growth

Every level-up upgrade should produce a noticeable gameplay improvement. Prototype and MVP power scaling may intentionally be exaggerated. Prioritize satisfying combat, distinct build identities, and powerful combinations over commercial balance.

Keep progression values, modifiers, and scaling curves configurable. Difficulty must not automatically compensate for player build strength. Final balancing follows gameplay validation.

## Validation

WP-10 passed owner playtesting. The project owner approved the feel of Reaping Axes and its integration with the existing skill and Resonance progression.

WP-09 passed owner playtesting and was approved for integration with the implemented skill progression, global Resonances, Character & Build overview, and Skeleton Mage. Unlimited Resonance acquisition, the level-100 caps, and the Mage's guaranteed crystal drop are approved experimental settings.

Playtests should establish whether movement responds promptly, skills and Dodge work well together, reward choices matter, and power growth is perceptible. Repeated runs should reveal meaningful build choices and remain readable and performant at representative loads.

## Deferred

Later milestones may explore modular descent, world and dungeon generation, depth scaling, Abyss Pressure, advanced difficulty directors, guardians and bosses, persistent progression, complex inventory, multiplayer, final commercial art, and a public demo. See the [roadmap](ROADMAP.md) for the current implementation sequence.

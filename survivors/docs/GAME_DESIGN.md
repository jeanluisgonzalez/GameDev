# Game design

## Long-term vision

A 3D Survivors-like action roguelite set in a mythological dark fantasy underworld provisionally called the Abyss. Power scaling and hybrid combat anchor the experience. Future concepts include potentially endless descent through connected exploration nodes, encounters and rewards at points of interest, depth-based difficulty, temporal Abyss Pressure, risk-versus-reward choices, guardians and bosses, and persistent progression.

Creative references are Vampire Survivors for builds and power growth, Risk of Rain for temporal pressure, Path of Exile Delve for connected exploration, Made in Abyss for mystery and descent, Journey to Agartha for underworld atmosphere, and Valheim for low-poly 3D and pixelated textures.

## Approved first prototype

The integrated prototype loop is **Move → Fight → Defeat Abyss creatures → Absorb Aether → Choose a Slash Resonance → Increase power.**

- One bounded arena with responsive planar movement and an elevated follow camera.
- Slash is the initial active skill. Dodge is a basic defensive move with an independent cooldown.
- Continuous configurable spawning. Defeated Abyss creatures provide Aether for progression.
- Play until death or voluntary restart. There is no mandatory time limit. Elapsed time can be recorded for playtesting without changing difficulty.

WP-04 starts directly with the manual sword and one continuously spawning skeleton type at constant difficulty. WASD moves relative to the camera at the same speed on diagonals. The player faces the mouse independently of movement, including while idle. Click or hold the left mouse button to Slash toward the cursor. Holding uses the existing cooldown, and releasing leaves any already scheduled Echo waves intact. After reward selection, a fresh click starts a new hold. The player can advance, backpedal, strafe, or move diagonally while aiming and attacking.

Skeletons telegraph a committed directional strike for 0.45 seconds, strike for 0.15 seconds, then recover for 0.5 seconds. Physical contact alone deals no damage. The HUD shows health, survival time, and defeated enemies. The player can restart during the run or from the death summary.

The WP-04 playtest passed all functional checks. The project owner found movement, mouse aiming, and manual attacks natural. Skeleton attacks were readable and avoidable, and their timing felt satisfactory. Combat was already enjoyable with the native placeholders. Animation polish can follow in later game-feel work.

## Current skills and Aether progression

- **Slash** has three configurable Resonance slots. Dodge receives no Resonances. A new Resonance takes one slot and starts at level 1. It can be acquired only once per skill and upgraded to its configurable cap, initially 10. Once slots are full, rewards only upgrade acquired Resonances. Restart resets all Resonances.
- **Power** adds 25% of base damage per level. **Expansion** adds 15% to the attack's linear dimensions per level. **Haste** adds 15% attack frequency per level.
- Starting Slash deals 7 damage with a cooldown of about 1.33 seconds. Its linear dimensions are 80% of the previous baseline, travel speed is 8 meters per second, and travel is capped at 1.44 meters. The damage window lasts 0.18 seconds, and the visual fades over 0.18 seconds within a 0.27-second lifetime. The lingering visual stays at its final position after damage ends.
- Slash uses a translucent silver-blue air crescent with a sharp leading edge, soft tips, and wind trails. Its opacity, color, edge, and trail strength are editable on its shader material.
- **Echo** repeats the original attack after 0.12 seconds by default. Both waves use the captured origin and aim and can independently hit each enemy once. Echo starts with 45% less damage per impact and 10% more attack frequency. Each upgrade removes five percentage points of penalty down to zero and adds five percentage points of frequency. At level 10 it still fires two waves, with no damage penalty and 55% more attack frequency.
- WP-05.1 added Dodge. Left Shift dodges in the current WASD direction, or toward the mouse while stationary. Facing stays mouse-controlled. Dodge respects collision and grants neither damage nor invulnerability. Provisional tuning is one charge, 3 meters over 0.15 seconds, and a 2-second cooldown.
- WP-05.2 adds Aether absorption. A defeated skeleton releases one orb worth one Aether. Orbs wait at the death location and follow once the player comes within 2 meters. Provisional attraction speed is 8 meters per second, with absorption within 0.3 meters. Aether and uncollected orbs reset on restart.
- WP-05.3 starts the character at level 1 and caps character level at 100. The next level initially costs 9 Aether, then requirements grow by a factor of 1.085 per level before rounding up. A configurable multiplier supports accelerated playtests. Excess Aether carries forward, and one absorption can grant multiple levels. The pacing target is fast early progression and several hours to reach the cap. Exact pacing is open.
- Each gained character level grants one reward. WP-05.4 pauses for up to three distinct valid choices per reward and resumes when the queue is resolved. Character leveling continues up to 100 after valid Resonance rewards run out. Bow and weapon selection are outside the initial prototype.

## Approved progression direction

- Character level-ups will offer skill acquisition and upgrades. Each skill has independent progression that increases its damage and can improve its specific mechanics.
- Resonances will come from rare collectible enemy drops. They are global build modifiers that affect every compatible skill and take the place of a separate global passive system for the MVP.
- Orbiting Blade is temporarily equipped alongside Slash for prototype playtests. This weapon-independent skill activates automatically and follows the player, including during Dodge. The provisional defaults are one blade, 15 damage, 8 seconds of cooldown from activation, 3 seconds of duration, a 2-meter radius, one revolution per second, and 0.5 seconds between hits on the same target. Refreshing an active group can sustain permanent uptime when cooldown is shorter than duration. Skill progression remains a future work package.
- Perceptible Power Growth governs both skill upgrades and global Resonances. The current Slash reward flow remains the playable baseline until its replacement is validated.

## Art direction

**3D Pixelated Mythological Dark Fantasy.** Valheim is the primary visual and technical reference for low-poly geometry, pixelated textures on 3D surfaces, and atmospheric lighting. Use ancient mythological forms, strong silhouettes, and high contrast between gameplay and background. Native Godot placeholders are the default. Prioritize readable attacks, satisfying feedback, and replaceable assets.

## Experimental and open

- **Experimental.** Texture resolution, palette, lighting, shaders, spawn tuning, and performance workloads remain adjustable. See [architecture](ARCHITECTURE.md) for the provisional workloads.
- **Open design decisions.** Final enemy designs, stats, Resonance effects and values, and Aether progression curves remain open.

## Perceptible Power Growth

Every level-up upgrade should produce a noticeable gameplay improvement. Prototype and MVP power scaling may intentionally be exaggerated. Prioritize satisfying combat, distinct build identities, and powerful combinations over commercial balance.

Keep progression values, modifiers, and scaling curves configurable. Difficulty must not automatically compensate for player build strength. Final balancing follows gameplay validation.

## Validation

Playtests should establish whether movement responds promptly, Slash and Dodge work well together, Resonance choices matter, and power growth is perceptible. Repeated runs should reveal meaningful build choices and remain readable and performant at representative loads.

## Deferred

Later milestones may explore modular descent, world and dungeon generation, depth scaling, Abyss Pressure, advanced difficulty directors, guardians and bosses, persistent progression, complex inventory, multiplayer, final commercial art, and a public demo. See the [roadmap](ROADMAP.md) for the current implementation sequence.

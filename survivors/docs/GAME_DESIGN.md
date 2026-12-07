# Game design

## Long-term vision

A 3D Survivors-like action roguelite set in a mythological dark fantasy underworld provisionally called the Abyss. Power scaling and hybrid combat anchor the experience. Future concepts include potentially endless descent through connected exploration nodes, encounters and rewards at points of interest, depth-based difficulty, temporal Abyss Pressure, risk-versus-reward choices, guardians and bosses, and persistent progression.

Creative references are Vampire Survivors for builds and power growth, Risk of Rain for temporal pressure, Path of Exile Delve for connected exploration, Made in Abyss for mystery and descent, Journey to Agartha for underworld atmosphere, and Valheim for low-poly 3D and pixelated textures.

## Approved first prototype

**Move → Fight → Kill enemies → Collect XP → Level up → Select upgrades → Increase power.**

- One bounded arena with responsive planar movement and an elevated follow camera.
- Hybrid combat with player-controlled attack orientation. Choose a starting sword or bow. The sword uses melee slashes and the bow uses ranged projectiles. Both can coexist in one build with independent cooldowns.
- Continuous configurable spawning. Introduce three basic enemy archetypes incrementally, with simple pursuit and damage, independent health and death, and XP rewards.
- Collectible XP, level progression, and three upgrade choices per level. Weapon and character upgrades reset on a new run.
- Start with weapon selection and play until death or voluntary restart. There is no mandatory time limit. Elapsed time can be recorded for playtesting without changing difficulty.

WP-04 starts directly with the manual sword and one continuously spawning skeleton type at constant difficulty. WASD moves relative to the camera at the same speed on diagonals. The player faces the mouse independently of movement, including while idle. Left click swings toward the cursor's projected position at the moment of attack. The player can advance, backpedal, strafe, or move diagonally while aiming and attacking.

Skeletons telegraph a committed directional strike for 0.45 seconds, strike for 0.15 seconds, then recover for 0.5 seconds. Physical contact alone deals no damage. The HUD shows health, survival time, and defeated enemies. The player can restart during the run or from the death summary. Weapon selection and the broader hybrid combat experiment remain later work.

The WP-04 playtest passed all functional checks. The project owner found movement, mouse aiming, and manual attacks natural. Skeleton attacks were readable and avoidable, and their timing felt satisfactory. Combat was already enjoyable with the native placeholders. Animation polish can follow in later game-feel work.

## Art direction

**3D Pixelated Mythological Dark Fantasy.** Valheim is the primary visual and technical reference for low-poly geometry, pixelated textures on 3D surfaces, and atmospheric lighting. Use ancient mythological forms, strong silhouettes, and high contrast between gameplay and background. Native Godot placeholders are the default. Prioritize readable attacks, satisfying feedback, and replaceable assets.

## Experimental and open

- **Experimental.** Texture resolution, palette, lighting, shaders, spawn tuning, and performance workloads remain adjustable. See [architecture](ARCHITECTURE.md) for the provisional workloads.
- **Open design decisions.** The interaction between manual and automatic attacks requires playtesting. Final enemy designs, stats, upgrade values, and progression curves remain open.

## Validation

Playtests should establish whether movement responds promptly, combat is satisfying, sword and bow play distinctly, upgrade choices matter, and power growth is perceptible. Repeated runs should reveal meaningful build choices and remain readable and performant at representative loads.

## Deferred

Later milestones may explore modular descent, world and dungeon generation, depth scaling, Abyss Pressure, advanced difficulty directors, guardians and bosses, persistent progression, complex inventory, multiplayer, final commercial art, and a public demo. See the [roadmap](ROADMAP.md) for the current implementation sequence.

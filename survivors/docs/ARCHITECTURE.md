# Architecture

## Current foundation

Godot 4.7.2, GDScript, Forward+, and Jolt on Windows. The project uses component-based scene composition. The main scene is `run/survival_run.tscn`. Health, hitbox, and hurtbox are reusable. The playable run and manual test scenes use native Godot meshes, materials, and shaders for presentation.

## Target ownership

| System | Proposed responsibility |
|---|---|
| Health | Own current HP, apply damage and healing, and publish health changes and one death event. |
| Hurtbox and hitbox | Hurtbox forwards damage to health. Hitbox filters overlaps and applies the attack's hit policy. Collision shapes and masks are authored separately from visuals. |
| Actor and weapon | Gameplay owns facing and attack origin. Weapons execute with independent cooldowns and resolved attack values. Held models and attachment sockets are presentation. |
| Attack and run | The run supplies an explicit attack parent. Attack requests carry a world pose that is converted to parent space before gameplay starts. Attacks have bounded lifetimes. Death resolves gameplay and cleanup independently of animation. The run owns active entities and run-local progression. Restart resets mutable run state. |
| Presentation | Optional scenes or lightweight adapters own models, rigs, clip mappings, materials, audio, and effects. Native placeholders are the default. The empty configuration can run core gameplay. Prefer reusable resources created during development. KayKit is optional and removal requires separate approval. |
| Definitions and runtime | Use shared, read-only-by-convention Resources for definitions when reuse warrants them. Per-instance HP, cooldowns, resolved stats, hit history, and acquired upgrades live in mutable runtime state. Resolve attack stats when spawning. |

Use direct calls for commands and local signals for outcomes. Keep the initial scene structure simple and establish new interfaces as real callers emerge.

Each combat actor has one HealthComponent, and each damageable combat actor has exactly one HurtboxComponent sized for that actor. Hitboxes deduplicate hits by hurtbox instance. Author the hurtbox separately from movement collision and visual geometry. If critical hits are introduced, resolve them from combat stats without anatomical damage zones.

The player projects the cursor ray onto the horizontal gameplay plane for facing and samples the cursor again when attacking. A failed projection or cursor directly over the player preserves the last valid facing. Movement uses the camera's planar axes independently. Click and hold both route through `SkillRuntime.activate()`. The runtime owns its timer and acquired Resonances and reads base values from a shared `SkillDefinition`. An assigned executor receives the world pose and current skill values. Slash uses the Sword executor, and future skills can compose a different executor. The slash converts its world pose to the attack container's local space before entering the tree. Run teardown frees the container and any remaining attacks. Keep the container stationary during a run so independent attacks stay in world space.

The run requests automatic Orbiting Blade activation through its own aim-independent runtime. Each activation creates a run-owned group with independent duration, orbital phase, and per-target hit intervals. The executor offsets the phase for overlapping groups and enforces an Inspector-editable instance ceiling. Groups follow the player after movement and despawn on expiration, player death, or run teardown. Hitboxes point local +Z outward. Expansion extends each rotating hitbox inward to the player, and the replaceable presentation draws a matching radial sweep behind the sword.

The slash scene exposes travel speed, duration, arc angle, inner and outer radii, and hit height. Keep the outer radius greater than the inner radius. Convex segments approximate the curved area under one HitboxComponent, so they share single-hit history. The slash effect uses the same radii and arc angle and moves with the hitbox under the slash root. The held sword model and slash effect have no role in damage or cleanup.

Actor scenes attach replaceable presentation children. Scene-local signals let those children follow gameplay facing and respond to enemy death. The player placeholder uses actual motion in facing-relative coordinates to pose the body and footsteps for forward movement, backpedaling, strafing, and diagonals. Enemy death stops pursuit, defers collision and hurtbox shutdown, and frees the actor on a 0.45-second gameplay timer. The presentation collapse has its own duration. Arena lighting and meshes are separate from the ground collision. The existing KayKit files remain available for reference.

The survival run owns spawn cadence, elapsed time, defeat count, progression, and the HUD. Its replaceable world contains the arena collision, player, enemies, attacks, and Aether orbs. Enemy death creates an orb at the death location using that enemy's reward. Orbs own planar attraction and emit one absorption event. Death removes uncollected orbs and freezes the rest of the world while the summary stays interactive. Restart replaces the world and resets the counters and spawn schedule. The player owns Dodge distance, duration, and its independent recharge. Dodge captures a direction and sweeps the player body using the existing collision mask. The hurtbox stays active. The HUD reads recharge time and optional presentation listens for Dodge activation.

The run creates fresh Aether progression state using its read-only level-curve Resource. The curve rounds up `base × growth^(level − starting_level) × multiplier` to at least one Aether. Cumulative Aether remains separate from the current-level balance and keeps counting at the cap. Each gained level emits a signal and adds one pending reward. After absorption finishes, the run pauses for valid reward choices and consumes one reward after each confirmed choice. It resumes when the queue or catalog is exhausted.

The player scene registers skills by composing direct `SkillRuntime` children with definitions and executors. The run collects those runtimes, offers one choice per eligible skill, and enforces the equipped limit. Level zero represents a locked skill. Restart instantiates a fresh world, restoring authored starting levels. Automatic runtimes request activation from the run once acquired. The HUD reads the same stat resolver used by activation.

The shared definition owns base stats, flat per-level bonuses, discrete milestone bonuses, level caps, and per-stat limits. Slash adds activation rate in activations per second and converts it to cooldown after level scaling. Its linear size and travel-range factors start at 1.0 and receive independent flat level bonuses. Expansion multiplies both resolved factors. The executor extends the damage window at constant speed when increased range requires more travel time and extends the visual timeline with it. The crescent stays at a readable height within the scaled hitbox. Orbiting Blade's blade count adds the cumulative bonus at the latest reached milestone. Each activation resolves base values, then flat level bonuses, then global percentage modifiers, then conditional Power. Haste applies once to the level-adjusted rate. Echo reuses the resolved snapshot, including Power. The active cooldown keeps its original timing when a skill is upgraded. The next activation uses the new level.

Skill definitions choose cooldown on activation or on completion. Slash starts its timer on activation. Orbiting Blade locks original activation until its group naturally emits `attack_completed`, then starts the cooldown resolved at activation. Its active duration is configured on the definition and independent of level and Haste. Echo follows the executor-only path, so its completion cannot change the lock or timer.

The run owns the global Resonance build, and every registered runtime reads it after resolving level stats. Expansion checks the resolved stat capabilities. Power uses the runtime's original activation count. The runtime schedules Echo with the captured pose and stat snapshot, bypassing the original activation path. Repeat timers pause with the run and are canceled on death or removed on restart. Slash visuals read the resolved radii, arc angle, and segment count. Dodge stays independent of active skills.

Resonance crystals reuse Aether orb movement and absorption with separate visuals and a separate reward count. The shared reward menu drains both queues and skips exhausted pools. Eligible Resonances come from the catalog and each definition owns its cap. An acquisition limit of zero permits the entire catalog. Death cancels outstanding Echo timers and clears run-owned attack instances. Restart resets build, runtimes, and their ownership tree.

`BuildInterface` reads a snapshot when it opens. The runtime stat resolver supplies the same level, global modifier, and cooldown values that activation uses. Native Control nodes render the overview and combat indicators. The run owns modal pause, gives the reward screen exclusive access while visible, and transfers directly to queued rewards when the overview closes.

Spawned skeletons receive the current player and attack container. Minions commit their direction at windup and use a timed melee strike against the player hurtbox. Mages reuse the pursuit, recovery, component bindings, and death lifecycle. A Mage samples its target at release and spawns a run-owned forward projectile. The fireball uses the Hitbox damage contract, monitors only the player hurtbox layer, and is removed on its first successful hit, expiration, either actor's death, or run teardown. The cast glow and projectile meshes follow gameplay through scene composition and signals.

The run scene exposes spawn-rate stages by active seconds, the base spawn interval, an enemy instance limit, and weighted enemy scene resources. Spawn progress carries across rate boundaries. Spawn opportunities skipped at capacity are discarded. The cap counts enemy nodes through death cleanup to bound actual instance load. Stages affect cadence only and use the same distance and bounded-arena placement rules. The shared death handler rolls each archetype's configured Resonance chance once and grants its Aether separately.

## Verification

1. **Smoke tests** confirm that the project loads and runs. Inspect output for compilation and runtime errors even when the process exits successfully. Gameplay correctness requires separate checks.
2. **Automated regression tests** use explicit assertions, exit nonzero when a check fails, and exit zero when all checks pass. Use `godot-gdscript-headless-testing` as the initial reference.
3. **Human playtesting** validates controls, combat feedback, power scaling, and enjoyment.
4. **Performance tests** measure representative, reproducible workloads and record hardware, workload parameters, and results.

Use executable regressions for health, hit policy, transformed attack parents, and bounded cleanup. Compare native procedural and empty presentation with identical initial conditions and controlled inputs. Check gameplay facing, movement and collision, attack timing and placement, hits, HP, and death or cleanup. Compare XP and reward events when those systems exist. See [agent instructions](../AGENTS.md) for execution authorization and evidence requirements.

## Preliminary performance strategy

The initial target is 60 FPS with a 16.67 ms frame budget. Experimental enemy counts are 50, 100, 250, 300, 500, and 1,000. The provisional reference is 300 enemies, 100 projectiles, and 3 active weapon instances. Target hardware and final acceptance workload remain open.

WP-08 measured headless Godot 4.7.2 on an AMD Ryzen 5 5600G with fixed 60 Hz, spawn RNG seed 2026, and a stationary player with extended health. The production spawner filled caps of 30, 75, and 150 at the ×3, ×8, and ×15 stages. After 90 warm-up ticks, the next 180 ticks gave p95 wall times of 1.23, 3.52, and 7.05 ms respectively. This workload includes enemy pursuit and attacks. Owner playtesting passed. Rendered frame time under those loads was unmeasured.

An earlier WP-09 build with activation-based Orbiting Blade cooldown used the same CPU and cadence stages with extended health for enemies and player, fixed 60 Hz, and seed 2026 for spawn and Echo. Both skills were level 50 with level-10 Expansion, Haste, and Echo. After 600 warm-up ticks, 180 sampled ticks gave p95 wall times of 4.50, 8.42, and 14.93 ms for 30, 75, and 150 enemies. The workload reached 13 orbital groups and 19 concurrent player attacks. At 150 enemies the maximum was 16.73 ms, slightly above the 60 FPS frame budget before rendering. Full graphical load remains unmeasured.

The level-100 WP-09 fixture runs with `godot_console --headless --path . --fixed-fps 60 --script res://tests/resonance_stress_test.gd`. It uses both level-50 skills, all four maxed Resonances, extended actor health, spawn seed 2026, and the usual Minion/Mage mix. After 360 warm-up ticks, it samples 180 at each population. On the same Ryzen 5 5600G, headless p95 was 2.69, 5.28, and 9.43 ms at 30, 75, and 150 enemies. The 150-enemy peak was 13.24 ms with up to 152 Slash waves, 2 orbital groups, and 13 enemy fireballs. At 60 Hz the observed held Slash rate was 15 originals per second because requests are evaluated on physics ticks. The resolved rate was about 16.48 per second. No orbital group ceiling was reached.

The same fixture with Forward+ on a Radeon RX 6600 at 1060 × 640 and VSync disabled measured p95 engine tick times of 6.19, 8.25, and 14.12 ms at 30, 75, and 150 enemies. The 150-enemy peak was 15.84 ms. These are wall times between fixed-step physics callbacks with rendering enabled. Results at higher resolutions and on other hardware remain open.

The final clean-snapshot headless rerun measured p95 times of 2.77, 4.74, and 9.77 ms at the same populations, with a 15.27 ms peak at 150 enemies. It reproduced the peak attack counts and the 15.00 originals per second held Slash cadence.

At maximum tested Haste the resolved Slash cooldown is about 60.7 ms. Held input checks readiness once per physics tick, so at 60 Hz the measured cadence is one original every four ticks, about 66.7 ms. The Skills overview reports the resolved cooldown. The owner passed WP-09 playtesting and approved this experimental build for integration.

Begin with direct pursuit, CharacterBody3D, simple shapes and narrow masks, target queries when needed, bounded lifetimes, shared meshes and materials, and lightweight animations. Separate headless simulation measurements from graphical frame times. Measure steady loads, bursts, and cleanup before considering pooling, MultiMesh, spatial partitioning, centralized processing, or reduced AI tick rates. ECS, multithreading, and native extensions are deferred.

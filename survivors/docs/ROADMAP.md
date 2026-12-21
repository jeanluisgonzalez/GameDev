# Development roadmap

Scope follows the [game design](GAME_DESIGN.md). Follow the technical development and review workflow in [AGENTS.md](../AGENTS.md). Completion gates apply to the work as implemented and verified.

| Package | Scope | Dependency and completion gate |
|---|---|---|
| WP-00 · AI Development Foundation | Project guidance, architecture, coding standards, Godot 4.7.2 upgrade evidence, external skill discovery, and a four-level verification policy. | Complete. Evidence and policies were reviewed and integrated into `main`. |
| WP-01 · Combat Foundation | Fix health and hitbox regressions where demonstrated. Add executable checks. | Complete. The combat regression suite passed all 32 assertions, including both hitbox modes, health boundaries, and a single death notification. All three smoke scenes passed, and the project owner confirmed successful playtesting. |
| WP-02 · Attack Architecture | Explicit attack ownership and transforms. Execute weapons independently of models. | Complete. All 61 combat regression assertions and three smoke scenes passed. The project owner approved the forward-moving sword slash after playtesting. |
| WP-03 · Procedural Presentation | Optional presentation, bounded enemy cleanup, and minimal native placeholders. | Complete. All 76 regression assertions and three smoke scenes passed. The project owner approved the placeholder presentation after playtesting. |
| WP-04 · Playable Run | Bounded arena, camera-relative movement, mouse-aimed manual sword, constant skeleton spawning, directional enemy attacks, HUD, death summary, and restart. | Complete. All 119 regression assertions and four smoke runs passed. The project owner passed all functional checks and approved movement, aiming, and enemy attack timing. |
| WP-05.1 · Dodge | One-charge defensive move with directional movement, collision, and an independent cooldown. | Complete. All 128 regression assertions and four smoke runs passed. The project owner approved the move after playtesting. |
| WP-05.2 · Aether Collection | Enemies release Aether orbs that the player attracts and absorbs. Show accumulated Aether in the HUD. | Complete. All 139 regression assertions, four smoke runs, and seven human playtest checks passed. The project owner approved attraction, absorption, orb presentation, and HUD feedback. |
| WP-05.3 · Aether Leveling | Add an Inspector-editable character level curve, progress HUD, and one pending reward per gained level. | Complete. All 152 regression assertions and four smoke runs passed. The project owner approved leveling, the progress bar, and level-up behavior after playtesting. |
| WP-05.4 · Resonance Selection | Paused rewards for Power, Expansion, Haste, and Echo across three configurable Slash slots. The combat baseline includes translucent wind visuals, sequential Echo, and Hold-to-Attack. Dodge remains independent. | Complete. All 185 regression assertions and four smoke runs passed. The project owner approved integration. Combat tuning remains provisional under the Perceptible Power Growth principle. |
| WP-06 · Skill Runtime Foundation | Separate activation, cooldown, per-skill Resonances, and attack execution using the existing Slash. | Complete. The project owner approved integration. All 189 regression assertions and four smoke runs passed, including independent cooldown and acquired-level checks for two runtimes. |
| WP-07 · Orbiting Blade | Equip an automatic, weapon-independent skill alongside Slash. Support independent cooldown, repeat hits, multiple blades, and continuous uptime. | Complete. All 207 combat assertions and both integration smoke checks passed. The project owner approved the radial blade orientation and hitbox after playtesting. |
| WP-08 · Skill Acquisition & Progression | Use Aether level-up rewards to acquire and upgrade independently leveled skills. Expand Slash scaling, grow enemy hordes by active run time, and improve Slash readability with a procedural crescent. | Complete. The project owner approved skill acquisition, rewards, both skills, Slash visuals and scaling, and progressive spawning. A clean snapshot passed all 231 combat assertions, 28 script compile checks, and four smoke checks. Progression and spawn values remain experimental. |
| WP-09 · Global Resonances | Run-owned Resonance rewards, flat skill progression, Character & Build overview, and ranged Skeleton Mage combat. | Complete. Owner playtesting passed and integration was approved. The clean snapshot passed 281 combat assertions, 37 script compile checks, and four smoke checks. Unlimited simultaneous Resonances, level-100 caps, and the guaranteed Mage drop remain experimental. See the [architecture performance notes](ARCHITECTURE.md#preliminary-performance-strategy) for stress results and physics-tick cadence. |
| WP-10 · Reaping Axes | Replace Aether Spear with automatic returning axes, the third equipped skill. | Complete. Owner playtesting passed. The clean snapshot passed 295 combat assertions, 41 script compile checks, and four smoke checks. Max-level headless stress exceeded the 60 FPS simulation budget at 75 and 150 enemies. See [architecture performance notes](ARCHITECTURE.md#preliminary-performance-strategy). |

## Proposed sequence after WP-10

- **Game feel and validation.** Playtest skill combinations, distinct builds, readability, and power growth. Keep difficulty independent of build strength and tune commercial balance after gameplay validation.

## Technical debt

P0 is prerequisite work. P1 belongs in the prototype. P2 follows gameplay validation. P3 is optional or commercial-phase work.

| ID | Priority | Issue and closeout |
|---|---|---|
| TD-001 | P0 | Closed in WP-01. Both hitbox policies apply damage and are covered by regression tests. |
| TD-002 | P0 | Closed in WP-02. Regression tests verify placement and travel under identity and transformed attack parents, independent attack lifetime, and teardown. |
| TD-003 | P0 | Closed in WP-03. Native presentation scenes subscribe to local gameplay state. Movement and combat are covered with presentation removed. |
| TD-004 | P0 | Closed in WP-03. A gameplay timer bounds enemy cleanup with native, absent, or paused presentation. |
| TD-005 | P0 | Closed in WP-03. Executable checks cover health, hit policy, sword damage, attack placement and teardown, enemy cleanup, and native/empty presentation parity. |
| TD-006 | P1 | WP-06 separates shared skill and Resonance definitions from instance cooldowns and acquired levels. Verify isolation before integration. |
| TD-007 | P1 | The WP-02 slash visual and collision arc share dimensions and move together. Recheck visible coverage at gameplay camera distance after range changes. |
| TD-008 | P1 | Single-enemy scenes provide no representative performance baseline. Measure controlled workloads and cleanup in future performance validation. Scaling risks remain unmeasured. |
| TD-009 | P2 | Typing and naming are uneven, visual behavior is duplicated, and target acquisition assumes player-first initialization. Improve locally when touching the relevant contracts. |
| TD-010 | P0 | The Codex sandbox can fail to run Godot headless. Manual and authorized out-of-sandbox runs are validated operational workarounds. The limitation remains open. Follow the execution rules in AGENTS.md. |
| TD-011 | P2 | A test scratch scene and an animation resource with no known authored reference are tracked. Verify their purpose and obtain separate approval for any removal. |
| TD-012 | P0 | Closed in WP-00 through human review and integration of the foundation. Install additional external skills incrementally as needed. Defer custom project skills until recurring needs justify them. |

WP-04 establishes the manual Slash survival loop. WP-05.1 adds Dodge. WP-05.2 adds Aether collection. WP-05.3 converts Aether to character levels and pending rewards. WP-05.4 uses those rewards to modify Slash.

## Risks and decisions

- **Scope and validation.** Keep the first run playable early. Open control and balance questions should become playtest decisions. Defer systems that do not help validate combat or power scaling.
- **Coupling and state leaks.** Require presentation parity and retry reset tests before broadening content. Treat shared definitions as read-only in play.
- **Performance and population growth.** Agree on reference hardware and workload before gating on frame time. Investigate recurring tail spikes or population growth before committing to an optimization.
- **Verification and integration.** Record actual test evidence, request additional permissions only when required, and obtain human approval before merging into `main`.

## Later milestones

Abyss difficulty and temporal pressure, modular descent and exploration, guardians and bosses, persistent progression, final artwork, and public demo preparation require separate approval after core gameplay validation.

# Development roadmap

Scope follows the [game design](GAME_DESIGN.md). Follow the technical development and review workflow in [AGENTS.md](../AGENTS.md). Completion gates apply to the work as implemented and verified.

| Package | Scope | Dependency and completion gate |
|---|---|---|
| WP-00 · AI Development Foundation | Project guidance, architecture, coding standards, Godot 4.7.2 upgrade evidence, external skill discovery, and a four-level verification policy. | Complete. Evidence and policies were reviewed and integrated into `main`. |
| WP-01 · Combat Foundation | Fix health and hitbox regressions where demonstrated. Add executable checks. | Complete. The combat regression suite passed all 32 assertions, including both hitbox modes, health boundaries, and a single death notification. All three smoke scenes passed, and the project owner confirmed successful playtesting. |
| WP-02 · Attack Architecture | Explicit attack ownership and transforms. Execute weapons independently of models. | Complete. All 61 combat regression assertions and three smoke scenes passed. The project owner approved the forward-moving sword slash after playtesting. |
| WP-03 · Procedural Presentation | Optional presentation, bounded enemy cleanup, and minimal native placeholders. | After WP-02. Verify gameplay parity with native and empty presentation, including death without a clip. |
| WP-04 · Playable Run | Automatic and manual combat foundations, continuous configurable spawning, enemy damage, weapon selection flow, death and retry. Add enemy archetypes incrementally. | After WP-03. A run can start, sustain combat, end on death, and restart voluntarily. Agree the control experiment before binding manual actions. |
| WP-05 · Power Scaling | Complete sword and bow support, collectible XP, levels, three upgrade choices, and runtime combat stats. | Builds on WP-04. Both weapons can coexist with independent cooldowns. Choices produce visible power growth and reset on retry. |
| WP-06 · Performance Validation | Representative workloads, churn and recovery checks, and measured optimization where justified. | Start pursuit measurements after WP-03. Full combat measurements use WP-04–05. Record hardware, workload, timings, and population recovery. |
| WP-07 · Game Feel and Playtesting | Readability, combat feedback, temporary audio, balancing, and replayability checks. | Improve incrementally during earlier packages. Use repeated playable runs to assess the design validation criteria. |

## Technical debt

P0 is prerequisite work. P1 belongs in the prototype. P2 follows gameplay validation. P3 is optional or commercial-phase work.

| ID | Priority | Issue and closeout |
|---|---|---|
| TD-001 | P0 | Closed in WP-01. Both hitbox policies apply damage and are covered by regression tests. |
| TD-002 | P0 | Closed in WP-02. Regression tests verify placement and travel under identity and transformed attack parents, independent attack lifetime, and teardown. |
| TD-003 | P0 | WP-02 separates weapon execution from the held model, visual facing, and slash effect. Broader optional presentation and enemy cleanup remain in WP-03. |
| TD-004 | P0 | Enemy cleanup waits on animation. Bound lifecycle and verify cleanup with missing or non-finishing presentation in WP-03. |
| TD-005 | P0 | WP-01 added executable health, hit-policy, and sword damage checks. WP-02 adds placement, ownership, expiration, and teardown checks. Enemy cleanup and broader presentation parity remain in WP-03. |
| TD-006 | P1 | Combat tuning and mutable stats have ambiguous ownership. Establish definition and instance boundaries in WP-05 and verify upgrade isolation. |
| TD-007 | P1 | The WP-02 slash visual and collision arc share dimensions and move together. Recheck visible coverage at gameplay camera distance after range changes. |
| TD-008 | P1 | Single-enemy scenes provide no representative performance baseline. Measure controlled workloads and cleanup in WP-06. Scaling risks remain unmeasured. |
| TD-009 | P2 | Typing and naming are uneven, visual behavior is duplicated, and target acquisition assumes player-first initialization. Improve locally when touching the relevant contracts. |
| TD-010 | P0 | The Codex sandbox can fail to run Godot headless. Manual and authorized out-of-sandbox runs are validated operational workarounds. The limitation remains open. Follow the execution rules in AGENTS.md. |
| TD-011 | P2 | A test scratch scene and an animation resource with no known authored reference are tracked. Verify their purpose and obtain separate approval for any removal. |
| TD-012 | P0 | Closed in WP-00 through human review and integration of the foundation. Install additional external skills incrementally as needed. Defer custom project skills until recurring needs justify them. |

The playable run, automatic weapons, enemy damage, XP, and upgrades are new features. Their completion is tracked in WP-04–05.

## Risks and decisions

- **Scope and validation.** Keep the first run playable early. Open control and balance questions should become playtest decisions. Defer systems that do not help validate combat or power scaling.
- **Coupling and state leaks.** Require presentation parity and retry reset tests before broadening content. Treat shared definitions as read-only in play.
- **Performance and population growth.** Agree on reference hardware and workload before gating on frame time. Investigate recurring tail spikes or population growth before committing to an optimization.
- **Verification and integration.** Record actual test evidence, request additional permissions only when required, and obtain human approval before merging into `main`.

## Later milestones

Abyss difficulty and temporal pressure, modular descent and exploration, guardians and bosses, persistent progression, final artwork, and public demo preparation require separate approval after core gameplay validation.

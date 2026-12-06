# Development instructions

Survivors is a Godot 4.7.2 and GDScript prototype. The immediate goal is to validate combat enjoyment, replayability, and power scaling.

- [Game design](docs/GAME_DESIGN.md) records prototype scope and open design decisions.
- [Architecture](docs/ARCHITECTURE.md) records system boundaries and verification expectations.
- [Roadmap](docs/ROADMAP.md) records work packages, dependencies, and technical debt.

## Roles and technical autonomy

The project owner decides game design, mechanics, combat behavior, progression, difficulty, balance, art direction, priorities, and product scope. The development agent owns implementation, code quality, debugging, testing, and maintainability. The agent can propose creative or gameplay changes for the owner to decide.

An assigned objective authorizes routine technical work within project constraints. Inspect the code, make implementation and architecture decisions, update scripts, scenes, components, resources, and technical documentation, and refactor related code or fix related defects where useful. Use available skills and documentation, run appropriate tests and development tools within available permissions, and manage, commit to, and push feature branches. Routine work needs no separate planning or file-level approval.

## Engineering rules

- Work Gameplay First, Procedural First, and Asset Agnostic. Use reusable native Godot scenes and resources as the presentation default. Record licensing, provenance, and attribution requirements for external assets.
- Preserve reusable components. Prefer scene composition, KISS, and YAGNI. Keep gameplay, presentation, shared configuration, and mutable runtime state separate. Use shared Resources when concrete reuse justifies them and treat them as read-only in play.
- Indent GDScript with tabs. Use `snake_case` for methods and variables, `PascalCase` for named classes, and typed interfaces and node references where practical. Make transform spaces and lifecycle ownership explicit.
- Keep work packages small and independently testable. Prioritize playable functionality and development velocity. Use focused automated checks for important behavior and regressions, and use measured evidence before optimizing. Keep documentation and process proportional to the work.
- Inspect Git status and preserve existing work. Keep security protections enabled and obtain authorization before any Git history rewrite.

## Agent workflow

1. Receive a development objective and identify its acceptance criteria.
2. Analyze, implement, test, and resolve technical issues autonomously.
3. Present completed functionality for human review and playtesting where applicable.
4. Integrate into `main` after human approval.

Investigate errors, try a proportionate fix, verify it, and continue. When an issue remains, report the problem, probable cause, attempts, impact, and possible alternatives. Continue unaffected work and report all failed or unexecuted checks accurately.

Request human input for gameplay or creative decisions, significant changes to design or scope, major architecture changes that conflict with established constraints, blockers that prevent meaningful progress, new external dependencies or destructive operations, additional security or system permissions, and approval to merge into `main`.

Keep the handoff concise. State what changed, important technical decisions, verification results, known limitations, decisions needed, and playtest instructions when applicable.

## Godot execution

The project owner verified the Windows console executable in `D:\Godot`. Use `godot_console` when that directory is on PATH, or invoke `& 'D:\Godot\godot_console.exe'` in PowerShell. Run the smoke test from the repository root.

| Human-executed command | Reported result |
|---|---|
| `godot_console --version` | `4.7.2.stable.official.ed1daf0bf` |
| `godot_console --headless --path . res://tests/test_arena.tscn --quit-after 120` | Exit code 0. No compilation or runtime errors were reported. |

A prior Windows headless run inside the Codex sandbox failed with access violation `0xC0000005`. Manual and separately authorized runs outside the sandbox succeeded. Run within available permissions and request narrowly scoped additional access only when needed.

For gameplay changes, define acceptance criteria before implementation, add focused regression tests for new behavior and confirmed defects, and run the smoke test and applicable existing regressions. Before relying on a new runner, intentionally fail a check, confirm a nonzero exit code, and restore the passing check. Use the [four verification levels](docs/ARCHITECTURE.md#verification) to match checks to the change.

Record the actual command, exit code, and relevant output for each runtime check. Identify who ran it (human or agent) and explicitly report static inspection and any checks left unexecuted.

## Godot skills

Codex successfully discovered all five installed Awesome Gamedev skills: `godot-gdscript`, `godot-gdscript-headless-testing`, `godot-nodes-scenes`, `godot-physics`, and `godot-signals-groups`. Use `godot-gdscript-headless-testing` as the initial testing reference. Install additional external skills incrementally as needed and defer custom project skills until recurring needs justify them.

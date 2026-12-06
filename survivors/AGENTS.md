# Development instructions

Survivors is a Godot 4.7.2 and GDScript prototype. The immediate goal is to validate combat enjoyment, replayability, and power scaling.

- [Game design](docs/GAME_DESIGN.md) records prototype scope and open design decisions.
- [Architecture](docs/ARCHITECTURE.md) records system boundaries and verification expectations.
- [Roadmap](docs/ROADMAP.md) records work packages, dependencies, and technical debt.

## Working rules

- Work Gameplay First, Procedural First, and Asset Agnostic. Use reusable native Godot scenes and resources as the presentation default. Record licensing, provenance, and attribution requirements for external assets.
- Preserve reusable components. Prefer scene composition, KISS, and YAGNI. Keep gameplay, presentation, shared configuration, and mutable runtime state separate. Use shared Resources when concrete reuse justifies them and treat them as read-only in play.
- Indent GDScript with tabs. Use `snake_case` for methods and variables, `PascalCase` for named classes, and typed interfaces and node references where practical. Make transform spaces and lifecycle ownership explicit.
- Keep work packages small and independently testable. Cover known defects with executable regression checks. Use measured evidence before optimizing.
- Inspect Git status and preserve existing work. Obtain authorization before committing, pushing, merging, deleting or moving assets, installing dependencies or skills, or expanding the approved scope.

## Agent workflow

1. Inspect the relevant code and scenes.
2. Identify the proposed scope, affected files and systems, and dependencies.
3. Define acceptance criteria and required tests.
4. Obtain human approval before implementation. Routine edits within the approved scope share that approval. Scope expansion requires authorization.
5. Implement the smallest practical change.
6. Execute authorized verification.
7. Report changes, actual test results, limitations, and remaining risks.
8. Present the diff for human review and obtain approval before integration.
9. Update relevant living documentation following approval.

## Godot execution

The project owner verified the Windows console executable in `D:\Godot`. Use `godot_console` when that directory is on PATH, or invoke `& 'D:\Godot\godot_console.exe'` in PowerShell. Run the smoke test from the repository root.

| Human-executed command | Reported result |
|---|---|
| `godot_console --version` | `4.7.2.stable.official.ed1daf0bf` |
| `godot_console --headless --path . res://tests/test_arena.tscn --quit-after 120` | Exit code 0. No compilation or runtime errors were reported. |

A prior Windows headless run inside the Codex sandbox failed with access violation `0xC0000005`. Manual execution and specifically authorized execution outside the sandbox succeeded. Obtain specific human authorization for out-of-sandbox execution. Request only the permission needed for that invocation and avoid permanent unrestricted permissions.

For gameplay changes, define acceptance criteria before implementation, add focused regression tests for new behavior and confirmed defects, and run the smoke test and applicable existing regressions. Before relying on a new runner, intentionally fail a check, confirm a nonzero exit code, and restore the passing check. Use the [four verification levels](docs/ARCHITECTURE.md#verification) to match checks to the change.

Record the actual command, exit code, and relevant output for each runtime check. Identify who ran it (human or agent) and explicitly report static inspection and any checks left unexecuted.

## Godot skills

Codex successfully discovered all five installed Awesome Gamedev skills: `godot-gdscript`, `godot-gdscript-headless-testing`, `godot-nodes-scenes`, `godot-physics`, and `godot-signals-groups`. Use `godot-gdscript-headless-testing` as the initial testing reference. Install additional external skills incrementally as needed and defer custom project skills until recurring needs justify them.

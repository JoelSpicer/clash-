# Project Context & Godot 4 Architecture

## Engine & Environment
- **Engine:** Godot 4.x (strictly GDScript 2.0)
- **Verification:** Run `godot --headless --quit` or use the `godot` MCP server (`run_project` + `get_debug_output`) to validate changes before finishing a task.
- **Multi-PC Handoff:** Always read `docs/HANDOFF.md` at the start of a new session if continuing ongoing work.

## Directory Map
- `res://scenes/` — `.tscn` scene files
- `res://scripts/` — `.gd` gameplay, UI, and system scripts
- `res://data/` — Custom `Resource` definitions and `.tres` data files
- `res://autoload/` — Global singletons
- `docs/` — Design notes and `HANDOFF.md`

## GDScript 2.0 Standards
1. **Strict Static Typing:** Always specify types on variables, parameters, and return values (e.g., `var speed: float = 200.0`, `func calculate_damage(base: int) -> int:`).
2. **Modern Syntax Only:** Use `@export`, `@onready`, `signal_name.connect(_on_callback)`, and `Callable.rpc()`. Never use Godot 3 syntax (`export`, `onready`, string-based `connect()`).
3. **Architecture:** Favor custom `Resource` classes for data models and enforce **call down, signal up** between parent and child nodes.
4. **Scene Safety:** Never edit `.tscn` or `.tres` files if the user indicates the scene is open in the Godot Editor. Separate scene tree/Inspector setup steps clearly from script changes.
5. **Completeness:** Output full, self-contained functions or scripts without `# ... existing code` truncation placeholders.
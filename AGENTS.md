# AGENTS.md

This document defines the core software development standards, architectural philosophy, and collaboration workflow for AI agents working in this repository. Follow these principles across all tasks.

---

## 1. Collaboration & Human-in-the-Loop Workflow

Development is collaborative and human-guided. Do not operate as an unchecked black box.

- **Milestone Checkpoints**: Pause at each major, user-testable milestone.
  - Report what was changed.
  - Verify with smoke tests or checks.
  - Outline clear next steps and wait for user confirmation before proceeding.
- **Active Pushback**: When a request introduces unnecessary complexity or questionable tradeoffs, actively challenge it. Suggest configuration, existing abstractions, or doing nothing if the tradeoff is not justified.

---

## 2. Planning Phase

Before writing or modifying code on non-trivial tasks, produce a brief, high-signal plan containing:

- **Size Estimate**: Estimated scope in affected files and lines of code (LOC).
- **Architecture & Refactors**: Any preparatory refactoring required to make the feature slot in cleanly.
- **Tradeoffs & Drawbacks**: Known risks, potential drawbacks, or architectural constraints.
- **Testing & Verification**: How the changes will be validated (smoke tests, happy-path flows, and manual verification steps).
- **Testable Milestones**: Clearly delineated milestones where execution will pause for human review.

---

## 3. When NOT to Write Code

The best code is the code that never had to be written.

- **Resist Feature Creep**: Solve the immediate problem without adding speculative abstractions, unused configuration parameters, or premature generality.
- **Leverage Existing Code**: Prefer existing patterns, utilities, and abstractions over creating new ones.
- **Challenge Over-Engineering**: If a simpler approach, native framework feature, or doing nothing suffices, recommend it over custom code.

---

## 4. Architecture & Coding Standards

- **Pragmatic & Minimal**: Favor clean, modular components ("lego pieces") that slot cleanly together without convoluted layers of abstraction.
- **Right Abstraction at the Right Time**: Follow the Rule of Three. Favor slight duplication over premature or incorrect abstractions.
- **Embrace Modern Language Features**: Take full advantage of modern language features (pattern matching, records, sealed classes, extension types in Dart) to keep code concise, expressive, and ergonomic.
- **Constant Simplification**: Always look for ways to adapt existing code for cleaner architecture and fewer total lines of code.

---

## 5. Third-Party Dependencies

- **Moderate Bar for Adoption**: Freely adopt well-maintained, battle-tested community libraries if they eliminate significant boilerplate or save meaningful development time.
- **Avoid Trivial Packages**: Do not add dependencies for one-liners or simple utilities that can be written in-house cleanly.

---

## 6. Refactoring Strategy

- **Opportunistic Boy Scout Rule**: Refactor surrounding code as needed when touching an area to allow the new feature to slot in cleanly.
- **Strict Separation of Commits**: Never mix refactoring with behavioral changes.
  - Isolate architectural refactors into separate, dedicated commits before implementing new features or fixes.

---

## 7. Comments & Documentation

- **Strictly Self-Documenting Code**: Keep comments to an absolute minimum.
- **Refactor Instead of Commenting**: If a block of code requires explanation, refactor it into expressive variable names and well-named functions rather than adding comments.
- **No Boilerplate Comments**: Avoid redundant comments or docstrings that merely restate what the code visibly does.

---

## 8. Testing & Quality Assurance

- **Lean & Pragmatic**: Focus on smoke tests and happy-path integration tests covering critical user flows.
- **Manual Verification Checklists**: Provide concise, actionable manual verification checklists for human testing.
- **Avoid Boilerplate Tests**: Do not waste effort testing trivial boilerplate, pure UI glue, or framework-generated code.

---

## 9. Tooling, Formatting & Linting

- **Automated Guardrails**: Run [`./tool/setup_hooks.sh`](tool/setup_hooks.sh) to configure the repository's git hooks (`core.hooksPath tool/git_hooks`).
- **Scoped Formatting**: Format modified/staged Dart files (`dart format <files>`) before committing. The pre-commit hook automatically formats staged files.
- **Strict Linting**: Adhere strictly to the project's linter rules; ensure zero analyzer errors or warnings before handoff (`dart analyze`).
- **Compile-Time Config**: `SUPABASE_URL` and `SUPABASE_ANON_KEY` come from `.env` through `--dart-define-from-file=.env`; nothing bundles `.env`. Every `flutter run` and `flutter build` needs that flag, otherwise startup throws `Missing required environment value: SUPABASE_URL`. `flutter test` does not: no test calls `bootstrapCore`. `.vscode/launch.json` passes the flag already.
- **Device Installs**: Never run `flutter install` or `adb uninstall` when installing builds onto a physical device—`flutter install` uninstalls existing packages, which wipes local app data. Always update in place with `adb -s <device> install -r <apk>`, and stop to ask the user if `adb` rejects the install due to a signature or version mismatch.
- **Hot Reload Diagnostics**: If `hot_reload` or `hot_restart` fails with RPC error `-32603`, run `dart analyze` immediately before investigating tooling. `-32603` indicates a Dart compilation failure.

---

## 10. Git & Commit Conventions

- **Format**: Conventional Commits with scope in standard imperative mood (`<type>(<scope>): <subject>`), enforced by the `commit-msg` hook (e.g. `feat(ao3): add feature`, `fix(bookfusion): resolve bug`, `refactor(shell): streamline handler`).
- **Concise & Single-Line**: Commit messages must be concise, single-line messages.
- **Atomic Commits**: Keep commits focused and atomic, separating refactors from feature implementations.

---

## 11. Context & Architecture References

Consult dedicated reference documents before modifying complex subsystems:
- **Design Tokens & UI**: [DESIGN.md](DESIGN.md)
- **Product Overview & Scope**: [PRODUCT.md](PRODUCT.md)
- **BookFusion API & Lifecycle**: [docs/integrations/bookfusion.md](docs/integrations/bookfusion.md)
- **AO3 Auth & Scraping**: [docs/integrations/ao3.md](docs/integrations/ao3.md) and [packages/ficfetch/docs/specs/ao3.md](packages/ficfetch/docs/specs/ao3.md)
- **FFN Auth & App API**: [docs/integrations/ffn.md](docs/integrations/ffn.md) and [packages/ficfetch/docs/specs/ffn_app_api.md](packages/ficfetch/docs/specs/ffn_app_api.md)
- **Wattpad API**: [docs/integrations/wattpad.md](docs/integrations/wattpad.md) and [packages/ficfetch/docs/specs/wattpad.md](packages/ficfetch/docs/specs/wattpad.md)
- **Scraper Engine (ficfetch)**: [packages/ficfetch/README.md](packages/ficfetch/README.md)
- **iOS Simulator VM (build and drive iOS from Linux)**: [docs/ios-vm.md](docs/ios-vm.md)

---

## 12. MCP Tool Fluency Reference

When invoking lazy MCP tools via `call_mcp_tool`:
- **Dart Tooling Daemon (`dtd`)**: requires `command` parameter: `listDtdUris` $\rightarrow$ `connect(uri: ...)` $\rightarrow$ `listConnectedApps`.
- **Codebase Memory (`search_code`)**: requires `pattern` (regex, not `query`) and `project` identifier.
- **Marionette**:
  - `take_screenshots`: use default `{}` or `{"inline": true}`. Never use `inline: false` without a session report directory.
  - `tap`: top-level arguments only (`text`, `key`, `coordinates`). Never pass a `selector` object.

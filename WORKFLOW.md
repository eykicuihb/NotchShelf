---
tracker:
  kind: mock
states:
  active: [OPEN, IN_PROGRESS, REVIEW]
  terminal: [DONE, CANCELLED]
executor:
  default: claude_code
  max_turns: 6
workspace:
  root: .autodev-workspaces
  reuse: attempt
hooks:
  after_create: npm test
  before_run: npm test
  after_run: npm test
  timeout_ms: 180000
limits:
  max_concurrent_tasks: 1
  retry_backoff_ms: 120000
approval:
  required_before_merge: true
---
# Repository workflow contract

You are implementing Notch Shelf, an independent macOS Swift app. Keep AutoDev framework code out of this repository.

Rules:
- Prefer public macOS APIs. Do not introduce private menu bar APIs without documenting trade-offs and putting them behind an explicit opt-in.
- Keep the app local-only unless a requirement explicitly asks for network behavior.
- Treat the live status bar snapshot as a mirror of visible menu bar pixels, not proof that hidden or clipped third-party status items can be controlled.
- Keep changes narrow and operator-visible. If a task touches UI behavior, update README or docs only when the user-facing behavior changes.
- Run `npm test` before requesting approval. It wraps `swift build`, `swift run NotchShelfCoreChecks`, and app bundle packaging.
- If a task fails, emit a compact retry-oriented handoff that includes the failing command output and the next smallest correction.

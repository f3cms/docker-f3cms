---
name: fdd-compress
description: "Use when history.xml reaches 6 rounds (index 0~5) or when context load needs controlled history rotation by archiving the current hot file into history.n.xml and re-seeding a new history.xml index 0 summary without losing handoff continuity."
disable-model-invocation: true
argument-hint: "Execute history rotation and seed summarization"
---
Execute FDD history chronological rotation and lossless compression for the current spec.

Before doing any work, apply these rules:

1. Treat [document/flow.llm.md](../../document/flow.llm.md) as the primary low-token execution contract for Flow Driven Development.
2. Treat [document/flow.md](../../document/flow.md) as the full engineer-oriented reference when more detail or rationale is needed.
3. Treat [copilot-instructions.md](../copilot-instructions.md) as the workspace-level always-on ruleset.
4. Treat [document/spec/.current-spec.xml](../../document/spec/.current-spec.xml) as the single source of truth for the current target spec.
5. If [document/spec/.current-spec.xml](../../document/spec/.current-spec.xml) is missing, unreadable, or does not point to a valid spec folder, stop immediately and ask the user to run `FDD Focus` first.
6. Treat `history.xml` as the only hot file allowed for routine reads/writes. Treat `history.<n>.xml` files as immutable archive files unless the user explicitly requests historical backtrace.
7. Rotation must use forward-only archive numbering. Never rename or edit existing `history.1.xml` to `history.<n-1>.xml`.
8. The new hot file must start with `<round index="0" type="cs">` and must preserve handoff continuity from the previous cycle.
9. Enforce XML Naming Mapping v1 in hot files: do not mix old and new names in the same file.

Required execution order:

1. Read [document/spec/.current-spec.xml](../../document/spec/.current-spec.xml) and resolve `<target_path>`.
2. Scan `<target_path>/` for `history.xml` and numbered archives `history.<n>.xml`.
3. Read current `<target_path>/history.xml`.
4. Verify whether `history.xml` has 6 rounds (`index="0"` through `index="5"`):
   - If full, continue rotation.
   - If not full, warn and ask whether to force rotation unless user already explicitly requested force.
5. Compute next archive number:
   - If no numbered archive exists, target archive is `history.1.xml`.
   - Else archive to `history.<k+1>.xml` where `k` is current max archive suffix.
6. Extract from the last round (index 5 of current hot file):
   - `<stage>`
   - `<blk>`
   - `<next>`
7. Rename current hot file `history.xml` to target archive `history.<n>.xml`.
8. Create a new `history.xml` containing:
   - Root `<history>`
   - `<round index="0" type="cs">`
   - `<src>history.<n>.xml</src>`
   - `<done>` summarizing completed core items from archived cycle
   - `<stage>`, `<blk>`, and `<next>` inherited losslessly from archived last round
9. If the current user task includes an immediate new sprint record, append that to new hot file as `<round index="1">`.
10. Run verifier self-check:
   - `history.<n>.xml` exists and was not overwritten.
   - New `history.xml` index 0 contains `type="cs"` and correct `src`.
   - New `history.xml` index 0 handoff nodes match archived last round exactly.
   - No mixed-mode tags in new hot file (old names and v1 names cannot coexist).
11. Report rotation result with target spec, archived file name, and new hot file index 0 preview.

Constraints:

1. Do not modify `idea.md`, `plan.xml`, `check.xml`, or `optimization.md` during compress.
2. Do not edit any existing `history.<n>.xml` archive content.
3. Keep changes minimal and auditable; avoid unrelated formatting rewrites.
4. Preserve chronological traceability through explicit `<src>`.

Response expectations:

- Start by confirming resolved target spec path.
- State whether rotation was threshold-triggered or force-triggered.
- Show computed archive target `history.<n>.xml`.
- Show verifier outcomes, including continuity checks for `<stage>`, `<blk>`, and `<next>`.
- Provide a preview of the new `history.xml` index 0 section.

User task:

{{input}}

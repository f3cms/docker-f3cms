# XML Naming Mapping v1

Date: 2026-12-03
Scope: FDD spec artifacts (`history.xml`, `plan.xml`, `check.xml`)
Goal: Reduce token cost while preserving semantics and traceability.

## Global Rules

1. New writes MUST use v1 short names only.
2. Mixed naming in the same file is forbidden:
   - Forbidden examples: `<completed_summary>` with `<stage>`, `<metadata>` with `<meta>`.
3. Root and container shape must remain stable:
   - `history.xml`: one root + ordered rounds.
   - `plan.xml`: one root + stage list.
   - `check.xml`: one root + scenario list.
4. Archival files (`history.<n>.xml`) are immutable unless user explicitly asks for historical rewrite.
5. Attribute names are unchanged in v1 unless explicitly listed below.

## Mapping: history.xml

- `source_archive` -> `src`
- `completed_summary` -> `done`
- `current_stage` -> `stage`
- `blockers` -> `blk`
- `next_steps` -> `next`
- `round@type="cycle_summary"` -> `round@type="cs"`

Unchanged (v1): `history`, `round`, `item`, `index`, `type`.

## Mapping: plan.xml

- `spec_plan` -> `plan`
- `metadata` -> `meta`
- `spec_pointer` -> `spec`
- `idea_reference` -> `idea`
- `updated_at` -> `upd`
- `framework` -> `fw`
- `stages` -> `stgs`
- `stage` -> `stg`
- `task` -> `tsk`
- `acceptance` -> `acc`
- `fallback` -> `fb`

Unchanged (v1): `feature`, `index`, `name`, `status`, `id` attributes.

## Mapping: check.xml

- `spec_acceptance_suite` -> `check`
- `metadata` -> `meta`
- `spec_pointer` -> `spec`
- `idea_reference` -> `idea`
- `plan_reference` -> `plan`
- `last_verified_at` -> `ver`
- `framework` -> `fw`
- `scenarios` -> `scns`
- `scenario` -> `scn`
- `title` -> `ttl`
- `context_ref` -> `ctx`
- `given` -> `giv`
- `state` -> `st`
- `when` -> `whn`
- `action` -> `act`
- `then` -> `thn`
- `expected_outcome` -> `exp`
- `evidence` -> `evd`
- `verification_command` -> `cmd`
- `exit_code` -> `code`
- `execution_hash` -> `hash`
- `refactor_assessment` -> `ra`
- `convention_drift_detected` -> `drift`
- `priority_tier` -> `tier`
- `action_required` -> `req`
- `document_sync_checklist` -> `sync`
- `item` -> `it`

Unchanged (v1): scenario attributes (`id`, `category`, `status`), root attributes (`feature`, `current_stage`).

## Forbidden Mixed-Mode Cases

- In `history.xml`, once `done/stage/blk/next/src` are used, old names are forbidden in that file.
- In `plan.xml`, `meta/spec/idea/upd/fw/stgs/stg/tsk/acc/fb` must be all v1.
- In `check.xml`, `check/meta/scns/scn/...` must be all v1.

## Migration Notes

- Migrate all three hot files in one change-set.
- Update automation prompts/skills that parse these tags in the same commit.
- Validate XML well-formedness after migration.

# Step 1: Requirements Analysis

> Current step file. Read only this file until it is complete.

**Customer interaction: one confirmation — the structured requirements.**

## Reads

Read only: this file; `templates/build_process_note.md.tmpl`; the selected `boards/<board>.yaml`; the customer message; the board key list in `AGENTS.md` **Constants**. Do not scan directories or read other files.

## Actions

1. Compute `<task-id>` once with `date +%m%d-%H%M`; use `<MMDD-HHmm>-<board>-<topic>`.
2. Match the board key exactly against the **Constants** list. If there is no exact match, stop and ask.
3. Read the selected board YAML once for `board`, `config_soc`, and `ref_doc_family`.
4. Create `output/<task-id>/build_process_note.md` from the template with `task_id`, `release` (from **Constants**), `board`, `config_soc`, and `ref_doc_family`; leave the remaining fields at their template defaults.
5. Extract capability keywords only; do not map them to scenarios, packages, kernel, or U-Boot.
6. Present the structured requirements and wait for explicit confirmation.

This step is requirements extraction only.

Next: steps/02-capability.md
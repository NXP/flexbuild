# Playbook Authoring Guide (_schema.md)

> This file defines the **structure and required fields** for every playbook under `playbooks/`.
> When a domain contributor adds a new playbook, simply copy this template and fill in the blanks.

> **Scope:** A playbook is a **post-boot procedure document** for NXP-specific board-side steps. It is not the definition of whether a build capability exists. Build capability is determined by `playbooks/build_reference/ls_uboot_kernel_change.md`, `playbooks/build_reference/user_space_package_required.md`, and the IMX scenario mapping in `references/imx_debian_scenario_selection.md`. The absence of a playbook does not mean a capability is unsupported.

---

## 1. What deserves a playbook?

**The subject must satisfy at least one of the following**:

1. Involves NXP platform specifics (imx drivers, NXP-internal packages, dedicated DTB, dedicated firmware, etc.);
2. Multi-step and error-prone;
3. Carries configuration risk (disk write, boot modification, network change, etc.).

**Do not put into a playbook**:

- Generic Debian/Linux commands (apt, systemctl, timedatectl, hostnamectl, etc.);
- Generic SSH/Docker official installation;
- Any operation that involves no NXP-specific difference;
- **Package installation** — this belongs in the build-phase chroot step (driven by `playbooks/build_reference/user_space_package_required.md`), not in playbooks.

Rationale: these things rely on the Agent's general capability. Duplicating them here only bloats the knowledge base and fills the Agent's context with irrelevant content.

---

## 2. File naming and location

- Path: `playbooks/<domain>/<capability_short>.md`
- Use lowercase singular English for domain. Domains are created when their first playbook is added; do not create empty domain directories in advance.
- Use snake_case for `capability_short`, e.g.: `secure_boot`, `can_fd`, `read_only_rootfs`.

---

## 3. YAML frontmatter (required fields)

Every playbook must have a YAML frontmatter block wrapped in `---`. Example:

```yaml
---
id: <domain>.<capability_short>
readable_name: <Human-readable name>
domain: <domain>
keywords: [<keyword1>, <keyword2>]
supported_platforms: [imx8mpfrdm, imx93frdm]
risk_level: medium
owner: <name>
last_verified_release: LSDK_2606
last_verified_date: 2026-07-28
---
```

Field descriptions:

| Field | Type | Description |
|---|---|---|
| `id` | string | Globally unique; format `<domain>.<capability_short>` |
| `readable_name` | string | Human-readable name shown to the customer |
| `domain` | string | Must match the directory name |
| `keywords` | list[string] | Customer-description keywords used by the Agent for grep matching. Use terms close to how real customers express their needs |
| `supported_platforms` | list[string] | List of boards with a verified post-boot procedure; each value must exist as `official_name` in `boards/*.yaml`. **Empty list `[]` means no verified post-boot procedure is available for any board; it does not imply the build capability is unsupported.** |
| `status` | enum | `active` (default, may be omitted) / `skeleton`. See §3a for Agent behaviour rules. |
| `risk_level` | enum | `low` / `medium` / `high` / `critical`, aligned with `AGENTS.md` §5.1 |
| `owner` | string | Maintainer of this playbook |
| `last_verified_release` | string | **Read-only historical record** of the release on which this playbook was last verified. Does not restrict execution on newer releases. Update this field (and the `Evidence` section) after re-verification on a new release. |
| `last_verified_date` | date | Date of last successful verification (YYYY-MM-DD) |

> **Removed fields**: `needs_build` and `build_notes` have been removed. Every task in this project compiles flexbuild from source. Build-phase changes (kernel extra-configs, U-Boot configs, packages) are governed exclusively by `playbooks/build_reference/ls_uboot_kernel_change.md` and `playbooks/build_reference/user_space_package_required.md`.

---

### §3a. `status: skeleton` — Agent behaviour rules

A playbook with `status: skeleton` is an **unverified post-boot procedure**, not a statement that the build capability is unsupported. The Agent must apply the following rules:

1. **Do not use skeleton content to drive build or post-boot steps**: when a customer requirement matches a skeleton playbook, do not execute its steps and do not claim verified post-boot support. Determine build coverage independently from the build references and the IMX scenario mapping.
2. **Do not apply build-phase changes from a skeleton playbook**: kernel extra-configs, U-Boot env vars, or package lists mentioned inside a skeleton file are provisional notes only. The authoritative sources remain `ls_uboot_kernel_change.md` and `user_space_package_required.md`.
3. **Do not treat the skeleton as a capability-level refusal**: if build coverage exists, the Agent may still build the capability and must tell the customer that the NXP-specific post-boot procedure is unverified; generic steps may still apply. If no source covers the requirement, use the "not covered by the current knowledge base" wording from `AGENTS.md` §1.
4. **Do not suppress the skeleton file from context search**: the file must still be reachable so the Agent can identify the capability and explain the verification gap.
5. **Promotion path**: a skeleton playbook is promoted to `status: active` (or the field is removed) only after `supported_platforms` is non-empty and `Evidence` contains a real verification record.

---

## 4. Body sections (fixed order, none may be omitted)

The playbook body must contain the following sections in order. Write "None" or "N/A" for empty sections — do not omit the heading.

```markdown
## Prerequisites
## Build Phase Notes
## Board Config Files
## Board Config Steps
## Validation Commands
## Rollback
## Known Issues
## Troubleshooting
## Evidence
```

Section meanings:

- **Prerequisites**: Things the Agent must confirm before proceeding, e.g. "customer provides SSID and password", "board is connected and reachable via SSH", "required packages are present (installed during the build chroot step)".

- **Build Phase Notes**: Notes relevant to the build phase for this capability — specifically which rows in `ls_uboot_kernel_change.md` and `user_space_package_required.md` apply. Write "None" if the capability requires no kernel/U-Boot config change and its packages are fully covered by the standard package list. **Do not duplicate the content of those files here** — reference them by section/row name only (e.g. "Kernel: add `arm64-enect-tsn.config` per `ls_uboot_kernel_change.md` §Kernel extra configs"; "Packages: see `user_space_package_required.md` §2 TSN, LS1028A row").

- **Board Config Files**: Paths and **complete content templates** of config files that need to be created or modified on the board at runtime (for Agent and human reference). Describes only "what it should look like" — **do not include the generation action** (write generation/write actions in "Board Config Steps"). Write "None" if not applicable.

- **Board Config Steps**: The complete sequence of operations the Agent performs after SSH-ing into the board. One command per line; inline `#` comments are encouraged.
  - If the capability requires specific packages, list them by name in a comment at the top of this section (e.g. `# Required packages: linuxptp, ethtool`). The Agent will check whether they are present on boot and install any that are missing via `apt`.
  - All board-side configuration (loading drivers, writing config files, starting services, etc.) is written here as normal.

- **Validation Commands**: Commands to verify successful configuration, with expected output snippets.

- **Rollback**: How to return to the previous state if configuration fails. "Re-flash the SD card" is acceptable.

- **Known Issues**: Unresolved issues or special constraints that were **actually encountered** during verification (descriptive). **Do not speculate** — only record what was observed on real hardware. Write "None observed during verification." if nothing was found.

- **Troubleshooting**: Failure symptoms and fixes that were **actually hit and resolved** during verification (actionable). Organize each entry as "Symptom / Cause / Fix". **Do not invent hypothetical failure modes**. Write "N/A" if nothing to add.

- **Evidence**: Proof of verification. Must include at minimum: source document / section / verifier / verification date / verification board / verification release.

> Tip: "Board Config Files" only describes the template (what it looks like); "Board Config Steps" contains the commands that generate it (how to create it). They are complementary — do not copy the full config file template into step comments.

**Evidence must live in the same file as the procedure** (to prevent drift).

---

## 5. Validation

Before submitting a PR, verify manually:

- All required frontmatter fields are present;
- Every entry in `supported_platforms` can be found in `boards/*.yaml`;
- `id` is globally unique and follows the naming convention;
- Body contains all required sections in the fixed order.

A playbook that fails this checklist must not be merged.

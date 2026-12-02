# Step 2: Capability Check

> Current step file. Read only this file until it is complete.

**Customer interaction: resolve any uncovered / IMPOSSIBLE item or genuinely ambiguous scenario, then require explicit confirmation of the complete build plan before Step 3.**

## Reads

Read only:
    - read the note (`build_process_note.md`) and use its `board` and `ref_doc_family` values.
    - for `i.MX` boards:
      - `references/imx_debian_scenario_selection.md` (once);
    - for `LS` boards only:
      - `playbooks/build_reference/ls_uboot_kernel_change.md` (once).
    - for both `i.MX` and `LS` boards: `playbooks/build_reference/user_space_package_required.md`(Supplementary information for specific features and applications);

    These board-specific references are mutually exclusive:
    - `i.MX` boards must not read `ls_uboot_kernel_change.md`;
    - `LS` boards must not read `imx_debian_scenario_selection.md`.

Do not read any other files unless explicitly directed by this step.

## Actions

Keep all selections and any kernel patch payload in context as a proposed plan until the customer confirms it. Do not update the note or create `kconfig_patch.config` before confirmation.

1. **Scenario coverage (IMX only).** For an `i.MX` board, read the scenario reference once and select the smallest scenario combination covering each requirement. Include `foundation` in normal selections; For `LS` boards, set `scenarios: none` and skip to action 2.
2. **Package and kernel-dependency coverage.**
   - **Packages:** Pure media capabilities (audio, Qt Base graphics, camera, ML, VPU) covered by a scenario need no further lookup. For system-level requirements (real-time, industrial protocols, networking, security, OTA/filesystem, containers), read `user_space_package_required.md` once, match the requirement to its `##` section, and use the row for `ref_doc_family`; record package names only when the section matches. If no section matches, record `none`.
   - **kconfig_patch.config:** For each matched section, collect only the `CONFIG_*` lines inside its `Kernel dependencies` fenced block, in the order the matched sections appear in `user_space_package_required.md`. Do not copy fences, headings, or prose. Concatenate the lines in context as the proposed contents of `output/<task-id>/kconfig_patch.config` and set `kconfig_patch: yes`; if no matched section has such a block, set `kconfig_patch: no`. These lines belong only to `kconfig_patch.config`; never put them in `kernel_extra_configs`.
3. **Kernel/U-Boot coverage.**
   - For `LS` read `ls_uboot_kernel_change.md` once for every Layerscape build. Select only rows matching the board and requirements.
     - `kernel_extra_configs`: use the exact filenames from the `Config file` column of the `Kernel extra configs` table. List a base `*-custom.config` before its overlay config. Do not include U-Boot entries.
     - `uboot_changes`: record only build-time U-Boot source changes (DPDK / upstream kernel). MAC address is manual boot-time guidance and is not recorded. If Secure Boot is requested on an `LS` board, report that automated build configuration is not supported yet and do not set `uboot_changes`.
     - If no section applies, record `none` for both.
   - For `i.MX`: record `none` for both; do not read the file.
4. **Provisioning.** Set `provisioning: no` and do not load `debian-boot-provisioning` in this release. Generic user-space configuration is out of scope; report it as not covered. Do not read playbooks.
5. **Resolve coverage exceptions.** Ask if a requirement is uncovered, an IMPOSSIBLE item needs a decision, or scenario selection is genuinely ambiguous.
6. **Show the complete build plan and ask the user to approve it.** Explain what will be installed or changed, emphasizing `extra_packages`, `kernel_extra_configs`, and `uboot_changes`. Include:
   - `scenarios`(for `i.MX` boards only): the final scenario names and their brief purpose.
   - `kernel_extra_configs`(for `LS` boards only): the exact selected config filenames in application order and their purpose.
   - `kconfig_patch`: whether a supplementary config file will be generated and which requirements its kernel dependencies support; do not print all `CONFIG_*` lines by default.
   - `uboot_changes` (only for `LS` boards requiring DPDK or an upstream kernel): explain the relevant U-Boot change and that any required patches will be selected and applied during later customization. Do not require patch filenames at this stage. Omit this item otherwise.
   - `extra_packages`: the exact additional package names and the requirements they support.

   For the items shown, explicitly state when no extra packages or changes are needed. Ask for explicit confirmation of the complete plan and wait; do not enter Step 3. If the customer revises the requirements, recompute the affected selections and present the revised complete plan for confirmation.
7. **Persist the confirmed plan and continue.** Only after explicit confirmation, write the note once with `scenarios`, `extra_packages`, `kernel_extra_configs`, `uboot_changes`, `kconfig_patch`, and `provisioning`. If `kconfig_patch: yes`, write the confirmed `CONFIG_*` lines to `output/<task-id>/kconfig_patch.config`; otherwise, do not create the file. Then immediately read `steps/03-prepare.md` in the same turn without another confirmation.

Do not record requirements, progress, or per-step results in the note.

Next: steps/03-prepare.md — continue only after the customer explicitly confirms the complete build plan and its state and any required patch file have been written.

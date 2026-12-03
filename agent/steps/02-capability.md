# Step 2: Capability Check

> Current step file. Read only this file until it is complete.

**Customer interaction: this step includes required customer interactions.**

## Reads

Read only:
    - read the note (`build_process_note.md`) and use its `board` and `ref_doc_family` values.
    - for `i.MX` boards:
      - `references/imx_debian_scenario_selection.md` (once);
    - for `LS` boards only:
      - `playbooks/build_reference/ls_uboot_kernel_change.md` (once).
      - `playbooks/build_reference/uboot_patches/dpdk/` for DPDK, or
        `playbooks/build_reference/uboot_patches/upstream-kernel/` for an upstream kernel.
        List patch filenames only in the applicable patch subdirectory; do not read patch contents.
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

5. **Show the complete plan in the confirmation request.** Resolve uncovered requirements, IMPOSSIBLE items, and genuinely ambiguous selections with the customer first. Put this five-item list, in this exact order, directly in the confirmation tool's `message`/question body, not only in earlier output or field descriptions:

   ```text
   - scenarios: <selected names, purpose, and selection reason>
   - kernel_extra_configs: <exact config filenames in application order and their purpose>
   - kconfig_patch: <yes: kconfig_patch.config and supported requirements; or no>
   - uboot_changes: <exact matching patch filenames and their purpose>
   - extra_packages: <exact additional package names and supported requirements>
   ```

   Field requirements:
   - The platform(`i.MX` or `LS`) imposes restrictions on the selection of values.
   - `scenarios` (for `i.MX` boards only): show the final scenario names, their brief purpose, and why they were selected. For `LS`, show `none`.
   - `kernel_extra_configs` (for `LS` boards only): show the exact selected config filenames in application order and their purpose. For `i.MX`, show `none`.
   - `kconfig_patch`: state whether the supplementary `kconfig_patch.config` will be generated and which requirements its kernel dependencies support. Show `no` when unnecessary; do not print all `CONFIG_*` lines by default.
   - `uboot_changes` (only for `LS` boards requiring DPDK or an upstream kernel): match the patch filename(s) to `board` within the selected patch subdirectory. Show `<patch-subdirectory>/<patch-filename>` ending in `.patch`, never the subdirectory name alone, and state that the patches modify the U-Boot environment. Show `none` when no patch is needed or this item does not apply.
   - `extra_packages`: show the exact additional package names and the requirements they support, or `none` when no extra packages are needed.

   After showing the plan to user, Stop and present two options:
   - confirmed - continue.
   - revise - provide the requested changes.
   If requirements change, recompute affected selections and show all five items again in the new confirmation request.

6. **Document the identified requirements.** Only after explicit confirmation, update `output/<task-id>/build_process_note.md` once with the confirmed values for `scenarios`, `extra_packages`, `kernel_extra_configs`, `uboot_changes`, `kconfig_patch`, and `provisioning`. Store values only, without purposes, reasons, or other explanatory text. If `kconfig_patch: yes`, write the confirmed `CONFIG_*` lines to `output/<task-id>/kconfig_patch.config`; otherwise, do not create the file.


Next: steps/03-prepare.md — continue only after the customer explicitly confirms the complete build plan and its state and any required patch file have been written.

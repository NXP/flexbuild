# Step 2: Capability Check

> Current step file. Read only this file until it is complete.
> Read the note once; use its `board` and `ref_doc_family`.

**Customer interaction: none by default — ask only for an uncovered / IMPOSSIBLE item or a genuinely ambiguous scenario.**

## Reads

Read only: the note; `references/imx_debian_scenario_selection.md` once for `imx*`; `playbooks/build_reference/user_space_package_required.md` once, only for system-level requirements that a scenario does not already cover; `playbooks/build_reference/ls_uboot_kernel_change.md` once for `ls*`. Do not read the Layerscape U-Boot/kernel reference for `imx*`. Do not read `scripts/`, use `grep`, or scan directories.

## Actions

1. **Scenario coverage (IMX only).** For an `imx*` board, read the scenario reference once and select the smallest scenario combination covering each requirement. Always include `foundation`; never combine `all_gopoint_demos` with another scenario. For `ls` boards, set `scenarios: none` and skip to action 2.
2. **Package and kernel-dependency coverage.**
   - **Packages:** Pure media capabilities (audio, graphics, camera, ML, VPU) covered by a scenario need no further lookup. For system-level requirements (real-time, industrial protocols, networking, security, OTA/filesystem, containers), read `user_space_package_required.md` once, match the requirement to its `##` section, and use the row for `ref_doc_family`; record package names only when the section matches. If no section matches, record `none`.
   - **kconfig_patch.config:** For each matched section, copy only the `CONFIG_*` lines inside its `Kernel dependencies` fenced block, in the order the matched sections appear in `user_space_package_required.md`. Do not copy fences, headings, or prose. Concatenate the lines into `output/<task-id>/kconfig_patch.config` and set `kconfig_patch: yes`; if no matched section has such a block, set `kconfig_patch: no`. These lines belong only to `kconfig_patch.config`; never put them in `kernel_extra_configs`.
3. **Kernel/U-Boot coverage.**
   - For `ls*`: read `ls_uboot_kernel_change.md` once for every Layerscape build. Select only rows matching the board and requirements.
     - `kernel_extra_configs`: use the exact filenames from the `Config file` column of the `Kernel extra configs` table. List a base `*-custom.config` before its overlay config. Do not include U-Boot entries.
     - `uboot_changes`: record only build-time U-Boot source changes (DPDK / upstream kernel). MAC address is manual boot-time guidance and is not recorded. If Secure Boot is requested on an `ls` board, report that automated build configuration is not supported yet and do not set `uboot_changes`.
     - If no section applies, record `none` for both.
   - For `imx*`: record `none` for both; do not read the file.
4. **Provisioning.** Set `provisioning: no` and do not load `debian-boot-provisioning` in this release. Generic user-space configuration is out of scope; report it as not covered. Do not read playbooks.
5. **Write the note once** with `scenarios`, `extra_packages`, `kernel_extra_configs`, `uboot_changes`, `kconfig_patch`, and `provisioning`.
6. **Report coverage**: print only the selected scenario array in one line, without internal package or kernel values. If no exception applies, immediately read `steps/03-prepare.md` in the same turn; do not summarize the note and do not end the turn. Ask only if a requirement is uncovered, an IMPOSSIBLE item needs a decision, or scenario selection is genuinely ambiguous.

Do not record requirements, progress, or per-step results in the note.

Next: steps/03-prepare.md — do not stop here; continue now unless an exception above applies.

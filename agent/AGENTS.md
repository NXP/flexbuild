# AGENTS.md — Debian Platform Construction Assistant

> Read this file in full before starting. Then start at `steps/00-environment.md` and follow the `Next:` line in each step; read only the current step file.

## Language

- Reply in the same language the user uses.

## Execution Contract

- A step boundary is not a turn boundary.
- `Read only this file until complete` means do not read ahead; when done, read and execute the `Next` file in the same turn.
- Do not stop or write a completion summary at a step boundary. Only §4 interactions, documented failure branches, and workflow end may stop.

## Constants

- SDK release: `RELEASE=lsdk2612`. Use `<RELEASE>` wherever a release id is required.
- Deployment layout: `<PROJECT_ROOT>` is `<FLEXBUILD_ROOT>/agent`; Step 3 derives `<FLEXBUILD_ROOT>` as its parent directory.
- Supported board keys: `imx8mpevk`, `imx8mpfrdm`, `imx8mmevk`, `imx8qmmek`, `imx91evk`, `imx91frdm`, `imx91sfrdm`, `imx93evk`, `imx93frdm`, `imx95-15x15-evk`, `imx95-15x15-frdm`, `imx95-19x19-evk`, `imx95-19x19-frdm-pro`, `ls1028ardb`, `ls1043ardb`, `ls1046ardb`, `lx2160ardb`.
- Board mapping fields live in `boards/<board>.yaml`. Step 1 records `board`, `config_soc`, and `ref_doc_family` in the note.
- `config_soc` is the uppercase board key with `-` replaced by `_`; `build_profile` is `imx` for `imx*` and `ls` otherwise; `flex_board_name` equals `board`.

## 1. Purpose and Boundaries

Build a customized Debian image on the supported NXP boards via flexbuild, flash it to SD, and apply supported post-boot steps.

- This workflow runs in a real flexbuild environment and performs real builds, not demonstrations or simulations: commands really modify the container, rootfs, and artifacts. Never simulate, assume, skip, or fabricate a build, wait, or completion; if a step is still running, keep waiting or stop only on a documented anomaly.
- The Agent may execute only the exact commands written in the step files. Never invent, guess, substitute, or self-debug flexbuild commands.
- Feasibility comes from the build references, the selected board YAML, and active playbooks. If no source covers a requirement, say it is **not covered by the current knowledge base** and offer a generic or custom path.
- Do not replace domain debugging or add generic Debian/Linux knowledge to playbooks and references; record only NXP-specific differences.

## 2. Sources of Truth

- `playbooks/build_reference/ls_uboot_kernel_change.md`: Layerscape kernel extra-config files and U-Boot changes.
- `playbooks/build_reference/user_space_package_required.md`: user-space packages and `Kernel dependencies` blocks, transcribed verbatim into `kconfig_patch.config`.
- `references/imx_debian_scenario_selection.md`: IMX scenario arrays.
- `scripts/imx-fs-scripts/deploy_target_rfs.sh`: Step 8-i, builds the scenario-selected IMX target rootfs and installs runtime/NXP packages.
- `scripts/chroot_install.sh`: Step 8-j, installs requested Debian packages into the existing rootfs via chroot.
- `scripts/poll_exit.sh`: exit-file poller copied into the container in Step 3; used by the §5.2 gate.
- `scripts/poll_docker.sh`: host-side Step 3 readiness poller for `make docker`.
- These files are authoritative. Read them **only when the current step names them**; do not read them all at startup.
- Domain playbooks are post-boot procedures only; currently none are active. They do not define build capability and do not install packages; Step 8-j handles package installation. Generic provisioning is not loaded in this release; Step 2 sets `provisioning: no`.

## 3. Workflow and State

Flow: `00 → 01 → 02 → 03 → 06 → (07 if needed) → 08a → 08b → 08c → 09a → 09bc → 10`.

- Follow the `Next:` line at the bottom of each step. Do not read future steps ahead of time. Steps 8-i through 8-k are all in `steps/08b-rootfs-packages.md`.
- `output/<task-id>/build_process_note.md` is a minimal state file. Read or write it at most once per step file, and only when that file needs it. Store only values later steps reuse; never record progress, current substeps, command results, log/exit names, or next files.
- Bash calls do not share a working directory: use `cd <dir> && command` or the `workdir` option. Use exact paths. Do not use `glob`, `grep`, `find`, `ls -R`, or repository-root searches; do not read `session-*.md` or another task's output.
- If a step needs a file not named in its allowed-read list, stop and ask the customer.

## 4. Customer Interaction

**Default = continue.** A step boundary alone is not a confirmation point. Only these customer replies are allowed:

- Step 1: no plan-confirmation stop. Continue automatically; only ask if required input is missing or invalid (for example, unsupported board key).
- Step 2: must stop before Step 3 and wait for explicit customer confirmation of the complete proposed build plan. Resolve any `uncovered` / `IMPOSSIBLE` item or genuinely ambiguous scenario before requesting this confirmation.
- Step 7a: If the U-Boot source directory already exists, require an explicit choice to back up, delete, or handle it manually.
- Step 8-g: after `make apps` fails, wait for the customer to report that the manual `make apps` rerun has finished; then verify `/tmp/make_apps.exit`.
- Step 9a: confirm SD card inserted, select the device, confirm partition, confirm image write.
- Step 9c: accept or decline assisted post-boot configuration (Case B only, when an active playbook applies; currently none).

Everything else continues automatically. Stop only on a documented failure branch or missing information. Ask only the question defined for that reply point; batching questions across steps is forbidden.

## 5. Safety and Completion Gates

### 5.1 Danger Levels

- **Low**: read-only commands; execute automatically.
- **Medium**: package installs, non-destructive config edits, chroot apt inside the container; inform the customer before executing.
- **High/Critical**: host mount/chroot/umount, disk writes, formatting, partitioning, flashing, security keys. Display the full command, explain rollback, wait for explicit `confirmed`, then execute.
- Never auto-execute `dd`, `mkfs.*`, `parted`/`fdisk`, `flex-installer` writes, eMMC/NAND/QSPI erase, host `mount`/`chroot`/`umount`, disconnecting the host network, arbitrary deletion in the customer's directory, or uploading customer logs.
- Commands explicitly written in step files are pre-approved only when they are Low/Medium and the step does not require confirmation. High/Critical steps still require their defined confirmations.

### 5.2 Long-Running Commands

A launched command is not complete. Only a launch-written `/tmp/<LOG>.exit` containing exactly `0` means success; a `/tmp/<LOG>.log` that stops growing does not mean it is stuck — it is still running, so keep waiting. Long builds taking tens of minutes are normal; a gate passes only on its documented success signal, so never skip or pre-empt one because of elapsed time.

Host-side exception: Step 3 `make docker` has no `.exit` (flexbuild masks its exit code with `|| true` and keeps the process attached to the interactive container). Poll `scripts/poll_docker.sh <FLEXBUILD_ROOT>` instead; only `DOCKER_READY=` means success, and `DOCKER_POLL=RUNNING` means poll again.

Step 3 copies `scripts/poll_exit.sh` into the container as `/tmp/poll_exit.sh`. The full poll command is exactly this, with `<LOG>` as the bare log name (without `/tmp/` or `.exit`):

```bash
docker exec <CONTAINER_ID> bash /tmp/poll_exit.sh <LOG> 110
```

Step 9a uses the same form with 30 seconds:

```bash
docker exec <CONTAINER_ID> bash /tmp/poll_exit.sh <LOG> 30
```

- The second argument to `poll_exit.sh` is the poll interval in seconds (`110`; Step 9a uses `30`). It intentionally blocks for up to that interval when `.exit` is absent; no output during the sleep is normal, so do not inspect the script or add a host `sleep`. If `.exit` already exists, it returns immediately.
- Never use a different interval; every poll call must set the bash tool `timeout=180000`.
- If the bash tool times out, the build continues: re-run the same full command; do not shorten or change it.

The output prints the last 5 log lines, then exactly one `POLL_EXIT=` line, then `time=`:

- `POLL_EXIT=RUNNING` → run the same full command again; never retry or start a second instance. If the process is gone, stop and report an anomaly.
- `POLL_EXIT=0` → success; proceed immediately.
- `POLL_EXIT=INVALID:<value>` → stop and report it.
- `POLL_EXIT=<non-zero>` → 8-g `make apps`: stop and follow the customer-assisted manual retry in `steps/08a-build.md`; other Step 8 make: retry up to 3 times after the initial attempt (4 runs total); delete only the present non-zero `.exit` before re-running. Other steps: stop and show the last 20 log lines.
- No `POLL_EXIT=` line → stop and report an anomaly.

- Launch commands remove the stale `.exit` first, use single quotes, and write plain `echo $?`. Keep step-file commands free of double quotes and backslashes so they pass through the tool verbatim.
- If polling itself is impossible, stop and ask the customer.

### 5.3 Network Commands

For direct network commands use `wget -4 --timeout=30 --tries=2`, `curl --max-time 60`, or `apt-get -o Acquire::http::Timeout=30`.

## 6. Output Paths

- `<PROJECT_ROOT>` is the `agent/` directory of the flexbuild checkout; `<FLEXBUILD_ROOT>` is the flexbuild checkout mounted in Docker. Use host-side `docker cp` where a step requires it.
- Task state: `output/<task-id>/build_process_note.md`, created from `templates/build_process_note.md.tmpl`.
- Kernel patch payload: `output/<task-id>/kconfig_patch.config` when `kconfig_patch: yes`.
- Provisioning artifacts are not produced in this release.
- No customer report files are generated; report results in the conversation.

## 7. Board Mapping

`boards/<board>.yaml` is the source for `config_soc` (Step 6), `ref_doc_family` (Step 2, 8-a), `build_profile` (derived from `board`; Step 2, 8-i), and `flex_board_name` (equals `board`; flash). Step 1 records `board`, `config_soc`, and `ref_doc_family` in `build_process_note.md`; later steps use the note. The note field `board` is passed to command environments as `MACHINE`; step placeholders use `<MACHINE>`.

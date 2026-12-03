# Step 7: Optional Source-Level Customization

> Current step file. Do not read ahead until complete; pause for the source-cleanup interaction in 7a when required.
> Read the note once for `uboot_changes`.

**Customer interaction: when 7a finds an existing source directory, request backup, deletion, or manual handling; otherwise continue automatically.**

**When to run this step**: only when Step 2 recorded a non-`none` `uboot_changes` value. Kernel extra-config is handled in Step 6 via `change_config` and does not require this step.

> **Note**: This step covers U-Boot env patch injection (7a) and U-Boot defconfig modification (7c). Support for RCW, standalone kernel config patches, and other source-level changes will be added in future playbook updates.

## 7a. U-Boot env patch injection (DPDK / upstream kernel)

Pre-built patch files are stored in `<PROJECT_ROOT>/playbooks/build_reference/uboot_patches/` and are **not** part of the flexbuild repo. All project patches use the `*-agent.patch` suffix so Step 3 can remove them with one glob. Copy the relevant patch into `<FLEXBUILD_ROOT>/patch/uboot/`, then pass the source gate below before running `make dl-uboot`; `patch_apply` then picks it up automatically.

**Patch selection table** — look up the board name and scenario, copy the listed file:

| Scenario | Board | Patch file to copy |
|---|---|---|
| DPDK | ls1043ardb | `uboot_patches/dpdk/0400-ls1043ardb-agent.patch` |
| DPDK | ls1046ardb | `uboot_patches/dpdk/0401-ls1046ardb-agent.patch` |
| DPDK | ls1028ardb | `uboot_patches/dpdk/0402-ls1028ardb-agent.patch` |
| DPDK | lx2160ardb | `uboot_patches/dpdk/0403-lx2160ardb-agent.patch` |
| Upstream kernel | ls1043ardb | `uboot_patches/upstream-kernel/0400-ls1043ardb-agent.patch` |
| Upstream kernel | ls1046ardb | `uboot_patches/upstream-kernel/0401-ls1046ardb-agent.patch` |
| Upstream kernel | ls1028ardb | No patch needed (default fdtfile is already the standard upstream name) |
| Upstream kernel | lx2160ardb | No patch needed (default fdtfile is already the standard upstream name) |
| IMX (any scenario) | All IMX boards | No patch needed |

**Copy command** (replace `<PATCH_FILE>` with the filename from the table above):

```bash
# Run on HOST — patch files live in PROJECT_ROOT and must be copied into FLEXBUILD_ROOT
cp <PROJECT_ROOT>/playbooks/build_reference/<PATCH_FILE> <FLEXBUILD_ROOT>/patch/uboot/
```

### Existing U-Boot source gate

Run this gate only if this run copied a `*-agent.patch` in 7a.
Source directory: `<FLEXBUILD_ROOT>/components_<RELEASE>/bsp/uboot`.

Existing sources may contain `.patchdone`, causing flexbuild to skip new patches.
Never remove only `.patchdone` or manually apply the patch. Flexbuild extracts
sources only when the source directory is absent, not when it exists but is empty.

**Inspect** (includes hidden entries; nonzero exit means stop and report the error):

```bash
docker exec <CONTAINER_ID> bash -c 'src=<FLEXBUILD_ROOT>/components_<RELEASE>/bsp/uboot; if [ -L $src ]; then exit 1; elif [ ! -e $src ]; then echo ABSENT; else test -d $src && echo EXISTS && ls -A -- $src; fi'
```

If output is `ABSENT`, continue to 7b. Otherwise (including an empty directory),
explain that fresh sources are needed to ensure the new agent patch is applied.
Obtain `<TIME>` with this command:

```bash
docker exec <CONTAINER_ID> date +%Y%m%d-%H%M%S
```

Show the exact source path, backup destination, and fully substituted backup/delete
commands below, then offer these choices in the customer's language. Never assume
whether the customer modified the sources or select a default.

| Reply | Choice | Action |
|---|---|---|
| `1 confirmed` | Back up (sources modified, or unsure) | Agent renames the source directory to sibling `uboot-<TIME>-backup`, preserving all contents. Report the backup path; sources can be restored from it. |
| `2 confirmed` | Delete (sources never modified) | Agent permanently deletes only the source directory. No backup or rollback; local changes would be lost. |
| `3` | Handle manually | Customer backs up/clears or moves the source directory, including hidden entries, then replies. Agent waits and rechecks. |

STOP and wait for the choice. Options 1/2 require explicit action-specific
`confirmed` before execution; if omitted, request confirmation and keep waiting.
Declining or cancelling stops the step without touching sources.

**Option 1 only** (never overwrite an existing backup):

```bash
docker exec <CONTAINER_ID> bash -c 'cd <FLEXBUILD_ROOT>/components_<RELEASE>/bsp && test -d uboot && test ! -L uboot && test ! -e uboot-<TIME>-backup && test ! -L uboot-<TIME>-backup && mv -T --no-clobber -- uboot uboot-<TIME>-backup'
```

**Option 2 only** (irreversible; no wildcards or broader cleanup):

```bash
docker exec <CONTAINER_ID> bash -c 'cd <FLEXBUILD_ROOT>/components_<RELEASE>/bsp && test -d uboot && test ! -L uboot && rm -rf --one-file-system -- uboot'
```

```text
After option 1/2 succeeds, or after the option 3 customer replies:
    Run the inspection command again; never assume cleanup is complete.
    IF output is ABSENT:
        PASS.
    IF option 3 and output is only EXISTS (empty directory):
        Run rmdir below, then inspect again; PASS only if output is ABSENT.
    OTHERWISE:
        Keep the build blocked and offer the three choices again.
        Never repeat backup/deletion without a new confirmed choice.

After PASS, continue to 7b. Run make uboot later at its existing build step.
```

**Option 3 only**, after verifying the directory is empty (not non-empty):

```bash
docker exec <CONTAINER_ID> rmdir <FLEXBUILD_ROOT>/components_<RELEASE>/bsp/uboot
```

Any command failure stops the step; report the error without broadening the
operation. Never back up or delete sources without the corresponding confirmation.

## 7b. Download sources

```bash
docker exec <CONTAINER_ID> bash -c "cd <FLEXBUILD_ROOT> && make dl-uboot"   # output includes: [INFO] u-boot source:<uboot-src-dir>
```

Capture the source directory path from the `[INFO] ... source:<dir>` output line; it is needed in step 7c. If that line is absent, stop and ask the customer.

## 7c. U-Boot config (IMX defaults to Secure Boot; Layerscape not supported yet — skip)

- IMX: U-Boot config defaults to Secure Boot; no change required.
- Layerscape: Secure Boot automation is not supported yet. Skip this section for now, but keep the procedure for future support.

1. Read `configs/board/<board>.conf` to find the value of `UBOOT_CONFIG`.
2. Enter `<uboot-src-dir>/configs/` and locate the file named by `UBOOT_CONFIG`.
3. Edit that file to apply the changes identified in `ls_uboot_kernel_change.md`.

Next: steps/08a-build.md — do not stop here; read and execute this file now.
